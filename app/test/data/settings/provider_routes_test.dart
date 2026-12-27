import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/features/home/node_details.dart';

import '../xray/config_builder_golden_test.dart' as fixtures;

void main() {
  const name = 'Saved';
  const checked = <String, String>{
    ProviderOptions.profile: name,
    SelectorPolicies.enabledKey: 'on',
    'ping.method': 'HEAD',
  };
  final shared = SiteSelector.encode([
    SiteSelector.parse(
      'shared',
      null,
      'shared.example.invalid',
      action: SelectorAction.block,
    ),
  ]);
  late AppDatabase db;
  late SubscriptionRepository repo;
  late SubscriptionRow source;
  late SubscriptionRow other;
  late int target;
  late int invalidated;
  late bool fail;
  Future<void> clear() async {
    if (fail) throw StateError('failed');
    invalidated++;
  }

  Future<SubscriptionRow> add(String title) async {
    final id = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(
        name: title,
        urlSecretKey: 'fixture-$title',
      ),
    );
    return (await db.subscriptionsDao.byId(id))!;
  }

  Future<int> node(String host, {int? id}) => db.serverNodesDao.insert(
    ServerNodesCompanion.insert(
      subscriptionId: Value(id),
      stableKey: host,
      name: host,
      protocol: 'socks',
      address: '$host.example.invalid',
      port: 1080,
      rawSource: 'socks://$host.example.invalid:1080',
      lastDelayAt: Value(DateTime(2026, 12, 21)),
      lastDelayMs: const Value(11),
    ),
  );
  Future<void> store(int id) => SelectorProfiles.put(
    db,
    name,
    [
      SiteSelector.parse('out', id, 'separate.example.invalid'),
      SiteSelector.parse(
        'direct',
        null,
        'bypass.example.invalid',
        action: SelectorAction.direct,
      ),
      SiteSelector.parse(
        'deny',
        null,
        'block.example.invalid',
        action: SelectorAction.block,
      ),
      SiteSelector.parse(
        'paused',
        null,
        'paused.example.invalid',
        action: SelectorAction.primary,
        enabled: false,
      ),
    ],
    previous: null,
    policy: (direct: true, strategy: RouteResolution.ifNoMatch),
  );
  Future<void> bind({ProviderRouteReview? old}) async {
    final settings = await ProviderOptions.watch(db, source.id).first;
    final review = old ?? await ProviderRoutes.review(db, settings, name);
    await ProviderOptions.save(
      db,
      source,
      previous: settings[ProviderOptions.key(source.id)],
      overrides: checked,
      invalidateProfile: clear,
      expected: settings,
      reviewed: review,
    );
  }

  Future<Map<String, String>> own() async => ProviderOptions.decode(
    await db.settingsDao.get(ProviderOptions.key(source.id)),
  );
  Future<void> detached() async {
    expect(await own(), {'vpn.customRouting': 'off', 'ping.method': 'HEAD'});
    expect(
      await db.settingsDao.get(ProviderOptions.detachedKey(source.id)),
      'on',
    );
    expect(
      (await db.serverNodesDao.bySubscription(source.id)).single.lastDelayMs,
      isNull,
    );
    expect(await db.settingsDao.get(SiteSelector.key), shared);
    final settings = await db.settingsDao.all();
    final selected = ProviderOptions.forConnection(
      settings,
      source.id,
      providerJson: false,
    );
    expect(selected[SelectorPolicies.directKey], 'off');
    expect(SiteSelector.decode(selected[SiteSelector.key]), isEmpty);
    expect(
      ProviderOptions.forConnection(
        settings,
        other.id,
        providerJson: false,
      )[SiteSelector.key],
      shared,
    );
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    invalidated = 0;
    fail = false;
    repo = SubscriptionRepository(
      db: db,
      secrets: InMemorySecureStore(),
      client: SubscriptionClient(
        appVersion: '1.0.8',
        identity: () async => throw StateError('offline'),
      ),
      invalidateProfile: clear,
    );
    source = await add('source');
    other = await add('other');
    await node('main', id: source.id);
    target = await node('extra');
    await db.settingsDao.put(SiteSelector.key, shared);
    await db.settingsDao.put('vpn.routing', 'global');
    await db.settingsDao.put('vpn.defaultDirect', 'on');
    await db.settingsDao.put('vpn.useProfileRules', 'on');
  });

  for (final android in [false, true]) {
    test(
      'preview respects groups, policy, disabled rules and JSON precedence, Android=$android',
      () async {
        await store(target);
        await bind();
        final link = fixtures.link('socks://main.example.invalid:1080');
        final selected = await previewConfig(
          db,
          link,
          android: android,
          subscriptionId: source.id,
        );
        final routes = selected['routing']! as Map<String, Object?>;
        expect(routes['domainStrategy'], 'IPIfNonMatch');
        final encoded = jsonEncode(routes);
        expect(encoded, contains('separate.example.invalid'));
        expect(encoded, contains('site-$target'));
        expect(encoded, contains('bypass.example.invalid'));
        expect(encoded, contains('block.example.invalid'));
        expect(encoded, isNot(contains('shared.example.invalid')));
        expect(encoded, isNot(contains('paused.example.invalid')));
        expect(
          jsonEncode(selected['outbounds']),
          contains('extra.example.invalid'),
        );
        expect(
          ((selected['outbounds']! as List).first as Map)['tag'],
          'direct',
        );
        final global = await previewConfig(
          db,
          link,
          android: android,
          subscriptionId: other.id,
        );
        expect(
          jsonEncode(global['routing']),
          contains('shared.example.invalid'),
        );
        expect(
          jsonEncode(global['routing']),
          isNot(contains('separate.example.invalid')),
        );
        final json = fixtures.jsonNode();
        final panel = await previewConfig(
          db,
          json,
          android: android,
          subscriptionId: source.id,
        );
        expect(
          jsonEncode(panel['routing']),
          isNot(contains('separate.example.invalid')),
        );
        await db.settingsDao.put('vpn.useProfileRules', 'off');
        final manual = await previewConfig(
          db,
          json,
          android: android,
          subscriptionId: source.id,
        );
        expect(
          jsonEncode(manual['routing']),
          contains('separate.example.invalid'),
        );
        await ProviderOptions.save(
          db,
          source,
          previous: await db.settingsDao.get(ProviderOptions.key(source.id)),
          overrides: {...checked, 'vpn.customRouting': 'off'},
          invalidateProfile: clear,
        );
        final paused = await previewConfig(
          db,
          link,
          android: android,
          subscriptionId: source.id,
        );
        final rules = (paused['routing']! as Map)['rules']! as List;
        expect((rules.last as Map)['outboundTag'], 'proxy');
        expect(
          jsonEncode(paused['routing']),
          isNot(contains('separate.example.invalid')),
        );
        expect((await own())[ProviderOptions.profile], name);
      },
    );
  }

  test(
    'review is mandatory, changing a target or policy invalidates it',
    () async {
      await store(target);
      await expectLater(
        ProviderOptions.save(
          db,
          source,
          previous: null,
          overrides: checked,
          invalidateProfile: clear,
        ),
        throwsFormatException,
      );
      final first = await ProviderRoutes.review(
        db,
        await db.settingsDao.all(),
        name,
      );
      await repo.editManualNode(
        target,
        fixtures.link('socks://replacement.example.invalid:1080'),
      );
      await expectLater(bind(old: first), throwsFormatException);
      final second = await ProviderRoutes.review(
        db,
        await db.settingsDao.all(),
        name,
      );
      await db.settingsDao.put(
        SelectorPolicies.key,
        SelectorPolicies.encode({name: SelectorPolicies.fallback}),
      );
      await expectLater(bind(old: second), throwsFormatException);
      expect(await own(), isEmpty);
      expect(invalidated, 0);
    },
  );

  for (final replace in [false, true]) {
    test(
      'profile edit requires matching affected subscriptions and Android invalidation, replace=$replace',
      () async {
        await store(target);
        await bind();
        final old = SelectorProfiles.read(
          await db.settingsDao.get(SelectorProfiles.key),
        )[name]!;
        Future<void> edit(Map<int, String> confirmed) => SelectorProfiles.put(
          db,
          name,
          replace ? SiteSelector.decode(shared) : null,
          previous: old,
          confirmed: confirmed,
          invalidateProfile: clear,
        );
        await expectLater(edit({}), throwsFormatException);
        await expectLater(edit({other.id: name}), throwsFormatException);
        final bound = await ProviderRoutes.bound(db, name: name);
        expect(bound, {source.id: name});
        fail = true;
        await expectLater(edit(bound), throwsStateError);
        expect(await own(), checked);
        expect(
          await db.settingsDao.get(ProviderOptions.detachedKey(source.id)),
          isNull,
        );
        fail = false;
        await edit(bound);
        await detached();
        expect(invalidated, 2);
        expect(
          SelectorProfiles.read(
            await db.settingsDao.get(SelectorProfiles.key),
          )[name],
          replace ? shared : null,
        );
      },
    );
  }

  for (final edit in [false, true]) {
    test(
      'only affected bindings are removed when manual targets change, edit=$edit',
      () async {
        await store(target);
        await bind();
        final current = (await db.serverNodesDao.bySubscription(source.id))
            .single;
        await db.serverNodesDao.saveDelay(
          current.id,
          45,
          DateTime(2026, 12, 21),
        );
        final token = db.serverNodesDao.generation(source.id);
        final unrelated = await node('unused');
        await repo.removeNode(unrelated);
        expect(await own(), checked);
        expect(invalidated, 1);
        expect(db.serverNodesDao.generation(source.id), token);
        if (edit) {
          expect(
            await repo.editManualNode(
              target,
              fixtures.link('socks://replacement.example.invalid:1080'),
            ),
            isTrue,
          );
        } else {
          await repo.removeNode(target);
        }
        await detached();
        expect(db.serverNodesDao.generation(source.id), greaterThan(token));
        expect(invalidated, 2);
        if (edit) {
          await bind();
          expect(
            await db.settingsDao.get(ProviderOptions.detachedKey(source.id)),
            isNull,
          );
        } else {
          await expectLater(bind(), throwsFormatException);
        }
      },
    );
  }

  test('deleting another subscription drops references before its id can be reused', () async {
    final extra = await node('other', id: other.id);
    await store(extra);
    await bind();
    await db.settingsDao.put(ProviderOptions.detachedKey(other.id), 'on');
    await repo.remove(other.id);
    await detached();
    expect(
      await db.settingsDao.get(ProviderOptions.detachedKey(other.id)),
      isNull,
    );
    await repo.remove(source.id);
    expect(
      await db.settingsDao.get(ProviderOptions.detachedKey(source.id)),
      isNull,
    );
    expect(await own(), isEmpty);
  });

  test('missing or broken rules never silently select the global direct exit and do not affect probing', () async {
    await db.settingsDao.put(
      ProviderOptions.key(source.id),
      ProviderOptions.encode(checked),
    );
    await db.settingsDao.put(SelectorProfiles.key, 'broken');
    expect(
      (await ProbeSettings.read(db, subscriptionId: source.id)).method,
      'HEAD',
    );
    final settings = await db.settingsDao.all();
    expect(
      () => ProviderOptions.forConnection(
        {
          ...settings,
          SelectorProfiles.key: jsonEncode({name: '[  ]'}),
        },
        source.id,
        providerJson: false,
      ),
      throwsFormatException,
    );
    expect(
      () => ProviderOptions.forConnection(
        settings,
        source.id,
        providerJson: false,
      ),
      throwsFormatException,
    );
    expect(
      ProviderOptions.forConnection(
        settings,
        source.id,
        providerJson: true,
      )['vpn.useProfileRules'],
      'on',
    );
    final damaged = ProviderOptions.forConnection(
      {...settings, ProviderOptions.key(source.id): 'invalid'},
      source.id,
      providerJson: false,
    );
    expect(damaged[SelectorPolicies.directKey], 'off');
    expect(damaged[SelectorPolicies.enabledKey], 'off');
  });
}
