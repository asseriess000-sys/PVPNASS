import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

/// Явно выбранная ссылка без балансира или дополнительных выходов панели.
LinkNode? selectorEndpoint(ServerNodeRow row) {
  if (row.kind != 'server' ||
      row.address == 'demo.invalid' ||
      row.rawSource.trimLeft().startsWith('{')) {
    return null;
  }
  final parsed = LinkParser.parse(row.rawSource);
  return parsed is LinkParsed && parsed.node.isSupported ? parsed.node : null;
}

Future<List<ResolvedSelector>> resolveSelectors(
  AppDatabase db,
  Map<String, String> settings,
  ServerNode primary,
) async {
  if (settings['vpn.customRouting'] == 'off' ||
      primary is XrayJsonNode && settings['vpn.useProfileRules'] != 'off') {
    return const [];
  }
  final groups = SiteSelector.decode(settings[SiteSelector.key]);
  final resolved = <ResolvedSelector>[];
  for (final g in groups.where((g) => g.enabled)) {
    final target = g.target;
    if (target == null) {
      resolved.add((group: g, node: null));
      continue;
    }
    final row = await db.serverNodesDao.byId(target);
    final node = row == null ? null : selectorEndpoint(row);
    if (node == null) throw const FormatException();
    resolved.add((group: g, node: node));
  }
  return resolved;
}
