import 'package:drift/drift.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/db/tables.dart';

part 'subscriptions_dao.g.dart';

/// DAO (Data Access Object) — набор готовых запросов к одной таблице.
/// Остальной код не пишет SQL сам, а зовёт эти методы.
@DriftAccessor(tables: [Subscriptions])
class SubscriptionsDao extends DatabaseAccessor<AppDatabase>
    with _$SubscriptionsDaoMixin {
  SubscriptionsDao(super.attachedDatabase);

  Future<int> insert(SubscriptionsCompanion entry) =>
      into(subscriptions).insert(entry);

  Future<SubscriptionRow?> byId(int id) =>
      (select(subscriptions)..where((s) => s.id.equals(id))).getSingleOrNull();

  /// Поток: UI подписывается и сам перерисовывается при любом изменении таблицы.
  Stream<List<SubscriptionRow>> watchAll() =>
      (select(subscriptions)..orderBy([
            (s) => OrderingTerm.asc(s.sortOrder),
            (s) => OrderingTerm.asc(s.id),
          ]))
          .watch();

  Future<List<SubscriptionRow>> all() =>
      (select(subscriptions)..orderBy([
            (s) => OrderingTerm.asc(s.sortOrder),
            (s) => OrderingTerm.asc(s.id),
          ]))
          .get();

  /// Частичное обновление: меняются только поля, заданные в [patch].
  Future<bool> patch(int id, SubscriptionsCompanion patch) async =>
      await (update(
        subscriptions,
      )..where((s) => s.id.equals(id))).write(patch) >
      0;

  Future<bool> remove(int id) async =>
      await (delete(subscriptions)..where((s) => s.id.equals(id))).go() > 0;
}
