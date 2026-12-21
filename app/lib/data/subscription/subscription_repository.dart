import 'dart:math';

import 'package:drift/drift.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/db/daos/server_nodes_dao.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/stable_key.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/update_schedule.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';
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
    this.skipped = const [],
  });

  final int subscriptionId;
  final NodeSyncResult sync;
  final SubscriptionMetadata metadata;
  final bool viaLocalProxy;
  final List<int> skipped;
}

/// Вариант с балансировкой может содержать совершенно другие выходы.
/// Никогда не подменяем им одиночную ссылку, даже если совпало название.
class MissingProfiles {
  const MissingProfiles._(this.attachments, this.variants);
  final Map<ServerNodeRow, String> attachments;
  final Map<ServerNodeRow, NodeEntry> variants;
  int get length => attachments.length + variants.length;
  bool get isEmpty => length == 0;
  bool get isNotEmpty => !isEmpty;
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
  static String _profileCheck(int id) => 'subs.jsonChecked.$id';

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

  /// Запрашиваем те же форматы, что при обновлении. Без записи даже
  /// времени попытки — просмотр не должен менять расписание и выбор.
  Future<SubscriptionResponse> inspect(int id) async {
    final row = await _db.subscriptionsDao.byId(id);
    final url = row == null ? null : await _secrets.read(row.urlSecretKey);
    if (row == null || url == null) {
      throw const SubscriptionFailure(SubscriptionFailureCode.invalidUrl);
    }
    return await _client.fetch(
      url,
      sendHwid: row.hwidEnabled,
      userAgentOverride: row.userAgentOverride,
    );
  }

  /// Группа относится к ссылке только при однозначной паре внутри одного
  /// ответа. Не связываем произвольные документы по номеру в массиве.
  static Map<String, NodeEntry> _pairedProfiles(Iterable<NodeEntry> nodes) {
    final byName = <String, List<NodeEntry>>{};
    for (final entry in nodes) {
      final name = entry.node.name.trim();
      if (name.isNotEmpty) (byName[name] ??= []).add(entry);
    }
    final result = <String, NodeEntry>{};
    for (final pair in byName.values) {
      if (pair.length != 2) continue;
      final (link, profile) = pair.first.node is LinkNode
          ? (pair.first, pair.last)
          : (pair.last, pair.first);
      final node = profile.node;
      if (link.node is! LinkNode || node is! XrayJsonNode) continue;
      final route = Json.map(node.config['routing']);
      if (Json.list(route?['balancers'])?.isNotEmpty == true) {
        result[link.stableKey] = profile;
      }
    }
    return result;
  }

  // При смене типа профиля связь с той же ссылкой надёжнее номера
  // строки балансировщика. Только одна ссылка и одна группа с общим именем.
  static Map<String, String> _oldGroupLinks(List<ServerNodeRow> rows) {
    if (!rows.any((n) => n.rawSource.trimLeft().startsWith('{'))) {
      return const {};
    }
    final byName = <String, List<ServerNodeRow>>{};
    for (final row in rows) {
      if (row.kind != NodeRows.kindServer || row.name.trim().isEmpty) continue;
      (byName[row.name.trim()] ??= []).add(row);
    }
    final result = <String, String>{};
    for (final pair in byName.values) {
      if (pair.length != 2) continue;
      final (profile, link) = pair.first.rawSource.trimLeft().startsWith('{')
          ? (pair.first, pair.last)
          : (pair.last, pair.first);
      if (link.providerJson != null ||
          link.rawSource.trimLeft().startsWith('{') ||
          !profile.rawSource.trimLeft().startsWith('{')) {
        continue;
      }
      final routing = Json.map(
        Json.map(Json.tryDecode(profile.rawSource))?['routing'],
      );
      if (Json.list(routing?['balancers'])?.isNotEmpty == true) {
        result[profile.stableKey] = link.stableKey;
      }
    }
    return result;
  }

  /// Дополнение сохранённых ссылок результатом проверки. Не повторяем запрос,
  /// не заменяем адрес подписки, ссылки, метаданные или уже имеющийся JSON.
  static MissingProfiles missingProfiles(
    List<ServerNodeRow> rows,
    SubscriptionResponse response,
  ) {
    if (response.parsed.failures.isNotEmpty ||
        response.additionalFormat == null) {
      return const MissingProfiles._({}, {});
    }
    final links = {
      for (final e in response.parsed.nodes)
        if (e.node is LinkNode) e.stableKey: e.node.rawSource,
    };
    final existing = rows.map((row) => row.stableKey).toSet();
    final names = <String, int>{};
    final candidates = _pairedProfiles(response.parsed.nodes);
    for (final row in rows) {
      names.update(row.name.trim(), (count) => count + 1, ifAbsent: () => 1);
    }
    final attach = <ServerNodeRow, String>{};
    final variants = <ServerNodeRow, NodeEntry>{};
    for (final row in rows) {
      if (row.providerJson != null || links[row.stableKey] != row.rawSource) {
        continue;
      }
      final raw = response.providerProfiles[row.stableKey];
      if (raw != null) {
        attach[row] = raw;
        continue;
      }
      final name = row.name.trim();
      final choice = candidates[row.stableKey];
      if (choice != null &&
          names[name] == 1 &&
          choice.node.name.trim() == name &&
          !existing.contains(choice.stableKey)) {
        variants[row] = choice;
      }
    }
    return MissingProfiles._(attach, variants);
  }

  Future<void> fillMissing(
    SubscriptionRow source,
    MissingProfiles profiles, {
    bool Function()? canRefresh,
    String? initialSelection,
  }) => _db.transaction(() async {
    if (profiles.isEmpty ||
        await _db.subscriptionsDao.byId(source.id) != source) {
      throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
    }
    if (profiles.variants.isNotEmpty) {
      final dao = _db.serverNodesDao;
      final current = await dao.bySubscription(source.id);
      final seen = current.map((n) => n.stableKey).toSet();
      final members = {for (final row in current) row.id: row};
      var index = current.fold<int>(-1, (i, row) => max(i, row.sortOrder));
      final selected = await _db.settingsDao.get(selectedNodeKey);
      final preferJson =
          await _db.settingsDao.get('vpn.useProfileRules') != 'off';
      for (final pair in profiles.variants.entries) {
        final row = members[pair.key.id];
        if (row == null ||
            row.rawSource != pair.key.rawSource ||
            row.providerJson != null ||
            row.name != pair.key.name ||
            !seen.add(pair.value.stableKey)) {
          throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
        }
        final variant = await dao.insert(
          NodeRows.toRow(
            pair.value,
            subscriptionId: source.id,
          ).copyWith(sortOrder: Value(++index)),
        );
        // Ранее этого варианта не было. Выбираем его для того же сервера,
        // если включён приоритет JSON и выбор не менялся во время запроса.
        if (preferJson &&
            pair.value.node.isSupported &&
            selected == row.id.toString() &&
            (canRefresh == null || initialSelection == selected)) {
          await _db.settingsDao.put(selectedNodeKey, variant.toString());
        }
      }
    }
    await _db.serverNodesDao.attachProfiles(source.id, profiles.attachments);
    await _db.settingsDao.put(_profileCheck(source.id), '1');
    if (canRefresh?.call() == false) {
      throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
    }
  });

  /// Старые подписки могли обновиться только что и ещё сутки не попасть
  /// в расписание. Один раз проверяем их без удаления или замены строк.
  Future<bool> _recoverProfiles(
    SubscriptionRow source,
    bool Function() idle,
  ) async {
    final id = source.id;
    final key = _profileCheck(id);
    if (await _db.settingsDao.get(key) != null || _refreshing.containsKey(id)) {
      return false;
    }
    final original = await _db.serverNodesDao.bySubscription(id);
    if (!original.any(
      (r) =>
          r.kind == NodeRows.kindServer &&
          r.providerJson == null &&
          !r.rawSource.trimLeft().startsWith('{'),
    )) {
      await _db.settingsDao.put(key, '1');
      return false;
    }
    final selected = await _db.settingsDao.get(selectedNodeKey);
    if (!idle()) return true;
    try {
      final response = await inspect(id);
      if (!idle()) return true;
      final missing = missingProfiles(original, response);
      if (missing.isNotEmpty) {
        await fillMissing(
          source,
          missing,
          canRefresh: idle,
          initialSelection: selected,
        );
        return true;
      }
    } on SubscriptionFailure catch (failure) {
      if (failure.code == SubscriptionFailureCode.cancelled) return true;
    }
    // Для недоступной панели следующие попытки идут по обычному расписанию.
    // Время ручного обновления не меняем.
    if (idle() && await _db.subscriptionsDao.byId(id) == source) {
      await _db.settingsDao.put(key, '1');
    }
    return true;
  }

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
        if (response.parsed.failures.isNotEmpty) {
          throw SubscriptionFailure(
            SubscriptionFailureCode.damagedRefresh,
            positions: response.parsed.failures.map((f) => f.position).toList(),
          );
        }
        final old = await _db.serverNodesDao.bySubscription(id);
        final entries = _matchVariants(response.parsed.entries, old);
        final incoming = entries.whereType<NodeEntry>();
        final links = incoming
            .where((e) => e.node is LinkNode)
            .map((e) => e.stableKey)
            .toSet();
        final nextProfiles = <String, String>{
          ...response.providerProfiles,
          for (final e in incoming)
            if (e.node is XrayJsonNode) e.stableKey: e.node.rawSource,
        };
        final paired = nextProfiles.isEmpty || links.isEmpty
            ? const <String, NodeEntry>{}
            : _pairedProfiles(incoming);
        // Первая автоматическая смена формата не должна уничтожить
        // единственный набор исходных ссылок. Если состав изменился,
        // предлагаем владельцу ручное обновление после проверки.
        if (canRefresh != null &&
            nextProfiles.isNotEmpty &&
            old.every(
              (row) =>
                  row.providerJson == null &&
                  !row.rawSource.trimLeft().startsWith('{'),
            )) {
          final sources = incoming.map((e) => e.node.rawSource).toSet();
          if (old.any(
            (row) =>
                row.kind == NodeRows.kindServer &&
                !sources.contains(row.rawSource),
          )) {
            throw const SubscriptionFailure(
              SubscriptionFailureCode.formatChange,
            );
          }
        }
        // 1.0.6 могла хранить комплект как самостоятельный профиль или
        // как JSON рядом со ссылкой. В обоих случаях бережём правила.
        bool routed(String raw) {
          final route = Json.map(Json.map(Json.tryDecode(raw))?['routing']);
          return Json.list(route?['rules'])?.isNotEmpty == true;
        }

        final oldGroups = _oldGroupLinks(old);
        for (final before in old) {
          final raw = before.providerJson ?? before.rawSource;
          if (!raw.trimLeft().startsWith('{')) continue;
          final link = oldGroups[before.stableKey] ?? before.stableKey;
          final next =
              nextProfiles[link] ??
              paired[link]?.node.rawSource ??
              nextProfiles[before.stableKey];
          if (nextProfiles.isEmpty ||
              (links.contains(link) && next == null) ||
              (next != null && routed(raw) && !routed(next))) {
            throw const SubscriptionFailure(
              SubscriptionFailureCode.missingProfile,
            );
          }
        }
        // Переносим выбор между JSON при ссылке и отдельной группой.
        // Явно выбранная обычная ссылка в паре остаётся обычной ссылкой.
        String? follow;
        if ((paired.isNotEmpty || oldGroups.isNotEmpty) &&
            await _db.settingsDao.get('vpn.useProfileRules') != 'off') {
          final selected = await _db.settingsDao.get(selectedNodeKey);
          final prior = old
              .where((n) => n.id.toString() == selected)
              .firstOrNull;
          if (prior != null) {
            final link = oldGroups[prior.stableKey] ?? prior.stableKey;
            final changed = paired[link];
            if (link != prior.stableKey &&
                response.providerProfiles.containsKey(link)) {
              follow = link;
            } else if ((prior.providerJson != null ||
                    link != prior.stableKey) &&
                changed != null &&
                changed.node.isSupported &&
                changed.stableKey != prior.stableKey &&
                !response.providerProfiles.containsKey(link)) {
              follow = changed.stableKey;
            }
          }
        }
        if (canRefresh?.call() == false) {
          throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
        }
        final result = await _apply(
          id,
          response,
          nameIsCustom: latest.nameIsCustom,
          entries: entries,
        );
        if (follow != null) {
          final updated = await _db.serverNodesDao.bySubscription(id);
          final replacement = updated
              .where((row) => row.stableKey == follow)
              .firstOrNull;
          if (replacement != null) {
            await _db.settingsDao.put(
              selectedNodeKey,
              replacement.id.toString(),
            );
          }
        }
        return result;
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
    bool recoverProfiles = false,
  }) async {
    final now = _clock();
    final done = <int>[];
    for (final row in await _db.subscriptionsDao.all()) {
      if (canRefresh?.call() == false) break;
      if (recoverProfiles &&
          canRefresh != null &&
          await _recoverProfiles(row, canRefresh)) {
        continue;
      }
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
      await _db.settingsDao.remove(_profileCheck(id));
      await _db.settingsDao.remove(ServerSort.forSubscription(id));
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

  // В 1.0.6 у профилей с одним главным выходом общий базовый ключ.
  // Вначале возвращаем точным совпадениям их прежние id, чтобы смена
  // порядка в ответе не переключила избранное на другую маршрутизацию.
  static List<SubscriptionEntry> _matchVariants(
    List<SubscriptionEntry> entries,
    List<ServerNodeRow> old,
  ) {
    if (!entries.any((e) => e.stableKey.startsWith('j1d:')) &&
        !old.any((e) => e.stableKey.startsWith('j1d:'))) {
      return entries;
    }
    final previous = <String, String>{};
    for (final row in old) {
      if (!row.rawSource.trimLeft().startsWith('{')) continue;
      final node = NodeRows.toNode(row);
      if (node is XrayJsonNode) {
        previous[StableKey.profileVariant(node)] = row.stableKey;
      }
    }
    final keys = <String, String>{};
    final otherKeys = <String, String>{};
    for (final e in entries.whereType<NodeEntry>()) {
      if (e.node case final XrayJsonNode node) {
        final key = StableKey.profileVariant(node);
        final exact = previous[key];
        if (exact != null) keys[e.stableKey] = exact;
        otherKeys[e.stableKey] = key;
      }
    }
    final reserved = keys.values.toSet();
    for (final item in otherKeys.entries) {
      if (reserved.contains(item.key) && !keys.containsKey(item.key)) {
        keys[item.key] = item.value;
      }
    }
    return [
      for (final e in entries)
        if (e is NodeEntry && keys.containsKey(e.stableKey))
          e.copyWith(stableKey: keys[e.stableKey]!)
        else
          e,
    ];
  }

  static String _manualKey(ServerNode node) => node is XrayJsonNode
      ? StableKey.profileVariant(node)
      : StableKey.of(node);

  static String _storedKey(ServerNodeRow row) {
    if (row.rawSource.trimLeft().startsWith('{')) {
      final node = NodeRows.toNode(row);
      if (node is XrayJsonNode) return _manualKey(node);
    }
    return row.stableKey;
  }

  /// Добавить серверы вручную (без подписки). Уже существующие — пропускаем.
  Future<List<int>> addManualNodes(List<ServerNode> nodes) async {
    final ids = <int>[];
    await _db.transaction(() async {
      final existing = await _db.serverNodesDao.bySubscription(null);
      final seen = existing.map(_storedKey).toSet();
      var order = existing.length;
      for (final node in nodes) {
        final key = _manualKey(node);
        if (!seen.add(key)) continue;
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
    List<SubscriptionEntry>? entries,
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
      for (final e in entries ?? response.parsed.entries)
        NodeRows.toRow(
          e,
        ).copyWith(providerJson: Value(response.providerProfiles[e.stableKey])),
    ]);
    await _clearSelectionIfIn(sync.removedIds);
    await _db.settingsDao.put(_profileCheck(id), '1');
    return RefreshResult(
      subscriptionId: id,
      sync: sync,
      metadata: m,
      viaLocalProxy: response.viaLocalProxy,
      skipped: response.parsed.failures.map((f) => f.position).toList(),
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

  Future<bool> editManualNode(int id, ServerNode node) => _db.transaction(
    () async {
      final old = await _db.serverNodesDao.byId(id);
      if (old == null || old.subscriptionId != null) return false;
      final key = _manualKey(node);
      final existing = await _db.serverNodesDao.bySubscription(null);
      if (existing.any((r) => r.id != id && _storedKey(r) == key)) return false;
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
    },
  );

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
