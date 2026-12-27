import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/subscription/stable_key.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';

/// Собирает локальные файлы до предпросмотра. Правила из разных полных
/// профилей нельзя потерять при совпадении их основного адреса.
final class NodePackage {
  static const limit = 4096;
  final _nodes = <String, NodeEntry>{};
  var _duplicates = 0;
  bool _wireguard = false;

  bool get isEmpty => _nodes.isEmpty;

  void add(ImportNodes data) {
    final parsed = data.parsed;
    if (parsed.failures.isNotEmpty || parsed.entries.isEmpty) {
      throw const FormatException();
    }
    _duplicates += parsed.duplicatesRemoved;
    _wireguard |= parsed.format == SubscriptionFormat.wireguardConfig;
    for (final entry in parsed.nodes) {
      final node = entry.node;
      if (!node.isSupported || _nodes.length + _duplicates >= limit) {
        throw const FormatException();
      }
      final key = node is XrayJsonNode
          ? StableKey.profileVariant(node)
          : StableKey.of(node);
      if (_nodes.containsKey(key)) {
        _duplicates++;
      } else {
        _nodes[key] = entry.copyWith(stableKey: key);
      }
    }
  }

  ImportNodes preview() {
    if (_nodes.isEmpty) throw const FormatException();
    return ImportNodes(
      ParsedSubscription(
        format: _wireguard
            ? SubscriptionFormat.wireguardConfig
            : SubscriptionFormat.plainLinks,
        entries: _nodes.values.toList(),
        duplicatesRemoved: _duplicates,
      ),
    );
  }
}
