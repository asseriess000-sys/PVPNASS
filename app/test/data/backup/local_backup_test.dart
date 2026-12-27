import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Uint8List, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/backup/backup_cipher.dart';
import 'package:pvpnass/data/backup/backup_phone.dart';
import 'package:pvpnass/data/backup/backup_settings.dart';
import 'package:pvpnass/data/backup/local_backup.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';

class _Pictures implements BackupPictures {
  final files = <String, Uint8List>{};
  @override
  Future<Uint8List> read(String digest) async => files[digest]!;
  @override
  Future<Uint8List> clean(Uint8List data, {required bool wallpaper}) async =>
      Uint8List.fromList([...data, if (wallpaper) 0]);
  @override
  Future<bool> store(String digest, Uint8List data) async {
    if (files.containsKey(digest)) return false;
    files[digest] = data;
    return true;
  }

  @override
  Future<void> discard(String digest) async => files.remove(digest);
}

class _Secrets extends InMemorySecureStore {
  bool failWrite = false;
  bool failRemoval = false;
  @override
  Future<void> write(String key, String value) async {
    await super.write(key, value);
    if (failWrite) throw StateError('storage error');
  }

  @override
  Future<void> delete(String key) async {
    if (failRemoval) throw StateError('storage error');
    await super.delete(key);
  }
}

const _pass = 'Only for local integration';
const _url = 'https://demo.invalid/list';
const _manual = 'socks://extra.invalid:1080#Extra';
const _source = 'socks://primary.invalid:1080#Test';
final String _profile = jsonEncode({
  'remarks': 'Test',
  'outbounds': [
    {
      'tag': 'proxy',
      'protocol': 'socks',
      'settings': {
        'servers': [
          {'address': 'primary.invalid', 'port': 1080},
        ],
      },
    },
  ],
  'routing': {
    'rules': [
      {
        'domain': ['domain:demo.invalid'],
        'outboundTag': 'proxy',
      },
    ],
  },
});

class _Device {
  _Device() {
    addTearDown(db.close);
  }
  final db = AppDatabase(NativeDatabase.memory());
  final store = _Secrets();
  final artwork = _Pictures();
  late final backup = LocalBackup(db: db, secrets: store, pictures: artwork);

  Future<int> seed({required String name, bool pictures = false}) async {
    final key = SecretKeys.subscriptionUrl(name);
    await store.write(key, _url);
    await store.write(FallbackUrl.key(key), 'https://alternate.invalid/unused');
    await store.write(ProviderExtras.key(key), 'provider-optional-rules');
    final sub = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(
        name: name,
        nameIsCustom: const Value(true),
        urlSecretKey: key,
        routingHint: const Value('legacy-advice'),
        totalBytes: const Value(4096),
        lastUpdatedAt: Value(DateTime(2026, 12, 21)),
      ),
    );
    final id = await db.serverNodesDao.insert(
      NodeRows.toRow(
        SubscriptionParser.parse(_source).nodes.single,
        subscriptionId: sub,
      ).copyWith(
        isFavorite: const Value(true),
        providerJson: Value(_profile),
        lastDelayMs: const Value(33),
        lastDelayAt: Value(DateTime(2026, 12, 21, 21, 20)),
        tags: const Value('["example"]'),
      ),
    );
    final extra = await db.serverNodesDao.insert(
      NodeRows.toRow(SubscriptionParser.parse(_manual).nodes.single),
    );
    final rules = SiteSelector.encode([
      SiteSelector.parse('Search', extra, 'demo.invalid'),
    ]);
    final data = <String, String>{
      SubscriptionRepository.selectedNodeKey: '$id',
      ServerSort.forSubscription(sub): '2',
      ProviderOptions.key(sub): ProviderOptions.encode({
        'subs.interval': '30m',
        'subs.notify': 'on',
        'subs.timeout': '11',
        'ui.hiddenHome': 'on',
        'ui.keepExpanded': 'off',
        'ping.display': 'check',
        'ping.showTime': 'off',
        'vpn.customRouting': 'off',
        ProviderOptions.profile: name,
        'vpn.autoConnect': 'on',
        'vpn.startChoice': 'random',
        'subs.startup': 'on',
        'subs.pingStart': 'on',
        'subs.pingRefresh': 'on',
        'ping.service': 'https://custom-target.invalid/path',
        'dns.remote': 'https://custom-dns.invalid/query',
      }),
      'subs.okHttp': 'on',
      'ping.display': 'check',
      'ping.showTime': 'on',
      'provider.filterDisabled.$sub': 'on',
      'provider.hideUrl.$sub': 'on',
      'provider.hideCheck.$sub': 'on',
      'provider.sort.$sub': 'ping',
      'provider.defaults.$sub': '{"sort":"2","hours":24}',
      'provider.expiryNotice.$sub': 'provider-expiry-note',
      'subs.background': 'on',
      'subs.unmetered': 'on',
      'ui.filterQuota': 'on',
      'ui.filterNetwork': 'off',
      'ui.showSpeed': 'off',
      'ui.activeOutbounds': 'on',
      'subs.interval': '730',
      'subs.timeout': '60',
      'vpn.blockUdp': 'off',
      'vpn.routeOnly': 'on',
      'vpn.lan': 'direct',
      'vpn.ipType': 'ipv6',
      'ui.season': 'winter',
      'ui.seasonMotion': 'off',
      'ui.seasonLevel': 'rich',
      'ui.seasonSkip': 'newYear,tulips',
      'ui.serverFolders': jsonEncode({
        name: [id, extra, 999],
      }),
      SiteSelector.key: rules,
      SelectorProfiles.key: jsonEncode({name: rules}),
      SelectorPolicies.key: SelectorPolicies.encode({
        name: (direct: true, strategy: RouteResolution.ifNoMatch),
      }),
      SelectorPolicies.enabledKey: 'off',
      SelectorPolicies.directKey: 'on',
      SelectorPolicies.strategyKey: 'ifNoMatch',
      'ui.theme': 'light',
      'ui.language': 'russian',
      'ui.daySchedule': '480,1140',
      'ping.method': 'GET',
      'vpn.routing': 'bypassLan',
      'vpn.useProfileRules': 'on',
      'dns.remote': 'https://dns.invalid/query',
      'dns.local': 'on',
      'dns.localPort': '1053',
      'appLog.retention': 'hour',
      'appLog.level': 'debug',
      'android.mode': 'allow',
      'android.apps': 'org.test.client',
      'vpn.autoConnect': 'on',
      'android.boot': 'on',
      'updates.beta': 'on',
      'ping.custom': 'https://example.invalid',
      'ping.service': 'https://example.invalid',
      'hwid': 'private-device-field',
      'vpn.port': '5329',
      'vpn.httpPort': '5330',
      'android.socksPort': '5932',
      'android.password': 'private-password-field',
      'subs.jsonChecked.$sub': '1',
    };
    if (pictures) {
      final image = Uint8List.fromList([1, 2, 3]);
      final hash = sha256.convert(image).toString();
      artwork.files[hash] = image;
      final style = jsonEncode({
        'background': 'photo',
        'wallpaper': hash,
        'card': 'matte',
      });
      data['ui.studio'] = style;
      data['ui.themes'] = jsonEncode({'look': style});
    }
    for (final item in data.entries) {
      await db.settingsDao.put(item.key, item.value);
    }
    return id;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    // У каждого из двух устройств свой независимый NativeDatabase.memory().
    final original = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(
      () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = original,
    );
  });
  test('Android HTTP estimates survive remapping without overriding other settings', () async {
    final source = _Device();
    await source.seed(name: 'estimate-source');
    final old = (await source.db.subscriptionsDao.all()).single.id;
    await source.db.settingsDao.put('ping.method', 'httpEstimate');
    await source.db.settingsDao.put('ping.samples', '5');
    final before = ProviderOptions.decode(
      await source.db.settingsDao.get(ProviderOptions.key(old)),
    );
    await source.db.settingsDao.put(
      ProviderOptions.key(old),
      jsonEncode({
        ...before,
        'ping.method': 'httpEstimate',
        'ping.service': 'cloudflare',
        'ping.display': 'dot',
      }),
    );
    final bytes = await (await source.backup.capture()).encrypt(_pass);
    final target = _Device();
    await target.seed(name: 'estimate-target');
    final preview = await target.backup.preview(bytes, _pass);
    await target.backup.restore(
      preview,
      idle: () => true,
      invalidateProfile: () async {},
    );
    final id = (await target.db.subscriptionsDao.all()).single.id;
    expect(id, isNot(old));
    expect(await target.db.settingsDao.get('ping.method'), 'httpEstimate');
    expect(await target.db.settingsDao.get('ping.samples'), '5');
    final own = ProviderOptions.decode(
      await target.db.settingsDao.get(ProviderOptions.key(id)),
    );
    expect(own['ping.method'], 'httpEstimate');
    expect(own['ping.service'], 'cloudflare');
    expect(own['ping.display'], 'dot');
    expect(own['subs.notify'], before['subs.notify']);
    expect(
      (await target.db.serverNodesDao.bySubscription(id)).single.lastDelayMs,
      isNull,
    );
  });
  test('Restore preserves profile variants, folders and rule bindings across devices', () async {
    final source = _Device();
    final selected = await source.seed(name: 'source', pictures: true);
    await source.store.write(
      SecretKeys.subscriptionUrl('source'),
      '$_url#Test?fallback-url=https%3A%2F%2Falternate.invalid%2Funused',
    );
    await source.store.write('pvpnass.hwid.fallback', 'hidden-identifier');
    final export = await source.backup.capture();
    expect(export.summary.subscriptions, 1);
    expect(export.summary.hiddenUrls, 1);
    expect(export.summary.servers, 2);
    expect(export.summary.profiles, 1);
    expect(export.summary.favorites, 1);
    expect(export.summary.folders, 1);
    expect(export.summary.pictures, 1);
    await source.db.settingsDao.put('ui.theme', 'dark');
    final bytes = await export.encrypt(_pass);
    expect(bytes.length, export.bytes);
    expect(latin1.decode(bytes), isNot(contains('primary.invalid')));
    final json = utf8.decode(await BackupCipher.open(bytes, _pass));
    expect(json, contains(_url));
    expect(json, contains('"hideUrl":true'));
    for (final field in [
      'hidden-identifier',
      'private-device-field',
      'private-password-field',
      'routingHint',
      'legacy-advice',
      'provider-optional-rules',
      'urlSecretKey',
      'vpn.autoConnect',
      'vpn.startChoice',
      'subs.pingStart',
      'subs.pingRefresh',
      'subs.startup',
      'subs.okHttp',
      'custom-target.invalid',
      'alternate.invalid',
      'provider.filterDisabled.',
      'provider.hideUrl.',
      'provider.hideCheck.',
      'provider.sort.',
      'provider.defaults.',
      'provider.expiryNotice.',
      'provider-expiry-note',
      'subs.background',
      'subs.unmetered',
      'custom-dns.invalid',
      'android.boot',
      'updates.beta',
      'subs.jsonChecked',
      'lastDelayMs',
      'android.socksPort',
      'vpn.port',
      'vpn.httpPort',
      'dns.local',
      'appLog.',
      'https://example.invalid',
    ]) {
      expect(json, isNot(contains(field)));
    }

    final target = _Device();
    final oldId = await target.seed(name: 'target');
    await target.db.settingsDao.put(ProviderOptions.detachedKey(1), 'on');
    await target.db.settingsDao.put('vpn.autoConnect', 'off');
    await target.db.settingsDao.put('subs.okHttp', 'off');
    await target.db.settingsDao.put('subs.background', 'on');
    await target.db.settingsDao.put('subs.unmetered', 'off');
    await target.db.settingsDao.put(
      ProviderOptions.key(991),
      '{"subs.startup":"on"}',
    );
    await target.db.settingsDao.put('android.boot', 'off');
    await target.db.settingsDao.put('android.socksPort', '1734');
    await target.db.settingsDao.put('dns.local', 'off');
    await target.db.settingsDao.put('dns.localPort', '1500');
    await target.db.settingsDao.put('appLog.level', 'off');
    await target.store.write('pvpnass.hwid.fallback', 'local-id');
    final preview = await target.backup.preview(bytes, _pass);
    expect(preview.currentServers, 2);
    expect(preview.currentSubscriptions, 1);
    expect(preview.summary.hiddenUrls, 1);
    expect((await target.db.subscriptionsDao.all()).single.name, 'target');
    expect(target.artwork.files, isEmpty);
    bytes.fillRange(0, bytes.length, 0);
    var clears = 0;
    expect(
      await target.backup.restore(
        preview,
        idle: () => true,
        invalidateProfile: () async {
          clears++;
        },
      ),
      isTrue,
    );
    expect(clears, 1);
    final db = target.db;
    final sub = (await db.subscriptionsDao.all()).single;
    expect(sub.name, 'source');
    expect(sub.routingHint, isNull);
    expect(sub.totalBytes, 4096);
    expect(sub.nameIsCustom, isTrue);
    expect(sub.id, greaterThan(1));
    expect(await target.store.read(sub.urlSecretKey), _url);
    expect(await target.store.keys(prefix: FallbackUrl.prefix), isEmpty);
    expect(await target.store.keys(prefix: ProviderExtras.prefix), isEmpty);
    expect(await target.store.read('pvpnass.hwid.fallback'), 'local-id');
    expect(
      await target.store.read(SecretKeys.subscriptionUrl('target')),
      isNull,
    );
    expect(sub.urlSecretKey, isNot(SecretKeys.subscriptionUrl('source')));
    final row = (await db.serverNodesDao.bySubscription(sub.id)).single;
    final extra = (await db.serverNodesDao.bySubscription(null)).single;
    expect(row.id, isNot(anyOf(oldId, selected)));
    expect(row.rawSource, _source);
    expect(row.providerJson, _profile);
    expect(row.tags, '["example"]');
    expect(row.isFavorite, isTrue);
    expect(row.lastDelayMs, isNull);
    expect(row.lastDelayAt, isNull);
    expect(extra.rawSource, _manual);
    final settings = await db.settingsDao.all();
    expect(settings['subs.background'], isNull);
    expect(settings['subs.unmetered'], 'off');
    expect(settings.keys.where((k) => k.startsWith('provider.sort.')), isEmpty);
    expect(
      settings.keys.where((k) => k.startsWith('provider.defaults.')),
      isEmpty,
    );
    expect(
      settings.keys.where((k) => k.startsWith('provider.expiryNotice.')),
      isEmpty,
    );
    expect(settings[SubscriptionRepository.selectedNodeKey], row.id.toString());
    expect(settings[ServerSort.forSubscription(sub.id)], '2');
    expect(settings[ServerSort.forSubscription(1)], isNull);
    expect(settings[ProviderOptions.key(1)], isNull);
    expect(settings[ProviderOptions.key(991)], isNull);
    expect(settings[ProviderOptions.detachedKey(1)], isNull);
    expect(settings.keys.where((key) => key.startsWith('provider.hide')), [
      'provider.hideUrl.${sub.id}',
    ]);
    expect(settings['provider.hideUrl.${sub.id}'], 'on');
    expect(ProviderOptions.decode(settings[ProviderOptions.key(sub.id)]), {
      'subs.interval': '30m',
      'subs.notify': 'on',
      'subs.timeout': '11',
      'ui.hiddenHome': 'on',
      'ui.keepExpanded': 'off',
      'ping.display': 'check',
      'ping.showTime': 'off',
      'vpn.customRouting': 'off',
      ProviderOptions.profile: 'source',
    });
    expect(settings['subs.okHttp'], 'off');
    expect(settings['ping.display'], 'check');
    expect(settings['ping.showTime'], 'on');
    expect(
      settings.keys.where((key) => key.startsWith('provider.filterDisabled.')),
      isEmpty,
    );
    expect(settings['ui.filterQuota'], 'on');
    expect(settings['ui.filterNetwork'], 'off');
    expect(settings['ui.showSpeed'], 'off');
    expect(settings['ui.activeOutbounds'], 'on');
    expect(settings['subs.interval'], '730');
    expect(settings['subs.timeout'], '60');
    expect(settings['vpn.blockUdp'], 'off');
    expect(settings['vpn.routeOnly'], 'on');
    expect(settings['vpn.lan'], 'direct');
    expect(settings['vpn.ipType'], 'ipv6');
    expect(settings['ui.season'], 'winter');
    expect(settings['ui.seasonMotion'], 'off');
    expect(settings['ui.seasonLevel'], 'rich');
    expect(settings['ui.seasonSkip'], 'newYear,tulips');
    expect(settings['subs.jsonChecked.1'], isNull);
    expect(settings['ui.theme'], 'light');
    expect(settings['android.boot'], 'off');
    expect(settings['vpn.autoConnect'], 'off');
    expect(settings['android.socksPort'], '1734');
    expect(settings['dns.local'], 'off');
    expect(settings['dns.localPort'], '1500');
    expect(settings['appLog.level'], 'off');
    expect(settings[SelectorPolicies.enabledKey], 'off');
    expect(settings[SelectorPolicies.directKey], 'on');
    expect(settings[SelectorPolicies.strategyKey], 'ifNoMatch');
    final policies = SelectorPolicies.decode(settings[SelectorPolicies.key]);
    expect(policies.keys, ['source']);
    expect(policies['source'], (
      direct: true,
      strategy: RouteResolution.ifNoMatch,
    ));
    expect(jsonDecode(settings['ui.serverFolders']!), {
      'source': [row.id, extra.id],
    });
    final active = SiteSelector.decode(settings[SiteSelector.key]).single;
    final profiles = SelectorProfiles.read(settings[SelectorProfiles.key]);
    expect(active.target, extra.id);
    expect(SiteSelector.decode(profiles['source']).single.target, extra.id);
    final chosen = await ProviderRoutes.review(db, settings, 'source');
    expect(chosen.targets.keys, [extra.id]);
    final effective = ProviderOptions.forConnection(
      settings,
      sub.id,
      providerJson: false,
    );
    expect(effective[SelectorPolicies.directKey], 'off');
    expect(SiteSelector.decode(effective[SiteSelector.key]), isEmpty);
    final style = jsonDecode(settings['ui.studio']!) as Map<String, Object?>;
    final themes = jsonDecode(settings['ui.themes']!) as Map<String, Object?>;
    expect(themes['look'], settings['ui.studio']);
    expect(style['wallpaper'], target.artwork.files.keys.single);
    expect(target.artwork.files.values.single, [1, 2, 3, 0]);
    await expectLater(
      target.backup.restore(
        preview,
        idle: () => true,
        invalidateProfile: () async {},
      ),
      throwsA(BackupIssue.changed),
    );
  });

  test('A session, changed data or storage error leaves old database and secrets intact', () async {
    final source = _Device();
    await source.seed(name: 'new', pictures: true);
    final data = await (await source.backup.capture()).encrypt(_pass);
    final target = _Device();
    await target.seed(name: 'old');
    final state = await target.db.subscriptionsDao.all();
    final phone = BackupPhone();
    final calls = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
            final saved = (await target.db.subscriptionsDao.all()).single.name;
            calls.add('${call.method}:$saved');
            return true;
          });
    addTearDown(
      () => messenger.setMockMethodCallHandler(AndroidVpnEngine.channel, null),
    );
    final oldKeys = await target.store.keys();
    Future<void> unchanged() async {
      expect(await target.db.subscriptionsDao.all(), state);
      expect(await target.store.keys(), oldKeys);
      expect(target.artwork.files, isEmpty);
      expect(await target.store.read(state.single.urlSecretKey), _url);
      expect(
        await target.store.read(ProviderExtras.key(state.single.urlSecretKey)),
        'provider-optional-rules',
      );
    }

    final plan = await target.backup.preview(data, _pass);
    Future<bool> apply(
      BackupRestore preview, {
      bool idle = true,
      bool fail = false,
    }) => target.backup.restore(
      preview,
      idle: () => idle,
      phone: phone,
      invalidateProfile: () async {
        if (fail) throw StateError('system channel unavailable');
      },
    );
    await expectLater(apply(plan, idle: false), throwsA(BackupIssue.active));
    await unchanged();
    await target.db.settingsDao.put('ui.theme', 'dark');
    await expectLater(apply(plan), throwsA(BackupIssue.changed));
    await unchanged();
    expect(await target.db.settingsDao.get('ui.theme'), 'dark');
    target.store.failWrite = true;
    await expectLater(
      apply(await target.backup.preview(data, _pass)),
      throwsA(BackupIssue.storage),
    );
    await unchanged();
    target.store.failWrite = false;
    await expectLater(
      apply(await target.backup.preview(data, _pass), fail: true),
      throwsA(BackupIssue.storage),
    );
    await unchanged();
    expect(await target.db.settingsDao.get('ui.theme'), 'dark');
    target.store.failRemoval = true;
    expect(calls, isEmpty);
    expect(await apply(await target.backup.preview(data, _pass)), isFalse);
    expect(calls, ['automationRevoke:new']);
    expect(phone.incomplete, isFalse);
    expect((await target.db.subscriptionsDao.all()).single.name, 'new');
  });

  test('Empty accounts and unavailable subscription URLs cannot silently create partial backups', () async {
    final source = _Device();
    await expectLater(source.backup.capture(), throwsA(BackupIssue.empty));
    await source.seed(name: 'lost');
    await source.store.delete(SecretKeys.subscriptionUrl('lost'));
    await expectLater(
      source.backup.capture(),
      throwsA(BackupIssue.missingSecret),
    );
  });

  test('Only protected links keep their flag after ID reassignment', () async {
    final source = _Device();
    await source.seed(name: 'hidden');
    final key = SecretKeys.subscriptionUrl('public');
    await source.store.write(key, 'https://public.invalid/list');
    await source.db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(name: 'public', urlSecretKey: key),
    );
    final export = await source.backup.capture();
    expect(export.summary.hiddenUrls, 1);
    final target = _Device();
    await target.seed(name: 'old');
    final bytes = await export.encrypt(_pass);
    final preview = await target.backup.preview(bytes, _pass);
    await target.backup.restore(
      preview,
      idle: () => true,
      invalidateProfile: () async {},
    );
    final subs = await target.db.subscriptionsDao.all();
    expect(subs, hasLength(2));
    final hiddenId = subs.singleWhere((s) => s.name == 'hidden').id;
    final settings = await target.db.settingsDao.all();
    expect(settings.keys.where((key) => key.startsWith('provider.hideUrl.')), [
      'provider.hideUrl.$hiddenId',
    ]);
    expect(settings['provider.hideUrl.$hiddenId'], 'on');
  });

  test('An authenticated file still undergoes input validation', () async {
    final source = _Device();
    await source.seed(name: 'source');
    final original = await (await source.backup.capture()).encrypt(_pass);
    final text = utf8.decode(await BackupCipher.open(original, _pass));
    final target = _Device();
    for (final changed in [
      text.replaceFirst('"ui.theme":"light"', '"android.boot":"on"'),
      text.replaceFirst('"subscriptionId":1', '"subscriptionId":999'),
      text.replaceFirst('"subscriptions":', '"extra":1,"subscriptions":'),
      text.replaceFirst('"url":"$_url"', '"routingHint":[],"url":"$_url"'),
      text.replaceFirst('"hideUrl":true', '"hideUrl":"on"'),
      text.replaceFirst('"hideUrl":true', '"hideUrl":null'),
      text.replaceFirst('https://demo.invalid/list', 'file:///local'),
    ]) {
      expect(changed, isNot(text));
      final invalid = await BackupCipher.seal(utf8.encode(changed), _pass);
      await expectLater(
        target.backup.preview(invalid, _pass),
        throwsA(BackupIssue.invalid),
      );
      expect(await target.db.subscriptionsDao.all(), isEmpty);
      expect(await target.store.keys(), isEmpty);
    }
    // В ранних файлах формата 1 подсказка сервера могла быть строкой.
    // При восстановлении она не должна активировать действия провайдера.
    final old = text
        .replaceFirst(',"hideUrl":true', '')
        .replaceFirst(
          '"url":"$_url"',
          '"routingHint":"remote-advice","url":"$_url"',
        );
    expect(old, isNot(text));
    final legacy = await BackupCipher.seal(utf8.encode(old), _pass);
    final preview = await target.backup.preview(legacy, _pass);
    expect(preview.summary.hiddenUrls, 0);
    await target.backup.restore(
      preview,
      idle: () => true,
      invalidateProfile: () async {},
    );
    expect((await target.db.subscriptionsDao.all()).single.routingHint, isNull);
  });

  test('Rejects an attempt to load private options or unknown provider identifiers', () {
    for (final raw in [
      '{"subs.startup":"on"}',
      '{"subs.pingRefresh":"on"}',
      '{"vpn.autoConnect":"on"}',
      '{"vpn.startChoice":"fastest"}',
      '{"ping.service":"https://target.invalid"}',
      '{"dns.remote":"192.0.2.1"}',
      '{"subs.timeout":"61"}',
      '{"subs.interval":"731"}',
      '{"subs.okHttp":"on"}',
      '{"vpn.routingProfile":"Missing"}',
      '{"unknown":"on"}',
      'x',
    ]) {
      expect(
        () => BackupSettings.map(
          {ProviderOptions.key(11): raw},
          subscriptions: {11: 14},
          servers: {},
          selectorTargets: {},
          pictures: {},
        ),
        throwsA(BackupIssue.invalid),
      );
    }
  });

  test('Only portable settings and valid references can cross devices', () {
    for (final pair in {
      'ui.theme': 'other',
      'ui.season': 'other',
      'ui.seasonLevel': 'loud',
      'ui.seasonSkip': 'newYear,winter',
      'ui.seasonMotion': 'true',
      'vpn.ipType': 'invalid',
      'vpn.lan': 'block',
      'subs.timeout': '61',
      'subs.interval': '731',
      ProviderOptions.key(99): '{"subs.interval":"30m"}',
      'ui.font': '900',
      'ui.studio': '{"wallpaper":"../../outside"}',
      'vpn.autoConnect': 'on',
      'android.boot': 'on',
      'ping.timeout': '0',
      'dns.direct': 'file:///local',
      'android.apps': 'package/other',
      'vpn.directProcesses': 'app.exe --args!',
      'ui.serverFolders': '{"one":[7]}',
      SiteSelector.key: SiteSelector.encode([
        SiteSelector.parse('Bad', 9, 'example.org'),
      ]),
    }.entries) {
      expect(
        () => BackupSettings.map(
          {pair.key: pair.value},
          subscriptions: {},
          servers: {},
          selectorTargets: {},
          pictures: {},
        ),
        throwsA(BackupIssue.invalid),
        reason: pair.key,
      );
    }
  });
}
