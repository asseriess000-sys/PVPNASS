import 'package:pvpnass/data/parsers/link_uri.dart';
import 'package:pvpnass/domain/config/transport_parameters.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

/// К узлу нельзя подключиться (удалённый транспорт, плагин SS…).
class UnsupportedNodeException implements Exception {
  const UnsupportedNodeException(this.issue);
  final NodeIssue issue;

  @override
  String toString() => 'UnsupportedNodeException(${issue.name})';
}

/// Модель узла → блок `outbounds[]` конфига Xray 26.11.9.
///
/// Имена полей сверены с исходниками тега v26.11.9 (infra/conf/*.go),
/// потому что неизвестные поля ядро молча игнорирует (protocol-matrix).
/// Важные отличия от старых версий Xray, найденные при сверке:
///  - `allowInsecure` удалён — его наличие роняет конфиг → не пишем никогда;
///  - у mKCP заголовок и seed теперь в `finalmask.udp` (`mkcp-legacy`);
///  - `extra` из ссылки XHTTP — это поля самого `xhttpSettings`, а не поле `extra`;
///  - Hysteria2 = протокол `hysteria` + `version: 2`, TLS с ALPN h3.
abstract final class OutboundBuilder {
  static Map<String, Object?> build(
    LinkNode node, {
    String tag = 'proxy',
    bool resolveViaXrayDns = false,
    ServerIpOrder ipOrder = ServerIpOrder.auto,
    bool fragment = false,
    bool mux = false,
    LinkTuning tuning = LinkTuning.defaults,
  }) {
    final blocking = node.issues.where((i) => i.blocking).firstOrNull;
    if (blocking != null) throw UnsupportedNodeException(blocking);
    final o = node.outbound;
    final stream = switch (o.settings) {
      // У SOCKS/HTTP/WireGuard/Shadowsocks свой транспорт не задаётся.
      ShadowsocksSettings() ||
      WireguardSettings() ||
      SocksSettings() ||
      HttpSettings() => <String, Object?>{},
      Hysteria2Settings() => _hysteriaStream(o),
      _ => _stream(o.stream, node.extra),
    };
    if (fragment && canFragment(node)) {
      // Подсказка ссылки не включает фрагментацию сама. Приоритет у
      // личных настроек и у готового профиля. Поддерживаем только TLS Hello.
      final (length, delay, split) = _fragmentParameters(node, tuning);
      // Xray 26.11.9 и служба Windows принимают length и delay. При нулевой
      // задержке ядро делит ClientHello на записи TLS без таймеров между ними.
      stream['finalmask'] = {
        'tcp': [
          {
            'type': 'fragment',
            'settings': {
              'packets': 'tlshello',
              'length': length,
              'delay': delay,
              'maxSplit': ?split,
            },
          },
        ],
      };
    }
    if (resolveViaXrayDns && _isDomain(o.address)) {
      // Режим TUN: адрес сервера резолвим встроенным DNS ядра (у него есть
      // правило «домен сервера → прямой DNS»), а не системным — системный
      // DNS сам ушёл бы в туннель (петля). ⚠ Проверить на Этапе 5.
      stream['sockopt'] = {'domainStrategy': ipOrder.strategy};
    }
    return {
      'tag': tag,
      'protocol': o.protocol.xrayName,
      'settings': _settings(o),
      if (stream.isNotEmpty) 'streamSettings': stream,
      if (mux && canMux(node))
        // В Xray 26.11.9 отрицательное значение оставляет UDP вне Mux.
        // Для UDP/443 нужна отдельная настройка, иначе ядро отклонит QUIC.
        'mux': {
          'enabled': true,
          'concurrency': tuning.tcp,
          'xudpConcurrency': tuning.udp,
          'xudpProxyUDP443': tuning.quic,
        },
    };
  }

  static bool _plainTcp(LinkNode node) {
    final stream = node.outbound.stream;
    return stream.network == TransportType.raw &&
        stream.security.echConfigList == null &&
        (stream.headerType == null || stream.headerType == 'none') &&
        stream.finalmask == null &&
        !RegExp(
          '[?&](?:fm|finalmask)=',
          caseSensitive: false,
        ).hasMatch(node.rawSource.split('#').first);
  }

  static bool canMux(LinkNode node) {
    final outbound = node.outbound;
    if (!_plainTcp(node) ||
        outbound.stream.security.type == SecurityType.reality ||
        RegExp(
          '[?&](?:mux|xudp|packetEncoding|fragment)=',
          caseSensitive: false,
        ).hasMatch(node.rawSource.split('#').first)) {
      return false;
    }
    // У Vision свой режим обработки потоков. Попытка передать через него
    // обычный TCP внутри Mux может привести к отказу на стороне сервера.
    return switch (outbound.settings) {
      VlessSettings(flow: null, encryption: 'none') ||
      VmessSettings(alterId: 0) => true,
      _ => false,
    };
  }

  static bool canFragment(LinkNode node) {
    if (node.outbound.stream.security.type != SecurityType.tls ||
        !_plainTcp(node)) {
      return false;
    }
    return switch (node.outbound.settings) {
      VlessSettings(flow: null, encryption: 'none') ||
      VmessSettings(alterId: 0) ||
      TrojanSettings() => true,
      _ => false,
    };
  }

  static bool _isDomain(String address) =>
      !RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(address) &&
      !address.contains(':');

  static (String, Object, Object?) _fragmentParameters(
    LinkNode node,
    LinkTuning tuning,
  ) {
    final fallback = (tuning.length, tuning.delay, null);
    final fields = <String, String>{};
    final params = node.rawSource.contains('?')
        ? LinkUri.tryParse(node.rawSource)?.query
        : null;
    for (final entry in node.extra.entries) {
      final key = entry.key.toLowerCase();
      if (!key.startsWith('fragment')) continue;
      if (!const {
            'fragment',
            'fragmentlength',
            'fragmentinterval',
            'fragmentpackets',
          }.contains(key) ||
          fields.containsKey(key) ||
          (params?.takeAll(key).length ?? 0) > 1) {
        return fallback;
      }
      fields[key] = entry.value;
    }
    if (fields.isEmpty) return fallback;
    var length = fields['fragmentlength'];
    var delay = fields['fragmentinterval'];
    var packets = fields['fragmentpackets'];
    Object? split;
    final compact = fields['fragment'];
    if (compact != null) {
      if (fields.length != 1 || compact.length > 64) return fallback;
      // Hiddify указывает packets первым, Happ — после length и interval.
      final values = compact.split(',');
      if (values.length == 3 && values.first.toLowerCase() == 'tlshello') {
        packets = values.first;
        length = values[1];
        delay = values.last;
      } else if (values.length == 3 || values.length == 4) {
        length = values.first;
        delay = values[1];
        packets = values[2];
        if (values.length == 4) {
          if (TransportParameters.count(values.last) == null) return fallback;
          split = int.tryParse(values.last) ?? values.last;
        }
      } else {
        return fallback;
      }
    }
    if (packets != null && packets.toLowerCase() != 'tlshello' ||
        length != null && !LinkTuning.valid(LinkTuning.lengthKey, length) ||
        delay != null && !LinkTuning.valid(LinkTuning.delayKey, delay)) {
      return fallback;
    }
    return (
      tuning.explicitLength ? tuning.length : length ?? tuning.length,
      tuning.explicitDelay || delay == null
          ? tuning.delay
          : int.tryParse(delay) ?? delay,
      split,
    );
  }

  static Map<String, Object?> _settings(ProxyOutbound o) {
    final base = {'address': o.address, 'port': o.port};
    return switch (o.settings) {
      final VlessSettings s => {
        ...base,
        'id': s.id,
        'encryption': s.encryption,
        'flow': ?s.flow,
      },
      final VmessSettings s => {...base, 'id': s.id, 'security': s.security},
      final TrojanSettings s => {...base, 'password': s.password},
      final ShadowsocksSettings s => {
        ...base,
        'method': s.method,
        'password': s.password,
      },
      Hysteria2Settings() => {'version': 2, ...base},
      final WireguardSettings s => {
        'secretKey': s.secretKey,
        // Свой адрес внутри туннеля WireGuard; если в ссылке нет — тот,
        // что используют почти все провайдеры (WARP и др.).
        'address': s.addresses.isEmpty ? ['172.16.0.2/32'] : s.addresses,
        // Xray 26.11.9 читает именно remoteDNS (infra/conf/wireguard.go).
        if (s.dns.isNotEmpty) 'remoteDNS': s.dns,
        'peers': [
          {
            'publicKey': s.publicKey,
            'preSharedKey': ?s.preSharedKey,
            'endpoint': o.address.contains(':')
                ? '[${o.address}]:${o.port}'
                : '${o.address}:${o.port}',
            'keepAlive': ?s.keepAlive,
            if (s.allowedIPs.isNotEmpty) 'allowedIPs': s.allowedIPs,
          },
        ],
        'mtu': ?s.mtu,
        if (s.reserved.isNotEmpty) 'reserved': s.reserved,
        // Только «программный» WireGuard внутри ядра: никаких системных
        // адаптеров (их у нас создаёт только TUN-вход по команде).
        'noKernelTun': true,
      },
      final SocksSettings s => {...base, 'user': ?s.user, 'pass': ?s.pass},
      final HttpSettings s => {...base, 'user': ?s.user, 'pass': ?s.pass},
    };
  }

  static Map<String, Object?> _stream(
    StreamSettings s,
    Map<String, String> extra,
  ) {
    final udpMasks = <Object?>[];
    final result = <String, Object?>{'network': s.network.xrayName};

    switch (s.network) {
      case TransportType.raw:
        if (s.headerType == 'http') {
          result['rawSettings'] = {
            'header': {
              'type': 'http',
              'request': {
                'path': (s.path ?? '/').split(','),
                'headers': {if (s.host != null) 'Host': s.host!.split(',')},
              },
            },
          };
        }
      case TransportType.ws:
        result['wsSettings'] = {
          'path': s.path ?? '/',
          'host': ?s.host,
          'headers': ?s.wsHeaders?.values,
          'heartbeatPeriod': ?s.heartbeatPeriod,
        };
      case TransportType.httpUpgrade:
        result['httpupgradeSettings'] = {
          'path': s.path ?? '/',
          'host': ?s.host,
        };
      case TransportType.grpc:
        result['grpcSettings'] = {
          'serviceName': s.serviceName ?? '',
          'authority': ?s.authority,
          if (s.mode == 'multi') 'multiMode': true,
        };
      case TransportType.xhttp:
        result['xhttpSettings'] = {
          ...?s.xhttpExtra,
          'path': s.path ?? '/',
          'host': ?s.host,
          'mode': s.mode ?? 'auto',
        };
      case TransportType.kcp:
        result['kcpSettings'] = TransportParameters.kcp(extra);
        udpMasks.addAll(_kcpMasks(s));
      case TransportType.hysteria:
      case TransportType.http2:
      case TransportType.quic:
        // hysteria — только у Hysteria2; h2/quic отсеяны как blocking issue.
        throw const UnsupportedNodeException(NodeIssue.removedTransport);
    }

    final sec = s.security;
    result['security'] = sec.type.xrayName;
    switch (sec.type) {
      case SecurityType.tls:
        result['tlsSettings'] = _tls(sec);
      case SecurityType.reality:
        result['realitySettings'] = {
          'serverName': ?sec.serverName,
          // REALITY без отпечатка браузера не работает; chrome — как
          // по умолчанию в ядре 26.11.9.
          'fingerprint': sec.fingerprint ?? 'chrome',
          'publicKey': sec.publicKey,
          'shortId': ?sec.shortId,
          'spiderX': ?sec.spiderX,
          'mldsa65Verify': ?sec.mldsa65Verify,
        };
      case SecurityType.none:
        break;
    }

    final finalmask = _mergeMasks(s.finalmask, udp: udpMasks);
    if (finalmask != null) result['finalmask'] = finalmask;
    return result;
  }

  static Map<String, Object?> _tls(
    SecurityOptions sec, {
    List<String>? defaultAlpn,
  }) => {
    'serverName': ?sec.serverName,
    'alpn': ?(sec.alpn.isNotEmpty ? sec.alpn : defaultAlpn),
    'fingerprint': ?sec.fingerprint,
    'pinnedPeerCertSha256': ?sec.pinnedPeerCertSha256,
    'verifyPeerCertByName': ?sec.verifyPeerCertByName,
    'echConfigList': ?sec.echConfigList,
    // allowInsecure НЕ пишем: в 26.11.9 это ошибка загрузки конфига.
  };

  static Map<String, Object?> _hysteriaStream(ProxyOutbound o) {
    final s = o.settings as Hysteria2Settings;
    final udp = <Object?>[];
    final existing = (o.stream.finalmask?['udp'] as List<Object?>?) ?? const [];
    bool has(String type) => existing.any((m) => m is Map && m['type'] == type);
    // obfs из ссылки → маска salamander, если её нет в fm.
    if (s.obfs?.toLowerCase() == 'salamander' &&
        s.obfsPassword != null &&
        !has('salamander')) {
      udp.add({
        'type': 'salamander',
        'settings': {'password': s.obfsPassword},
      });
    }
    // Прыжки по портам. ⚠ Проверить на реальном сервере (у владельца нет таких узлов).
    if (s.hopPorts != null && !has('udphop')) {
      udp.add({
        'type': 'udphop',
        'settings': {
          'mode': 'intervalRemote',
          'remotePorts': s.hopPorts,
          'interval': ?s.hopInterval,
        },
      });
    }
    var mask = _mergeMasks(o.stream.finalmask, udp: udp);
    final rate = <String, Object?>{
      if ((s.upMbps ?? 0) > 0) 'brutalUp': '${s.upMbps} Mbps',
      if ((s.downMbps ?? 0) > 0) 'brutalDown': '${s.downMbps} Mbps',
    };
    // В самом профиле может быть явно выбран BBR/Reno или уже записана
    // скорость. Отдельные up/down не переопределяют выбор провайдера.
    final quic = mask?['quicParams'];
    if (rate.isNotEmpty && (quic == null || quic is Map<String, Object?>)) {
      final options = quic as Map<String, Object?>?;
      final mode = options?['congestion']?.toString().toLowerCase() ?? '';
      if (mode == '' || mode == 'brutal' || mode == 'force-brutal') {
        mask = {
          ...?mask,
          'quicParams': {...rate, ...?options},
        };
      }
    }
    return {
      'network': 'hysteria',
      'hysteriaSettings': {'version': 2, 'auth': s.auth},
      'security': 'tls',
      // Hysteria2 работает поверх HTTP/3 — без ALPN h3 сервер не ответит.
      'tlsSettings': _tls(o.stream.security, defaultAlpn: const ['h3']),
      'finalmask': ?mask,
    };
  }

  /// mKCP: тип заголовка и seed → маски `mkcp-legacy` (имена — как в ядре).
  /// ⚠ Порядок двух масок не проверен на живом сервере (Этап 5).
  static List<Object?> _kcpMasks(StreamSettings s) {
    final header = switch (s.headerType?.toLowerCase()) {
      null || '' || 'none' => null,
      'wechat-video' || 'wechat' => 'wechat',
      final other => other,
    };
    return [
      if (header != null)
        {
          'type': 'mkcp-legacy',
          'settings': {'header': header},
        },
      {
        'type': 'mkcp-legacy',
        'settings': {'value': ?s.seed},
      },
    ];
  }

  /// Маски из ссылки (`fm`) + наши — без потери того, что прислала панель.
  static Map<String, Object?>? _mergeMasks(
    Map<String, Object?>? fromLink, {
    required List<Object?> udp,
  }) {
    if ((fromLink == null || fromLink.isEmpty) && udp.isEmpty) return null;
    final merged = <String, Object?>{...?fromLink};
    if (udp.isNotEmpty) {
      merged['udp'] = [...?(merged['udp'] as List<Object?>?), ...udp];
    }
    return merged;
  }
}
