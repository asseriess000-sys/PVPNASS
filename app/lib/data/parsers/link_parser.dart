import 'dart:convert';

import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/parsers/link_uri.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/data/parsers/wireguard_config.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_description.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/nodes/websocket_headers.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';

/// Результат разбора одной ссылки.
sealed class LinkParseResult {
  const LinkParseResult();
}

final class LinkParsed extends LinkParseResult {
  const LinkParsed(this.node);
  final LinkNode node;
}

final class LinkRejected extends LinkParseResult {
  const LinkRejected(this.reason, [this.scheme]);
  final EntryFailureReason reason;

  /// Схема ссылки (`tuic`), если она была понятна.
  final String? scheme;
}

/// Парсер ссылок узлов (план 2.2, форматы §5.5):
/// vless, vmess (base64-JSON v2rayN, URI, Shadowrocket), trojan,
/// ss (SIP002 и legacy), hysteria2/hy2, wireguard/wg, socks/socks5.
///
/// Принципы: терпеть «грязные» ссылки (эмодзи, IPv6, base64 без паддинга,
/// регистр параметров), неизвестные параметры сохранять в `extra`,
/// а не терять, и никогда не бросать исключение наружу.
abstract final class LinkParser {
  static const supportedSchemes = {
    'vless',
    'vmess',
    'trojan',
    'ss',
    'hysteria2',
    'hy2',
    'wireguard',
    'wg',
    'socks',
    'socks5',
  };

  static final _scheme = RegExp(r'^([a-zA-Z][a-zA-Z0-9+.\-]*)://');

  /// Схема ссылки в нижнем регистре или null.
  static String? schemeOf(String text) =>
      _scheme.firstMatch(text.trim())?.group(1)?.toLowerCase();

  static bool isNodeLink(String text) =>
      supportedSchemes.contains(schemeOf(text));

  static LinkParseResult parse(String input) {
    final link = input.trim();
    final scheme = schemeOf(link);
    if (scheme == null) {
      return const LinkRejected(EntryFailureReason.malformed);
    }
    try {
      final node = switch (scheme) {
        'vless' => _vless(link),
        'vmess' => _vmess(link),
        'trojan' => _trojan(link),
        'ss' => _shadowsocks(link),
        'hysteria2' || 'hy2' => _hysteria2(link),
        'wireguard' || 'wg' => _wireguard(link),
        'socks' || 'socks5' => _socks(link),
        _ => null,
      };
      return node == null
          ? LinkRejected(EntryFailureReason.unsupportedScheme, scheme)
          : LinkParsed(node);
    } on _BadLink {
      return LinkRejected(EntryFailureReason.malformed, scheme);
    } on FormatException {
      return LinkRejected(EntryFailureReason.malformed, scheme);
    }
  }

  // ---------------------------------------------------------------- VLESS

  static LinkNode _vless(String link) {
    final u = _uri(link);
    final id = _required(u.userInfo);
    final q = u.query;
    final issues = <NodeIssue>[];
    final stream = _stream(q, SecurityType.none, issues);
    return _node(
      u,
      link,
      ProtocolSettings.vless(
        id: id,
        encryption: q.get('encryption') ?? 'none',
        flow: q.get('flow'),
      ),
      stream,
      issues,
    );
  }

  // --------------------------------------------------------------- Trojan

  static LinkNode _trojan(String link) {
    final u = _uri(link);
    final password = _required(u.userInfo);
    final issues = <NodeIssue>[];
    // У Trojan по умолчанию TLS: ссылки часто не пишут security=tls.
    final stream = _stream(u.query, SecurityType.tls, issues);
    return _node(
      u,
      link,
      ProtocolSettings.trojan(password: password),
      stream,
      issues,
    );
  }

  // ---------------------------------------------------------------- VMess

  static LinkNode _vmess(String link) {
    final body = link.substring(link.indexOf('://') + 3);
    final hash = body.indexOf('#');
    final main = hash >= 0 ? body.substring(0, hash) : body;
    final fragmentName = hash >= 0
        ? TextCodecs.percentDecode(body.substring(hash + 1))
        : null;
    final qMark = main.indexOf('?');
    final payload = qMark >= 0 ? main.substring(0, qMark) : main;

    final decoded = TextCodecs.base64Text(payload);
    final json = decoded == null ? null : Json.map(Json.tryDecode(decoded));
    if (json != null) {
      final ws = const {
        'ws',
        'websocket',
      }.contains(Json.string(json['net'])?.toLowerCase());
      final checkHeaders =
          ws && json.keys.any((key) => key.toLowerCase() == 'headers');
      return _vmessJson(
        link,
        checkHeaders ? _uniqueObject(decoded!) : json,
        fragmentName,
      );
    }
    if (decoded != null && decoded.contains('@')) {
      return _vmessShadowrocket(link, decoded, main, fragmentName);
    }
    if (payload.contains('@')) return _vmessUri(link);
    throw const _BadLink();
  }

  /// Классика v2rayN: `vmess://base64({"v":"2","ps":…,"add":…})`.
  static LinkNode _vmessJson(
    String link,
    Map<String, Object?> j,
    String? fragmentName,
  ) {
    final address = _required(Json.string(j['add']));
    final port = _port(Json.integer(j['port']));
    final id = _required(Json.string(j['id']));
    final issues = <NodeIssue>[];
    final network = _transport(Json.string(j['net']) ?? 'tcp', issues);
    final type = Json.string(j['type']);
    final host = Json.string(j['host']);
    final wsKeys = [
      if (network == TransportType.ws)
        for (final key in j.keys)
          if (key.toLowerCase() == 'headers') key,
    ];
    if (wsKeys.length > 1) throw const _BadLink();
    final ws = wsKeys.isEmpty
        ? (host: host, headers: null)
        : _wsMap(j[wsKeys.single], host);
    final path = Json.string(j['path']);
    final security = _security(
      Json.string(j['tls']) ?? 'none',
      SecurityType.none,
      issues,
    );
    final alpn = (Json.string(j['alpn']) ?? '')
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final insecure =
        Json.flag(j['allowInsecure']) ||
        Json.flag(j['insecure']) ||
        Json.flag(j['skip-cert-verify']);
    final sec = SecurityOptions(
      type: security,
      serverName: Json.string(j['sni']),
      fingerprint: Json.string(j['fp']),
      alpn: alpn,
      allowInsecure: insecure,
      publicKey: Json.string(j['pbk']),
      shortId: Json.string(j['sid']),
      spiderX: Json.string(j['spx']),
    );
    // В v2rayN-формате поля type/host/path значат разное для разных транспортов.
    final stream = switch (network) {
      TransportType.kcp => StreamSettings(
        network: network,
        security: sec,
        headerType: type,
        seed: path,
      ),
      TransportType.grpc => StreamSettings(
        network: network,
        security: sec,
        serviceName: path,
        mode: type,
        authority: host,
      ),
      TransportType.xhttp => StreamSettings(
        network: network,
        security: sec,
        host: host,
        path: path,
        mode: type,
      ),
      _ => StreamSettings(
        network: network,
        security: sec,
        host: ws.host,
        wsHeaders: ws.headers,
        heartbeatPeriod: network == TransportType.ws
            ? Json.integer(j['heartbeatPeriod'])
            : null,
        path: path,
        headerType: type,
      ),
    };
    _checkStream(stream, issues);
    final alterId = Json.integer(j['aid']) ?? 0;
    if (alterId > 0) issues.add(NodeIssue.vmessLegacyAlterId);

    const known = {
      'v', 'ps', 'add', 'port', 'id', 'aid', 'scy', 'net', 'type', 'host', //
      'path', 'tls', 'sni', 'alpn', 'fp', 'allowInsecure', 'insecure',
      'skip-cert-verify', 'pbk', 'sid', 'spx',
    };
    final extra = <String, String>{
      for (final e in j.entries)
        if (!known.contains(e.key) &&
            !wsKeys.contains(e.key) &&
            !(network == TransportType.ws && e.key == 'heartbeatPeriod') &&
            Json.string(e.value) != null)
          e.key: Json.string(e.value)!,
    };
    final name = Json.string(j['ps']) ?? fragmentName;
    return LinkNode(
      name: _nameOr(name, address, port),
      outbound: ProxyOutbound(
        address: _host(address),
        port: port,
        settings: ProtocolSettings.vmess(
          id: id,
          security: Json.string(j['scy']) ?? 'auto',
          alterId: alterId,
        ),
        stream: stream,
      ),
      rawSource: link,
      extra: extra,
      issues: issues,
    );
  }

  /// Стандарт XTLS (как VLESS): `vmess://uuid@host:port?type=…&encryption=auto#имя`.
  static LinkNode _vmessUri(String link) {
    final u = _uri(link);
    final id = _required(u.userInfo);
    final q = u.query;
    final issues = <NodeIssue>[];
    final stream = _stream(q, SecurityType.none, issues);
    return _node(
      u,
      link,
      ProtocolSettings.vmess(
        id: id,
        security: q.get('encryption', ['scy', 'security']) ?? 'auto',
        alterId: q.integer('aid') ?? q.integer('alterId') ?? 0,
      ),
      stream,
      issues,
    );
  }

  /// Shadowrocket: `vmess://base64(cipher:uuid@host:port)?remarks=…&obfs=websocket`.
  static LinkNode _vmessShadowrocket(
    String link,
    String decoded,
    String main,
    String? fragmentName,
  ) {
    final at = decoded.lastIndexOf('@');
    final creds = decoded.substring(0, at);
    final colon = creds.indexOf(':');
    if (colon <= 0) throw const _BadLink();
    final parsed = LinkUri.tryParse('x://${decoded.substring(at + 1)}');
    if (parsed == null) throw const _BadLink();
    final qMark = main.indexOf('?');
    final q = QueryParams.parse(qMark >= 0 ? main.substring(qMark + 1) : '');
    final issues = <NodeIssue>[];
    final obfs = q.get('obfs')?.toLowerCase();
    final network = obfs == 'websocket' || obfs == 'ws'
        ? TransportType.ws
        : TransportType.raw;
    final obfsParam = q.get('obfsParam');
    final host =
        Json.string(Json.map(Json.tryDecode(obfsParam ?? ''))?['Host']) ??
        obfsParam;
    final ws = _wsQuery(network, q, host);
    final stream = StreamSettings(
      network: network,
      host: ws.host,
      wsHeaders: ws.headers,
      path: q.get('path'),
      security: SecurityOptions(
        type: q.flag('tls') ? SecurityType.tls : SecurityType.none,
        serverName: q.get('peer', ['sni']),
        allowInsecure: q.flag('allowInsecure', ['insecure']),
      ),
    );
    _checkStream(stream, issues);
    final port = _port(parsed.port);
    return LinkNode(
      name: _nameOr(q.get('remarks') ?? fragmentName, parsed.host, port),
      outbound: ProxyOutbound(
        address: _host(parsed.host),
        port: port,
        settings: ProtocolSettings.vmess(
          id: _required(creds.substring(colon + 1)),
          security: creds.substring(0, colon),
          alterId: q.integer('alterId') ?? 0,
        ),
        stream: stream,
      ),
      rawSource: link,
      extra: q.unconsumed,
      issues: issues,
    );
  }

  // ---------------------------------------------------------- Shadowsocks

  static LinkNode _shadowsocks(String link) {
    final body = link.substring(link.indexOf('://') + 3);
    final hash = body.indexOf('#');
    final beforeHash = hash >= 0 ? body.substring(0, hash) : body;
    final qMark = beforeHash.indexOf('?');
    final main = qMark >= 0 ? beforeHash.substring(0, qMark) : beforeHash;

    String method;
    String password;
    LinkUri u;
    if (!main.contains('@')) {
      // Legacy: ss://base64(method:password@host:port)#имя
      final decoded =
          TextCodecs.base64Text(main.replaceAll('/', '')) ??
          (throw const _BadLink());
      final at = decoded.lastIndexOf('@');
      if (at < 0) throw const _BadLink();
      (method, password) = _splitCreds(decoded.substring(0, at));
      final rebuilt =
          'ss://x@${decoded.substring(at + 1)}'
          '${qMark >= 0 ? beforeHash.substring(qMark) : ''}'
          '${hash >= 0 ? body.substring(hash) : ''}';
      u = _uri(rebuilt);
    } else {
      // SIP002: userinfo = base64url(method:password) или method:password
      // в %-кодировке (обязательно для Shadowsocks-2022).
      u = _uri(link);
      final plain = u.userInfo ?? (throw const _BadLink());
      (method, password) = plain.contains(':')
          ? _splitCreds(plain)
          : _splitCreds(
              TextCodecs.base64Text(plain) ?? (throw const _BadLink()),
            );
    }

    final q = u.query;
    final issues = <NodeIssue>[];
    String? plugin;
    String? pluginOptions;
    final rawPlugin = q.get('plugin');
    if (rawPlugin != null) {
      final semi = rawPlugin.indexOf(';');
      plugin = semi < 0 ? rawPlugin : rawPlugin.substring(0, semi);
      pluginOptions = semi < 0 ? null : rawPlugin.substring(semi + 1);
      if (plugin.isNotEmpty && plugin != 'none') {
        issues.add(NodeIssue.shadowsocksPlugin);
      }
    }
    return _node(
      u,
      link,
      ProtocolSettings.shadowsocks(
        method: method.toLowerCase(),
        password: password,
        plugin: plugin,
        pluginOptions: pluginOptions,
      ),
      const StreamSettings(),
      issues,
    );
  }

  static (String, String) _splitCreds(String creds) {
    final colon = creds.indexOf(':');
    if (colon <= 0 || colon == creds.length - 1) throw const _BadLink();
    return (creds.substring(0, colon).trim(), creds.substring(colon + 1));
  }

  // ------------------------------------------------------------ Hysteria2

  static LinkNode _hysteria2(String link) {
    final u = _uri(link);
    final q = u.query;
    final issues = <NodeIssue>[];
    // Порт может быть диапазоном для «прыжков» (port hopping): 443,20000-30000.
    final rawPort = u.rawPort ?? '443';
    final firstPort = RegExp(r'^\d+').firstMatch(rawPort)?.group(0);
    final port = _port(LinkUri.parsePort(firstPort));
    if (!_ports(rawPort)) throw const _BadLink();
    final hop =
        _once(q, 'mport') ??
        (rawPort.contains(',') || rawPort.contains('-') ? rawPort : null);
    if (hop != null && !_ports(hop)) throw const _BadLink();

    final insecure = q.flag('insecure', ['allowInsecure']);
    final pin = q.get('pinSHA256', ['pcs']);
    if (insecure && pin == null) issues.add(NodeIssue.insecureIgnored);
    final finalmask = _mask(q);

    return _node(
      u,
      link,
      ProtocolSettings.hysteria2(
        auth: u.userInfo ?? '',
        obfs: q.get('obfs'),
        obfsPassword: q.get('obfs-password', ['obfsPassword']),
        hopPorts: hop,
        hopInterval: _limit(q, 'mportHopInt', 5, 86400),
        upMbps: _limit(q, 'up', 0, 100000),
        downMbps: _limit(q, 'down', 0, 100000),
      ),
      StreamSettings(
        network: TransportType.hysteria,
        security: SecurityOptions(
          type: SecurityType.tls,
          serverName: q.get('sni', ['peer']),
          fingerprint: q.get('fp'),
          alpn: q.list('alpn'),
          allowInsecure: insecure,
          pinnedPeerCertSha256: pin,
        ),
        finalmask: finalmask,
      ),
      issues,
      port: port,
    );
  }

  static String? _once(QueryParams q, String name) {
    final values = q.takeAll(name);
    if (values.isEmpty) return null;
    if (values.length > 1 || values.single.trim().isEmpty) {
      throw const _BadLink();
    }
    return values.single.trim();
  }

  static int? _limit(QueryParams q, String key, int min, int max) {
    final raw = _once(q, key);
    if (raw == null) return null;
    final n = int.tryParse(raw);
    if (n == null || n < min || n > max || '$n' != raw) throw const _BadLink();
    return n;
  }

  static bool _ports(String raw) {
    if (raw.length > 2048) return false;
    var count = 0;
    for (final item in raw.split(',')) {
      if (!RegExp(r'^[1-9][0-9]{0,4}(?:-[1-9][0-9]{0,4})?$').hasMatch(item)) {
        return false;
      }
      final range = item.split('-');
      final start = int.parse(range.first);
      final end = int.parse(range.last);
      count += end - start + 1;
      if (end > 65535 || start > end || count > 65535) return false;
    }
    return true;
  }

  // Ошибка формы fm раньше обнаруживалась только при генерации конфига
  // Hysteria2 / mKCP. У старых ссылок встречается и не-JSON маркер
  // fm. Как прежде, он лишь запрещает подмешивать свой Fragment и Mux.
  static Map<String, Object?>? _mask(QueryParams q) {
    final raw = _once(q, 'fm');
    if (raw == null) return null;
    if (!raw.startsWith('{') && !raw.startsWith('[')) return null;
    final map = Json.map(Json.tryDecode(raw));
    if (map == null ||
        map.containsKey('quicParams') && map['quicParams'] is! Map) {
      throw const _BadLink();
    }
    for (final field in const ['udp', 'tcp']) {
      if (!map.containsKey(field)) continue;
      final masks = map[field];
      if (masks is! List<Object?> || masks.length > 256) throw const _BadLink();
      for (final mask in masks) {
        if (mask is! Map<Object?, Object?> ||
            mask['type'] is! String ||
            (mask['type']! as String).trim().isEmpty ||
            mask.containsKey('settings') && mask['settings'] is! Map) {
          throw const _BadLink();
        }
      }
    }
    return map;
  }

  // ------------------------------------------------------------ WireGuard

  static LinkNode _wireguard(String link) {
    final u = _uri(link);
    final q = u.query;
    final allowed = _once(q, 'allowedIPs');
    final dns = _once(q, 'dns');
    final reserved = <int>[];
    for (final s in q.list('reserved')) {
      final v = int.tryParse(s);
      if (v == null || v < 0 || v > 255) throw const _BadLink();
      reserved.add(v);
    }
    return _node(
      u,
      link,
      ProtocolSettings.wireguard(
        secretKey: _required(u.userInfo),
        publicKey: _required(q.get('publickey', ['publicKey', 'public_key'])),
        preSharedKey: q.get('presharedkey', ['preSharedKey', 'psk']),
        addresses: [...q.list('address'), ...q.list('ip')],
        allowedIPs: allowed == null
            ? const []
            : WireguardConfig.allowedIPs(allowed),
        dns: dns == null ? const [] : WireguardConfig.dns(dns),
        reserved: reserved,
        mtu: q.integer('mtu'),
        keepAlive: q.integer('keepalive') ?? q.integer('keepAlive'),
      ),
      const StreamSettings(),
      const [],
    );
  }

  // ---------------------------------------------------------------- SOCKS

  static LinkNode _socks(String link) {
    final u = _uri(link);
    String? user;
    String? pass;
    final info = u.userInfo;
    if (info != null && info.isNotEmpty) {
      // v2rayN кодирует user:pass в base64, другие пишут как есть.
      final creds = info.contains(':') ? info : TextCodecs.base64Text(info);
      if (creds == null) throw const _BadLink();
      final colon = creds.indexOf(':');
      user = colon < 0 ? creds : creds.substring(0, colon);
      pass = colon < 0 ? null : creds.substring(colon + 1);
    }
    return _node(
      u,
      link,
      ProtocolSettings.socks(user: user, pass: pass),
      const StreamSettings(),
      const [],
    );
  }

  // -------------------------------------------------------- общие части

  static LinkUri _uri(String link) =>
      LinkUri.tryParse(link) ?? (throw const _BadLink());

  static LinkNode _node(
    LinkUri u,
    String link,
    ProtocolSettings settings,
    StreamSettings stream,
    List<NodeIssue> issues, {
    int? port,
  }) {
    final p = port ?? _port(u.port);
    final host = _host(u.host);
    if (_plaintextProhibited(settings, stream, host)) {
      issues.add(NodeIssue.plaintextProhibited);
    }
    return LinkNode(
      name: _nameOr(u.name, host, p),
      outbound: ProxyOutbound(
        address: host,
        port: p,
        settings: settings,
        stream: stream,
      ),
      rawSource: link,
      extra: u.query.unconsumed,
      issues: List.unmodifiable(issues.toSet()),
    );
  }

  /// Транспорт, безопасность и их параметры — общие для VLESS/Trojan/VMess-URI.
  static StreamSettings _stream(
    QueryParams q,
    SecurityType defaultSecurity,
    List<NodeIssue> issues,
  ) {
    final network = _transport(
      q.get('type', ['net', 'network']) ?? 'tcp',
      issues,
    );
    final securityType = _security(
      q.get('security') ?? defaultSecurity.xrayName,
      defaultSecurity,
      issues,
    );
    final security = SecurityOptions(
      type: securityType,
      serverName: q.get('sni', ['peer', 'serverName']),
      fingerprint: q.get('fp', ['fingerprint']),
      alpn: q.list('alpn'),
      allowInsecure: q.flag('allowInsecure', ['insecure', 'allow_insecure']),
      pinnedPeerCertSha256: q.get('pcs', ['pinnedPeerCertSha256']),
      verifyPeerCertByName: q.get('vcn', ['verifyPeerCertByName']),
      echConfigList: q.get('ech', ['echConfigList']),
      publicKey: q.get('pbk', ['publicKey']),
      shortId: q.get('sid', ['shortId']),
      spiderX: q.get('spx', ['spiderX']),
      mldsa65Verify: q.get('pqv', ['mldsa65Verify']),
    );
    if (securityType == SecurityType.reality && security.publicKey == null) {
      throw const _BadLink(); // без ключа REALITY не подключится
    }
    var serviceName = q.get('serviceName', ['service_name']);
    var path = q.get('path');
    if (network == TransportType.grpc && serviceName == null) {
      // Некоторые генераторы кладут имя gRPC-сервиса в path.
      serviceName = path;
      path = null;
    }
    final ws = _wsQuery(network, q, q.get('host'));
    final stream = StreamSettings(
      network: network,
      security: security,
      host: ws.host,
      wsHeaders: ws.headers,
      path: path,
      serviceName: serviceName,
      authority: q.get('authority'),
      mode: q.get('mode'),
      headerType: q.get('headerType', ['header']),
      seed: q.get('seed'),
      heartbeatPeriod: q.integer('heartbeatPeriod'),
      xhttpExtra: Json.map(Json.tryDecode(q.get('extra') ?? '')),
      finalmask: _mask(q),
    );
    _checkStream(stream, issues);
    return stream;
  }

  // В URL значение headers уже декодировано ровно один раз в QueryParams.
  // В остальных транспортах это неизвестный параметр. Никогда не превращаем
  // его в заголовок запроса подписки или другого транспорта.
  static ({String? host, WebSocketHeaders? headers}) _wsQuery(
    TransportType network,
    QueryParams q,
    String? host,
  ) {
    if (network != TransportType.ws) return (host: host, headers: null);
    final values = q.takeAll('headers');
    if (values.isEmpty) return (host: host, headers: null);
    if (values.length != 1 || q.takeAll('host').length > 1) {
      throw const _BadLink();
    }
    return _wsMap(values.single, host);
  }

  static ({String? host, WebSocketHeaders? headers}) _wsMap(
    Object? input,
    String? explicitHost,
  ) {
    if (input is String && input.length > 2048) throw const _BadLink();
    final source = input is String ? _uniqueObject(input) : input;
    var host = explicitHost;
    if (host != null && RegExp(r'[\x00-\x20\x7f]').hasMatch(host)) {
      throw const _BadLink();
    }
    if (source is! Map<String, Object?> ||
        source.isEmpty ||
        source.length > 6) {
      throw const _BadLink();
    }
    final fields = <String, Object?>{};
    for (final entry in source.entries) {
      if (entry.key.toLowerCase() == 'host') {
        // Xray 26.11.9 принимает Host в старой форме, но рекомендует
        // переносить его в wsSettings.host. Два источника дают неоднозначность.
        final value = entry.value;
        if (host != null ||
            value is! String ||
            !RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9.-]{0,252}$').hasMatch(value)) {
          throw const _BadLink();
        }
        host = value;
      } else {
        fields[entry.key] = entry.value;
      }
    }
    final headers = WebSocketHeaders.checked(fields);
    if (headers == null && fields.isNotEmpty) throw const _BadLink();
    return (host: host, headers: headers);
  }

  // Обычный jsonDecode оставляет последнее значение при совпадении ключей.
  // Считаем прочитанные пары до и после сборки всех объектов, включая
  // вложенный словарь headers внутри VMess. Сам текст ошибки не возвращаем.
  static Map<String, Object?> _uniqueObject(String raw) {
    var read = 0;
    var kept = 0;
    try {
      final Object? result = jsonDecode(
        raw,
        reviver: (key, value) {
          if (key is String) read++;
          if (value is Map) kept += value.length;
          return value;
        },
      );
      if (result is Map<String, Object?> && read == kept) return result;
    } on FormatException {
      throw const _BadLink();
    }
    throw const _BadLink();
  }

  static void _checkStream(StreamSettings s, List<NodeIssue> issues) {
    if (!s.network.isSupported) issues.add(NodeIssue.removedTransport);
    if (s.security.type == SecurityType.tls &&
        s.security.allowInsecure &&
        s.security.pinnedPeerCertSha256 == null) {
      issues.add(NodeIssue.insecureIgnored);
    }
  }

  /// Правило ядра 26.11.9 (infra/conf/xray.go, requiresTransportSecurity):
  /// VLESS (encryption=none) и Trojan без TLS/REALITY разрешены только к
  /// частным адресам. Заглушки 0.0.0.0 под правило не попадают (частный адрес).
  static bool _plaintextProhibited(
    ProtocolSettings settings,
    StreamSettings stream,
    String host,
  ) {
    if (stream.security.type != SecurityType.none) return false;
    final applies = switch (settings) {
      VlessSettings(:final encryption) => encryption == 'none',
      TrojanSettings() => true,
      _ => false,
    };
    return applies && !isPrivateAddress(host);
  }

  /// Частный адрес: локальная сеть, loopback, link-local, «домашние» домены.
  static bool isPrivateAddress(String host) {
    final h = host.toLowerCase().replaceAll(RegExp(r'\.$'), '');
    final v4 = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$')
        .firstMatch(h);
    if (v4 != null) {
      final a = int.parse(v4.group(1)!);
      final b = int.parse(v4.group(2)!);
      return a == 10 ||
          a == 127 ||
          a == 0 ||
          (a == 172 && b >= 16 && b <= 31) ||
          (a == 192 && b == 168) ||
          (a == 169 && b == 254);
    }
    if (h.contains(':')) {
      return h == '::1' ||
          h.startsWith('fc') ||
          h.startsWith('fd') ||
          h.startsWith('fe80');
    }
    const privateSuffixes = [
      '.local',
      '.lan',
      '.localdomain',
      '.home.arpa',
      '.internal',
      '.localhost',
    ];
    return h == 'localhost' || privateSuffixes.any(h.endsWith);
  }

  static TransportType _transport(String name, List<NodeIssue> issues) =>
      switch (name.toLowerCase()) {
        'tcp' || 'raw' || '' => TransportType.raw,
        'ws' || 'websocket' => TransportType.ws,
        'grpc' || 'gun' => TransportType.grpc,
        'httpupgrade' => TransportType.httpUpgrade,
        'xhttp' || 'splithttp' => TransportType.xhttp,
        'kcp' || 'mkcp' => TransportType.kcp,
        'h2' || 'http' || 'h3' => TransportType.http2,
        'quic' => TransportType.quic,
        _ => throw const _BadLink(),
      };

  static SecurityType _security(
    String name,
    SecurityType fallback,
    List<NodeIssue> issues,
  ) => switch (name.toLowerCase()) {
    'tls' => SecurityType.tls,
    'reality' => SecurityType.reality,
    'none' || '0' || 'false' => SecurityType.none,
    '' => fallback,
    'xtls' => () {
      issues.add(NodeIssue.legacyXtls);
      return SecurityType.tls;
    }(),
    _ => throw const _BadLink(),
  };

  static String _required(String? value) {
    final v = value?.trim();
    if (v == null || v.isEmpty) throw const _BadLink();
    return v;
  }

  static int _port(int? port) =>
      port != null && port > 0 && port < 65536 ? port : throw const _BadLink();

  static String _host(String host) {
    final h = host.trim();
    if (h.isEmpty || h.contains(' ')) throw const _BadLink();
    // IPv6 храним без скобок: [2001:db8::1] → 2001:db8::1.
    return h.startsWith('[') && h.endsWith(']')
        ? h.substring(1, h.length - 1)
        : h;
  }

  /// Пустое имя → «адрес:порт», чтобы в списке было что показать.
  static String _nameOr(String? name, String host, int port) {
    final title = name == null ? '' : ServerDescription.title(name);
    if (title.trim().isNotEmpty) return title;
    return host.contains(':') ? '[$host]:$port' : '$host:$port';
  }
}

/// Внутренний сигнал «ссылка повреждена». Наружу не выходит.
class _BadLink implements Exception {
  const _BadLink();
}
