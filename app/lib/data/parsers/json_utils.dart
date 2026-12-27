import 'dart:convert';

/// Безопасное чтение JSON без падений на неожиданных типах.
///
/// Включён строгий режим анализатора (strict-casts), поэтому каждое значение
/// из `jsonDecode` (тип `Object?`) нужно проверять явно. Эти функции делают
/// это в одном месте: «порт» может прийти и числом `443`, и строкой `"443"` —
/// так пишут разные панели (vmess-JSON особенно).
abstract final class Json {
  /// Граница объекта или массива во входном тексте. Скобки внутри
  /// строк на глубину не влияют. Обрывы массива и чрезмерную вложенность
  /// отсекаем до создания дерева, которое затем могло бы переполнить стек.
  static int? containerEnd(String text, int start) {
    final closing = <int>[];
    var quoted = false;
    for (var i = start; i < text.length; i++) {
      final code = text.codeUnitAt(i);
      if (quoted) {
        if (code == 92) {
          i++;
        } else if (code == 34) {
          quoted = false;
        }
      } else if (code == 34) {
        quoted = true;
      } else if (code == 123 || code == 91) {
        if (closing.length >= 64) return null;
        closing.add(code + 2);
      } else if (code == 125 || code == 93) {
        if (closing.isEmpty || closing.removeLast() != code) return null;
        if (closing.isEmpty) return i + 1;
      }
    }
    return null;
  }

  /// При строгом разборе сравниваем количество всех прочитанных ключей
  /// с размером готовых объектов. Обычный jsonDecode сохраняет последнее
  /// значение при совпадении ключей, даже записанных через Unicode escape.
  static Object? tryDecode(String text, {bool uniqueKeys = false}) {
    final raw = text.trim();
    if ((raw.startsWith('{') || raw.startsWith('[')) &&
        containerEnd(raw, 0) != raw.length) {
      return null;
    }
    var read = 0;
    var kept = 0;
    var count = 0;
    try {
      final Object? result = jsonDecode(
        raw,
        reviver: (key, value) {
          if (++count > 500000 || value is num && !value.isFinite) {
            throw const FormatException();
          }
          if (uniqueKeys) {
            if (key is String) read++;
            if (value is Map) kept += value.length;
          }
          return value;
        },
      );
      return read == kept ? result : null;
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
    final num n when n.isFinite && n == n.roundToDouble() => n.toInt(),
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
