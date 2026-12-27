import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/provider_defaults.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';

void main() {
  test(
    'only explicit Android HTTPS headers can propose a valid sort and interval',
    () {
      final origin = Uri.parse('https://primary.invalid/path');
      final response =
          SubscriptionDirectives({
              'sort-order': 'name',
              'profile-update-interval': '24',
              'alwaysHwidEnable': 'true',
              'defaultPingProtocol': 'tcp',
              'forceConnectionStyle': 'compact',
            })
            ..comment('#sort-order: ping')
            ..comment('#profile-update-interval: 1');
      expect(response.extras([origin]).defaults, isNull);
      expect(response.extras([], android: true).defaults, isNull);
      expect(
        response.extras([
          Uri.parse('http://primary.invalid'),
        ], android: true).defaults,
        isNull,
      );
      final defaults = response.extras([origin], android: true).defaults!;
      expect(defaults.sort, ServerSort.alphabet);
      expect(defaults.hours, 24);
      expect(defaults.encode(), '{"sort":"1","hours":24}');
      expect(
        ProviderDefaults.decode(defaults.encode())?.encode(),
        defaults.encode(),
      );
      final comments = SubscriptionDirectives({})
        ..comment('#sort-order: ping')
        ..comment('#profile-update-interval: 2');
      expect(comments.extras([origin], android: true).defaults, isNull);
      for (final interval in [
        '0',
        '169',
        '30m',
        '1.0',
        '8, 24',
        '2h',
        '0x18',
        '1e2',
        '01',
      ]) {
        expect(ProviderDefaults.fromHeaders('name, ping', interval), isNull);
      }
      for (final invalid in [
        null,
        '[]',
        '{}',
        'invalid',
        '{"sort":1}',
        '{"sort":"8"}',
        '{"hours":1,"hours":2}',
        '{"hours":0}',
        '{"hours":169}',
        '{"hours":"2"}',
        '{"sort":"1","alwaysHwidEnable":true}',
        '{"hours":1,"href":"https://other.invalid"}',
      ]) {
        expect(ProviderDefaults.decode(invalid), isNull);
      }
    },
  );

  test('pinning one value respects manual mode, concurrent edits and unrelated preferences', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final id = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(
        name: 'Provider',
        urlSecretKey: 'fixture.key',
      ),
    );
    final source = (await db.subscriptionsDao.byId(id))!;
    final options = ProviderOptions.key(id);
    final settings = db.settingsDao;
    final key = ProviderDefaults.key(id);
    final personal = ServerSort.forSubscription(id);
    final advice = ProviderDefaults.fromHeaders('ping', '12')!;
    await settings.put(key, advice.encode());
    await settings.put(ServerSort.key, '0');
    await settings.put(options, '{"ui.hiddenHome":"off","subs.notify":"on"}');
    final original = await settings.get(options);
    await settings.put('subs.interval', 'off');
    final manual = await ProviderOptions.watch(db, id).first;
    Future<void> pin(bool interval, Map<String, String> before) => advice.pin(
      db,
      source,
      interval: interval,
      settings: before,
      personalOrder: null,
      globalOrder: '0',
    );
    await expectLater(pin(true, manual), throwsFormatException);
    expect(await settings.get(options), original);
    await pin(false, manual);
    expect(await settings.get(personal), '2');
    expect(await settings.get(ServerSort.key), '0');
    expect(await settings.get(options), original);
    await settings.put(personal, '1');
    await expectLater(pin(false, manual), throwsFormatException);
    expect(await settings.get(personal), '1');
    await settings.put('subs.interval', '8');
    final settingsBefore = await ProviderOptions.watch(db, id).first;
    await settings.put('subs.interval', '6');
    await expectLater(pin(true, settingsBefore), throwsFormatException);
    final fresh = await ProviderOptions.watch(db, id).first;
    await settings.remove(key);
    await expectLater(pin(true, fresh), throwsFormatException);
    await settings.put(key, advice.encode());
    await pin(true, fresh);
    expect(ProviderOptions.decode(await settings.get(options)), {
      'ui.hiddenHome': 'off',
      'subs.notify': 'on',
      'subs.interval': '12',
    });
    expect(await settings.get('subs.interval'), '6');
    expect(await settings.get(personal), '1');
    await db.subscriptionsDao.remove(id);
    await expectLater(pin(true, fresh), throwsFormatException);
  });
}
