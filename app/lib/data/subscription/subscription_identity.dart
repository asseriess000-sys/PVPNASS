part of 'subscription_repository.dart';

/// У двух записей с одинаковым главным выходом может быть разный маршрут.
/// Прикреплённый JSON участвует наравне с самостоятельным. Положение и
/// название соседней ссылки не позволяют переносить выбор или избранное.
abstract final class _ProfileIdentity {
  // Временный ключ только для сравнения. В поступившем списке таких нет.
  static const _retired = 'retired:';
  static bool retired(ServerNodeRow row) => row.stableKey.startsWith(_retired);

  // Когда из нескольких маршрутов остался один, базовый j1 уже не
  // гарантирует, что в следующей выдаче вернут тот же маршрут. Сохраняем
  // старый id с существующим ключом полного JSON. Отдельная история
  // маршрутов и новая схема БД для этого не нужны.
  static void preserveLastVariant(
    Map<String, XrayJsonNode> before,
    Map<String, XrayJsonNode> after,
    Map<String, String> matches,
    Map<String, String> variants,
    Map<String, String> retained,
  ) {
    final past = <String, int>{};
    final bases = <String, String>{};
    final current = <String, int>{};
    for (final node in before.values) {
      final base = StableKey.of(node);
      past[base] = (past[base] ?? 0) + 1;
    }
    if (!past.values.any((n) => n > 1)) return;
    after.forEach((key, node) {
      final base = bases[key] = StableKey.of(node);
      current[base] = (current[base] ?? 0) + 1;
    });
    for (final key in after.keys) {
      final base = bases[key]!;
      final prior = matches[key];
      final variant = variants[key]!;
      if (prior == null ||
          !before.containsKey(prior) ||
          prior.startsWith('j1d:') ||
          before.containsKey(variant) ||
          (past[base] ?? 0) < 2 ||
          current[base] != 1) {
        continue;
      }
      matches[key] = variant;
      retained[prior] = variant;
    }
  }

  static Map<String, String> attached(
    List<ServerNodeRow> rows,
    List<SubscriptionEntry> entries,
    Map<String, String> profiles,
    Map<String, String> renamed,
  ) {
    if (profiles.isEmpty && !rows.any((row) => row.providerJson != null)) {
      return renamed;
    }
    // Не разбираем повторно тысячи больших JSON, если даже по адресу и
    // порту у них нет общих выходов. Идентичность проверяем по полному JSON.
    final previous = <(String, int), List<ServerNodeRow>>{};
    final next = <(String, int), List<NodeEntry>>{};
    final attached = <(String, int)>{};
    for (final row in rows) {
      if (row.providerJson == null &&
          !row.rawSource.trimLeft().startsWith('{')) {
        continue;
      }
      final key = (row.address.toLowerCase(), row.port);
      (previous[key] ??= []).add(row);
      if (row.providerJson != null) attached.add(key);
    }
    for (final item in entries.whereType<NodeEntry>()) {
      final paired = profiles.containsKey(item.stableKey);
      if (!paired && item.node is! XrayJsonNode) continue;
      final server = item.node.summary;
      final key = (server.address.toLowerCase(), server.port);
      (next[key] ??= []).add(item);
      if (paired) attached.add(key);
    }
    final result = {...renamed};
    for (final key in attached) {
      final old = previous[key];
      final incoming = next[key];
      if (old == null ||
          incoming == null ||
          old.length == 1 && incoming.length == 1) {
        continue;
      }
      final before = <String, Map<String, XrayJsonNode>>{};
      final after = <String, Map<String, XrayJsonNode>>{};
      for (final row in old) {
        final node = NodeRows.toNode(row);
        if (node is! XrayJsonNode) {
          throw const SubscriptionFailure(
            SubscriptionFailureCode.missingProfile,
          );
        }
        (before[StableKey.of(node)] ??= {})[row.stableKey] = node;
      }
      for (final entry in incoming) {
        final raw = profiles[entry.stableKey];
        final config = raw == null
            ? null
            : Json.map(Json.tryDecode(raw, uniqueKeys: true));
        final node = raw == null || config == null
            ? entry.node
            : XrayJsonNodes.fromConfig(config, raw);
        if (node is! XrayJsonNode) {
          throw const SubscriptionFailure(
            SubscriptionFailureCode.missingProfile,
          );
        }
        (after[StableKey.of(node)] ??= {})[entry.stableKey] = node;
      }
      for (final bucket in before.entries) {
        final prior = bucket.value;
        final fresh = after[bucket.key];
        if (fresh == null || prior.length == 1 && fresh.length == 1) continue;
        _align(prior, fresh, result);
      }
    }
    if (result.isEmpty) return renamed;
    final destinations = <String>{};
    for (final row in rows) {
      if (!destinations.add(result[row.stableKey] ?? row.stableKey)) {
        // Не присоединяем два разных прежних профиля к одной новой строке.
        throw const SubscriptionFailure(SubscriptionFailureCode.missingProfile);
      }
    }
    return result;
  }

  static void _align(
    Map<String, XrayJsonNode> before,
    Map<String, XrayJsonNode> after,
    Map<String, String> changes,
  ) {
    final current = after.keys.toSet();
    for (final ignoreName in [false, true]) {
      if (before.isEmpty || after.isEmpty) break;
      Map<String, List<String>> group(Map<String, XrayJsonNode> nodes) {
        final groups = <String, List<String>>{};
        nodes.forEach((key, node) {
          final sig = StableKey.profileWithoutLog(node, ignoreName: ignoreName);
          (groups[sig] ??= []).add(key);
        });
        return groups;
      }

      final old = group(before);
      final fresh = group(after);
      for (final item in old.entries) {
        final candidates = fresh[item.key]?.toSet();
        if (candidates == null) continue;
        for (final origin in item.value) {
          final destination = changes[origin] ?? origin;
          if (!candidates.contains(destination)) continue;
          before.remove(origin);
          after.remove(destination);
        }
        final sources = item.value.where(before.containsKey).toList();
        final targets = candidates.where(after.containsKey).toList();
        if (sources.length == 1 && targets.length == 1) {
          final origin = sources.single;
          final destination = targets.single;
          changes[origin] = destination;
          before.remove(origin);
          after.remove(destination);
        }
      }
    }
    if (before.isNotEmpty &&
        after.isNotEmpty &&
        (before.length > 1 || after.length > 1)) {
      throw const SubscriptionFailure(SubscriptionFailureCode.missingProfile);
    }
    // В группе остался один исчезнувший маршрут. Даже если его прежняя
    // ссылка осталась и теперь обозначает другую ветку, это новая запись.
    for (final key in before.keys) {
      if (current.contains(changes[key] ?? key)) changes[key] = '$_retired$key';
    }
  }
}
