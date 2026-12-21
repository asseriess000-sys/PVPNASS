import 'package:freezed_annotation/freezed_annotation.dart' show immutable;

/// Только нейтральные параметры WebSocket. Имена и ограничения совпадают
/// со списком в службе Windows. Host хранится в отдельном поле транспорта.
@immutable
final class WebSocketHeaders {
  const WebSocketHeaders._(this.values);

  static const _names = {
    'user-agent': 'User-Agent',
    'accept': 'Accept',
    'accept-language': 'Accept-Language',
    'cache-control': 'Cache-Control',
    'pragma': 'Pragma',
  };
  static final _text = RegExp(r'^[A-Za-z0-9 .,/;=()_*+\-]{1,256}$');

  final Map<String, String> values;

  /// Запись создаётся только после проверки. Это исключает обход ограничений
  /// через copyWith и изменение словаря уже после разбора ссылки.
  static WebSocketHeaders? checked(Map<String, Object?> source) {
    if (source.isEmpty || source.length > _names.length) return null;
    final result = <String, String>{};
    for (final item in source.entries) {
      final name = _names[item.key.toLowerCase()];
      final value = item.value;
      if (name == null ||
          result.containsKey(name) ||
          value is! String ||
          value.trim() != value ||
          !_text.hasMatch(value)) {
        return null;
      }
      result[name] = value;
    }
    return WebSocketHeaders._(Map.unmodifiable(result));
  }

  @override
  bool operator ==(Object other) =>
      other is WebSocketHeaders &&
      other.values.length == values.length &&
      values.entries.every((e) => other.values[e.key] == e.value);

  @override
  int get hashCode => Object.hashAllUnordered(
    values.entries.map((e) => Object.hash(e.key, e.value)),
  );

  @override
  String toString() => 'WebSocketHeaders(${values.length})';
}
