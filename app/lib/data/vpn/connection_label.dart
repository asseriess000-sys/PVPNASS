import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

enum ConnectionSource { link, profile, application }

/// Короткая подпись, которую показываем до согласия. Снимок хранится
/// только в памяти диалога, в нём нет URL, пароля и содержимого JSON.
class ConnectionLabel {
  const ConnectionLabel._(this.name, this.source);

  final String name;
  final ConnectionSource source;

  static ConnectionLabel? from(
    ServerNodeRow row,
    Map<String, String> settings, {
    ServerNode? parsed,
  }) {
    final node = parsed ?? NodeRows.toNode(row);
    if (node == null) return null;
    final ConnectionSource source;
    if (node is LinkNode) {
      source = ConnectionSource.link;
    } else {
      try {
        final options = ProviderOptions.forNodeConnection(
          settings,
          row.subscriptionId,
          node,
        );
        source = options['vpn.useProfileRules'] == 'off'
            ? ConnectionSource.application
            : ConnectionSource.profile;
      } on FormatException {
        return null;
      }
    }
    // Не выводим присланное вместо имени содержимое профиля или ссылку.
    final label = row.name.trim();
    final name =
        label.contains('://') ||
            label.startsWith('{') ||
            label.startsWith('[') && label.contains('"')
        ? row.protocol.toUpperCase()
        : label
              .replaceAll(
                RegExp(r'[\x00-\x1f\x7f\u202a-\u202e\u2066-\u2069]'),
                ' ',
              )
              .trim();
    return ConnectionLabel._(
      name.isEmpty ? row.protocol.toUpperCase() : name,
      source,
    );
  }

  /// До старта меняется не только сервер. Пользователь мог отключить
  /// правила панели, сохранив ту же строку в базе.
  Future<bool> sameSource(AppDatabase db, ServerNodeRow shown) async =>
      source == ConnectionSource.link ||
      from(shown, await db.settingsDao.all())?.source == source;
}
