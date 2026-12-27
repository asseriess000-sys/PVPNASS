import 'dart:convert';

import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/data/sharing/pair_invite.dart';
import 'package:pvpnass/data/subscription/xray_json_node.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';

/// Проверка до открытия канала и после получения. Никакой загрузки по URL,
/// вложенных подписок, массивов, служебных команд или частичного импорта.
abstract final class PairServer {
  static ImportNodes? preview(String text) {
    final limit = PairKind.server.limit;
    if (text.isEmpty ||
        text.length > limit ||
        utf8.encode(text).length > limit ||
        text != text.trim() ||
        text.contains(
          RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\x7f\u202a-\u202e\u2066-\u2069]'),
        )) {
      return null;
    }
    try {
      final json = text.startsWith('{');
      if (json) {
        final config = Json.map(Json.tryDecode(text, uniqueKeys: true));
        if (config == null || !_singleServer(config)) return null;
      } else if (text.contains(RegExp(r'[\r\n\t]')) ||
          !LinkParser.isNodeLink(text)) {
        return null;
      }
      final result = ImportService.analyze(text);
      if (result is! ImportNodes) return null;
      final data = result.parsed;
      final expected = json
          ? SubscriptionFormat.xrayJsonObject
          : SubscriptionFormat.plainLinks;
      if (data.format != expected ||
          data.entries.length != 1 ||
          data.failures.isNotEmpty ||
          data.duplicatesRemoved != 0 ||
          data.entries.single is! NodeEntry) {
        return null;
      }
      final node = data.nodes.single.node;
      if (!node.isSupported ||
          node.rawSource != text ||
          json != (node is XrayJsonNode)) {
        return null;
      }
      return result;
    } on Object {
      // Ошибка разбора может содержать исходный текст с учётными данными.
      return null;
    }
  }

  /// Даже один объект Xray может объединять много серверов. Не передаём
  /// балансировщики, чужие входящие учётные записи и дополнительные узлы.
  static bool _singleServer(Map<String, Object?> config) {
    const allowed = {
      'remarks',
      'outbounds',
      'routing',
      'dns',
      'log',
      'stats',
      'policy',
      'inbounds',
    };
    if (config.keys.any((key) => !allowed.contains(key)) ||
        config.containsKey('inbounds') &&
            Json.list(config['inbounds'])?.isEmpty != true ||
        Json.map(config['routing'])?.containsKey('balancers') == true) {
      return false;
    }
    final outbounds = Json.list(config['outbounds']);
    if (outbounds == null) return false;
    var servers = 0;
    for (final item in outbounds) {
      final outbound = Json.map(item);
      if (outbound == null) return false;
      final protocol = Json.string(outbound['protocol'])?.toLowerCase();
      if (const {'freedom', 'blackhole', 'dns'}.contains(protocol)) continue;
      if (!XrayJsonNodes.proxyProtocols.contains(protocol) || ++servers > 1) {
        return false;
      }
      final settings = Json.map(outbound['settings']);
      if (settings == null) return false;
      var targets = settings['address'] is String ? 1 : 0;
      bool singleUser(Map<String, Object?> map) =>
          !map.containsKey('users') || Json.list(map['users'])?.length == 1;
      if (!singleUser(settings)) return false;
      for (final key in ['vnext', 'servers', 'peers']) {
        if (!settings.containsKey(key)) continue;
        final items = Json.list(settings[key]);
        if (items == null || items.length != 1) return false;
        final target = Json.map(items.single);
        if (target == null || !singleUser(target)) return false;
        targets++;
      }
      if (targets != 1) return false;
    }
    return servers == 1;
  }
}
