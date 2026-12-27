import 'package:drift/drift.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/db/tables.dart';

part 'server_nodes_dao.g.dart';

@DriftAccessor(tables: [ServerNodes])
class ServerNodesDao extends DatabaseAccessor<AppDatabase>
    with _$ServerNodesDaoMixin {
  ServerNodesDao(super.attachedDatabase);

  // Запросы существуют только в этом экземпляре приложения. Смена поколения
  // защищает даже от ответа после обновления с полностью идентичным JSON.
  final _generations = <int, int>{};
  int _serial = 0;
  int _all = 0;
  int generation(int? subscriptionId) => _generations[subscriptionId] ?? _all;

  /// Старые запросы исключаются и из записи, и из выбора лучшего сервера.
  /// Единый счётчик задействует также ручные узлы и ещё не замеренные группы.
  void invalidateMeasurements([int? subscriptionId]) {
    if (subscriptionId == null) {
      _all = ++_serial;
      _generations.clear();
    } else {
      _generations[subscriptionId] = ++_serial;
    }
  }

  Future<int> insert(ServerNodesCompanion entry) =>
      into(serverNodes).insert(entry);

  Future<ServerNodeRow?> byId(int id) =>
      (select(serverNodes)..where((n) => n.id.equals(id))).getSingleOrNull();

  // Проверке удаления не нужны данные профиля и содержимое providerJson.
  Future<bool> belongsTo(int nodeId, int subscriptionId) async {
    final query = selectOnly(serverNodes)
      ..addColumns([serverNodes.id])
      ..where(
        serverNodes.id.equals(nodeId) &
            serverNodes.subscriptionId.equals(subscriptionId),
      );
    return await query.getSingleOrNull() != null;
  }

  Stream<List<ServerNodeRow>> watchBySubscription(int? subscriptionId) =>
      _bySubscription(subscriptionId).watch();

  Stream<List<ServerNodeRow>> watchAll() =>
      (select(serverNodes)..orderBy([
            (n) => OrderingTerm.asc(n.subscriptionId),
            (n) => OrderingTerm.asc(n.sortOrder),
            (n) => OrderingTerm.asc(n.id),
          ]))
          .watch();

  Future<List<ServerNodeRow>> bySubscription(int? subscriptionId) =>
      _bySubscription(subscriptionId).get();

  SimpleSelectStatement<$ServerNodesTable, ServerNodeRow> _bySubscription(
    int? subscriptionId,
  ) {
    final q = select(serverNodes)
      ..orderBy([
        (n) => OrderingTerm.asc(n.sortOrder),
        (n) => OrderingTerm.asc(n.id),
      ]);
    // null = серверы, добавленные вручную (без подписки).
    return subscriptionId == null
        ? (q..where((n) => n.subscriptionId.isNull()))
        : (q..where((n) => n.subscriptionId.equals(subscriptionId)));
  }

  /// Заменить все серверы подписки одним действием (транзакцией): либо
  /// записалось всё, либо ничего — список не останется «наполовину обновлённым».
  /// Умный diff с сохранением избранного — Этап 2.6, здесь только основа.
  Future<void> replaceForSubscription(
    int subscriptionId,
    List<ServerNodesCompanion> nodes,
  ) => transaction(() async {
    await (delete(
      serverNodes,
    )..where((n) => n.subscriptionId.equals(subscriptionId))).go();
    await batch((b) => b.insertAll(serverNodes, nodes));
  });

  /// Обновить список серверов подписки «умно» (план 2.6): записи сравниваются
  /// по стабильному ключу. Совпавшие — обновляются НА МЕСТЕ (тот же id →
  /// сохраняются избранное и выбранный сервер), новые — добавляются,
  /// пропавшие — удаляются. Порядок — как в новом списке. Всё в транзакции.
  ///
  /// В [nodes] у каждого элемента обязаны быть заданы stableKey и kind.
  Future<NodeSyncResult> syncSubscription(
    int subscriptionId,
    List<ServerNodesCompanion> nodes, {
    Map<String, String> renamedKeys = const {},
  }) => transaction(() async {
    final existing = <String, ServerNodeRow>{};
    for (final row in await bySubscription(subscriptionId)) {
      final key = renamedKeys[row.stableKey] ?? row.stableKey;
      if (existing.containsKey(key)) {
        throw StateError('Conflicting subscription identity');
      }
      existing[key] = row;
    }
    final seen = <String>{};
    final changedIds = <int>[];
    var added = 0;
    var updated = 0;
    // В Drift отдельный await на строку означает тысячи обменов с БД.
    // Разные профили остаются отдельными записями в одной транзакции.
    await batch((changes) {
      // Два профиля могут обменяться именами вместе с ключами ссылок.
      // Временно освобождаем только повторно занятые ключи. Никто снаружи
      // транзакции не видит промежуточный набор, даже при ошибке записи.
      if (renamedKeys.isNotEmpty) {
        final incoming = nodes.map((entry) => entry.stableKey.value).toSet();
        for (final item in existing.entries) {
          final row = item.value;
          if (item.key == row.stableKey || !incoming.contains(row.stableKey)) {
            continue;
          }
          changes.update(
            serverNodes,
            ServerNodesCompanion(stableKey: Value('moving:${row.id}')),
            where: (n) => n.id.equals(row.id),
          );
        }
      }
      for (var i = 0; i < nodes.length; i++) {
        final key = nodes[i].stableKey.value;
        if (!seen.add(key)) continue; // дубликат ключа — берём первый
        final entry = nodes[i].copyWith(
          subscriptionId: Value(subscriptionId),
          sortOrder: Value(i),
        );
        final old = existing[key];
        if (old == null) {
          changes.insert(serverNodes, entry);
          added++;
        } else {
          // Дополнительный выход селектора использует исходную ссылку.
          // Метки, порядок и JSON панели сами по себе её не заменяют.
          if (entry.rawSource.present &&
              entry.rawSource.value != old.rawSource) {
            changedIds.add(old.id);
          }
          changes.update(
            serverNodes,
            entry.copyWith(
              id: const Value.absent(),
              isFavorite: const Value.absent(),
              lastDelayMs: const Value(null),
              lastDelayAt: const Value(null),
            ),
            where: (n) => n.id.equals(old.id),
          );
          updated++;
        }
      }
    });
    final removedIds = [
      for (final entry in existing.entries)
        if (!seen.contains(entry.key)) entry.value.id,
    ];
    for (var offset = 0; offset < removedIds.length; offset += 500) {
      final chunk = removedIds.skip(offset).take(500);
      await (delete(serverNodes)..where((n) => n.id.isIn(chunk))).go();
    }
    invalidateMeasurements(subscriptionId);
    return NodeSyncResult(
      added: added,
      updated: updated,
      removedIds: removedIds,
      changedIds: changedIds,
    );
  });

  /// Серверы без подписки (добавленные вручную) с данным ключом.
  Future<ServerNodeRow?> manualByKey(String stableKey) =>
      (select(serverNodes)..where(
            (n) => n.subscriptionId.isNull() & n.stableKey.equals(stableKey),
          ))
          .getSingleOrNull();

  Future<void> setFavorite(int id, {required bool favorite}) =>
      (update(serverNodes)..where((n) => n.id.equals(id))).write(
        ServerNodesCompanion(isFavorite: Value(favorite)),
      );

  /// Заполняем только пустое поле у неизменённой ссылки. Вся группа
  /// откатывается, если во время предпросмотра произошла синхронизация.
  Future<void> attachProfiles(
    int subscriptionId,
    Map<ServerNodeRow, String> profiles,
  ) => transaction(() async {
    for (final entry in profiles.entries) {
      final row = entry.key;
      final count =
          await (update(serverNodes)..where(
                (n) =>
                    n.subscriptionId.equals(subscriptionId) &
                    n.id.equals(row.id) &
                    n.rawSource.equals(row.rawSource) &
                    n.providerJson.isNull(),
              ))
              .write(
                ServerNodesCompanion(
                  providerJson: Value(entry.value),
                  lastDelayMs: const Value(null),
                  lastDelayAt: const Value(null),
                ),
              );
      if (count != 1) throw StateError('Stale profile');
    }
    invalidateMeasurements(subscriptionId);
  });

  /// При первой записи в новом формате очищаем прежние значения, сохраняя
  /// только что начатую серию. Смена условий прерывает все прежние серии.
  Future<void> clearDelays({bool invalidate = true}) async {
    if (invalidate) invalidateMeasurements();
    await update(serverNodes).write(
      const ServerNodesCompanion(
        lastDelayMs: Value(null),
        lastDelayAt: Value(null),
      ),
    );
  }

  Future<int> saveMeasuredDelay(ServerNodeRow node, int? ms, DateTime at) =>
      (update(serverNodes)..where(
            (n) =>
                n.id.equals(node.id) &
                n.rawSource.equals(node.rawSource) &
                n.providerJson.equalsNullable(node.providerJson),
          ))
          .write(
            ServerNodesCompanion(
              lastDelayMs: Value(ms),
              lastDelayAt: Value(at),
            ),
          );

  Future<void> saveDelay(int id, int? delayMs, DateTime at) =>
      (update(serverNodes)..where((n) => n.id.equals(id))).write(
        ServerNodesCompanion(
          lastDelayMs: Value(delayMs),
          lastDelayAt: Value(at),
        ),
      );

  Future<void> updateManual(int id, ServerNodesCompanion entry) => (update(
    serverNodes,
  )..where((n) => n.id.equals(id) & n.subscriptionId.isNull())).write(entry);

  Future<bool> remove(int id) async =>
      await (delete(serverNodes)..where((n) => n.id.equals(id))).go() > 0;
}

/// Что изменилось при синхронизации списка серверов.
class NodeSyncResult {
  const NodeSyncResult({
    required this.added,
    required this.updated,
    required this.removedIds,
    this.changedIds = const [],
  });

  final int added;
  final int updated;

  /// id удалённых записей — например, чтобы сбросить выбор сервера.
  final List<int> removedIds;

  /// Старый id сохранился, но сама ссылка уже другая.
  final List<int> changedIds;
}
