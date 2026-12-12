import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

/// Узел из полного JSON-конфига Xray (Remnawave XRAY_JSON, Happ-стиль).
abstract final class XrayJsonNodes {
  /// Протоколы «настоящих» серверов (а не служебных freedom/blackhole/dns).
  static const proxyProtocols = {
    'vless',
    'vmess',
    'trojan',
    'shadowsocks',
    'hysteria',
    'wireguard',
    'socks',
    'http',
  };

  /// Конфиг → узел. null — если в конфиге нет ни одного сервера.
  static XrayJsonNode? fromConfig(Map<String, Object?> config, String raw) {
    final outbounds = Json.list(config['outbounds']);
    if (outbounds == null) return null;
    final maps = outbounds.map(Json.map).whereType<Map<String, Object?>>();
    // Главный — с тегом `proxy`, иначе первый с протоколом сервера.
    final main =
        maps.where((o) => o['tag'] == 'proxy' && _isProxy(o)).firstOrNull ??
        maps.where(_isProxy).firstOrNull;
    if (main == null) return null;
    final summary = summarize(main);
    if (summary == null) return null;
    final remarks = Json.string(config['remarks']);
    return XrayJsonNode(
      name:
          remarks ??
          (summary.address.contains(':')
              ? '[${summary.address}]:${summary.port}'
              : '${summary.address}:${summary.port}'),
      config: config,
      mainOutbound: main,
      outboundSummary: summary,
      rawSource: raw,
    );
  }

  static bool _isProxy(Map<String, Object?> o) =>
      proxyProtocols.contains(Json.string(o['protocol'])?.toLowerCase());

  /// Адрес и порт сервера из outbound — во всех формах, что понимает Xray:
  /// плоская (`settings.address`), `vnext[]`, `servers[]`, WireGuard `peers[].endpoint`.
  static NodeSummary? summarize(Map<String, Object?> outbound) {
    final protocol = Json.string(outbound['protocol'])?.toLowerCase();
    final settings = Json.map(outbound['settings']) ?? const {};
    String? address;
    int? port;
    Map<String, Object?>? first(String key) =>
        Json.map(Json.list(settings[key])?.firstOrNull);
    final target = first('vnext') ?? first('servers');
    // У WireGuard address — список адресов интерфейса. Сервер задан в peers.
    if (settings['address'] is String && protocol != 'wireguard') {
      address = Json.string(settings['address']);
      port = Json.integer(settings['port']);
    } else if (target != null) {
      address = Json.string(target['address']);
      port = Json.integer(target['port']);
    } else if (first('peers') case final peer?) {
      final endpoint = Json.string(peer['endpoint']) ?? '';
      final colon = endpoint.lastIndexOf(':');
      if (colon > 0) {
        address = endpoint
            .substring(0, colon)
            .replaceAll(RegExp(r'[\[\]]'), '');
        port = int.tryParse(endpoint.substring(colon + 1));
      }
    }
    if (protocol == null ||
        address == null ||
        address.isEmpty ||
        port == null ||
        port < 1 ||
        port > 65535) {
      return null;
    }
    final stream = Json.map(outbound['streamSettings']) ?? const {};
    return NodeSummary(
      protocol: protocol,
      address: address,
      port: port,
      network: Json.string(stream['network']) ?? 'raw',
      security: Json.string(stream['security']) ?? 'none',
    );
  }
}
