part of 'android_vpn_engine.dart';

/// Снимок Android в момент открытия выбора. Даже если пользователь заново
/// подключил тот же сервер, старый диалог уже не относится к новому TUN.
typedef AndroidReserveAnchor = ({
  int source,
  int session,
  int epoch,
  int revision,
});

/// Фиксируем правила при открытии списка. Для автоматической попытки нельзя
/// подменять профиль ссылкой даже при одинаковом имени, протоколе и адресе.
final class AndroidReserveProfiles {
  const AndroidReserveProfiles({
    required this.preferJson,
    required this.runningProfile,
  });

  final bool preferJson;
  final bool? runningProfile;

  static bool containsJson(ServerNodeRow row) =>
      row.providerJson != null || row.rawSource.trimLeft().startsWith('{');

  bool usesJson(ServerNodeRow row) => preferJson && containsJson(row);

  bool matchesSession(ServerNodeRow source) =>
      runningProfile == null || runningProfile == usesJson(source);

  bool compatible(ServerNodeRow source, ServerNodeRow target) =>
      source.subscriptionId != null &&
      source.subscriptionId == target.subscriptionId &&
      source.id != target.id &&
      source.name.trim() != target.name.trim() &&
      matchesSession(source) &&
      usesJson(source) == usesJson(target);

  // Сначала разбираем все варианты, включая недоступные. Иначе при скрытии
  // JSON по метке only Mobile в списке осталась бы его служебная ссылка.
  Iterable<ServerNodeRow> candidates(
    ServerNodeRow source,
    Iterable<ServerNodeRow> rows,
  ) sync* {
    final groups = <String, List<ServerNodeRow>>{};
    for (final row in rows) {
      if (row.subscriptionId != source.subscriptionId ||
          row.kind != NodeRows.kindServer) {
        continue;
      }
      final name = row.name.trim();
      if (name.isEmpty || name == source.name.trim()) continue;
      (groups[name] ??= []).add(row);
    }
    for (final variants in groups.values) {
      final ServerNodeRow row;
      if (variants.length == 1) {
        row = variants.single;
      } else {
        // Пара определяется однозначно только при наличии одного профиля и
        // одной ссылки. Порядок в подписке и избранное на выбор не влияют.
        if (variants.length != 2 ||
            containsJson(variants.first) == containsJson(variants.last)) {
          continue;
        }
        row = containsJson(variants.first) == preferJson
            ? variants.first
            : variants.last;
      }
      if (!compatible(source, row) || row.address == 'demo.invalid') continue;
      final node = NodeRows.toNode(row);
      if (node == null ||
          !node.isSupported ||
          node.summary.address == 'demo.invalid') {
        continue;
      }
      if (node is XrayJsonNode && !preferJson) {
        final routing = Json.map(node.config['routing']);
        if (Json.list(routing?['balancers'])?.isNotEmpty == true) continue;
      }
      yield row;
    }
  }
}

extension AndroidSessionSwitch on AndroidVpnEngine {
  Future<VpnError?> armSessionSwitch({
    required AndroidReserveAnchor anchor,
    required ServerNodeRow source,
    required ServerNodeRow target,
    required AndroidReserveProfiles profiles,
    required int wifiMinutes,
    required bool recover,
  }) async {
    final sub = source.subscriptionId;
    final serial = _serial;
    bool active() =>
        !_stream.isClosed &&
        _serial == serial &&
        _stoppingEpoch == null &&
        current.phase == VpnPhase.connected &&
        profileRules == profiles.runningProfile &&
        !hasLocalProxy &&
        current.nodeId == anchor.source &&
        anchor.source == source.id &&
        anchor.session > 0 &&
        _sessionSeq == anchor.session &&
        _stopEpoch == anchor.epoch;
    if (!active() ||
        sub == null ||
        !profiles.compatible(source, target) ||
        anchor.revision < 0 ||
        wifiMinutes < 0 ||
        wifiMinutes > 20 ||
        (!recover && wifiMinutes == 0)) {
      return VpnError.selectionChanged;
    }
    try {
      int? expiration;
      final request = await _request(
        target.id,
        stillSelected: () async {
          // Эта сверка происходит внутри транзакции сборки конфигурации, после
          // обращений к системным каналам. Не рассылаем профиль другим службам.
          final subscription = await db.subscriptionsDao.byId(sub);
          if (subscription == null || !active()) return false;
          expiration = subscription.expiresAt?.millisecondsSinceEpoch;
          if (expiration != null &&
              expiration! <= DateTime.now().millisecondsSinceEpoch) {
            return false;
          }
          final preferJson =
              await db.settingsDao.get('vpn.useProfileRules') != 'off';
          if (preferJson != profiles.preferJson) return false;
          // Под тем же id могла остаться прежняя ссылка, но рядом появился
          // полный вариант. Повторяем выбор группы в этой же транзакции.
          final rows = await db.serverNodesDao.bySubscription(sub);
          final current = rows.where((r) => r.id == source.id).firstOrNull;
          if (current == null || _source(current) != _source(source)) {
            return false;
          }
          final peers = rows.where((r) => r.name.trim() == target.name.trim());
          return profiles
              .candidates(current, peers)
              .any((r) => r.id == target.id && _source(r) == _source(target));
        },
      );
      if (!active() || request['profile'] != profiles.usesJson(target)) {
        return VpnError.selectionChanged;
      }
      if (request['mode'] == 'proxy') return VpnError.networkConflict;
      final error = await AndroidVpnEngine.channel
          .invokeMethod<String>('armSessionSwitch', {
            ...request,
            'previous': source.id,
            'sessionSeq': anchor.session,
            'stopEpoch': anchor.epoch,
            'planRevision': anchor.revision,
            'wifiMinutes': wifiMinutes,
            'recover': recover,
            'planExpires': expiration ?? 0,
          })
          .timeout(const Duration(seconds: 20));
      if (error == null) return null;
      return VpnError.values.where((e) => e.name == error).firstOrNull ??
          VpnError.switchUnconfirmed;
    } on _ProfileFailure catch (failure) {
      return failure.error;
    } on FormatException {
      return VpnError.unsupportedProfile;
    } on Object {
      return VpnError.switchUnconfirmed;
    }
  }

  Future<bool> cancelSessionSwitch(int revision) async {
    try {
      return await AndroidVpnEngine.channel
              .invokeMethod<bool>('cancelSessionSwitch', revision)
              .timeout(const Duration(seconds: 4)) ==
          true;
    } on Object {
      return false;
    }
  }
}
