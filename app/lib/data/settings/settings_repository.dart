import 'package:pvpnass/data/db/daos/settings_dao.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';

/// Читает и сохраняет настройки внешнего вида в таблице настроек.
///
/// Значения храним по имени (`'russian'`), а не по номеру в enum:
/// если порядок вариантов в коде поменяется, сохранённые настройки не «съедут».
class SettingsRepository {
  SettingsRepository(this._dao);

  final SettingsDao _dao;

  static const languageKey = 'ui.language';
  static const themeKey = 'ui.theme';

  Future<AppPreferences> load() async {
    const defaults = AppPreferences();
    return AppPreferences(
      language: _byName(
        LanguagePreference.values,
        await _dao.get(languageKey),
        defaults.language,
      ),
      theme: _byName(
        ThemePreference.values,
        await _dao.get(themeKey),
        defaults.theme,
      ),
    );
  }

  Future<void> saveLanguage(LanguagePreference value) =>
      _dao.put(languageKey, value.name);

  Future<void> saveTheme(ThemePreference value) =>
      _dao.put(themeKey, value.name);

  /// Неизвестное значение (например, из будущей версии) — не ошибка,
  /// а повод взять значение по умолчанию.
  static T _byName<T extends Enum>(List<T> values, String? name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }
}
