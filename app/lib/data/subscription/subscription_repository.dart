import 'dart:math';

import 'package:drift/drift.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/db/daos/server_nodes_dao.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/stable_key.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/update_schedule.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/subscription/subscription_metadata.dart';

/// Итог обновления подписки.
class RefreshResult {
  const RefreshResult({
    required this.subscriptionId,
    required this.sync,
    required this.metadata,
    required this.viaLocalProxy,
  });

  final int subscriptionId;
  final NodeSyncResult sync;
  final SubscriptionMetadata metadata;
  final bool viaLocalProxy;
}

/// Подписки целиком: секрет (URL) + строка в базе + её серверы (план 2.6).
///
/// Единственное место, которое знает, что URL лежит в SecureStore, а не в
/// базе. Остальной код работает с id подписки и не видит токена.
class SubscriptionRepository {
  // `this._db` в именованном параметре (Dart 3.14): снаружи он называется
  // просто `db:`, а внутри сразу попадает в приватное поле.
  SubscriptionRepository({
    required this._db,
    required this._secrets,
    required this._client,
    DateTime Function()? clock,
    Random? random,
  }) : _clock = clock ?? DateTime.now,
       _random = random ?? Random.secure();

  final AppDatabase _db;
  final SecureStore _secrets;
  final SubscriptionClient _client;
  final DateTime Function() _clock;
  final Random _random;
  final _refreshing = <int, Future<RefreshResult>>{};
  final _adding = <String, Future<RefreshResult>>{};

  /// Ключ настройки «выбранный сервер» (id строки server_nodes).
  static const selectedNodeKey = 'vpn.selectedNodeId';

  /// Добавить подписку: сначала скачиваем — если ссылка нерабочая, в базу
  /// ничего не попадает (бросается [SubscriptionFailure]). Та же ссылка
  /// повторно → обновляем существующую, а не создаём дубликат.
  Future<RefreshResult> add(String url, {String? name}) {
    final key = _normalizeUrl(url);
    return _adding.putIfAbsent(
      key,
      () => _add(url.trim(), name).whenComplete(() {
        _adding.remove(key)?.ignore();
      }),
    );
  }

  Future<RefreshResult> _add(String normalized, String? name) async {
    final existing = await findByUrl(normalized);
    if (existing != null) return await refresh(existing);

    final response = await _client.fetch(normalized);
    final secretKey = SecretKeys.subscriptionUrl(_randomId());
    await _secrets.write(secretKey, normalized);
    try {
      return await _db.transaction(() async {
        final custom = name?.trim();
        final id = await _db.subscriptionsDao.insert(
          SubscriptionsCompanion.insert(
            name:
                (custom == null || custom.isEmpty
                    ? response.metadata.displayTitle
                    : custom) ??
                Uri.parse(normalized).host,
            nameIsCustom: Value(custom != null && custom.isNotEmpty),
            urlSecretKey: secretKey,
            sortOrder: Value(await _nextSortOrder()),
          ),
        );
        return await _apply(
          id,
          response,
          nameIsCustom: custom?.isNotEmpty ?? false,
        );
      });
    } on Object {
      // Не оставляем «осиротевший» секрет, если запись в базу не удалась.
      await _secrets.delete(secretKey);
      rethrow;
    }
  }

  /// Обновить одну подписку. Ошибка записывается в строку (код + время
  /// попытки) и пробрасывается дальше — UI покажет её понятным текстом.
  Future<RefreshResult> refresh(int id) => _sharedRefresh(id, null);

  Future<RefreshResult> _sharedRefresh(int id, bool Function()? canRefresh) =>
      _refreshing.putIfAbsent(
        id,
        () => _refresh(id, canRefresh).whenComplete(() {
          _refreshing.remove(id)?.ignore();
        }),
      );

  Future<RefreshResult> _refresh(int id, bool Function()? canRefresh) async {
    final row = await _db.subscriptionsDao.byId(id);
    if (row == null) {
      if (canRefresh != null) {
        throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
      }
      throw StateError('подписка $id не найдена');
    }
    final url = await _secrets.read(row.urlSecretKey);
    if (url == null) {
      await _markFailed(id, SubscriptionFailureCode.invalidUrl);
      throw const SubscriptionFailure(SubscriptionFailureCode.invalidUrl);
    }
    try {
      final response = await _client.fetch(
        url,
        sendHwid: row.hwidEnabled,
        userAgentOverride: row.userAgentOverride,
      );
      return await _db.transaction(() async {
        // Пока загружался ответ, владелец мог изменить имя или удалить запись.
        final latest = await _db.subscriptionsDao.byId(id);
        if (latest == null ||
            latest.hwidEnabled != row.hwidEnabled ||
            latest.userAgentOverride != row.userAgentOverride) {
          throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
        }
        final links = response.parsed.nodes
            .where((e) => e.node is LinkNode)
            .map((e) => e.stableKey)
            .toSet();
        if (links.isNotEmpty) {
          final old = await _db.serverNodesDao.bySubscription(id);
          // При первом импорте /json необязателен. После успешного получения
          // правил потеря JSON не должна незаметно менять маршрут пользователя.
          if (old.any(
            (n) =>
                n.providerJson != null &&
                (links.contains(n.stableKey) ||
                    response.providerProfiles.isEmpty) &&
                !response.providerProfiles.containsKey(n.stableKey),
          )) {
            throw const SubscriptionFailure(
              SubscriptionFailureCode.missingProfile,
            );
          }
        }
        if (canRefresh?.call() == false) {
          throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
        }
        return await _apply(id, response, nameIsCustom: latest.nameIsCustom);
      });
    } on SubscriptionFailure catch (f) {
      if (f.code != SubscriptionFailureCode.cancelled) {
        await _markFailed(id, f.code);
      }
      rethrow;
    }
  }

  /// Обновить все подписки, у которых подошло время. Возвращает id
  /// успешно обновлённых; ошибки уже записаны в строки подписок.
  Future<List<int>> refreshDue({
    Duration? userInterval,
    bool Function()? canRefresh,
  }) async {
    final now = _clock();
    final done = <int>[];
    for (final row in await _db.subscriptionsDao.all()) {
      if (canRefresh?.call() == false) break;
      if (!UpdateSchedule.isDue(row, now, userOverride: userInterval)) continue;
      try {
        final current = await _db.subscriptionsDao.byId(row.id);
        if (current == null ||
            !UpdateSchedule.isDue(current, now, userOverride: userInterval)) {
          continue;
        }
        await _sharedRefresh(row.id, canRefresh);
        done.add(row.id);
      } on SubscriptionFailure {
        // Записано в lastError; остальные подписки обновляем дальше.
      }
    }
    return done;
  }

  Future<void> rename(int id, String name) async {
    final n = name.trim();
    if (n.isEmpty) throw ArgumentError.value(name, 'name', 'пустое имя');
    await _db.subscriptionsDao.patch(
      id,
      SubscriptionsCompanion(name: Value(n), nameIsCustom: const Value(true)),
    );
  }

  Future<void> setHwidEnabled(int id, {required bool enabled}) => _db
      .subscriptionsDao
      .patch(id, SubscriptionsCompanion(hwidEnabled: Value(enabled)));

  /// Удалить подписку, её серверы (каскад) и секрет.
  Future<void> remove(int id) async {
    final row = await _db.subscriptionsDao.byId(id);
    if (row == null) return;
    await _db.transaction(() async {
      final selected = int.tryParse(
        await _db.settingsDao.get(selectedNodeKey) ?? '',
      );
      if (selected != null &&
          await _db.serverNodesDao.belongsTo(selected, id)) {
        await _db.settingsDao.remove(selectedNodeKey);
      }
      await _db.subscriptionsDao.remove(id);
    });
    await _secrets.delete(row.urlSecretKey);
  }

  /// URL подписки (с токеном!) — только для «поделиться»/«скопировать».
  Future<String?> urlOf(int id) async {
    final row = await _db.subscriptionsDao.byId(id);
    return row == null ? null : await _secrets.read(row.urlSecretKey);
  }

  Future<int?> findByUrl(String url) async {
    final target = _normalizeUrl(url);
    for (final row in await _db.subscriptionsDao.all()) {
      final stored = await _secrets.read(row.urlSecretKey);
      if (stored != null && _normalizeUrl(stored) == target) return row.id;
    }
    return null;
  }

  /// Добавить серверы вручную (без подписки). Уже существующие — пропускаем.
  Future<List<int>> addManualNodes(List<ServerNode> nodes) async {
    final ids = <int>[];
    await _db.transaction(() async {
      var order = (await _db.serverNodesDao.bySubscription(null)).length;
      for (final node in nodes) {
        final key = StableKey.of(node);
        if (await _db.serverNodesDao.manualByKey(key) != null) continue;
        final row = NodeRows.toRow(
          SubscriptionEntry.node(node: node, stableKey: key),
        ).copyWith(sortOrder: Value(order++));
        ids.add(await _db.serverNodesDao.insert(row));
      }
    });
    return ids;
  }

  /// Сервер по id строки — для подключения и пинга.
  Future<ServerNode?> nodeById(int id) async {
    final row = await _db.serverNodesDao.byId(id);
    return row == null ? null : NodeRows.toNode(row);
  }

  Future<RefreshResult> _apply(
    int id,
    SubscriptionResponse response, {
    required bool nameIsCustom,
  }) async {
    final m = response.metadata;
    final now = _clock();
    await _db.subscriptionsDao.patch(
      id,
      SubscriptionsCompanion(
        name: !nameIsCustom && m.displayTitle != null
            ? Value(m.displayTitle!)
            : const Value.absent(),
        updateIntervalHours: Value(m.updateIntervalHours),
        lastUpdatedAt: Value(now),
        lastAttemptAt: Value(now),
        lastError: const Value(null),
        uploadBytes: Value(m.traffic?.uploadBytes),
        downloadBytes: Value(m.traffic?.downloadBytes),
        totalBytes: Value(m.traffic?.totalBytes),
        expiresAt: Value(m.traffic?.expiresAt),
        neverExpires: Value(m.traffic?.neverExpires ?? false),
        refillAt: Value(m.refillAt),
        supportUrl: Value(m.supportUrl),
        webPageUrl: Value(m.webPageUrl),
        announce: Value(m.announce),
        routingHint: Value(m.routing),
      ),
    );
    final sync = await _db.serverNodesDao.syncSubscription(id, [
      for (final e in response.parsed.entries)
        NodeRows.toRow(
          e,
        ).copyWith(providerJson: Value(response.providerProfiles[e.stableKey])),
    ]);
    await _clearSelectionIfIn(sync.removedIds);
    return RefreshResult(
      subscriptionId: id,
      sync: sync,
      metadata: m,
      viaLocalProxy: response.viaLocalProxy,
    );
  }

  Future<void> _markFailed(int id, SubscriptionFailureCode code) =>
      _db.subscriptionsDao.patch(
        id,
        SubscriptionsCompanion(
          lastError: Value(code.name),
          lastAttemptAt: Value(_clock()),
        ),
      );

  /// Выбранный сервер исчез из подписки — сбрасываем выбор, чтобы UI
  /// не пытался подключиться к несуществующему узлу.
  Future<void> _clearSelectionIfIn(Iterable<int> ids) async {
    final selected = int.tryParse(
      await _db.settingsDao.get(selectedNodeKey) ?? '',
    );
    if (selected != null && ids.contains(selected)) {
      await _db.settingsDao.remove(selectedNodeKey);
    }
  }

  Future<void> removeNode(int id) => _db.transaction(() async {
    await _db.serverNodesDao.remove(id);
    await _clearSelectionIfIn([id]);
  });

  Future<bool> editManualNode(int id, ServerNode node) =>
      _db.transaction(() async {
        final old = await _db.serverNodesDao.byId(id);
        if (old == null || old.subscriptionId != null) return false;
        final key = StableKey.of(node);
        final duplicate = await _db.serverNodesDao.manualByKey(key);
        if (duplicate != null && duplicate.id != id) return false;
        final entry = NodeRows.toRow(
          SubscriptionEntry.node(node: node, stableKey: key),
        );
        await _db.serverNodesDao.updateManual(
          id,
          entry.copyWith(
            lastDelayMs: const Value(null),
            lastDelayAt: const Value(null),
          ),
        );
        return true;
      });

  Future<int> _nextSortOrder() async {
    final all = await _db.subscriptionsDao.all();
    return all.isEmpty ? 0 : all.map((s) => s.sortOrder).reduce(max) + 1;
  }

  String _randomId() => List.generate(
    8,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  /// Одна и та же подписка, записанная чуть по-разному: регистр хоста,
  /// пробелы, «/» в конце.
  static String _normalizeUrl(String url) {
    final u = Uri.tryParse(url.trim());
    if (u == null) return url.trim();
    var path = u.path;
    if (path.endsWith('/')) path = path.substring(0, path.length - 1);
    return u.replace(path: path).removeFragment().toString();
  }
}
