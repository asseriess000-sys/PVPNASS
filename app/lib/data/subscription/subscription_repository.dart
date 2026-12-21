import 'dart:math';

import 'package:dio/dio.dart' show CancelToken;
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/db/daos/server_nodes_dao.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/data/subscription/stable_key.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/subscription/update_schedule.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/subscription/subscription_metadata.dart';

part 'subscription_replacement.dart';

typedef _RequestPolicy = ({
  String? interval,
  String? startup,
  Duration? timeout,
});

typedef _RequestGuard = ({
  CancelToken cancel,
  Future<bool> Function()? allowed,
  Future<bool> Function(Set<int> stale)? invalidate,
});

Future<bool> _valid(_RequestGuard? guard) async =>
    guard == null ||
    !guard.cancel.isCancelled &&
        await guard.allowed?.call() != false &&
        !guard.cancel.isCancelled;

enum ProviderMove { first, up, down, last }

enum FallbackMode { unavailable, automatic, provider, manual, disabled }

typedef FallbackStatus = ({String? domain, FallbackMode mode});

/// Итог обновления подписки.
class RefreshResult {
  const RefreshResult({
    required this.subscriptionId,
    required this.sync,
    required this.metadata,
    required this.viaLocalProxy,
    this.viaFallback = false,
    this.skipped = const [],
  });

  final int subscriptionId;
  final NodeSyncResult sync;
  final SubscriptionMetadata metadata;
  final bool viaLocalProxy;
  final bool viaFallback;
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
    this.onRefreshed,
    this.invalidateProfile,
    DateTime Function()? clock,
    Random? random,
  }) : _clock = clock ?? DateTime.now,
       _random = random ?? Random.secure();

  final AppDatabase _db;
  final SecureStore _secrets;
  final SubscriptionClient _client;
  final void Function(int)? onRefreshed;
  final Future<void> Function()? invalidateProfile;
  final DateTime Function() _clock;
  final Random _random;
  final _refreshing = <int, Future<RefreshResult>>{};
  final _inspecting = <int>{};
  final _replacing = <int, SubscriptionAddressChange>{};
  final _automatic = <CancelToken>{};
  final _adding = <String, Future<RefreshResult>>{};

  /// Ключ настройки «выбранный сервер» (id строки server_nodes).
  static const selectedNodeKey = 'vpn.selectedNodeId';
  static String _profileCheck(int id) => 'subs.jsonChecked.$id';

  // Нужны лишь настройки запросов. Изображения и длинные списки правил
  // в эту выборку не попадают даже при большом числе подписок.
  Future<Map<String, String>> _requestFields(List<String> keys) async {
    final rows = await (_db.select(
      _db.appSettings,
    )..where((item) => item.key.isIn(keys))).get();
    return {for (final row in rows) row.key: row.value};
  }

  Future<_RequestPolicy> _policy(int id) async {
    final settings = await _requestFields([
      'subs.interval',
      'subs.startup',
      'subs.timeout',
      ProviderOptions.key(id),
    ]);
    final options = ProviderOptions.effective(settings, id);
    return (
      interval: options['subs.interval'],
      startup: options['subs.startup'],
      timeout: ProviderOptions.timeout(options, null),
    );
  }

  /// Добавить подписку: сначала скачиваем — если ссылка нерабочая, в базу
  /// ничего не попадает (бросается [SubscriptionFailure]). Та же ссылка
  /// повторно → обновляем существующую, а не создаём дубликат.
  Future<RefreshResult> add(String url, {String? name}) {
    final key = _normalizeUrl(url);
    if (_replacing.values.any((item) => item._normalized == key)) {
      return Future.error(
        const SubscriptionFailure(SubscriptionFailureCode.cancelled),
      );
    }
    return _adding.putIfAbsent(
      key,
      () => _add(url.trim(), name).whenComplete(() {
        _adding.remove(key)?.ignore();
      }),
    );
  }

  Future<RefreshResult> _add(String normalized, String? name) async {
    final existing = await findByUrl(normalized);
    final preferences = await _requestFields(const [
      'subs.allowDuplicates',
      'subs.hwid',
      'subs.agent',
      'subs.timeout',
    ]);
    if (existing != null && preferences['subs.allowDuplicates'] != 'on') {
      return await refresh(existing);
    }

    final hwid = preferences['subs.hwid'] != 'off';
    final agent = preferences['subs.agent']?.trim();
    final override = agent != null && agent.isNotEmpty && validAgent(agent)
        ? agent
        : null;
    final response = await _client
        .withTimeout(ProviderOptions.timeout(preferences, null))
        .fetch(normalized, sendHwid: hwid, userAgentOverride: override);
    final secretKey = SecretKeys.subscriptionUrl(_randomId());
    final fallbackKey = FallbackUrl.key(secretKey);
    final extrasKey = ProviderExtras.key(secretKey);
    final extras = response.extras.encode();
    final next = _nextFallback(
      null,
      response,
      imported: FallbackUrl.fromFragment(normalized),
    );
    await _secrets.write(secretKey, FallbackUrl.primary(normalized));
    try {
      if (next != null) await _secrets.write(fallbackKey, next);
      if (extras != null) await _secrets.write(extrasKey, extras);
      return await _db.transaction(() async {
        final custom = FallbackUrl.label(name);
        final id = await _db.subscriptionsDao.insert(
          SubscriptionsCompanion.insert(
            name:
                (custom == null || custom.isEmpty
                    ? response.metadata.displayTitle
                    : custom) ??
                Uri.parse(normalized).host,
            nameIsCustom: Value(custom != null && custom.isNotEmpty),
            urlSecretKey: secretKey,
            hwidEnabled: Value(hwid),
            userAgentOverride: Value(override),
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
      if (next != null) await _secrets.delete(fallbackKey);
      if (extras != null) await _secrets.delete(extrasKey);
      await _secrets.delete(secretKey);
      rethrow;
    }
  }

  /// Обновить одну подписку. Ошибка записывается в строку (код + время
  /// попытки) и пробрасывается дальше — UI покажет её понятным текстом.
  Future<RefreshResult> refresh(int id) => _sharedRefresh(id, null);

  /// Команды обслуживания относятся к конкретному показанному источнику.
  /// До запроса и перед применением снова проверяем разрешение и расписание.
  /// В системной задаче нет события для запуска пинга в интерфейсе.
  Future<bool> refreshManaged(
    SubscriptionRow source, {
    required bool scheduled,
    required CancelToken cancel,
    required bool Function() idle,
    Future<bool> Function()? allowed,
    Future<bool> Function(Set<int> stale)? invalidate,
  }) async {
    bool active() => !cancel.isCancelled && idle();
    if (!active()) return false;
    final id = source.id;
    final policy = await _policy(id);
    final row = await _db.subscriptionsDao.byId(id);
    if (row == null ||
        row.urlSecretKey != source.urlSecretKey ||
        row.lastUpdatedAt != source.lastUpdatedAt ||
        row.lastAttemptAt != source.lastAttemptAt ||
        scheduled &&
            (policy.interval == 'off' ||
                !UpdateSchedule.isDue(
                  row,
                  _clock(),
                  userOverride: ProviderOptions.interval(policy.interval),
                )) ||
        !active() ||
        _refreshing.containsKey(id) ||
        _replacing.containsKey(id)) {
      return false;
    }
    await _sharedRefresh(
      id,
      active,
      expected: policy,
      guard: (cancel: cancel, allowed: allowed, invalidate: invalidate),
      notify: !scheduled,
    );
    return true;
  }

  /// Не прерываем запрос, который пользователь начал вручную.
  void cancelAutomatic() {
    for (final token in _automatic.toList()) {
      if (!token.isCancelled) token.cancel();
    }
  }

  /// Запрашиваем те же форматы, что при обновлении. Без записи даже
  /// времени попытки — просмотр не должен менять расписание и выбор.
  Future<SubscriptionResponse> inspect(int id) => _inspect(id);

  Future<SubscriptionResponse> _inspect(
    int id, {
    _RequestPolicy? expected,
    bool Function()? idle,
    _RequestGuard? guard,
  }) async {
    if (_replacing.containsKey(id) || !_inspecting.add(id)) {
      throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
    }
    try {
      final row = await _db.subscriptionsDao.byId(id);
      final url = row == null ? null : await _secrets.read(row.urlSecretKey);
      if (row == null || url == null) {
        throw const SubscriptionFailure(SubscriptionFailureCode.invalidUrl);
      }
      final policy = await _policy(id);
      if (idle?.call() == false || expected != null && expected != policy) {
        throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
      }
      final stored = await _secrets.read(FallbackUrl.key(row.urlSecretKey));
      return await _request(row, url, stored, policy, idle, guard);
    } finally {
      _inspecting.remove(id);
    }
  }

  static String? _nextFallback(
    String? stored,
    SubscriptionResponse response, {
    Uri? imported,
  }) {
    // Ручное решение имеет приоритет. Запасной сервер не может назначить
    // следующий адрес. Основная панель вправе отозвать свой параметр.
    if (stored == FallbackUrl.disabled || FallbackUrl.isManual(stored)) {
      return stored;
    }
    if (response.viaFallback && stored != null) return stored;
    if (response.fallback case final address?) {
      return FallbackUrl.provider(address);
    }
    if (FallbackUrl.isImported(stored)) return stored;
    return imported == null ? null : FallbackUrl.imported(imported);
  }

  Future<SubscriptionResponse> _request(
    SubscriptionRow row,
    String url,
    String? stored,
    _RequestPolicy policy,
    bool Function()? idle,
    _RequestGuard? guard,
  ) => _client
      .withTimeout(policy.timeout)
      .fetch(
        FallbackUrl.primary(url),
        cancelToken: guard?.cancel,
        sendHwid: row.hwidEnabled,
        userAgentOverride: row.userAgentOverride,
        fallbackUrl: FallbackUrl.active(url, stored)?.toString(),
        mayFallback: () async {
          // Пока шли обычные попытки, человек мог удалить адрес, сменить
          // настройку HWID или отозвать разрешение на фоновое обновление.
          final latest = await _db.subscriptionsDao.byId(row.id);
          return latest != null &&
              latest.urlSecretKey == row.urlSecretKey &&
              latest.hwidEnabled == row.hwidEnabled &&
              latest.userAgentOverride == row.userAgentOverride &&
              await _policy(row.id) == policy &&
              await _secrets.read(row.urlSecretKey) == url &&
              await _secrets.read(FallbackUrl.key(row.urlSecretKey)) ==
                  stored &&
              idle?.call() != false &&
              await _valid(guard);
        },
      );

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
    _RequestPolicy policy,
    _RequestGuard guard,
  ) async {
    final id = source.id;
    final key = _profileCheck(id);
    if (await _db.settingsDao.get(key) != null ||
        _refreshing.containsKey(id) ||
        _replacing.containsKey(id)) {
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
    if (!idle() || guard.cancel.isCancelled || await _policy(id) != policy) {
      return true;
    }
    try {
      final response = await _inspect(
        id,
        expected: policy,
        idle: idle,
        guard: guard,
      );
      if (!idle() || guard.cancel.isCancelled || await _policy(id) != policy) {
        return true;
      }
      final missing = missingProfiles(original, response);
      if (missing.isNotEmpty) {
        await _db.transaction(() async {
          if (!idle() ||
              guard.cancel.isCancelled ||
              await _policy(id) != policy) {
            return;
          }
          await fillMissing(
            source,
            missing,
            canRefresh: () => !guard.cancel.isCancelled && idle(),
            initialSelection: selected,
          );
        });
        return true;
      }
    } on SubscriptionFailure catch (failure) {
      if (failure.code == SubscriptionFailureCode.cancelled) return true;
    }
    // Для недоступной панели следующие попытки идут по обычному расписанию.
    // Время ручного обновления не меняем.
    if (!guard.cancel.isCancelled &&
        idle() &&
        await _policy(id) == policy &&
        await _db.subscriptionsDao.byId(id) == source) {
      await _db.settingsDao.put(key, '1');
    }
    return true;
  }

  static bool validAgent(String value) =>
      RegExp(r'^[ -~]{1,256}$').hasMatch(value);

  Future<RefreshResult> _sharedRefresh(
    int id,
    bool Function()? canRefresh, {
    _RequestPolicy? expected,
    _RequestGuard? guard,
    bool notify = true,
  }) {
    if (_replacing.containsKey(id)) {
      return Future.error(
        const SubscriptionFailure(SubscriptionFailureCode.cancelled),
      );
    }
    return _refreshing.putIfAbsent(
      id,
      () => _refresh(id, canRefresh, expected, guard)
          .then((result) {
            if (notify) onRefreshed?.call(id);
            return result;
          })
          .whenComplete(() {
            _refreshing.remove(id)?.ignore();
          }),
    );
  }

  // Обычное обновление и замена адреса проходят одну и ту же проверку
  // сохранности исходных JSON и выбора между вариантами одного сервера.
  Future<_PreparedSubscription> _prepareSubscription(
    int id,
    SubscriptionResponse response, {
    required bool automatic,
  }) async {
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
    if (automatic &&
        nextProfiles.isNotEmpty &&
        old.every(
          (row) =>
              row.providerJson == null &&
              !row.rawSource.trimLeft().startsWith('{'),
        )) {
      final sources = incoming.map((e) => e.node.rawSource).toSet();
      if (old.any(
        (row) =>
            row.kind == NodeRows.kindServer && !sources.contains(row.rawSource),
      )) {
        throw const SubscriptionFailure(SubscriptionFailureCode.formatChange);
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
        throw const SubscriptionFailure(SubscriptionFailureCode.missingProfile);
      }
    }
    // Переносим выбор между JSON при ссылке и отдельной группой.
    // Явно выбранная обычная ссылка в паре остаётся обычной ссылкой.
    String? follow;
    if ((paired.isNotEmpty || oldGroups.isNotEmpty) &&
        await _db.settingsDao.get('vpn.useProfileRules') != 'off') {
      final selected = await _db.settingsDao.get(selectedNodeKey);
      final prior = old.where((n) => n.id.toString() == selected).firstOrNull;
      if (prior != null) {
        final link = oldGroups[prior.stableKey] ?? prior.stableKey;
        final changed = paired[link];
        if (link != prior.stableKey &&
            response.providerProfiles.containsKey(link)) {
          follow = link;
        } else if ((prior.providerJson != null || link != prior.stableKey) &&
            changed != null &&
            changed.node.isSupported &&
            changed.stableKey != prior.stableKey &&
            !response.providerProfiles.containsKey(link)) {
          follow = changed.stableKey;
        }
      }
    }
    return (old: old, entries: entries, follow: follow);
  }

  Future<RefreshResult> _commitSubscription(
    SubscriptionRow latest,
    SubscriptionResponse response,
    _PreparedSubscription prepared,
  ) async {
    final id = latest.id;
    final follow = prepared.follow;
    final result = await _apply(
      id,
      response,
      nameIsCustom: latest.nameIsCustom,
      entries: prepared.entries,
    );
    if (follow != null) {
      final updated = await _db.serverNodesDao.bySubscription(id);
      final replacement = updated
          .where((row) => row.stableKey == follow)
          .firstOrNull;
      if (replacement != null) {
        await _db.settingsDao.put(selectedNodeKey, replacement.id.toString());
      }
    }
    return result;
  }

  Future<RefreshResult> _refresh(
    int id,
    bool Function()? canRefresh,
    _RequestPolicy? expected,
    _RequestGuard? guard,
  ) async {
    final row = await _db.subscriptionsDao.byId(id);
    if (row == null) {
      if (canRefresh != null || expected != null) {
        throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
      }
      throw StateError('подписка $id не найдена');
    }
    final url = await _secrets.read(row.urlSecretKey);
    final policy = await _policy(id);
    if (canRefresh?.call() == false || expected != null && expected != policy) {
      throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
    }
    try {
      if (url == null) {
        throw const SubscriptionFailure(SubscriptionFailureCode.invalidUrl);
      }
      final fallbackKey = FallbackUrl.key(row.urlSecretKey);
      final stored = await _secrets.read(fallbackKey);
      if (!await _valid(guard) || canRefresh?.call() == false) {
        throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
      }
      final response = await _request(
        row,
        url,
        stored,
        policy,
        canRefresh,
        guard,
      );
      return await _db.transaction(() async {
        // Пока загружался ответ, владелец мог изменить имя или удалить запись.
        final latest = await _db.subscriptionsDao.byId(id);
        if (latest == null ||
            latest.urlSecretKey != row.urlSecretKey ||
            latest.lastUpdatedAt != row.lastUpdatedAt ||
            latest.lastAttemptAt != row.lastAttemptAt ||
            await _secrets.read(fallbackKey) != stored ||
            expected != null && await _policy(id) != expected ||
            latest.hwidEnabled != row.hwidEnabled ||
            latest.userAgentOverride != row.userAgentOverride) {
          throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
        }
        final prepared = await _prepareSubscription(
          id,
          response,
          automatic: canRefresh != null,
        );
        if (!await _valid(guard) || canRefresh?.call() == false) {
          throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
        }
        final result = await _commitSubscription(latest, response, prepared);
        final old = prepared.old;
        if (guard?.invalidate case final invalidate?) {
          // При закрытом окне обычный наблюдатель за узлами не работает.
          // Удаляем кэш шторки только при смене использованного профиля.
          final stale = <int>{
            ...result.sync.removedIds,
            ...result.sync.changedIds,
            for (final node in old)
              if (node.providerJson !=
                  response.providerProfiles[node.stableKey])
                node.id,
          };
          if (stale.isNotEmpty && !await invalidate(stale)) {
            throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
          }
        }
        if (!await _valid(guard) || canRefresh?.call() == false) {
          throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
        }
        await _saveProviderData(latest, response, stored, canRefresh, guard);
        return result;
      });
    } on SubscriptionFailure catch (f) {
      if (f.code != SubscriptionFailureCode.cancelled) {
        await _db.transaction(() async {
          final latest = await _db.subscriptionsDao.byId(id);
          if (latest == null ||
              latest.urlSecretKey != row.urlSecretKey ||
              latest.lastUpdatedAt != row.lastUpdatedAt ||
              latest.lastAttemptAt != row.lastAttemptAt ||
              expected != null && await _policy(id) != expected ||
              !await _valid(guard) ||
              canRefresh?.call() == false) {
            throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
          }
          await _markFailed(id, f.code);
        });
      }
      rethrow;
    }
  }

  /// SQLite откатывает изменения в базе, но не операции Android Keystore
  /// или DPAPI. При отмене во время записи возвращаем прежние значения до
  /// выхода из транзакции. Основной адрес подписки здесь не перезаписываем.
  Future<void> _saveProviderData(
    SubscriptionRow row,
    SubscriptionResponse response,
    String? stored,
    bool Function()? canRefresh,
    _RequestGuard? guard,
  ) async {
    final previous = <String, String?>{};
    Future<void> replace(String key, String? value) async {
      if (value == null) {
        await _secrets.delete(key);
      } else {
        await _secrets.write(key, value);
      }
    }

    try {
      final next = _nextFallback(stored, response);
      if (next != stored) {
        final key = FallbackUrl.key(row.urlSecretKey);
        previous[key] = stored;
        await replace(key, next);
      }
      if (!response.viaFallback) {
        final extras = response.extras.encode();
        if (extras != null || row.routingHint != null) {
          final key = ProviderExtras.key(row.urlSecretKey);
          final before = await _secrets.read(key);
          if (before != extras) {
            previous[key] = before;
            await replace(key, extras);
          }
        }
      }
      if (previous.isNotEmpty &&
          (!await _valid(guard) || canRefresh?.call() == false)) {
        throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
      }
    } on Object {
      var restored = true;
      for (final item in previous.entries) {
        try {
          await replace(item.key, item.value);
        } on Object {
          restored = false;
        }
      }
      if (!restored) throw StateError('secure storage unavailable');
      rethrow;
    }
  }

  /// Запрос при старте принудителен лишь для выбравших его источников.
  /// Для остальных сразу проверяем расписание, не ждём следующего таймера.
  Future<List<int>> refreshOnStart(bool Function() idle) async {
    if (!idle()) return [];
    final key = _db.appSettings.key;
    final flags =
        await (_db.selectOnly(_db.appSettings)
              ..addColumns([key])
              ..where(key.equals('subs.startup') | key.like('subs.provider.%')))
            .get();
    // У старых вызывающих сторон запуск уже был явной командой обновить
    // все подписки. Как только выбор сохранён, учитываем его для каждой.
    final legacy = !flags.any((item) {
      final name = item.read(key)!;
      return name == 'subs.startup' || ProviderOptions.idFor(name) != null;
    });
    return await _scheduled(
      canRefresh: idle,
      recoverProfiles: true,
      startup: true,
      legacy: legacy,
    );
  }

  /// Обновить все подписки, у которых подошло время. Возвращает id
  /// успешно обновлённых; ошибки уже записаны в строки подписок.
  Future<List<int>> refreshDue({
    Duration? userInterval,
    bool Function()? canRefresh,
    bool recoverProfiles = false,
  }) => _scheduled(
    userInterval: userInterval,
    canRefresh: canRefresh,
    recoverProfiles: recoverProfiles,
  );

  Future<List<int>> _scheduled({
    Duration? userInterval,
    bool Function()? canRefresh,
    bool recoverProfiles = false,
    bool startup = false,
    bool legacy = false,
  }) {
    final token = CancelToken();
    _automatic.add(token);
    return _runScheduled(
      userInterval: userInterval,
      canRefresh: canRefresh,
      recoverProfiles: recoverProfiles,
      startup: startup,
      legacy: legacy,
      guard: (cancel: token, allowed: null, invalidate: null),
    ).whenComplete(() => _automatic.remove(token));
  }

  Future<List<int>> _runScheduled({
    required Duration? userInterval,
    required bool Function()? canRefresh,
    required bool recoverProfiles,
    required bool startup,
    required bool legacy,
    required _RequestGuard guard,
  }) async {
    final now = _clock();
    final done = <int>[];
    for (final row in await _db.subscriptionsDao.all()) {
      if (guard.cancel.isCancelled || canRefresh?.call() == false) break;
      if (_replacing.containsKey(row.id)) continue;
      final policy = await _policy(row.id);
      if (policy.interval == 'off') continue;
      final force =
          startup &&
          (policy.startup == 'on' || policy.startup == null && legacy);
      final interval = policy.interval == null
          ? userInterval
          : ProviderOptions.interval(policy.interval);
      if (!force &&
          recoverProfiles &&
          canRefresh != null &&
          await _recoverProfiles(row, canRefresh, policy, guard)) {
        continue;
      }
      if (!force && !UpdateSchedule.isDue(row, now, userOverride: interval)) {
        continue;
      }
      try {
        final current = await _db.subscriptionsDao.byId(row.id);
        if (current == null ||
            !force &&
                !UpdateSchedule.isDue(current, now, userOverride: interval)) {
          continue;
        }
        await _sharedRefresh(
          row.id,
          canRefresh,
          expected: policy,
          guard: guard,
        );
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

  /// Нумерацию меняем только в таблице подписок. Идентификаторы серверов,
  /// выбранный узел, личные отметки и порядок внутри каждой группы прежние.
  Future<bool> move(SubscriptionRow source, ProviderMove operation) =>
      _db.transaction(() async {
        final rows = await _db.subscriptionsDao.all();
        final index = rows.indexWhere(
          (s) => s.id == source.id && s.urlSecretKey == source.urlSecretKey,
        );
        if (index < 0) return false;
        final next = switch (operation) {
          ProviderMove.first => 0,
          ProviderMove.up => max(0, index - 1),
          ProviderMove.down => min(rows.length - 1, index + 1),
          ProviderMove.last => rows.length - 1,
        };
        if (index == next) return true;
        final ordered = [...rows];
        ordered.insert(next, ordered.removeAt(index));
        await _db.batch((batch) {
          for (final (rank, row) in ordered.indexed) {
            if (rank == row.sortOrder) continue;
            batch.update(
              _db.subscriptions,
              SubscriptionsCompanion(sortOrder: Value(rank)),
              where: (s) => s.id.equals(row.id),
            );
          }
        });
        return true;
      });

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
      final nodes =
          await (_db.selectOnly(_db.serverNodes)
                ..addColumns([_db.serverNodes.id])
                ..where(_db.serverNodes.subscriptionId.equals(id)))
              .get();
      await _db.subscriptionsDao.remove(id);
      await _db.settingsDao.remove(_profileCheck(id));
      await _db.settingsDao.remove(ProviderOptions.key(id));
      await _db.settingsDao.remove(SubscriptionHeaders.filterKey(id));
      await _db.settingsDao.remove(SubscriptionHeaders.hideUrlKey(id));
      await _db.settingsDao.remove(SubscriptionHeaders.hideCheckKey(id));
      await _db.settingsDao.remove(SubscriptionHeaders.expiryKey(id));
      await _db.settingsDao.remove(ServerSort.recommendation(id));
      await _db.settingsDao.remove(ProviderOptions.detachedKey(id));
      await _checkTargets({
        for (final row in nodes) row.read(_db.serverNodes.id)!,
      });
      await _db.settingsDao.remove(ServerSort.forSubscription(id));
    });
    await Future.wait([
      _secrets.delete(ProviderExtras.key(row.urlSecretKey)),
      _secrets.delete(FallbackUrl.key(row.urlSecretKey)),
      _secrets.delete(row.urlSecretKey),
    ]);
  }

  Future<bool> addressHidden(int id) async =>
      await _db.settingsDao.get(SubscriptionHeaders.hideUrlKey(id)) == 'on';

  /// Запрашивается только после нажатия кнопки в карточке. Чтения URL
  /// подписки нет. За время ожидания хранилища запись могли заменить.
  Future<ProviderExtras?> providerExtras(SubscriptionRow source) async {
    final actions = ProviderExtras.actions(source.routingHint);
    if (!actions.routing && !actions.info) return null;
    Future<bool> current() async {
      final row = await _db.subscriptionsDao.byId(source.id);
      return row != null &&
          row.urlSecretKey == source.urlSecretKey &&
          row.lastUpdatedAt == source.lastUpdatedAt &&
          row.routingHint == source.routingHint;
    }

    if (!await current()) return null;
    final encoded = await _secrets.read(
      ProviderExtras.key(source.urlSecretKey),
    );
    if (!await current()) return null;
    return ProviderExtras.restore(encoded, source.routingHint);
  }

  /// URL подписки (с токеном!) — только после явного выбора действия.
  /// Дополнительное подтверждение относится к одной передаче.
  Future<String?> urlOf(
    int id, {
    String? expectedKey,
    bool disclosureConfirmed = false,
  }) async {
    final row = await _db.subscriptionsDao.byId(id);
    if (row == null ||
        expectedKey != null && row.urlSecretKey != expectedKey ||
        !disclosureConfirmed && await addressHidden(id)) {
      return null;
    }
    final link = await _secrets.read(row.urlSecretKey);
    if ((await _db.subscriptionsDao.byId(id))?.urlSecretKey !=
            row.urlSecretKey ||
        !disclosureConfirmed && await addressHidden(id)) {
      return null;
    }
    return link == null ? null : FallbackUrl.primary(link);
  }

  /// На экран отдаём только домен и источник. Полный адрес не возвращаем
  /// даже при ручном редактировании, для замены вводят новую ссылку.
  Future<FallbackStatus> fallbackStatus(SubscriptionRow row) async {
    final url = await _currentUrl(row);
    final stored = await _secrets.read(FallbackUrl.key(row.urlSecretKey));
    final domain = FallbackUrl.domain(url);
    final mode = domain == null
        ? FallbackMode.unavailable
        : stored == FallbackUrl.disabled
        ? FallbackMode.disabled
        : FallbackUrl.active(url, stored) == null
        ? FallbackMode.automatic
        : FallbackUrl.isManual(stored)
        ? FallbackMode.manual
        : FallbackMode.provider;
    return (domain: domain, mode: mode);
  }

  Future<String> _currentUrl(SubscriptionRow expected) async {
    final current = await _db.subscriptionsDao.byId(expected.id);
    if (current?.urlSecretKey != expected.urlSecretKey) {
      throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
    }
    final url = await _secrets.read(expected.urlSecretKey);
    if (url == null) {
      throw const SubscriptionFailure(SubscriptionFailureCode.invalidUrl);
    }
    return url;
  }

  /// Без адреса возвращаем автоматический режим со следующего обновления.
  Future<void> setFallback(
    SubscriptionRow row, {
    String? address,
    bool disable = false,
  }) => _db.transaction(() async {
    final url = await _currentUrl(row);
    final key = FallbackUrl.key(row.urlSecretKey);
    final next = FallbackUrl.resolve(url, address?.trim());
    if (address != null && (next == null || disable)) {
      throw const SubscriptionFailure(SubscriptionFailureCode.invalidUrl);
    }
    final clean = FallbackUrl.primary(url);
    if (clean != url) await _secrets.write(row.urlSecretKey, clean);
    if (disable) {
      await _secrets.write(key, FallbackUrl.disabled);
    } else if (next != null) {
      await _secrets.write(key, FallbackUrl.manual(next));
    } else {
      await _secrets.delete(key);
    }
  });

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
        routingHint: response.viaFallback
            ? const Value.absent()
            : Value(response.extras.hint),
      ),
    );
    final sync = await _db.serverNodesDao.syncSubscription(id, [
      for (final e in entries ?? response.parsed.entries)
        NodeRows.toRow(
          e,
        ).copyWith(providerJson: Value(response.providerProfiles[e.stableKey])),
    ]);
    await _checkTargets({...sync.removedIds, ...sync.changedIds});
    await _clearSelectionIfIn(sync.removedIds);
    final filterKey = SubscriptionHeaders.filterKey(id);
    if (response.filterDisabled) {
      await _db.settingsDao.put(filterKey, 'on');
    } else {
      await _db.settingsDao.remove(filterKey);
    }
    // Временный ответ с другого пути не может снять ранее запрошенное
    // скрытие. Обычный успешный ответ без флага возвращает штатный режим.
    for (final (key, hidden) in [
      (SubscriptionHeaders.hideUrlKey(id), response.hideUrl),
      (SubscriptionHeaders.hideCheckKey(id), response.hideCheck),
    ]) {
      if (hidden) {
        await _db.settingsDao.put(key, 'on');
      } else if (!response.viaFallback) {
        await _db.settingsDao.remove(key);
      }
    }
    if (!response.viaFallback) {
      for (final (key, value) in [
        (ServerSort.recommendation(id), response.extras.recommended?.value),
        (
          SubscriptionHeaders.expiryKey(id),
          m.traffic?.expiresAt == null ? null : response.extras.expiryNotice,
        ),
      ]) {
        if (value == null) {
          await _db.settingsDao.remove(key);
        } else {
          await _db.settingsDao.put(key, value);
        }
      }
    }
    await _db.settingsDao.put(_profileCheck(id), '1');
    return RefreshResult(
      subscriptionId: id,
      sync: sync,
      metadata: m,
      viaLocalProxy: response.viaLocalProxy,
      viaFallback: response.viaFallback,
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

  Future<void> _checkTargets(Set<int> ids) => ProviderRoutes.targetsChanged(
    _db,
    ids,
    invalidateProfile: invalidateProfile,
  );

  Future<void> removeNode(int id) => _db.transaction(() async {
    await _db.serverNodesDao.remove(id);
    await _checkTargets({id});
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
      if (old.rawSource != node.rawSource) await _checkTargets({id});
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
