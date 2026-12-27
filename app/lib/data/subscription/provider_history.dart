part of 'provider_extras.dart';

typedef ProviderMessage = ({int time, String text});

/// Только тексты в закрытой записи этой подписки. Само присутствие
/// списка означает согласие пользователя. Заголовки панели не могут
/// создать это поле, а резервная копия не переносит запись SecureStore.
final class ProviderHistory {
  const ProviderHistory._(this.enabled, this.items);

  factory ProviderHistory.read(String? value) {
    final Object? entries;
    try {
      entries = _record(value)[_field];
    } on FormatException {
      return disabled;
    }
    if (entries is! List<Object?>) return disabled;
    final result = <ProviderMessage>[];
    for (final item in entries.take(limit)) {
      if (item case {'time': final int time, 'text': final String raw}) {
        final text = _safe(raw);
        if (time > 0 &&
            time < 253402300800000 &&
            text != null &&
            !result.any((entry) => entry.text == text)) {
          result.add((time: time, text: text));
        }
      }
    }
    return ProviderHistory._(true, List.unmodifiable(result));
  }

  static const disabled = ProviderHistory._(false, []);
  static const empty = ProviderHistory._(true, []);
  static const limit = 10;
  static const _field = 'localMessages';
  final bool enabled;
  final List<ProviderMessage> items;

  bool same(ProviderHistory other) {
    if (enabled != other.enabled || items.length != other.items.length) {
      return false;
    }
    for (var i = 0; i < items.length; i++) {
      if (items[i] != other.items[i]) return false;
    }
    return true;
  }

  static Map<String, Object?> _record(String? value) {
    if (value == null) return {};
    if (value.length > ProviderExtras.maxInput * 2 + 65536) {
      throw const FormatException();
    }
    final decoded = jsonDecode(value);
    if (decoded is! Map<String, Object?>) throw const FormatException();
    return decoded;
  }

  static String? _safe(String? value) {
    final text = ProviderNotice._text(value, 512);
    if (text == null ||
        RegExp(
          r'[A-Za-z0-9_/-]{24,}|\d{7,}|@|://|\bwww\.|[\w-]+\.[a-z]{2,}\b',
          caseSensitive: false,
        ).hasMatch(text)) {
      return null;
    }
    return text;
  }

  ProviderHistory add(
    Iterable<String?> messages,
    String address,
    DateTime now,
  ) {
    if (!enabled) return this;
    final private = <String>{};
    try {
      final uri = Uri.parse(address);
      if (uri.scheme != 'https' ||
          !uri.hasAuthority ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty) {
        return this;
      }
      private.addAll(
        [
          ...uri.pathSegments,
          ...uri.queryParametersAll.values.expand((row) => row),
        ].where((part) => part.length >= 6),
      );
    } on FormatException {
      return this;
    }
    final fresh = <ProviderMessage>[];
    for (final message in messages) {
      final text = _safe(message);
      if (text == null ||
          private.any(text.contains) ||
          items.any((item) => item.text == text) ||
          fresh.any((item) => item.text == text)) {
        continue;
      }
      fresh.add((time: now.millisecondsSinceEpoch, text: text));
    }
    return fresh.isEmpty
        ? this
        : ProviderHistory._(
            true,
            List.unmodifiable([...fresh, ...items].take(limit)),
          );
  }

  String? attach(String? encoded) {
    if (!enabled && encoded == null) return null;
    final record = _record(encoded);
    if (enabled) {
      record[_field] = [
        for (final item in items) {'time': item.time, 'text': item.text},
      ];
    } else {
      record.remove(_field);
    }
    return record.isEmpty ? null : jsonEncode(record);
  }
}
