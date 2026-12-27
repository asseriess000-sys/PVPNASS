import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

/// Энкодеры «обратно в ссылку» — для кнопки «поделиться» (QR, копировать).
///
/// Главное свойство (проверяется тестами): `parse(encode(узел)) == узел`.
/// То есть ничего не теряется, включая неизвестные параметры из `extra`.
/// Формат выбираем самый совместимый с другими клиентами: стандарт XTLS
/// для vless/trojan, base64-JSON v2rayN для vmess, SIP002 для ss.
abstract final class LinkEncoder {
  static String encode(LinkNode node, {bool vmessUri = false}) {
    final o = node.outbound;
    final name = TextCodecs.percentEncode(node.name);
    return switch (o.settings) {
      final VlessSettings s =>
        'vless://${_enc(s.id)}@${_hostPort(o)}'
            '${_query(node, [('type', o.stream.network.linkName), ('encryption', s.encryption), ('flow', s.flow), ..._streamParams(o.stream)])}'
            '#$name',
      final TrojanSettings s =>
        'trojan://${_enc(s.password)}@${_hostPort(o)}'
            '${_query(node, [('type', o.stream.network.linkName), ..._streamParams(o.stream)])}'
            '#$name',
      // При ручном изменении VMess-URI сохраняем и расширения XTLS,
      // для которых нет поля в классической записи v2rayN.
      final VmessSettings s when vmessUri =>
        'vmess://${_enc(s.id)}@${_hostPort(o)}'
            '${_query(node, [('type', o.stream.network.linkName), ('encryption', s.security), ('aid', s.alterId.toString()), ..._streamParams(o.stream)])}'
            '#$name',
      final VmessSettings s => _vmess(node, s),
      final ShadowsocksSettings s => _shadowsocks(node, s, name),
      final Hysteria2Settings s =>
        'hysteria2://${_enc(s.auth)}@${_hostPort(o)}/'
            '${_query(node, [('sni', o.stream.security.serverName), ('fp', o.stream.security.fingerprint), ('alpn', _join(o.stream.security.alpn)), ('mport', s.hopPorts), ('mportHopInt', s.hopInterval?.toString()), ('up', s.upMbps?.toString()), ('down', s.downMbps?.toString()), ('obfs', s.obfs), ('obfs-password', s.obfsPassword), ('insecure', o.stream.security.allowInsecure ? '1' : null), ('pinSHA256', o.stream.security.pinnedPeerCertSha256), ('vcn', o.stream.security.verifyPeerCertByName), ('fm', _json(o.stream.finalmask))])}'
            '#$name',
      final WireguardSettings s =>
        'wireguard://${_enc(s.secretKey)}@${_hostPort(o)}/'
            '${_query(node, [('publickey', s.publicKey), ('presharedkey', s.preSharedKey), ('address', _join(s.addresses)), ('allowedIPs', _join(s.allowedIPs)), ('dns', _join(s.dns)), ('reserved', _join(s.reserved.map((r) => '$r').toList())), ('mtu', s.mtu?.toString()), ('keepalive', s.keepAlive?.toString())])}'
            '#$name',
      final SocksSettings s =>
        'socks://${_userPass(s.user, s.pass, base64: true)}${_hostPort(o)}'
            '${_query(node, const [])}'
            '#$name',
      final HttpSettings s =>
        'http://${_userPass(s.user, s.pass, base64: false)}${_hostPort(o)}'
            '${_query(node, const [])}'
            '#$name',
    };
  }

  /// Параметры транспорта и TLS/REALITY в стиле ссылок XTLS.
  static List<(String, String?)> _streamParams(StreamSettings s) {
    final sec = s.security;
    return [
      ('security', sec.type.xrayName),
      ('sni', sec.serverName),
      ('fp', sec.fingerprint),
      ('alpn', _join(sec.alpn)),
      ('pbk', sec.publicKey),
      ('sid', sec.shortId),
      ('spx', sec.spiderX),
      ('pqv', sec.mldsa65Verify),
      ('pcs', sec.pinnedPeerCertSha256),
      ('vcn', sec.verifyPeerCertByName),
      ('ech', sec.echConfigList),
      ('allowInsecure', sec.allowInsecure ? '1' : null),
      ('headerType', s.headerType),
      ('host', s.host),
      ('path', s.path),
      ('serviceName', s.serviceName),
      ('authority', s.authority),
      ('mode', s.mode),
      ('seed', s.seed),
      ('heartbeatPeriod', s.heartbeatPeriod?.toString()),
      if (s.network == TransportType.ws)
        ('headers', _json(s.wsHeaders?.values)),
      ('extra', _json(s.xhttpExtra)),
      ('fm', _json(s.finalmask)),
    ];
  }

  /// vmess — base64(JSON) в формате v2rayN «v: 2»: его понимают все клиенты.
  static String _vmess(LinkNode node, VmessSettings s) {
    final o = node.outbound;
    final st = o.stream;
    final sec = st.security;
    // Обратное соответствие полей type/host/path для разных транспортов.
    final (type, host, path) = switch (st.network) {
      TransportType.kcp => (st.headerType, st.host, st.seed),
      TransportType.grpc => (st.mode, st.authority, st.serviceName),
      TransportType.xhttp => (st.mode, st.host, st.path),
      _ => (st.headerType, st.host, st.path),
    };
    final json = <String, Object?>{
      'v': '2',
      'ps': node.name,
      'add': o.address,
      'port': '${o.port}',
      'id': s.id,
      'aid': '${s.alterId}',
      'scy': s.security,
      'net': st.network.linkName,
      'type': ?type,
      'host': host ?? '',
      'path': path ?? '',
      if (st.network == TransportType.ws) ...{
        'headers': ?st.wsHeaders?.values,
        'heartbeatPeriod': ?st.heartbeatPeriod,
      },
      'tls': sec.type == SecurityType.none ? '' : sec.type.xrayName,
      'sni': ?sec.serverName,
      'alpn': ?_join(sec.alpn),
      'fp': ?sec.fingerprint,
      if (sec.allowInsecure) 'allowInsecure': '1',
      'pbk': ?sec.publicKey,
      'sid': ?sec.shortId,
      'spx': ?sec.spiderX,
      'pqv': ?sec.mldsa65Verify,
      'pcs': ?sec.pinnedPeerCertSha256,
      'vcn': ?sec.verifyPeerCertByName,
      'ech': ?sec.echConfigList,
      'extra': ?st.xhttpExtra,
      'fm': ?st.finalmask,
      ...node.extra,
    };
    return 'vmess://${TextCodecs.toBase64(Json.compact(json))}';
  }

  /// ss — SIP002. Для Shadowsocks-2022 userinfo по стандарту НЕ base64,
  /// а `метод:пароль` в %-кодировке; для остальных — base64url.
  static String _shadowsocks(
    LinkNode node,
    ShadowsocksSettings s,
    String name,
  ) {
    final o = node.outbound;
    final userInfo = s.method.startsWith('2022-')
        ? '${_enc(s.method)}:${_enc(s.password)}'
        : TextCodecs.toBase64Url('${s.method}:${s.password}');
    final plugin = s.plugin == null
        ? null
        : s.pluginOptions == null
        ? s.plugin
        : '${s.plugin};${s.pluginOptions}';
    final query = _query(node, [('plugin', plugin)]);
    return 'ss://$userInfo@${_hostPort(o)}${query.isEmpty ? '' : '/$query'}#$name';
  }

  static String _userPass(String? user, String? pass, {required bool base64}) {
    if (user == null && pass == null) return '';
    final creds = pass == null ? user ?? '' : '${user ?? ''}:$pass';
    return base64
        ? '${TextCodecs.toBase64Url(creds)}@'
        : '${_enc(user ?? '')}${pass == null ? '' : ':${_enc(pass)}'}@';
  }

  static String _enc(String v) => TextCodecs.percentEncode(v);

  static String _host(String address) =>
      address.contains(':') ? '[$address]' : address;

  static String _hostPort(ProxyOutbound o) => '${_host(o.address)}:${o.port}';

  static String? _join(List<String> values) =>
      values.isEmpty ? null : values.join(',');

  static String? _json(Map<String, Object?>? v) =>
      v == null ? null : Json.compact(v);

  /// `?k=v&…` из пар; пустые значения пропускаем, повторы ключей — тоже.
  static String _query(LinkNode node, List<(String, String?)> pairs) {
    final seen = <String>{};
    final parts = <String>[];
    for (final (k, v) in pairs) {
      if (v == null || v.isEmpty || !seen.add(k.toLowerCase())) continue;
      parts.add('${_enc(k)}=${_enc(v)}');
    }
    if (node.extra.isNotEmpty) {
      parts.addAll(_extensions(node, seen));
    }
    return parts.isEmpty ? '' : '?${parts.join('&')}';
  }

  /// Модель хранит последнее значение расширения. Если его не меняли,
  /// возвращаем все повторы в исходном порядке, в том числе флаги без '='.
  static Iterable<String> _extensions(LinkNode node, Set<String> seen) sync* {
    final raw = node.rawSource.split('#').first;
    final start = raw.indexOf('?');
    final source = <(String, String)>[];
    final last = <String, String>{};
    if (start >= 0) {
      for (final part in raw.substring(start + 1).split('&')) {
        final eq = part.indexOf('=');
        final key = TextCodecs.percentDecode(
          eq < 0 ? part : part.substring(0, eq),
        );
        if (!node.extra.containsKey(key) || seen.contains(key.toLowerCase())) {
          continue;
        }
        last[key] = eq < 0
            ? ''
            : TextCodecs.percentDecode(part.substring(eq + 1));
        source.add((key, part));
      }
    }
    for (final (key, part) in source) {
      if (node.extra[key] == last[key]) yield part;
    }
    for (final e in node.extra.entries) {
      if (last[e.key] != e.value && !seen.contains(e.key.toLowerCase())) {
        yield '${_enc(e.key)}=${_enc(e.value)}';
      }
    }
  }
}
