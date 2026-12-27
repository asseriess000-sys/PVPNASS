import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/settings_repository.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SettingsRepository(db.settingsDao);
  });
  tearDown(() => db.close());

  test('по умолчанию: язык системы и тёмная тема (D21)', () async {
    expect(await repo.load(), const AppPreferences());
    expect((await repo.load()).theme, ThemePreference.dark);
  });

  test('сохранённые значения читаются обратно', () async {
    await repo.saveLanguage(LanguagePreference.russian);
    await repo.saveTheme(ThemePreference.light);
    expect(
      await repo.load(),
      const AppPreferences(
        language: LanguagePreference.russian,
        theme: ThemePreference.light,
      ),
    );
  });

  test('значения хранятся по имени, а не по номеру', () async {
    await repo.saveLanguage(LanguagePreference.english);
    expect(await db.settingsDao.get(SettingsRepository.languageKey), 'english');
  });

  test('неизвестное значение → значение по умолчанию, без ошибки', () async {
    await db.settingsDao.put(SettingsRepository.themeKey, 'neon');
    expect((await repo.load()).theme, ThemePreference.dark);
  });
}
