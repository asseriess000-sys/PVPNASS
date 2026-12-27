import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/features/home/server_groups.dart';

/// Сначала учитываем вариант и правила. Только затем сравниваем задержки.
class AutomaticChoice {
  const AutomaticChoice({
    required this.current,
    required this.preferJson,
    this.runningProfile,
    this.protectPairs = false,
  });

  final ServerNodeRow? current;
  final bool preferJson;
  final bool? runningProfile;
  final bool protectPairs;
  static const lifetime = Duration(minutes: 5);

  static bool _json(ServerNodeRow row) =>
      row.providerJson != null || row.rawSource.trimLeft().startsWith('{');

  /// У некоторых панелей обычная ссылка в паре служит только подписью.
  /// Быстрый ответ и звёздочка не заменяют явный выбор этой ссылки.
  int? preferredVariant(ServerGroup group) {
    final profile = group.balancer;
    if (!protectPairs || !preferJson || profile == null) return null;
    return current?.id == group.first.id ? group.first.id : profile.id;
  }

  ServerNodeRow? candidate(ServerGroup group, List<ServerNodeRow> matches) {
    final previous = current;
    final previousId = previous?.id;
    if (protectPairs &&
        preferJson &&
        group.deferredLink &&
        previousId != group.first.id) {
      return null;
    }
    final keepVariant =
        previousId != null && group.variants.any((row) => row.id == previousId);
    final requiredVariant = preferredVariant(group);
    final useProfile =
        runningProfile ??
        (previous == null ? null : preferJson && _json(previous));
    final allowed = matches.where((row) {
      if (row.address == 'demo.invalid') return false;
      if (keepVariant && row.id != previousId) return false;
      if (requiredVariant != null && row.id != requiredVariant) return false;
      if (!preferJson && row.id == group.balancer?.id) return false;
      final profile = preferJson && _json(row);
      if (useProfile != null && useProfile != profile) return false;
      // Правила другой подписки могут направить часть трафика напрямую.
      if (useProfile == true &&
          previous?.subscriptionId != row.subscriptionId) {
        return false;
      }
      return true;
    });
    return allowed.where((row) => row.isFavorite).firstOrNull ??
        allowed.where((row) => row.id == group.balancer?.id).firstOrNull ??
        allowed.firstOrNull;
  }

  bool supported(ServerNodeRow row) {
    final node = NodeRows.toNode(row);
    if (node == null ||
        !node.isSupported ||
        node.summary.address == 'demo.invalid') {
      return false;
    }
    if (node is XrayJsonNode && !preferJson) {
      // Замер балансировщика не описывает отдельный выход из него.
      final route = Json.map(node.config['routing']);
      if (Json.list(route?['balancers'])?.isNotEmpty == true) return false;
    }
    return true;
  }

  static bool recent(DateTime? at, DateTime now) =>
      at != null && !at.isAfter(now) && now.difference(at) <= lifetime;

  ServerNodeRow? best(
    Iterable<ServerNodeRow> rows,
    int? Function(ServerNodeRow) latency,
  ) {
    ServerNodeRow? winner;
    var minimum = 0x7fffffff;
    for (final row in rows) {
      final ms = latency(row);
      if (ms == null || ms <= 0 || ms > minimum) continue;
      if (ms == minimum && current?.id != row.id) continue;
      if (!supported(row)) continue;
      winner = row;
      minimum = ms;
    }
    return winner;
  }
}
