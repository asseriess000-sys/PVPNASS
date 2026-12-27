import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';

/// Панель может дополнить ссылку одноимённым набором выходов. Это два
/// разных подключения. Объединяем только их представление в списке.
class ServerGroup {
  const ServerGroup(this.first, [this.balancer])
    : balancedOnly = false,
      deferredLink = false;
  const ServerGroup._visible(this.first, this.balancedOnly, this.deferredLink)
    : balancer = null;

  final ServerNodeRow first;
  final ServerNodeRow? balancer;
  final bool balancedOnly;
  // Одно имя не доказывает соответствие между несколькими профилями.
  // Для такой ссылки оставляем ручной выбор, не склеивая строки.
  final bool deferredLink;

  /// Фильтр скрыл второй вариант. Сохраняем подпись балансировщика,
  /// не предлагая скрытый адрес в меню или для парного замера.
  ServerGroup visibleOnly(ServerNodeRow row) =>
      ServerGroup._visible(row, balancer?.id == row.id, deferredLink);

  Iterable<ServerNodeRow> get variants => [first, ?balancer];

  /// Имя после # у одной и той же ссылки может быть разным. Проверка
  /// нужна только при открытии меню, без сохранения адреса или ключей.
  bool sharesLink(Iterable<ServerNodeRow> rows) {
    if (balancer == null || first.subscriptionId == null) return false;
    final link = first.rawSource.split('#').first;
    if (link.isEmpty) return false;
    return rows.any(
      (row) =>
          row.subscriptionId == first.subscriptionId &&
          row.kind == NodeRows.kindServer &&
          row.providerJson == null &&
          row.name.trim() != first.name.trim() &&
          !row.rawSource.trimLeft().startsWith('{') &&
          row.rawSource.split('#').first == link,
    );
  }

  // Только для первого импорта. Соблюдаем порядок панели и тот же вариант,
  // который показывает список. Выбор не запускает сеанс или пинг.
  static int? firstUsable(
    List<ServerNodeRow> rows, {
    bool protectPairs = false,
  }) {
    for (final group in collect(rows)) {
      if (group.first.kind != NodeRows.kindServer) continue;
      if (protectPairs && group.deferredLink) continue;
      for (final row in [?group.balancer, group.first]) {
        if (row.address != 'demo.invalid' &&
            NodeRows.toNode(row)?.isSupported == true) {
          return row.id;
        }
      }
    }
    return null;
  }

  static List<ServerGroup> collect(List<ServerNodeRow> rows) {
    final byName = <(int, String), List<ServerNodeRow>>{};
    for (final row in rows) {
      final id = row.subscriptionId;
      if (id == null ||
          row.kind != NodeRows.kindServer ||
          row.name.trim().isEmpty) {
        continue;
      }
      (byName[(id, row.name.trim())] ??= []).add(row);
    }
    final pairs = <int, ServerNodeRow>{};
    final nested = <int>{};
    for (final group in byName.values) {
      if (group.length != 2) continue;
      // Некоторые панели возвращают профиль с балансировкой перед ссылкой.
      final [a, b] = group;
      final (link, profile) = a.rawSource.trimLeft().startsWith('{')
          ? (b, a)
          : (a, b);
      if (link.providerJson != null ||
          link.rawSource.trimLeft().startsWith('{') ||
          !profile.rawSource.trimLeft().startsWith('{')) {
        continue;
      }
      final config = Json.map(Json.tryDecode(profile.rawSource));
      final routing = Json.map(config?['routing']);
      if (Json.list(routing?['balancers'])?.isNotEmpty != true) continue;
      pairs[link.id] = profile;
      nested.add(profile.id);
    }
    final deferred = <int>{};
    bool bare(ServerNodeRow row) =>
        row.providerJson == null && !row.rawSource.trimLeft().startsWith('{');
    for (final group in byName.values) {
      if (group.length < 2 ||
          !group.any((r) => bare(r) && !pairs.containsKey(r.id))) {
        continue;
      }
      if (group.any(
        (r) =>
            !bare(r) &&
            r.address != 'demo.invalid' &&
            NodeRows.toNode(r)?.isSupported == true,
      )) {
        deferred.addAll(group.where(bare).map((r) => r.id));
      }
    }
    return [
      for (final row in rows)
        if (!nested.contains(row.id))
          if (deferred.contains(row.id))
            ServerGroup._visible(row, false, true)
          else
            ServerGroup(row, pairs[row.id]),
    ];
  }
}
