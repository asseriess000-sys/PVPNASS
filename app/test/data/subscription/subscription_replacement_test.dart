import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';

import '../../support/subscription_replacement.dart';

void main() {
  late ReplacementFixture fx;
  const fresh = ReplacementFixture.fresh;
  const old = ReplacementFixture.old;
  const selection = SubscriptionRepository.selectedNodeKey;
  setUp(() {
    fx = ReplacementFixture();
    addTearDown(fx.db.close);
  });

  test('new-domain and new-url never authorize a provider change', () async {
    fx.headers['new-domain'] = ['changed.invalid'];
    fx.headers['new-url'] = [fresh];
    await fx.setup();
    final id = fx.source.id;
    expect(await fx.repo.urlOf(id), old);
    for (final fields in [
      {'new-domain': 'changed.invalid'},
      {'new-url': fresh},
      {'new-domain': 'changed.invalid', 'new-url': fresh},
      {'new-domain': 'changed.invalid', 'new-url': 'not a URL'},
    ]) {
      fx.headers.clear();
      for (final field in fields.entries) {
        fx.headers[field.key] = [field.value];
      }
      fx.body =
          '#new-domain: changed.invalid\n#new-url: $fresh\n'
          '${ReplacementFixture.kept}\n${ReplacementFixture.incoming}';
      await fx.repo.refresh(id);
      expect(await fx.repo.urlOf(id), old);
      expect((await fx.servers()).last.rawSource, ReplacementFixture.incoming);
    }
    expect(fx.requests, hasLength(4));
    expect(
      fx.requests.map((request) => request.uri),
      everyElement(Uri.parse(old)),
    );
    final current = await fx.db.subscriptionsDao.byId(id);
    expect(current?.urlSecretKey, fx.source.urlSecretKey);
    expect(
      (await fx.db.settingsDao.all()).toString(),
      isNot(contains('changed.invalid')),
    );
  });

  test('only an explicit HTTPS destination without credentials, fragment or control characters', () {
    for (final address in [
      '',
      'http://previous.invalid/json',
      'https://user@panel.invalid/json',
      'https://panel.invalid:0/',
      'https://panel.invalid:65536/',
      'https://panel.invalid/first#Name',
      'https://panel.invalid/%0D',
      'https://panel.invalid/%zz',
      r'https://panel.invalid\@example.invalid',
      'https://a\u202eb.invalid/json',
      'https://.invalid/',
      'https://x..y/',
      'https://-provider.invalid/',
      'https://panel.invalid/${'a' * 8192}',
    ]) {
      expect(
        SubscriptionAddressChange.destination(address),
        isNull,
        reason: 'invalid destination',
      );
    }
    expect(SubscriptionAddressChange.destination(fresh), 'changed.invalid');
    expect(
      SubscriptionAddressChange.destination('https://[2001:db8::1]:8443/a'),
      '[2001:db8::1]:8443',
    );
  });

  test('preview is read-only and a single verified response keeps stable ids, preferences and favorites', () async {
    fx.headers['fallback-url'] = ['https://previous.invalid/spare'];
    fx.headers['profile-description'] = ['Previous hints'];
    await fx.setup();
    final source = fx.source;
    final id = source.id;
    final secret = source.urlSecretKey;
    final options = ProviderOptions.key(id);
    final settings = fx.db.settingsDao;
    const custom = '{"subs.timeout":"26","ui.hiddenHome":"on"}';
    await settings.put(options, custom);
    final nodes = await fx.servers();
    await settings.put(selection, nodes.first.id.toString());
    for (final row in nodes) {
      await fx.db.serverNodesDao.setFavorite(row.id, favorite: true);
    }
    final before = await fx.servers();
    fx.headers['fallback-url'] = ['https://changed.invalid/standby'];
    fx.headers['profile-description'] = ['Updated hints'];
    final change = fx.start();
    final summary = await change.check();
    expect(summary, (
      kept: 1,
      added: 1,
      removed: 1,
      changed: 0,
      favoritesLost: 1,
      paused: 0,
      profiles: 0,
      selectionLost: false,
      fallbackRemoved: true,
      fallbackAdded: true,
    ));
    expect(change.toString() + summary.toString(), isNot(contains('invalid')));
    expect(await fx.repo.urlOf(id), old);
    expect(await fx.servers(), before);
    expect(fx.invalidations, 0);
    expect(fx.requests.single.uri, Uri.parse(fresh));
    expect(fx.requests.single.headers['x-hwid'], 'fixturehwid');
    expect(fx.requests.single.connectTimeout, const Duration(seconds: 26));
    fx.body = ReplacementFixture.gone;
    expect(await change.apply(), isTrue);
    expect(fx.requests, hasLength(1));
    expect(fx.invalidations, 1);
    expect(fx.events, isEmpty);
    expect(await fx.repo.urlOf(id), fresh);
    expect(await fx.repo.urlOf(id, expectedKey: secret), isNull);
    expect(await settings.get(selection), nodes.first.id.toString());
    expect(await settings.get(options), custom);
    final now = await fx.servers();
    expect(now.first.id, nodes.first.id);
    expect(now.first.isFavorite, isTrue);
    expect(now.last.rawSource, ReplacementFixture.incoming);
    final current = (await fx.db.subscriptionsDao.byId(id))!;
    expect(current.name, source.name);
    expect(current.lastUpdatedAt, fx.now);
    expect(current.urlSecretKey, isNot(secret));
    expect(await fx.secrets.keys(), {
      current.urlSecretKey,
      FallbackUrl.key(current.urlSecretKey),
      ProviderExtras.key(current.urlSecretKey),
    });
    expect(
      (await fx.repo.providerExtras(current))!.description,
      'Updated hints',
    );
    expect((await settings.all()).toString(), isNot(contains('sample=')));
    await expectLater(change.apply(), throwsA(AddressChangeIssue.stale));
  });

  test('selection loss is previewed, prior opt-out survives, no HWID without permission', () async {
    await fx.setup(hwid: false);
    await fx.repo.setFallback(fx.source, disable: true);
    await fx.db.settingsDao.put(
      selection,
      (await fx.servers()).last.id.toString(),
    );
    fx.headers['fallback-url'] = ['https://changed.invalid/standby'];
    final change = fx.start();
    final summary = await change.check();
    expect(summary.selectionLost, isTrue);
    expect(summary.fallbackAdded, isFalse);
    expect(fx.requests.single.headers.containsKey('x-hwid'), isFalse);
    expect(await change.apply(), isTrue);
    expect(await fx.db.settingsDao.get(selection), isNull);
    final current = (await fx.db.subscriptionsDao.byId(fx.source.id))!;
    expect((await fx.repo.fallbackStatus(current)).mode, FallbackMode.disabled);
  });

  test('same or duplicate URL rejected before sending request even when adding duplicates is allowed', () async {
    await fx.setup();
    await fx.db.settingsDao.put('subs.allowDuplicates', 'on');
    await fx.repo.add(fresh);
    fx.requests.clear();
    await expectLater(fx.start(old).check(), throwsA(AddressChangeIssue.same));
    await expectLater(
      fx.start('https://CHANGED.invalid/json/?sample=alternate').check(),
      throwsA(AddressChangeIssue.duplicate),
    );
    expect(fx.requests, isEmpty);
    expect(await fx.repo.urlOf(fx.source.id), old);
  });

  for (final rebinding in [false, true]) {
    test(
      'preview counts affected routing profiles and rejects late changes, rebind=$rebinding',
      () async {
        await fx.setup();
        const name = 'Group';
        final key = ProviderOptions.key(fx.source.id);
        await SelectorProfiles.put(fx.db, name, [
          SiteSelector.parse(
            'target',
            (await fx.servers()).last.id,
            'example.invalid',
          ),
        ], previous: null);
        await fx.db.settingsDao.put(
          key,
          ProviderOptions.encode({ProviderOptions.profile: name}),
        );
        final change = fx.start();
        expect((await change.check()).paused, 1);
        if (rebinding) {
          await fx.db.settingsDao.remove(key);
          await expectLater(change.apply(), throwsA(AddressChangeIssue.stale));
          expect(await fx.repo.urlOf(fx.source.id), old);
        } else {
          expect(await change.apply(), isTrue);
          expect(ProviderOptions.decode(await fx.db.settingsDao.get(key)), {
            'vpn.customRouting': 'off',
          });
          expect(fx.invalidations, 1);
        }
      },
    );
  }

  test('the source and destination are reserved until cancellation', () async {
    await fx.setup();
    final replacement = fx.start();
    await replacement.check();
    final id = fx.source.id;
    expect(() => fx.start(), throwsA(AddressChangeIssue.busy));
    await expectLater(fx.repo.refresh(id), throwsA(isA<SubscriptionFailure>()));
    await expectLater(fx.repo.inspect(id), throwsA(isA<SubscriptionFailure>()));
    await expectLater(fx.repo.add(fresh), throwsA(isA<SubscriptionFailure>()));
    expect(
      await fx.repo.refreshManaged(
        fx.source,
        scheduled: false,
        cancel: CancelToken(),
        idle: () => true,
      ),
      isFalse,
    );
    fx.now = fx.now.add(const Duration(days: 2));
    expect(await fx.repo.refreshDue(canRefresh: () => true), isEmpty);
    expect(fx.requests, hasLength(1));
    replacement.cancel();
    await expectLater(replacement.apply(), throwsA(AddressChangeIssue.stale));
    expect(await fx.repo.urlOf(id), old);
    fx.start().cancel();
  });

  test('replacement discards messages from the old URL only after a successful commit', () async {
    await fx.setup();
    final oldKey = ProviderExtras.key(fx.source.urlSecretKey);
    final history = ProviderHistory.empty.add(['Previous notice'], old, fx.now);
    await fx.secrets.write(oldKey, history.attach(null)!);
    final started = Completer<void>();
    final release = Completer<void>();
    fx.pending = () async {
      started.complete();
      await release.future;
    };
    final change = fx.start();
    final check = change.check();
    await started.future;
    expect(
      ProviderHistory.read(await fx.secrets.read(oldKey)).same(history),
      isTrue,
    );
    fx.headers['sub-info-text'] = ['New notice'];
    release.complete();
    await check;
    expect(
      ProviderHistory.read(await fx.secrets.read(oldKey)).same(history),
      isTrue,
    );
    expect(await change.apply(), isTrue);
    expect(await fx.secrets.contains(oldKey), isFalse);
    final source = (await fx.db.subscriptionsDao.byId(fx.source.id))!;
    final key = ProviderExtras.key(source.urlSecretKey);
    expect(key, isNot(oldKey));
    expect(ProviderHistory.read(await fx.secrets.read(key)).enabled, isFalse);
    expect((await fx.repo.providerExtras(source))?.notice?.text, 'New notice');
  });

  test('in-flight refresh excludes replacement', () async {
    await fx.setup();
    final gate = Completer<void>();
    final reached = Completer<void>();
    fx.pending = () async {
      reached.complete();
      await gate.future;
    };
    final existing = fx.repo.refresh(fx.source.id);
    await reached.future;
    expect(() => fx.start(), throwsA(AddressChangeIssue.busy));
    gate.complete();
    await existing;
    expect(await fx.repo.urlOf(fx.source.id), old);
  });

  for (final failure in ['redirect', 'http', 'invalid nodes', 'lost profile']) {
    test(
      'bad response leaves the old list and health fields unchanged ($failure)',
      () async {
        await fx.setup();
        final previous = await fx.servers();
        switch (failure) {
          case 'redirect':
            fx.status = 302;
            fx.headers['location'] = ['https://other.invalid/new'];
          case 'http':
            fx.status = 503;
          case 'invalid nodes':
            fx.body += '\nnot-supported://ignored.invalid';
          case 'lost profile':
            await fx.db.serverNodesDao.attachProfiles(fx.source.id, {
              previous.first: '{"routing":{"rules":[{"type":"field"}]}}',
            });
        }
        final before = await fx.servers();
        await expectLater(
          fx.start().check(),
          throwsA(isA<SubscriptionFailure>()),
        );
        expect(fx.requests, hasLength(1));
        expect(await fx.db.subscriptionsDao.byId(fx.source.id), fx.source);
        expect(await fx.servers(), before);
        expect(await fx.repo.urlOf(fx.source.id), old);
        fx.start().cancel();
      },
    );
  }

  for (final reason in [
    'session',
    'during save',
    'url',
    'favorite',
    'selection',
    'timeout',
    'duplicate',
    'write',
    'cache',
  ]) {
    test(
      'commit rejects or rolls back after a late change ($reason)',
      () async {
        await fx.setup();
        final change = fx.start();
        await change.check();
        var expected = old;
        switch (reason) {
          case 'session':
            fx.idle = false;
          case 'during save':
            fx.invalidating = () async {
              fx.idle = false;
            };
          case 'url':
            expected = 'https://previous.invalid/refreshed';
            await fx.secrets.write(fx.source.urlSecretKey, expected);
          case 'favorite':
            await fx.db.serverNodesDao.setFavorite(
              (await fx.servers()).first.id,
              favorite: true,
            );
          case 'selection':
            await fx.db.settingsDao.put(
              selection,
              (await fx.servers()).first.id.toString(),
            );
          case 'timeout':
            await fx.db.settingsDao.put('subs.timeout', '43');
          case 'duplicate':
            await fx.secrets.write('temporary', fresh);
            await fx.db.subscriptionsDao.insert(
              SubscriptionsCompanion.insert(
                name: 'Other',
                urlSecretKey: 'temporary',
              ),
            );
          case 'write':
            fx.secrets.blockWrite = true;
          case 'cache':
            fx.invalidating = () async {
              throw StateError('Cache unavailable');
            };
        }
        final prior = await fx.secrets.keys();
        final nodes = await fx.servers();
        final settings = await fx.db.settingsDao.all();
        await expectLater(
          change.apply(),
          throwsA(switch (reason) {
            'session' || 'during save' => AddressChangeIssue.active,
            'write' || 'cache' => isA<StateError>(),
            'duplicate' => AddressChangeIssue.duplicate,
            _ => AddressChangeIssue.stale,
          }),
        );
        expect(await fx.repo.urlOf(fx.source.id), expected);
        expect(await fx.db.subscriptionsDao.byId(fx.source.id), fx.source);
        expect(await fx.servers(), nodes);
        expect(await fx.db.settingsDao.all(), settings);
        expect(await fx.secrets.keys(), prior);
      },
    );
  }

  test('reports incomplete cleanup after an aborted commit without losing the previous provider', () async {
    await fx.setup();
    final change = fx.start();
    await change.check();
    final prior = await fx.secrets.keys();
    fx.invalidating = () async {
      final staged = (await fx.secrets.keys()).difference(prior);
      fx.secrets.refuseDelete = staged.single;
      throw StateError('Cache unavailable');
    };
    await expectLater(change.apply(), throwsA(AddressChangeIssue.cleanup));
    expect(await fx.repo.urlOf(fx.source.id), old);
    expect(await fx.db.subscriptionsDao.byId(fx.source.id), fx.source);
  });

  test(
    'post-commit cleanup warning does not revert a valid new address',
    () async {
      await fx.setup();
      final change = fx.start();
      await change.check();
      fx.secrets.refuseDelete = fx.source.urlSecretKey;
      expect(await change.apply(), isFalse);
      expect(await fx.repo.urlOf(fx.source.id), fresh);
    },
  );
}
