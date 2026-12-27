import 'package:drift/drift.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/data/subscription/xray_json_node.dart';
import 'package:pvpnass/domain/nodes/server_description.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';

/// Перевод записей подписки в строки базы и обратно.
///
/// В базе храним исходник узла (ссылку или JSON) и краткие поля для списка.
/// Полную модель восстанавливаем разбором исходника: так ничего не теряется
/// (даже неизвестные параметры), а формат базы не зависит от модели.
abstract final class NodeRows {
  static const kindServer = 'server';

  // Строки Drift неизменяемы. После обновления объект новый, а прежний
  // вместе с подписью можно убрать из памяти. Не держим копию исходника.
  static final _captions = Expando<({String? text})>();

  static String? description(ServerNodeRow row, {required bool metadata}) {
    if (row.kind != kindServer) return null;
    if (!metadata) return ServerDescription.fromLink(row.rawSource);
    final cached = _captions[row];
    if (cached != null) return cached.text;
    final raw = row.rawSource.trimLeft();
    String? value;
    if (!raw.startsWith('{') && !raw.startsWith('[')) {
      value = ServerDescription.fromLink(raw);
    }
    final json = row.providerJson ?? raw;
    if (value == null &&
        json.length <= 1024 * 1024 &&
        json.trimLeft().startsWith('{') &&
        json.contains('serverDescription')) {
      value = ServerDescription.profile(Json.tryDecode(json, uniqueKeys: true));
    }
    _captions[row] = (text: value);
    return value;
  }

  static ServerNodesCompanion toRow(
    SubscriptionEntry entry, {
    int? subscriptionId,
  }) => switch (entry) {
    NodeEntry(:final node, :final stableKey) => ServerNodesCompanion.insert(
      subscriptionId: Value(subscriptionId),
      stableKey: stableKey,
      kind: const Value(kindServer),
      name: node.name,
      protocol: node.summary.protocol,
      address: node.summary.address,
      port: node.summary.port,
      network: Value(node.summary.network),
      security: Value(node.summary.security),
      rawSource: node.rawSource,
    ),
    SubscriptionSeparator(:final title, :final kind, :final stableKey) =>
      ServerNodesCompanion.insert(
        subscriptionId: Value(subscriptionId),
        stableKey: stableKey,
        kind: Value(kind.name),
        name: title,
        protocol: '',
        address: '',
        port: 0,
        rawSource: '',
      ),
  };

  /// Строка базы → сервер. null — если это разделитель или исходник
  /// больше не разбирается (например, после обновления парсера).
  static ServerNode? toNode(ServerNodeRow row) {
    if (row.kind != kindServer) return null;
    final raw = row.providerJson ?? row.rawSource;
    final ServerNode? node;
    if (raw.trimLeft().startsWith('{')) {
      final config = Json.map(Json.tryDecode(raw, uniqueKeys: true));
      node = config == null ? null : XrayJsonNodes.fromConfig(config, raw);
    } else {
      // Повреждённое поле дополнительных правил не может быть новой
      // ссылкой или разрешением вернуться к ссылке без этих правил.
      if (row.providerJson != null) return null;
      final r = LinkParser.parse(raw);
      node = r is LinkParsed ? r.node : null;
    }
    // Имя из базы: пользователь мог переименовать узел (позже, Этап 3.8).
    return switch (node) {
      final LinkNode n => n.copyWith(name: row.name),
      final XrayJsonNode n => n.copyWith(name: row.name),
      null => null,
    };
  }

  static SeparatorKind? separatorKind(ServerNodeRow row) =>
      SeparatorKind.values.where((k) => k.name == row.kind).firstOrNull;
}
