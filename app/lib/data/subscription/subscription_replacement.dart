part of 'subscription_repository.dart';

typedef _PreparedSubscription = ({
  List<ServerNodeRow> old,
  List<ServerNodeRow> matched,
  Map<String, String> renamedKeys,
  List<SubscriptionEntry> entries,
  String? follow,
  Set<int> superseded,
});

enum AddressChangeIssue implements Exception {
  invalid,
  duplicate,
  same,
  busy,
  stale,
  active,
  cleanup,
}

/// Только счётчики и признаки потерь. Здесь нет имён серверов, адресов,
/// исходных конфигураций и других данных, которые нельзя показывать в окне.
typedef AddressChangeSummary = ({
  int kept,
  int added,
  int removed,
  int changed,
  int favoritesLost,
  int profiles,
  int paused,
  bool selectionLost,
  bool fallbackRemoved,
  bool fallbackAdded,
});

extension SubscriptionReplacement on SubscriptionRepository {
  /// Запись и новый URL резервируем до закрытия подтверждения. Проверку
  /// чужого дубликата повторяем в транзакции непосредственно перед заменой.
  SubscriptionAddressChange startAddressChange(
    SubscriptionRow source,
    String address, {
    required bool Function() idle,
  }) {
    if (!idle()) throw AddressChangeIssue.active;
    if (SubscriptionAddressChange.destination(address) == null) {
      throw AddressChangeIssue.invalid;
    }
    final key = SubscriptionRepository._normalizeUrl(address);
    if (_replacing.containsKey(source.id) ||
        _refreshing.containsKey(source.id) ||
        _inspecting.contains(source.id) ||
        _adding.containsKey(key) ||
        _replacing.values.any((item) => item._normalized == key)) {
      throw AddressChangeIssue.busy;
    }
    return _replacing[source.id] = SubscriptionAddressChange._(
      this,
      source,
      address.trim(),
      key,
      idle,
    );
  }
}

/// Результат проверки привязан к этой записи и этому адресу. Применяется
/// тот же ответ, без второго запроса после подтверждения пользователем.
final class SubscriptionAddressChange {
  SubscriptionAddressChange._(
    this._repo,
    this._source,
    this._address,
    this._normalized,
    this._idle,
  );
  final SubscriptionRepository _repo;
  final SubscriptionRow _source;
  final String _address;
  final String _normalized;
  final bool Function() _idle;
  final _cancel = CancelToken();
  bool _checking = false;
  bool _saving = false;
  String? _original;
  String? _fallback;
  String? _selected;
  String? _priority;
  _RequestPolicy? _options;
  SubscriptionResponse? _response;
  _PreparedSubscription? _prepared;
  Set<int> _targets = {};
  Map<int, String> _paused = {};

  static String? destination(String address) {
    final text = address.trim();
    if (text.isEmpty ||
        text.length > 8192 ||
        text.contains('#') ||
        text.contains(RegExp(r'[^\x21-\x7e]'))) {
      return null;
    }
    final host = FallbackUrl.domain(text);
    if (host == null ||
        host.isEmpty ||
        !RegExp(r'^[a-zA-Z0-9.:\[\]-]+$').hasMatch(host)) {
      return null;
    }
    final name = Uri.parse(text).host;
    if (!name.contains(':') &&
        (name.length > 253 ||
            !name
                .split('.')
                .every(
                  RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$').hasMatch,
                ))) {
      return null;
    }
    return host;
  }

  AppDatabase get _db => _repo._db;
  SecureStore get _secrets => _repo._secrets;

  void cancel() {
    if (!_cancel.isCancelled) _cancel.cancel();
    if (_saving) return;
    if (_repo._replacing[_source.id] == this) {
      _repo._replacing.remove(_source.id);
    }
    _response = null;
    _prepared = null;
    _original = null;
    _fallback = null;
  }

  void _active() {
    if (!_idle()) throw AddressChangeIssue.active;
    if (_cancel.isCancelled || _repo._replacing[_source.id] != this) {
      throw AddressChangeIssue.stale;
    }
  }

  Future<void> _unique() async {
    final existing = await _repo.findByUrl(_address);
    if (existing == _source.id) throw AddressChangeIssue.same;
    if (existing != null) throw AddressChangeIssue.duplicate;
  }

  Future<void> _current() async {
    _active();
    if (await _db.subscriptionsDao.byId(_source.id) != _source ||
        await _secrets.read(_source.urlSecretKey) != _original ||
        await _secrets.read(FallbackUrl.key(_source.urlSecretKey)) !=
            _fallback ||
        await _repo._policy(_source.id) != _options) {
      throw AddressChangeIssue.stale;
    }
    _active();
  }

  Future<AddressChangeSummary> check() async {
    if (_checking || _saving || _prepared != null) {
      throw AddressChangeIssue.busy;
    }
    _checking = true;
    try {
      _active();
      await _unique();
      _original = await _secrets.read(_source.urlSecretKey);
      _fallback = await _secrets.read(FallbackUrl.key(_source.urlSecretKey));
      final policy = _options = await _repo._policy(_source.id);
      if (_original == null) throw AddressChangeIssue.stale;
      await _current();
      final response = await _repo._client
          .withTimeout(policy.timeout, addressCheck: true)
          .fetch(
            _address,
            sendHwid: _source.hwidEnabled,
            userAgentOverride: _source.userAgentOverride,
            cancelToken: _cancel,
          );
      _active();
      if (response.viaFallback ||
          response.redirected ||
          response.viaLocalProxy) {
        throw AddressChangeIssue.invalid;
      }
      if (!response.parsed.nodes.any((entry) => entry.node.isSupported)) {
        throw const SubscriptionFailure(SubscriptionFailureCode.noServers);
      }
      return await _db.transaction(() async {
        await _current();
        final prepared = await _repo._prepareSubscription(
          _source.id,
          response,
          automatic: false,
        );
        _selected = await _db.settingsDao.get(
          SubscriptionRepository.selectedNodeKey,
        );
        _priority = await _db.settingsDao.get('vpn.useProfileRules');
        final summary = await _summary(prepared, response);
        _active();
        _response = response;
        _prepared = prepared;
        return summary;
      });
    } on Object {
      cancel();
      rethrow;
    } finally {
      _checking = false;
    }
  }

  Future<AddressChangeSummary> _summary(
    _PreparedSubscription prepared,
    SubscriptionResponse response,
  ) async {
    final prior = {
      for (final item in prepared.matched)
        if (item.kind == NodeRows.kindServer) item.stableKey: item,
    };
    final next = <String, NodeEntry>{};
    for (final item in prepared.entries.whereType<NodeEntry>()) {
      next.putIfAbsent(item.stableKey, () => item);
    }
    final lost = prior.values
        .where((item) => !next.containsKey(item.stableKey))
        .toList();
    final retained = next.values.where(
      (entry) => prior.containsKey(entry.stableKey),
    );
    final changed = retained.where((entry) {
      final old = prior[entry.stableKey]!;
      return old.rawSource != entry.node.rawSource ||
          old.providerJson != response.providerProfiles[entry.stableKey];
    });
    _targets = {
      for (final item in lost) item.id,
      for (final entry in retained)
        if (prior[entry.stableKey]!.rawSource != entry.node.rawSource)
          prior[entry.stableKey]!.id,
    };
    _paused = await ProviderRoutes.affectedBy(_db, _targets);
    return (
      kept: retained.length,
      added: next.length - retained.length,
      removed: lost.length,
      changed: changed.length,
      favoritesLost: lost.where((item) => item.isFavorite).length,
      paused: _paused.length,
      profiles: next.values
          .where(
            (entry) =>
                entry.node is XrayJsonNode ||
                response.providerProfiles.containsKey(entry.stableKey),
          )
          .length,
      selectionLost:
          prepared.follow == null &&
          (lost.any((item) => item.id.toString() == _selected) ||
              prepared.superseded.contains(int.tryParse(_selected ?? ''))),
      fallbackRemoved: _fallback != null && _fallback != FallbackUrl.disabled,
      fallbackAdded:
          _fallback != FallbackUrl.disabled && response.fallback != null,
    );
  }

  Future<bool> _erase(Iterable<String> keys) async {
    var ok = true;
    for (final key in keys) {
      try {
        await _secrets.delete(key);
      } on Object {
        ok = false;
      }
    }
    return ok;
  }

  /// Сначала пишем секреты под новыми, ещё никем не используемыми ключами.
  /// При откате основная запись и прежние секреты остаются доступны. После
  /// успешной замены false означает только неполную очистку старых ключей.
  Future<bool> apply() async {
    final response = _response;
    final prepared = _prepared;
    if (_saving || _checking || response == null || prepared == null) {
      throw AddressChangeIssue.stale;
    }
    _saving = true;
    final staged = <String>[];
    try {
      _active();
      final key = SecretKeys.subscriptionUrl(_repo._randomId());
      final extras = response.extras.encode();
      final reserve = SubscriptionRepository._nextFallback(
        _fallback == FallbackUrl.disabled ? FallbackUrl.disabled : null,
        response,
      );
      final values = {
        key: _address,
        ProviderExtras.key(key): ?extras,
        FallbackUrl.key(key): ?reserve,
      };
      for (final name in [key, ProviderExtras.key(key), FallbackUrl.key(key)]) {
        if (await _secrets.contains(name)) throw AddressChangeIssue.stale;
      }
      for (final item in values.entries) {
        _active();
        staged.add(item.key);
        await _secrets.write(item.key, item.value);
      }
      await _db.transaction(() async {
        await _current();
        await _unique();
        final before = await _db.serverNodesDao.bySubscription(_source.id);
        if (before.length != prepared.old.length ||
            !mapEquals(
              _paused,
              await ProviderRoutes.affectedBy(_db, _targets),
            ) ||
            await _db.settingsDao.get(SubscriptionRepository.selectedNodeKey) !=
                _selected ||
            await _db.settingsDao.get('vpn.useProfileRules') != _priority) {
          throw AddressChangeIssue.stale;
        }
        for (var i = 0; i < before.length; i++) {
          final old = prepared.old[i];
          if (before[i].copyWith(
                lastDelayMs: Value(old.lastDelayMs),
                lastDelayAt: Value(old.lastDelayAt),
              ) !=
              old) {
            throw AddressChangeIssue.stale;
          }
        }
        _active();
        await _repo._commitSubscription(_source, response, prepared);
        await _db.subscriptionsDao.patch(
          _source.id,
          SubscriptionsCompanion(
            urlSecretKey: Value(key),
            name:
                !_source.nameIsCustom && response.metadata.displayTitle == null
                ? Value(Uri.parse(_address).host)
                : const Value.absent(),
          ),
        );
        _active();
        if (_paused.isEmpty) await _repo.invalidateProfile?.call();
        await _currentAddress();
      });
    } on Object {
      if (!await _erase(staged)) throw AddressChangeIssue.cleanup;
      rethrow;
    } finally {
      _saving = false;
      cancel();
    }
    final prior = _source.urlSecretKey;
    return await _erase([
      prior,
      FallbackUrl.key(prior),
      ProviderExtras.key(prior),
    ]);
  }

  Future<void> _currentAddress() async {
    if (await _secrets.read(_source.urlSecretKey) != _original) {
      throw AddressChangeIssue.stale;
    }
    _active();
  }
}
