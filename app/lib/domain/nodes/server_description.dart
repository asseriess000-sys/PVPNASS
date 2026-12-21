import 'dart:convert';

/// Дополнительная строка после названия относится к карточке сервера.
/// Для передачи и просмотра исходного подключения хранится исходная ссылка.
abstract final class ServerDescription {
  static final _field = RegExp('[?&]serverDescription=', caseSensitive: false);
  static final _unsafe = RegExp(
    r'[\x00-\x1f\x7f-\x9f\u202a-\u202e\u2066-\u2069]|'
    r'://|%3a%2f%2f|(?:token|secret|password|authorization)\s*[:=]|'
    r'(^|[\s:])(?:www\.|[\w-]+\.[a-z]{2,}(?:/|\b))',
    caseSensitive: false,
  );

  static String title(String value) {
    final field = _field.firstMatch(value);
    if (field == null) return value;
    final query = value.indexOf('?');
    if (query < 0 || query > field.start) return value;
    return value.substring(0, query).trimRight();
  }

  static String? fromLink(String source) {
    if (source.startsWith('{') || source.startsWith('[')) return null;
    final hash = source.indexOf('#');
    if (hash < 0 || source.length - hash > 2048) return null;
    var fragment = source.substring(hash + 1);
    try {
      if (fragment.contains('%')) {
        if (RegExp('%(?![a-fA-F0-9]{2})').hasMatch(fragment)) return null;
        fragment = Uri.decodeComponent(fragment);
      }
      final query = fragment.indexOf('?');
      if (query < 0) return null;
      final field = _field.allMatches(fragment, query).singleOrNull;
      if (field == null) return null;
      final end = fragment.indexOf('&', field.end);
      var text = fragment.substring(field.end, end < 0 ? null : end);
      if (text.startsWith('base64:')) text = text.substring(7);
      if (text.length > 256 ||
          !RegExp(r'^[A-Za-z0-9+/_-]+={0,2}$').hasMatch(text)) {
        return null;
      }
      final decoded = utf8.decode(base64Decode(base64.normalize(text)));
      if (_unsafe.hasMatch(decoded)) return null;
      final caption = String.fromCharCodes(decoded.trim().runes.take(30))
          .trimRight();
      return caption.isEmpty ? null : caption;
    } on FormatException {
      return null;
    }
  }
}
