part of 'provider_extras.dart';

/// Непроверенные поля провайдера не становятся системными уведомлениями.
/// Сам текст, подпись и URL хранятся вместе с остальными данными провайдера.
final class ProviderNotice {
  const ProviderNotice._(
    this.text,
    this.button,
    this.url,
    this.priority,
    this.accent,
  );

  final String? text;
  final String? button;
  final Uri? url;
  final bool priority;
  final int? accent;

  static String? _text(String? raw, int limit) {
    final text = raw?.trim();
    if (text == null ||
        text.isEmpty ||
        text == '0' ||
        text.runes.length > limit ||
        text.contains(
          RegExp(
            r'[\x00-\x08\x0b-\x1f\x7f\u200b-\u200f\u202a-\u202e\u2066-\u2069<>]|'
            r'(?:javascript|intent|data|file|tel|mailto|tg|https?)\s*:|'
            r'[\w-]+@[\w-]+|\b(?:[0-9]{1,3}\.){3}[0-9]{1,3}\b|'
            r'\b[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\b|'
            r'\b(?:token|secret|password|authorization|apikey)\b',
            caseSensitive: false,
          ),
        ) ||
        ProviderExtras._publicText(text) != text) {
      return null;
    }
    return text;
  }

  static Uri? _link(String? value, Iterable<Uri> privateUrls) {
    final url = ProviderExtras._announcement(value, privateUrls);
    if (url == null ||
        url.path.length > 256 ||
        url.pathSegments.any((v) => v == '..' || v.length > 32) ||
        url.path.contains(
          RegExp(
            '(?:token|secret|password|auth|api[-_]?key)',
            caseSensitive: false,
          ),
        )) {
      return null;
    }
    for (final source in privateUrls) {
      if (source.scheme != 'https') return null;
      for (final part in [
        ...source.pathSegments,
        ...source.queryParameters.values,
      ]) {
        if (part.length >= 8 && url.path.contains(part)) return null;
      }
    }
    return url;
  }

  static ProviderNotice? parse({
    String? text,
    String? button,
    String? url,
    String? accent,
    int limit = 512,
    bool priority = false,
    bool requireButton = false,
    Iterable<Uri> privateUrls = const [],
  }) {
    final message = _text(text, limit);
    // Время истечения вычисляется локально. Заголовок sub-expire может
    // включить напоминание без удалённого текста и без внешнего действия.
    if (!priority && message == null) return null;
    final caption = _text(button, 25);
    final link = requireButton && caption == null
        ? null
        : _link(url, privateUrls);
    final tint = switch (accent?.toLowerCase()) {
      'red' => 0xc13e45,
      'green' => 0x268450,
      'blue' => 0x3972cc,
      final String color when RegExp(r'^#[a-f0-9]{6}$').hasMatch(color) =>
        int.parse(color.substring(1), radix: 16),
      _ => null,
    };
    return ProviderNotice._(
      message,
      link == null ? null : caption,
      link,
      priority,
      tint,
    );
  }

  Map<String, Object?> _json() => {
    if (text != null) 'text': text,
    if (button != null) 'button': button,
    if (url != null) 'url': url.toString(),
    if (priority) 'priority': true,
    if (accent != null)
      'accent': '#${accent!.toRadixString(16).padLeft(6, '0')}',
  };

  static ProviderNotice? _restore(Object? item, {bool expiry = false}) {
    if (item is! Map<String, Object?>) return null;
    return parse(
      text: item['text'] as String?,
      button: item['button'] as String?,
      url: item['url'] as String?,
      priority: expiry && item['priority'] == true,
      accent: item['accent'] as String?,
    );
  }

  // Смена оформления не делает уже прочитанное сообщение новым.
  String get digest => sha256
      .convert(
        utf8.encode(jsonEncode([text, button, url?.toString(), priority])),
      )
      .toString();
}

typedef NoticeRef = ({String digest, bool expiry, bool unread});

/// В открытой БД только метка содержимого и признак прочтения. Любые
/// действия требуют повторной сверки с текущей подпиской в SecureStore.
abstract final class ProviderInbox {
  static const prefix = 'provider.banner.';
  static String key(int id) => '$prefix$id';

  static Map<String, Object?> _state(String? value) {
    if (value == null || value.length > 300) return {};
    try {
      final item = jsonDecode(value) as Map<String, Object?>;
      for (final key in ['notice', 'expiry']) {
        final field = item[key];
        if (field != null &&
            (field is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(field))) {
          return {};
        }
      }
      return item;
    } on Object {
      return {};
    }
  }

  static String? updated(
    String? previous,
    ProviderExtras next, {
    required bool dated,
  }) {
    final notice = next.notice;
    final expiry = dated ? next.expiryBanner : null;
    if (notice == null && expiry == null) return null;
    final old = _state(previous);
    final state = <String, Object?>{};
    for (final (key, banner) in [('notice', notice), ('expiry', expiry)]) {
      if (banner == null) continue;
      final digest = banner.digest;
      state[key] = digest;
      if (old[key] == digest && old['$key-read'] == true) {
        state['$key-read'] = true;
      }
    }
    if (expiry?.priority == true) state['priority'] = true;
    return jsonEncode(state);
  }

  static NoticeRef? visible(String? value, {required bool nearExpiry}) {
    final state = _state(value);
    final useExpiry =
        nearExpiry &&
        state['expiry'] != null &&
        (state['priority'] == true || state['notice'] == null);
    final key = useExpiry ? 'expiry' : 'notice';
    final digest = state[key];
    return digest is String
        ? (
            digest: digest,
            expiry: useExpiry,
            unread: state['$key-read'] != true,
          )
        : null;
  }

  static String? markRead(String? current, NoticeRef expected) {
    final state = _state(current);
    final key = expected.expiry ? 'expiry' : 'notice';
    if (state[key] != expected.digest) return null;
    state['$key-read'] = true;
    return jsonEncode(state);
  }
}
