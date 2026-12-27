import 'dart:io';

import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/subscription/xray_json_node.dart';
import 'package:pvpnass/domain/config/xray_profile_policy.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

/// Только явные контейнеры с готовыми профилями. Рекурсия по произвольным
/// полям могла бы сделать один выход или объект из routing отдельным узлом.
abstract final class ProfileDocument {
  static const _wrappers = [
    'profiles',
    'configs',
    'config',
    'data',
    'servers',
    'items',
    'links',
    'response',
  ];
  static Iterable<Object?> records(Object? input, [int level = 0]) sync* {
    if (level > 8) {
      yield null;
      return;
    }
    if (input is List) {
      for (final entry in input) {
        yield* records(entry, level + 1);
      }
      return;
    }
    if (input is String &&
        (input.trimLeft().startsWith('{') ||
            input.trimLeft().startsWith('['))) {
      yield* records(Json.tryDecode(input, uniqueKeys: true), level + 1);
      return;
    }
    final map = Json.map(input);
    if (map != null && !map.containsKey('outbounds')) {
      var wrapped = false;
      for (final key in map.keys.where(_wrappers.contains)) {
        wrapped = true;
        final name = Json.string(map['remarks']) ?? Json.string(map['name']);
        for (final inner in records(map[key], level + 1)) {
          if (name != null &&
              key == 'config' &&
              inner is Map<String, Object?> &&
              !inner.containsKey('remarks')) {
            yield {...inner, 'remarks': name};
          } else {
            yield inner;
          }
        }
      }
      if (wrapped) return;
    }
    yield input;
  }

  /// До синхронизации отсекаем ссылки на выходы и группы, которых нет
  /// в этом же документе. Точные возможности транспорта проверяет Xray.
  static XrayJsonNode? profile(Map<String, Object?> config, {String? raw}) {
    try {
      XrayProfilePolicy.validate(config);
    } on FormatException {
      return null;
    }
    final node = XrayJsonNodes.fromConfig(config, raw ?? Json.compact(config));
    // Уведомление панели станет разделителем, а не конфигурацией ядра.
    if (node == null || node.summary.address == '0.0.0.0') return node;
    for (final item in Json.list(config['outbounds'])!) {
      if (_unprotected(Json.map(item)!)) return null;
    }
    return node;
  }

  // Xray 26.11.9, infra/conf/xray.go: validateOutboundTransportSecurity.
  // Ядро проверяет каждый выход ещё до выбора маршрута, даже запасной.
  // Здесь уже проверены типы, имена полей и число адресов на выход.
  static bool _unprotected(Map<String, Object?> out) {
    final protocol = Json.string(out['protocol'])?.toLowerCase();
    if (protocol != 'vless' && protocol != 'trojan') return false;
    final stream = Json.map(out['streamSettings']);
    final security = Json.string(stream?['security'])?.toLowerCase();
    if (security == 'tls' || security == 'reality') return false;

    final settings = Json.map(out['settings'])!;
    final flat = settings['address'] != null;
    final servers = protocol == 'vless' ? 'vnext' : 'servers';
    final target = flat
        ? settings
        : Json.map(Json.list(settings[servers])!.single)!;
    final host = target['address']! as String;
    if (!_publicLiteral(host)) return false;
    if (protocol == 'trojan') return true;

    // У VLESS собственное шифрование допустимо и без TLS. В старой
    // записи оно задано для пользователя vnext, в новой — в settings.
    final user = flat
        ? settings
        : Json.map(Json.list(_field(target, 'users'))?.firstOrNull);
    final encryption = user == null ? null : _field(user, 'encryption');
    return encryption == null || encryption == '' || encryption == 'none';
  }

  static Object? _field(Map<String, Object?> map, String name) {
    for (final entry in map.entries) {
      if (entry.key.toLowerCase().replaceAll('ſ', 's') == name) {
        return entry.value;
      }
    }
    return null;
  }

  static bool _publicLiteral(String host) {
    final literal = host.startsWith('[') && host.endsWith(']')
        ? host.substring(1, host.length - 1)
        : host;
    // tryParse не делает DNS-запрос. Частные домены зависят от геобазы
    // текущего профиля, решение по ним остаётся за Xray.
    final ip = InternetAddress.tryParse(literal);
    if (ip == null) return false;
    final bytes = ip.rawAddress;
    var offset = 0;
    if (bytes.length == 16) {
      if (bytes[10] == 255 &&
          bytes[11] == 255 &&
          bytes.take(10).every((b) => b == 0)) {
        offset = 12;
      } else {
        return !(ip.isLoopback ||
            bytes[0] & 0xfe == 0xfc ||
            bytes[0] == 0xfe && bytes[1] & 0xc0 == 0x80);
      }
    }
    final a = bytes[offset];
    final b = bytes[offset + 1];
    return !(a == 10 ||
        a == 127 ||
        a == 172 && b >= 16 && b <= 31 ||
        a == 192 && b == 168 ||
        a == 169 && b == 254);
  }
}
