import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pvpnass/data/db/app_database.steps.dart';
import 'package:pvpnass/data/db/daos/server_nodes_dao.dart';
import 'package:pvpnass/data/db/daos/settings_dao.dart';
import 'package:pvpnass/data/db/daos/subscriptions_dao.dart';
import 'package:pvpnass/data/db/tables.dart';

part 'app_database.g.dart';

/// Локальная база данных приложения (SQLite через Drift).
///
/// Миграции: при каждом изменении таблиц увеличиваем [schemaVersion] и
/// добавляем шаг в [migration]. Снимки схем лежат в `app/drift_schemas/`
/// (команда `dart run drift_dev make-migrations`), по ним автотесты проверяют,
/// что старая база пользователя корректно обновляется до новой.
@DriftDatabase(
  tables: [
    Subscriptions,
    ServerNodes,
    AppSettings,
    RoutingProfiles,
    SplitTunnelRules,
  ],
  daos: [SubscriptionsDao, ServerNodesDao, SettingsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Файл базы в папке данных приложения (на Windows — %APPDATA%\online.pvpnass\…,
  /// а не «Документы», куда drift_flutter кладёт по умолчанию).
  factory AppDatabase.open() => AppDatabase(
    driftDatabase(
      name: 'pvpnass',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    ),
  );

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // Пошаговые миграции (сгенерированный помощник app_database.steps.dart):
    // каждый шаг работает со «снимком» своей версии схемы, поэтому шаг 1→2
    // не сломается, когда таблицы изменятся ещё раз в схеме 3.
    // Пользователь мог пропустить несколько версий — шаги выполнятся по очереди.
    // В Drift каждый шаг также меняет PRAGMA user_version. Откатываем
    // их вместе, иначе при сбое на 2→3 у базы со схемой 1 уже будут поля 2.
    onUpgrade: (migrator, from, to) => transaction(
      () => stepByStep(
        from1To2: (m, schema) async {
          // Схема 2 (Этап 2): разделители в списке серверов и новые сведения
          // о подписке. Только добавление колонок — старые данные не трогаем.
          await m.addColumn(schema.serverNodes, schema.serverNodes.kind);
          await m.addColumn(
            schema.subscriptions,
            schema.subscriptions.nameIsCustom,
          );
          await m.addColumn(
            schema.subscriptions,
            schema.subscriptions.lastAttemptAt,
          );
          await m.addColumn(
            schema.subscriptions,
            schema.subscriptions.refillAt,
          );
        },
        from2To3: (m, schema) =>
            m.addColumn(schema.serverNodes, schema.serverNodes.providerJson),
      )(migrator, from, to),
    ),
    beforeOpen: (details) async {
      // В SQLite внешние ключи по умолчанию ВЫКЛЮЧЕНЫ — без этого
      // не сработает каскадное удаление серверов вместе с подпиской.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
