import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/backup/backup_cipher.dart';
import 'package:pvpnass/data/backup/backup_phone.dart';
import 'package:pvpnass/data/backup/backup_reset.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/config/site_selector.dart';

class _NoSecretReads extends InMemorySecureStore {
  @override
  Future<String?> read(String key) => throw StateError('Unexpected read');

  @override
  Future<Set<String>> keys({String prefix = ''}) =>
      throw StateError('Unexpected bulk read');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late InMemorySecureStore secrets;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    secrets = InMemorySecureStore();
    addTearDown(db.close);
  });

  test('Reset only checks keys owned by committed subscriptions', () async {
    final store = _NoSecretReads();
    final current = SecretKeys.subscriptionUrl('current');
    final pending = SecretKeys.subscriptionUrl('pending');
    await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(name: 'Current', urlSecretKey: current),
    );
    final before = await BackupReset.preview(db, store);
    expect(before.count, 0);
    await store.write(FallbackUrl.key(current), 'url');
    await expectLater(
      before.apply(idle: () => true, invalidateProfile: () async {}),
      throwsA(BackupIssue.changed),
    );
    final plan = await BackupReset.preview(db, store);
    expect(plan.count, 1);
    await store.write(FallbackUrl.key(pending), 'url');
    await store.write(ProviderExtras.key(current), 'info');
    expect(
      await plan.apply(idle: () => true, invalidateProfile: () async {}),
      isTrue,
    );
    expect(await store.contains(FallbackUrl.key(current)), isFalse);
    expect(await store.contains(ProviderExtras.key(current)), isTrue);
    expect(await store.contains(FallbackUrl.key(pending)), isTrue);
    expect((await BackupReset.preview(db, store)).count, 0);
  });

  test(
    'Reset keeps account, selected node, folders, rules and OS preferences',
    () async {
      final urlKey = SecretKeys.subscriptionUrl('one');
      await secrets.write(urlKey, 'https://test.invalid/list');
      await secrets.write(
        ProviderExtras.key(urlKey),
        'provider-optional-rules',
      );
      await secrets.write(
        FallbackUrl.key(urlKey),
        'https://alternate.invalid/list',
      );
      await secrets.write('pvpnass.hwid.fallback', 'device-id');
      await secrets.write(AndroidProxy.secret, 'local-only');
      final sub = await db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(name: 'Example', urlSecretKey: urlKey),
      );
      final id = await db.serverNodesDao.insert(
        ServerNodesCompanion.insert(
          subscriptionId: Value(sub),
          stableKey: 'example',
          name: 'Test',
          protocol: 'socks',
          address: 'demo.invalid',
          port: 1080,
          rawSource: 'socks://demo.invalid:1080',
          providerJson: const Value('{"remarks":"profile"}'),
          isFavorite: const Value(true),
          tags: const Value('["office","work"]'),
          lastDelayMs: const Value(54),
        ),
      );
      final keep = {
        SubscriptionRepository.selectedNodeKey: '$id',
        'ui.serverFolders': '{"office":[$id]}',
        'ui.language': 'russian',
        'ui.themes': '{"custom":"{}"}',
        SiteSelector.key: SiteSelector.encode([
          SiteSelector.parse('Demo', id, 'demo.invalid'),
        ]),
        SelectorProfiles.key: '{"main":"[]"}',
        'vpn.routing': 'bypassLanRu',
        'vpn.lan': 'proxy',
        'vpn.blockUdp': 'on',
        'vpn.routeOnly': 'off',
        'android.mode': 'allow',
        'android.apps': 'org.example',
        'android.boot': 'on',
        'android.showServer': 'off',
        'appLog.level': 'warning',
        'appLog.retention': 'day',
        'android.excludedRoutes': '192.0.2.0/24',
        'updates.last': '1982',
        'future.internal': 'untouched',
        'provider.filterDisabled.$sub': 'on',
      };
      const reset = {
        'ui.theme': 'light',
        'ui.season': 'newYear',
        'ui.filterQuota': 'on',
        'ui.filterNetwork': 'off',
        'ui.showSpeed': 'off',
        'ui.seasonLevel': 'rich',
        'ui.seasonMotion': 'on',
        'ui.seasonSkip': 'easter',
        'ui.hiddenHome': 'on',
        'ui.keepExpanded': 'on',
        'vpn.startChoice': 'random',
        'vpn.ipType': 'ipv6',
        'subs.timeout': '17',
        'subs.okHttp': 'on',
        'subs.background': 'on',
        'subs.unmetered': 'on',
        'ui.studio': '{"card":"matte"}',
        'ui.font': '115',
        'vpn.autoConnect': 'on',
        'vpn.mode': 'tun',
        'vpn.port': '1757',
        'vpn.httpPort': '1758',
        'dns.local': 'on',
        'dns.localPort': '1053',
        'ping.service': 'https://example.invalid',
        'ping.display': 'check',
        'ping.showTime': 'on',
        'subs.agent': 'Test',
        'subs.pingStart': 'on',
        'subs.pingRefresh': 'on',
        'subs.hwid': 'off',
        AndroidProxy.modeKey: 'combined',
        AndroidProxy.httpEnabled: 'off',
        AndroidProxy.socksEnabled: 'off',
        AndroidProxy.authKey: 'on',
        AndroidProxy.socksKey: '6551',
      };
      for (final option in {...keep, ...reset}.entries) {
        await db.settingsDao.put(option.key, option.value);
      }
      final plan = await BackupReset.preview(db, secrets);
      expect(plan.count, reset.length + 2);
      expect(await db.settingsDao.all(), {...keep, ...reset});
      var cleared = false;
      expect(
        await plan.apply(
          idle: () => true,
          invalidateProfile: () async {
            cleared = true;
          },
        ),
        isTrue,
      );
      expect(cleared, isTrue);
      expect(await db.settingsDao.all(), keep);
      expect(await secrets.read(urlKey), 'https://test.invalid/list');
      expect(await secrets.contains(FallbackUrl.key(urlKey)), isFalse);
      expect(
        await secrets.read(ProviderExtras.key(urlKey)),
        'provider-optional-rules',
      );
      expect(await secrets.read('pvpnass.hwid.fallback'), 'device-id');
      expect(await secrets.contains(AndroidProxy.secret), isFalse);
      final server = (await db.serverNodesDao.byId(id))!;
      expect(server.subscriptionId, sub);
      expect(server.providerJson, '{"remarks":"profile"}');
      expect(server.isFavorite, isTrue);
      expect(server.tags, '["office","work"]');
      expect(server.lastDelayMs, isNull);
      expect((await BackupReset.preview(db, secrets)).count, 0);
    },
  );

  test(
    'Reset removes individual choices but preserves the state of routing rules',
    () async {
      final first = ProviderOptions.key(1);
      final second = ProviderOptions.key(2);
      final damaged = ProviderOptions.key(3);
      await db.settingsDao.put(damaged, 'broken');
      await db.settingsDao.put(
        first,
        ProviderOptions.encode({
          'vpn.customRouting': 'off',
          ProviderOptions.profile: 'Saved',
          'vpn.autoConnect': 'on',
          'ping.method': 'ICMP',
          'ping.display': 'check',
          'ping.showTime': 'off',
          'subs.interval': '30m',
          'dns.remote': '192.0.2.1',
        }),
      );
      await db.settingsDao.put(
        second,
        ProviderOptions.encode({'subs.startup': 'on'}),
      );
      final plan = await BackupReset.preview(db, secrets);
      expect(plan.count, 3);
      expect(
        await plan.apply(idle: () => true, invalidateProfile: () async {}),
        isTrue,
      );
      expect(await db.settingsDao.all(), {
        first: '{"vpn.customRouting":"off","vpn.routingProfile":"Saved"}',
        damaged: '{"vpn.customRouting":"off"}',
      });
      expect((await BackupReset.preview(db, secrets)).count, 0);
    },
  );

  test('Reset requires a fresh preview and rolls back if the native cache cannot clear', () async {
    await db.settingsDao.put('vpn.mode', 'tun');
    await secrets.write(AndroidProxy.secret, 'local-only');
    final plan = await BackupReset.preview(db, secrets);
    await expectLater(
      plan.apply(idle: () => false, invalidateProfile: () async {}),
      throwsA(BackupIssue.active),
    );
    await expectLater(
      plan.apply(
        idle: () => true,
        invalidateProfile: () async {
          throw StateError('offline');
        },
      ),
      throwsStateError,
    );
    expect(await db.settingsDao.get('vpn.mode'), 'tun');
    expect(await secrets.read(AndroidProxy.secret), 'local-only');
    await db.settingsDao.put('ui.font', '105');
    await expectLater(
      plan.apply(idle: () => true, invalidateProfile: () async {}),
      throwsA(BackupIssue.changed),
    );
    expect(await db.settingsDao.get('ui.font'), '105');
    expect(await secrets.read(AndroidProxy.secret), 'local-only');
  });

  test('Android reset with only external access or icon uses the preview and runs after commit', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const appearance = MethodChannel('pvpnass/preferences');
    var active = true;
    var icon = 2;
    final changes = <String>[];
    var approve = true;
    messenger
      ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
        if (call.method == 'automationState') return active;
        changes.add(call.method);
        if (approve) active = false;
        return approve;
      })
      ..setMockMethodCallHandler(appearance, (call) async {
        if (call.method == 'icon') return icon;
        changes.add('${call.method}:${call.arguments}');
        return icon = call.arguments as int;
      });
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(AndroidVpnEngine.channel, null)
        ..setMockMethodCallHandler(appearance, null);
    });
    final phone = BackupPhone();
    Future<BackupReset> preview() =>
        BackupReset.preview(db, secrets, phone: phone);
    final stale = await preview();
    expect(stale.count, 2);
    icon = 1;
    await expectLater(
      stale.apply(idle: () => true, invalidateProfile: () async {}),
      throwsA(BackupIssue.changed),
    );
    final valid = await preview();
    await expectLater(
      valid.apply(
        idle: () => true,
        invalidateProfile: () async => throw StateError('cache'),
      ),
      throwsStateError,
    );
    expect(changes, isEmpty);
    expect(
      await valid.apply(
        idle: () => true,
        invalidateProfile: () async {
          changes.add('cache');
        },
      ),
      isTrue,
    );
    expect(changes, ['cache', 'automationRevoke', 'setIcon:0']);
    expect((await preview()).count, 0);
    active = true;
    approve = false;
    final failed = await preview();
    expect(failed.count, 1);
    expect(
      await failed.apply(idle: () => true, invalidateProfile: () async {}),
      isFalse,
    );
    expect(phone.incomplete, isTrue);
    expect(changes.last, 'automationRevoke');
  });
}
