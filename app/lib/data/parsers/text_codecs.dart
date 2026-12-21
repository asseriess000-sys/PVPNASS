import 'dart:convert';

/// «Терпимые» декодеры текста для разбора ссылок и подписок.
///
/// Почему не стандартные `Uri.decodeComponent` / `base64.decode`:
/// реальные панели и клиенты пишут ссылки неаккуратно — base64 без `=` в
/// конце, URL-safe base64 (`-_` вместо `+/`), переводы строк внутри,
/// «голые» `%` в именах. Стандартные функции на этом бросают исключение,
/// а нам нужно разобрать максимум и не упасть (§5.5).
abstract final class TextCodecs {
  /// Раскодировать `%XX`. Битые последовательности остаются как есть,
  /// `+` НЕ превращается в пробел (в паролях и base64 это обычный символ).
  static String percentDecode(String input) {
    if (!input.contains('%')) return input;
    final bytes = <int>[];
    for (var i = 0; i < input.length; i++) {
      final c = input.codeUnitAt(i);
      if (c == 0x25 && i + 2 < input.length) {
        final hi = _hex(input.codeUnitAt(i + 1));
        final lo = _hex(input.codeUnitAt(i + 2));
        if (hi >= 0 && lo >= 0) {
          bytes.add(hi * 16 + lo);
          i += 2;
          continue;
        }
      }
      // Обычный символ (в том числе кириллица/эмодзи без кодирования).
      final end = input.indexOf('%', i + 1);
      bytes.addAll(utf8.encode(input.substring(i, end < 0 ? null : end)));
      if (end < 0) break;
      i = end - 1;
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  /// Закодировать значение для ссылки: всё, кроме «безопасных» символов.
  static String percentEncode(String input) => Uri.encodeComponent(input);

  /// Base64 → байты. Понимает обычный и URL-safe алфавит, отсутствие `=`,
  /// пробелы и переводы строк. Возвращает null, если это не base64.
  static List<int>? base64Bytes(String input) {
    var s = input.replaceAll(_whitespace, '');
    if (s.isEmpty || !_base64Chars.hasMatch(s)) return null;
    s = s.replaceAll('-', '+').replaceAll('_', '/');
    // Паддинг уберём и добавим ровно сколько нужно.
    s = s.replaceAll('=', '');
    if (s.length % 4 == 1) return null; // такой длины в base64 не бывает
    s = s.padRight(s.length + (4 - s.length % 4) % 4, '=');
    try {
      return base64.decode(s);
    } on FormatException {
      return null;
    }
  }

  /// Base64 → текст UTF-8. Возвращает null, если это не base64 или внутри
  /// не корректный UTF-8 (так отличаем «текст в base64» от случайной строки).
  static String? base64Text(String input) {
    final bytes = base64Bytes(input);
    if (bytes == null) return null;
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return null;
    }
  }

  /// Текст → base64 (стандартный алфавит, с паддингом).
  static String toBase64(String text) => base64.encode(utf8.encode(text));

  /// Текст → URL-safe base64 без паддинга (SIP002 для Shadowsocks).
  static String toBase64Url(String text) =>
      base64Url.encode(utf8.encode(text)).replaceAll('=', '');

  /// Значение `base64:…` из заголовков панели (Remnawave/Happ) → текст.
  /// Обычный текст возвращается как есть (с раскодированием `%XX`).
  static String decodeHeaderValue(String value) {
    final v = value.trim();
    if (v.toLowerCase().startsWith('base64:')) {
      return base64Text(v.substring(7)) ?? v.substring(7);
    }
    return percentDecode(v);
  }

  static final _whitespace = RegExp(r'\s+');
  static final _base64Chars = RegExp(r'^[A-Za-z0-9+/\-_]+={0,2}$');

  static int _hex(int c) {
    if (c >= 0x30 && c <= 0x39) return c - 0x30;
    if (c >= 0x41 && c <= 0x46) return c - 0x41 + 10;
    if (c >= 0x61 && c <= 0x66) return c - 0x61 + 10;
    return -1;
  }
}
