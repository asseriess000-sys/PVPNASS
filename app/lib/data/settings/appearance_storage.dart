import 'package:drift/drift.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/domain/settings/season_calendar.dart';

/// Язык, избранное, файлы и сохранённые в библиотеке работы не сбрасываем.
/// Список явный — префикс ui. используется и для настроек списка серверов.
abstract final class AppearanceStorage {
  static const keys = <String>{
    'ui.theme',
    'ui.daySchedule',
    'ui.studio',
    'ui.themeCycle',
    'ui.font',
    'ui.motion',
    'ui.glass',
    'ui.amoled',
    'ui.dynamicAccent',
    'ui.reduceTransparency',
    SeasonCalendar.modeKey,
    SeasonCalendar.levelKey,
    SeasonCalendar.motionKey,
    SeasonCalendar.skipKey,
  };

  static Selectable<AppSettingRow> _query(AppDatabase db) =>
      db.select(db.appSettings)..where((s) => s.key.isIn(keys));

  static Map<String, String> _values(List<AppSettingRow> rows) => {
    for (final row in rows) row.key: row.value,
  };

  /// Только необходимые значения одним чтением, без рисунков и профилей.
  static Future<Map<String, String>> load(AppDatabase db) async =>
      _values(await _query(db).get());

  /// Палитра, пара день/ночь и материал обновляются одним событием.
  static Stream<Map<String, String>> watch(AppDatabase db) =>
      _query(db).watch().map(_values);

  /// Даже при ошибке диска один SQL-запрос не оставит половину старой темы.
  static Future<void> reset(AppDatabase db) async {
    await (db.delete(db.appSettings)..where((s) => s.key.isIn(keys))).go();
  }
}
