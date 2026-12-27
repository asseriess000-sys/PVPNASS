import 'dart:convert';

import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/parsers/link_encoder.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_description.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

/// Обычные URL по http(s):// в приложении обозначают подписку. Для
/// HTTP-прокси мастер формирует один явный исходящий узел Xray.
abstract final class ManualProfileCodec {
  static Map<String, Object?> _http(LinkNode node) {
    final o = node.outbound;
    final s = o.settings as HttpSettings;
    final sec = o.stream.security;
    return {
      'remarks': node.name,
      'meta': {'pvpnassManualHttp': 1},
      'outbounds': [
        {
          'tag': 'proxy',
          'protocol': 'http',
          'settings': {
            'address': o.address,
            'port': o.port,
            'user': ?s.user,
            'pass': ?s.pass,
          },
          if (sec.type == SecurityType.tls)
            'streamSettings': {
              'network': 'raw',
              'security': 'tls',
              'tlsSettings': {'serverName': ?sec.serverName},
            },
        },
      ],
    };
  }

  /// Мастер можно открывать только для собственной минимальной формы.
  /// Проверка структурного равенства включает все поля и вложенные списки.
  static LinkNode? simpleHttp(XrayJsonNode source) {
    final o = source.mainOutbound;
    if (o['protocol'] != 'http' ||
        Json.map(source.config['meta'])?['pvpnassManualHttp'] != 1) {
      return null;
    }
    final settings = Json.map(o['settings']);
    final stream = Json.map(o['streamSettings']);
    final tls = Json.map(stream?['tlsSettings']);
    final node = LinkNode(
      name: source.name,
      rawSource: source.rawSource,
      outbound: ProxyOutbound(
        address: source.summary.address,
        port: source.summary.port,
        settings: ProtocolSettings.http(
          user: Json.string(settings?['user']),
          pass: Json.string(settings?['pass']),
        ),
        stream: StreamSettings(
          security: SecurityOptions(
            type: stream?['security'] == 'tls'
                ? SecurityType.tls
                : SecurityType.none,
            serverName: Json.string(tls?['serverName']),
          ),
        ),
      ),
    );
    return source.copyWith(config: _http(node)) == source ? node : null;
  }

  static String encode(LinkNode? old, LinkNode next) {
    if (next.outbound.protocol == ProxyProtocol.http) {
      if (old != null && old.rawSource.trimLeft().startsWith('{')) {
        _object(old.rawSource);
      }
      return Json.compact(_http(next));
    }
    final encoded = LinkEncoder.encode(
      old == null ? next : next.copyWith(rawSource: old.rawSource),
      vmessUri: true,
    );
    if (old == null) return encoded;

    final source = _Parts(old.rawSource);
    if (next.outbound.protocol == ProxyProtocol.vmess &&
        !source.head.contains('@')) {
      // В v2rayN-варианте меняем нужные поля в оригинальном JSON.
      // Нестандартные вложенные данные провайдера остаются в нём.
      final data = _vmess(source.head);
      final before = _vmess(LinkEncoder.encode(old));
      final after = _vmess(LinkEncoder.encode(next));
      for (final key in {...before.keys, ...after.keys}) {
        if (Json.compact(before[key]) == Json.compact(after[key])) continue;
        if (!after.containsKey(key)) {
          data.remove(key);
        } else if (key == 'ps' && data['ps'] is String) {
          data[key] = next.name + _caption(data['ps']! as String);
        } else {
          data[key] = after[key];
        }
      }
      return 'vmess://${TextCodecs.toBase64(Json.compact(data))}${source.query}${source.fragment}';
    }

    final before = _Parts(LinkEncoder.encode(old, vmessUri: true));
    final after = _Parts(encoded);
    final settings = next.outbound;
    final keys = <String, String>{
      if (settings.protocol == ProxyProtocol.wireguard) ...{
        'public_key': 'publickey',
        'psk': 'presharedkey',
        'ip': 'address',
      } else if (settings.protocol == ProxyProtocol.hysteria2) ...{
        'peer': 'sni',
        'obfspassword': 'obfs-password',
      } else if (const {
        ProxyProtocol.vmess,
        ProxyProtocol.vless,
        ProxyProtocol.trojan,
      }.contains(settings.protocol)) ...{
        'peer': 'sni',
        'servername': 'sni',
        'fingerprint': 'fp',
        'publickey': 'pbk',
        'shortid': 'sid',
        'spiderx': 'spx',
        'service_name': 'servicename',
        'header': 'headertype',
        if (settings.protocol == ProxyProtocol.vmess) 'scy': 'encryption',
        if (settings.stream.network == TransportType.grpc &&
            settings.stream.path == null)
          'path': 'servicename',
      },
    };
    String keyOf(String entry) {
      final key = TextCodecs.percentDecode(entry.split('=').first)
          .toLowerCase();
      return keys[key] ?? key;
    }

    final original = {for (final p in before.pairs) keyOf(p): p};
    final modified = {for (final p in after.pairs) keyOf(p): p};
    final changes = {...original.keys, ...modified.keys}
      ..removeWhere((k) => original[k] == modified[k]);
    final result = [
      for (final part in source.pairs)
        if (!changes.contains(keyOf(part))) part,
      for (final k in changes)
        if (modified[k] != null) modified[k]!,
    ];
    // Даже повторяющиеся неизвестные поля, пустые значения и все
    // нетронутые параметры сохраняются побайтно в исходной кодировке.
    var head = source.head;
    if (before.head != after.head ||
        settings.protocol == ProxyProtocol.hysteria2 &&
            changes.contains('mport')) {
      head = after.authority + source.path;
      if (settings.protocol == ProxyProtocol.hysteria2 &&
          !changes.contains('mport') &&
          modified['mport'] != null &&
          !source.pairs.any((p) => keyOf(p) == 'mport')) {
        // В исходном адресе интервалы могли быть в порте вместо ?mport=.
        result.add(modified['mport']!);
      }
    }
    final query = result.isEmpty ? '' : '?${result.join('&')}';
    var fragment = source.fragment;
    if (next.name != old.name) {
      final name = fragment.isEmpty
          ? ''
          : TextCodecs.percentDecode(fragment.substring(1));
      fragment = '#${TextCodecs.percentEncode(next.name + _caption(name))}';
    }
    return '$head$query$fragment';
  }

  static String _caption(String original) =>
      original.substring(ServerDescription.title(original).length);

  static Map<String, Object?> _vmess(String link) {
    final decoded = TextCodecs.base64Text(
      link.substring(link.indexOf('://') + 3),
    );
    if (decoded == null) throw const FormatException();
    return _object(decoded);
  }

  static Map<String, Object?> _object(String input) {
    var read = 0;
    var kept = 0;
    final Object? result = jsonDecode(
      input,
      reviver: (key, value) {
        if (key is String) read++;
        if (value is Map) kept += value.length;
        return value;
      },
    );
    if (result is! Map<String, Object?> || read != kept) {
      throw const FormatException();
    }
    return result;
  }
}

/// Режем текст по тем же границам, что и LinkUri. Не используем Uri.queryParameters,
/// чтобы не превратить "+" в пробел и не потерять повторы ключей.
class _Parts {
  _Parts(String raw) {
    final hash = raw.indexOf('#');
    fragment = hash < 0 ? '' : raw.substring(hash);
    final base = hash < 0 ? raw : raw.substring(0, hash);
    final q = base.indexOf('?');
    head = q < 0 ? base : base.substring(0, q);
    query = q < 0 ? '' : base.substring(q);
    final at = head.lastIndexOf('@');
    final slash = head.indexOf('/', at < 0 ? head.indexOf('://') + 3 : at + 1);
    authority = slash < 0 ? head : head.substring(0, slash);
    path = slash < 0 ? '' : head.substring(slash);
  }
  late final String head;
  late final String query;
  late final String fragment;
  late final String authority;
  late final String path;
  List<String> get pairs =>
      query.isEmpty ? const [] : query.substring(1).split('&');
}
