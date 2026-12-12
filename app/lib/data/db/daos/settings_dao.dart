import 'package:drift/drift.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/db/tables.dart';

part 'settings_dao.g.dart';

@DriftAccessor(tables: [AppSettings])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  SettingsDao(super.attachedDatabase);

  Future<String?> get(String key) async => (await (select(
    appSettings,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Stream<String?> watch(String key) =>
      (select(appSettings)..where((s) => s.key.equals(key)))
          .watchSingleOrNull()
          .map((row) => row?.value);

  /// Вставить или заменить (upsert): у ключа всегда одно значение.
  Future<void> put(String key, String value) => into(
    appSettings,
  ).insertOnConflictUpdate(AppSettingsCompanion.insert(key: key, value: value));

  Future<void> remove(String key) =>
      (delete(appSettings)..where((s) => s.key.equals(key))).go();

  Future<Map<String, String>> all() async => {
    for (final row in await select(appSettings).get()) row.key: row.value,
  };
}
