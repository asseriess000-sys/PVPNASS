import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/subscription/xray_json_node.dart';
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
      yield* records(Json.tryDecode(input), level + 1);
      return;
    }
    final map = Json.map(input);
    if (map != null && !map.containsKey('outbounds')) {
      for (final key in _wrappers) {
        if (!map.containsKey(key)) continue;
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
        return;
      }
    }
    yield input;
  }

  /// До синхронизации отсекаем ссылки на выходы и группы, которых нет
  /// в этом же документе. Точные возможности транспорта проверяет Xray.
  static XrayJsonNode? profile(Map<String, Object?> config, {String? raw}) {
    final outputs = Json.list(config['outbounds']);
    if (outputs == null || outputs.isEmpty) return null;
    final tags = <String>{};
    for (final value in outputs) {
      final output = Json.map(value);
      if (output == null || Json.string(output['protocol']) == null) {
        return null;
      }
      final tag = Json.string(output['tag']);
      if (tag != null && !tags.add(tag)) return null;
    }
    final routing = Json.map(config['routing']);
    if (config['routing'] != null && routing == null) return null;
    if (routing != null) {
      final pools = <String>{};
      for (final key in ['rules', 'balancers']) {
        if (routing[key] != null && routing[key] is! List) return null;
      }
      for (final item in Json.list(routing['balancers']) ?? const []) {
        final pool = Json.map(item);
        final id = Json.string(pool?['tag']);
        if (id == null || !pools.add(id)) return null;
        final fallback = Json.string(pool?['fallbackTag']);
        if (fallback != null && !tags.contains(fallback)) return null;
        final selectors = Json.list(pool?['selector']);
        if (selectors == null ||
            !selectors.whereType<String>().any(
              (prefix) => tags.any((tag) => tag.startsWith(prefix)),
            )) {
          return null;
        }
      }
      for (final item in Json.list(routing['rules']) ?? const []) {
        final rule = Json.map(item);
        if (rule == null) return null;
        final out = rule['outboundTag'];
        final pool = rule['balancerTag'];
        // Невалидное назначение может пройти синтаксический разбор,
        // но не должно заменять рабочую конфигурацию при обновлении.
        if ((out == null) == (pool == null)) return null;
        if (out != null && (out is! String || !tags.contains(out))) {
          return null;
        }
        if (pool != null && (pool is! String || !pools.contains(pool))) {
          return null;
        }
      }
    }
    return XrayJsonNodes.fromConfig(config, raw ?? Json.compact(config));
  }
}
