import 'dart:convert';

/// Безопасное чтение JSON без падений на неожиданных типах.
///
/// Включён строгий режим анализатора (strict-casts), поэтому каждое значение
/// из `jsonDecode` (тип `Object?`) нужно проверять явно. Эти функции делают
/// это в одном месте: «порт» может прийти и числом `443`, и строкой `"443"` —
/// так пишут разные панели (vmess-JSON особенно).
abstract final class Json {
  /// Разобрать JSON; null — если это не JSON.
  static Object? tryDecode(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  static Map<String, Object?>? map(Object? v) =>
      v is Map ? v.map((k, val) => MapEntry('$k', val)) : null;

  static List<Object?>? list(Object? v) => v is List ? v.cast<Object?>() : null;

  /// Строка из строки или числа; пустая строка → null.
  static String? string(Object? v) {
    final s = switch (v) {
      final String s => s,
      final num n => n.toString(),
      final bool b => b.toString(),
      _ => null,
    };
    return (s == null || s.trim().isEmpty) ? null : s.trim();
  }

  static int? integer(Object? v) => switch (v) {
    final int i => i,
    final num n when n == n.roundToDouble() => n.toInt(),
    final String s => int.tryParse(s.trim()),
    _ => null,
  };

  static bool flag(Object? v) => switch (v) {
    final bool b => b,
    final num n => n != 0,
    final String s => const {
      '1',
      'true',
      'yes',
    }.contains(s.trim().toLowerCase()),
    _ => false,
  };

  /// Объект → JSON-строка без лишних пробелов (для ссылок).
  static String compact(Object? v) => jsonEncode(v);

  /// Красивый JSON для файлов конфигов Xray (golden-тесты, отладка).
  static String pretty(Object? v) =>
      const JsonEncoder.withIndent('  ').convert(v);
}
