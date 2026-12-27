import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/appearance_storage.dart';
import 'package:pvpnass/data/settings/settings_repository.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/ui/theme/studio.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v3.dart' as v3;

void main() {
  late Directory folder;
  late File file;
  setUp(() async {
    folder = await Directory.systemTemp.createTemp('upgrade-test-');
    file = File('${folder.path}/database.sqlite');
  });
  tearDown(() => folder.delete(recursive: true));

  // v1.0.6 и v1.0.8 публиковали один снимок Drift 3, Git blob 5536b7d.
  // Проверяем повторное открытие на диске, включая настройки прежних версий.
  for (final version in ['1.0.6', '1.0.8']) {
    test('preserve $version user choices and JSON across two starts', () async {
      final old = v3.DatabaseAtV3(NativeDatabase(file));
      const rules = '[{"type":"field","port":"25","outboundTag":"block"}]';
      const profile =
          '{"outbounds":[{"protocol":"blackhole","tag":"block"}],'
          '"routing":{"rules":$rules}}';
      const style = '{"background":"ocean","accent":"FF2288","power":"aura"}';
      final saved = jsonEncode({'Моя тема': style});
      final beta = version == '1.0.6' ? 'on' : 'off';
      try {
        await old.customStatement(
          'INSERT INTO subscriptions (id,name,url_secret_key,name_is_custom) '
          "VALUES (1,'Atlas','fixture.url',1)",
        );
        await old.customStatement(
          'INSERT INTO server_nodes '
          '(id,subscription_id,stable_key,name,protocol,address,port,raw_source,provider_json,is_favorite) '
          "VALUES (7,1,'test','Atlas 1','socks','example.invalid',1080,?,?,1)",
          ['socks://example.invalid:1080', profile],
        );
        await old.customStatement(
          'INSERT INTO routing_profiles(name,preset,rules_json,is_active) '
          "VALUES ('Office','manual',?,1)",
          [rules],
        );
        final values = {
          'ui.theme': 'light',
          'ui.language': 'russian',
          'ui.studio': style,
          'updates.beta': beta,
          'updates.auto': 'off',
          'ui.themes': saved,
        };
        for (final entry in values.entries) {
          await old
              .into(old.appSettings)
              .insert(v3.AppSettingsData(key: entry.key, value: entry.value));
        }
      } finally {
        await old.close();
      }
      for (var restart = 0; restart < 2; restart++) {
        final db = AppDatabase(NativeDatabase(file));
        try {
          final prefs = await SettingsRepository(db.settingsDao).load();
          expect(prefs.theme, ThemePreference.light);
          expect(prefs.language, LanguagePreference.russian);
          final sub = await db.select(db.subscriptions).getSingle();
          expect(sub.urlSecretKey, 'fixture.url');
          expect(sub.nameIsCustom, isTrue);
          final node = await db.select(db.serverNodes).getSingle();
          expect(node.subscriptionId, sub.id);
          expect(node.providerJson, profile);
          expect(node.rawSource, 'socks://example.invalid:1080');
          expect(node.isFavorite, isTrue);
          final routing = await db.select(db.routingProfiles).getSingle();
          expect(routing.isActive, isTrue);
          expect(routing.rulesJson, rules);
          final appearance = await AppearanceStorage.load(db);
          expect(appearance[studioKey], style);
          final actual = studioValues(appearance[studioKey]);
          expect(actual['background'], 'ocean');
          expect(actual['power'], 'aura');
          expect(accentOf(actual).toARGB32(), 0xffff2288);
          final library = await db.settingsDao.get(savedThemesKey);
          expect(library, saved);
          expect(studioValues(library)['Моя тема'], style);
          expect(await db.settingsDao.get('updates.beta'), beta);
          expect(await db.settingsDao.get('updates.auto'), 'off');
          expect(
            await db.customSelect('PRAGMA foreign_key_check').get(),
            isEmpty,
          );
        } finally {
          await db.close();
        }
      }
    });
  }

  test('failed second step keeps the complete original database', () async {
    final old = v1.DatabaseAtV1(NativeDatabase(file));
    try {
      await old.customStatement(
        "INSERT INTO app_settings(key,value) VALUES ('ui.theme','light')",
      );
      // Ошибка второго шага после четырёх успешных ALTER TABLE.
      await old.customStatement(
        'ALTER TABLE server_nodes ADD COLUMN provider_json TEXT',
      );
    } finally {
      await old.close();
    }
    final failed = AppDatabase(NativeDatabase(file));
    try {
      await expectLater(failed.settingsDao.get('ui.theme'), throwsException);
    } finally {
      await failed.close();
    }
    final stillOld = v1.DatabaseAtV1(NativeDatabase(file));
    try {
      final columns = await stillOld
          .customSelect('PRAGMA table_info(server_nodes)')
          .get();
      expect(
        columns.map((c) => c.read<String>('name')),
        isNot(contains('kind')),
      );
      expect(
        (await stillOld.select(stillOld.appSettings).getSingle()).value,
        'light',
      );
    } finally {
      await stillOld.close();
    }
  });
}
