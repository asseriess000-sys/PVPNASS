import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/settings_transfer.dart';

List<int> _file(Object? settings, {Object version = 1}) => utf8.encode(
  jsonEncode({
    'format': 'pvpnass.settings',
    'version': version,
    'settings': settings,
  }),
);

void main() {
  late AppDatabase db;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
  });

  test('export only includes seven settings with known values', () async {
    for (final key in [
      'vpn.mode',
      'android.boot',
      'ui.wallpaper',
      'ui.font',
      'ping.mode',
      'ping.service',
      'dns.direct',
      'subscription',
      'hwid',
    ]) {
      await db.settingsDao.put(key, 'private');
    }
    await db.settingsDao.put('ui.glass', 'low');
    await db.settingsDao.put('ui.motion', 'off');
    await db.settingsDao.put(ProbeSettings.samples, '5');
    final bytes = await SettingsTransfer.encode(db);
    expect(utf8.decode(bytes), isNot(contains('private')));
    final transfer = SettingsTransfer.decode(bytes);
    expect(transfer.values, {
      'ui.font': '100',
      'ui.glass': 'low',
      'ui.motion': 'off',
      'ui.swipeFolders': 'on',
      'ui.haptics': 'on',
      'ping.samples': '5',
      'ping.timeout': '10',
    });
    expect(() => transfer.values['ui.font'] = '85', throwsUnsupportedError);
    expect(await db.settingsDao.get('ui.font'), 'private');
  });

  test('unexpected keys, structures and values reject the whole file', () {
    for (final invalid in <Object?>[
      null,
      <String, String>{},
      ['ui.font'],
      {'ui.motion': 'off', 'android.boot': 'on'},
      {'ui.font': '100', 'ping.method': 'GET'},
      {'ui.font': 100},
      {'ui.font': '101'},
      {'ui.glass': 'private'},
      {'ui.haptics': true},
      {'ui.motion': 'off '},
      {
        'ui.swipeFolders': ['on'],
      },
      {'ping.samples': '2'},
      {'ping.timeout': '-1'},
    ]) {
      expect(
        () => SettingsTransfer.decode(_file(invalid)),
        throwsFormatException,
      );
    }
  });

  test('type, format, version, duplicate fields and size are checked', () {
    const body = {'ui.font': '85'};
    final valid = utf8.decode(_file(body));
    for (final invalid in [
      _file(body, version: 2),
      _file(body, version: 1.0),
      _file(body, version: '1'),
      utf8.encode(valid.replaceFirst('pvpnass.settings', 'pvpnass.theme')),
      utf8.encode(valid.replaceFirst('{', '{"extra":true,')),
      utf8.encode(valid.replaceFirst('{', '{"version":2,')),
      utf8.encode(valid.replaceFirst('"ui.font"', '"ui.font":"100","ui.font"')),
      utf8.encode(valid.padRight(SettingsTransfer.maxBytes + 1)),
      [255],
    ]) {
      expect(() => SettingsTransfer.decode(invalid), throwsFormatException);
    }
  });

  test(
    'apply preserves unlisted preferences and comparable ping data',
    () async {
      final dao = db.serverNodesDao;
      final id = await dao.insert(
        ServerNodesCompanion.insert(
          stableKey: 'example',
          name: 'Example',
          protocol: 'socks',
          address: 'example.invalid',
          port: 1080,
          rawSource: 'socks://example.invalid:1080',
        ),
      );
      await dao.saveDelay(id, 17, DateTime.now());
      await db.settingsDao.put('ui.haptics', 'off');
      await db.settingsDao.put('vpn.mode', 'unchanged');
      final transfer = SettingsTransfer.decode(
        _file({'ui.font': '125', 'ping.samples': '3'}),
      );
      expect(await db.settingsDao.get('ui.font'), isNull);
      await transfer.apply(db);
      expect(await db.settingsDao.get('ui.font'), '125');
      expect((await dao.byId(id))!.lastDelayMs, 17);
      await SettingsTransfer.decode(_file({'ping.timeout': '20'})).apply(db);
      expect(await db.settingsDao.get('ping.timeout'), '20');
      expect(await db.settingsDao.get('ui.haptics'), 'off');
      expect(await db.settingsDao.get('vpn.mode'), 'unchanged');
      expect((await dao.byId(id))!.lastDelayMs, isNull);
      expect((await dao.byId(id))!.lastDelayAt, isNull);
    },
  );

  test('a failed write rolls the entire import back', () async {
    await db.customStatement('''
      CREATE TRIGGER reject_motion BEFORE INSERT ON app_settings
      WHEN NEW.key = 'ui.motion' BEGIN SELECT RAISE(ABORT, 'test'); END
    ''');
    final transfer = SettingsTransfer.decode(
      _file({'ui.font': '105', 'ui.motion': 'off'}),
    );
    await expectLater(transfer.apply(db), throwsA(isA<Exception>()));
    expect(await db.settingsDao.all(), isEmpty);
  });
}
