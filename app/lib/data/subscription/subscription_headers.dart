import 'dart:convert';

import 'package:pvpnass/data/parsers/header_text.dart';
import 'package:pvpnass/data/parsers/subscription_url.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/data/settings/provider_defaults.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';
import 'package:pvpnass/domain/subscription/subscription_metadata.dart';

/// Указания из заголовков и комментариев в теле подписки. Резервный
/// адрес обрабатывается отдельно от открытых свойств карточки подписки.
final class SubscriptionDirectives {
  SubscriptionDirectives(Map<String, String> headers) {
    for (final entry in headers.entries) {
      final key = entry.key.trim().toLowerCase();
      final field = _field(key);
      _http.add(field);
      _add(field, entry.value, fromHttp: true);
    }
  }

  final _http = <String>{};
  final _body = <String, String>{};
  bool filterDisabled = false;
  bool hideUrl = false;
  bool hideCheck = false;
  String? _address;
  bool _duplicate = false;
  final _routing = <String>[];
  final _routingHeaders = <String>{};
  int _routingSize = 0;
  bool _skipped = false;
  final _extra = <String, String>{};

  String? get address => _duplicate ? null : _address;

  static String _field(String key) => switch (key) {
    'subscription-name' => 'profile-title',
    'homepage' => 'profile-web-page-url',
    'autorouting' => 'routing',
    _ => key,
  };

  // В текстовых подписках разрешаем только свойства самой карточки.
  // Никакие строки из тела не могут включить HWID, заменить источник,
  // установить правила маршрутизации, пароль или внешнюю команду.
  static const _max = {
    'profile-title': 2048,
    'profile-update-interval': 24,
    'subscription-userinfo': 512,
    'subscription-refill-date': 24,
    'announce': 8192,
    'support-url': 2048,
    'profile-web-page-url': 2048,
  };

  void comment(String line) {
    if (!line.startsWith('#')) {
      if (ProviderExtras.isRoutingLine(line)) {
        _add('routing', line, fromHttp: false);
      }
      return;
    }
    final colon = line.indexOf(':');
    if (colon < 2 || colon > 64) return;
    final key = _field(line.substring(1, colon).trim().toLowerCase());
    if (line.length > 8257 && key != 'routing') return;
    _add(key, line.substring(colon + 1), fromHttp: false);
  }

  ProviderExtras extras(Iterable<Uri> privateUrls, {bool android = false}) {
    String? decoded(String key) {
      final raw = _extra[key];
      if (raw == null) return null;
      return HeaderText.decode(SubscriptionHeaders._fixUtf8(raw));
    }

    final title = decoded('profile-title');
    final detail = title?.split(RegExp(r'\r\n?|\n')).skip(1).join('\n').trim();
    // У INCY бывает base64 без префикса, у Happ — обычный текст.
    // Нельзя связывать адрес из одного семейства с кнопкой другого.
    String? bannerText(String key) {
      final raw = _extra[key];
      if (raw == null) return null;
      if (raw.toLowerCase().startsWith('base64:') &&
          !raw.toLowerCase().startsWith('base64:gzip:')) {
        return TextCodecs.base64Text(raw.substring(7));
      }
      if (key == 'banner-text' &&
          RegExp(r'^[a-zA-Z0-9+/_-]+={0,2}$').hasMatch(raw)) {
        return TextCodecs.base64Text(raw) ?? decoded(key);
      }
      return decoded(key);
    }

    final incy = _extra.containsKey('banner-text');
    final expire = SubscriptionHeaders._flag(_extra['sub-expire'] ?? '');
    final expiryNotice = bannerText('expiry-banner-text');
    return ProviderExtras.parse(
      recommended: ServerSort.fromHeader(_extra['sort-order']),
      defaults:
          android &&
              privateUrls.isNotEmpty &&
              privateUrls.first.scheme == 'https' &&
              privateUrls.first.host.isNotEmpty &&
              privateUrls.first.userInfo.isEmpty
          ? ProviderDefaults.fromHeaders(
              _extra['sort-order'],
              _extra['profile-update-interval'],
            )
          : null,
      expiryNotice: expiryNotice,
      notice: ProviderNotice.parse(
        text: bannerText(incy ? 'banner-text' : 'sub-info-text'),
        button: bannerText(
          incy ? 'banner-button-text' : 'sub-info-button-text',
        ),
        url: incy
            ? _extra['banner-button-url'] ?? _extra['banner-url']
            : _extra['sub-info-button-link'],
        accent: _extra[incy ? 'banner-bg-color' : 'sub-info-color'],
        limit: incy ? 512 : 200,
        requireButton: !incy,
        privateUrls: privateUrls,
      ),
      expiryBanner: ProviderNotice.parse(
        text: expire ? null : expiryNotice,
        button: expire ? null : bannerText('expiry-banner-button-text'),
        url: expire
            ? _extra['sub-expire-button-link']
            : _extra['expiry-banner-button-url'] ?? _extra['expiry-banner-url'],
        priority: expire,
        accent: _extra['expiry-banner-bg-color'],
        privateUrls: privateUrls,
      ),
      description: detail != null && detail.isNotEmpty
          ? detail
          : decoded('profile-description'),
      email: _extra['support-email'],
      announcement: _extra['announce-url'],
      routing: _routing,
      routingHeaders: android ? _routingHeaders : const {},
      skipped: _skipped,
      privateUrls: privateUrls,
    );
  }

  // Только корневые поля контейнера подписки. Настройки выходов и
  // вложенные серверы никогда не управляют действиями всей подписки.
  void envelope(Map<String, Object?> wrapper) {
    for (final (name, field) in const [
      ('hide_url', 'hide-url'),
      ('hide_check', 'hide-check'),
    ]) {
      final item = wrapper[name];
      if (item is bool || item is int || item is String) {
        // Запрос о приватности самой JSON-подписки действует независимо
        // от заголовка. Приоритет HTTP над строкой #hide-url сохраняется.
        if (field == 'hide-url') {
          hideUrl = hideUrl || SubscriptionHeaders._flag(item.toString());
        } else {
          _add(field, item.toString(), fromHttp: false);
        }
      }
    }
  }

  void _add(String key, String raw, {required bool fromHttp}) {
    if (!fromHttp &&
        key != 'fallback-url' &&
        key != 'dont-use-filter' &&
        _http.contains(key)) {
      return;
    }
    if (raw.length <= 8192 &&
        (key == 'support-email' ||
            key == 'announce-url' ||
            key == 'profile-title' ||
            fromHttp &&
                const {
                  'profile-description',
                  'profile-update-interval',
                  'sort-order',
                  'expiry-banner-text',
                  'expiry-banner-button-text',
                  'expiry-banner-button-url',
                  'expiry-banner-url',
                  'expiry-banner-bg-color',
                  'banner-text',
                  'banner-button-text',
                  'banner-button-url',
                  'banner-url',
                  'banner-bg-color',
                  'sub-info-text',
                  'sub-info-button-text',
                  'sub-info-button-link',
                  'sub-info-color',
                  'sub-expire',
                  'sub-expire-button-link',
                }.contains(key))) {
      _extra.putIfAbsent(key, () => raw.trim());
    }
    switch (key) {
      case 'routing':
        _routingSize += raw.length;
        if (_routing.length < ProviderExtras.maxRoutes &&
            _routingSize <= ProviderExtras.maxInput) {
          final value = raw.trim();
          if (value.isNotEmpty) {
            _routing.add(value);
            if (fromHttp) _routingHeaders.add(value);
          }
        } else {
          _skipped = true;
        }
      case 'dont-use-filter':
        final value = raw.trim().toLowerCase();
        if (value == '1' || value == 'true') filterDisabled = true;
      case 'hide-url':
        hideUrl = hideUrl || SubscriptionHeaders._flag(raw);
      case 'hide-check':
        hideCheck = hideCheck || SubscriptionHeaders._flag(raw);
      case 'fallback-url':
        if (_address != null) _duplicate = true;
        _address = raw.trim();
      default:
        final limit = _max[key];
        if (fromHttp || limit == null || raw.length > limit) return;
        final value = raw.trim();
        if (value.isNotEmpty) _body.putIfAbsent(key, () => value);
    }
  }

  SubscriptionMetadata metadata(SubscriptionMetadata headers) {
    if (_body.isEmpty) return headers;
    final extra = SubscriptionHeaders.parse(_body);
    return headers.copyWith(
      title: headers.displayTitle == null ? extra.title : headers.title,
      updateIntervalHours:
          headers.updateIntervalHours ?? extra.updateIntervalHours,
      traffic: headers.traffic ?? extra.traffic,
      refillAt: headers.refillAt ?? extra.refillAt,
      announce: headers.announce ?? extra.announce,
      supportUrl: headers.supportUrl ?? extra.supportUrl,
      webPageUrl: headers.webPageUrl ?? extra.webPageUrl,
    );
  }
}

/// Разбор заголовков ответа подписки (план 2.4, §5.6).
///
/// Заголовки — это «служебные строки» HTTP-ответа: панель кладёт туда
/// название подписки, остаток трафика, срок, ссылку на поддержку и
/// объявление. Регистр имён не важен (`Profile-Title` = `profile-title`).
abstract final class SubscriptionHeaders {
  static const filterPrefix = 'provider.filterDisabled.';
  static String filterKey(int id) => '$filterPrefix$id';
  static String hideUrlKey(int id) => 'provider.hideUrl.$id';
  static String hideCheckKey(int id) => 'provider.hideCheck.$id';
  static String expiryKey(int id) => 'provider.expiryNotice.$id';

  static bool showExpiry(DateTime? expires, DateTime now) =>
      expires != null && !expires.isAfter(now.add(const Duration(days: 3)));

  static SubscriptionMetadata parse(Map<String, String> headers) {
    final h = {
      for (final e in headers.entries) e.key.trim().toLowerCase(): e.value,
    };
    String? text(String name) {
      final raw = h[name];
      if (raw == null) return null;
      final fixed = _fixUtf8(raw).trim();
      final v = switch (name) {
        'announce' ||
        'profile-title' ||
        'subscription-name' => HeaderText.decode(fixed)?.trim(),
        // Если это уже URL, %2F и %26 принадлежат пути и параметрам.
        // Преобразуем только значение, закодированное целиком.
        _
            when RegExp(
              '^(?:https?|tg|mailto):',
              caseSensitive: false,
            ).hasMatch(fixed) =>
          fixed,
        _ => TextCodecs.decodeHeaderValue(fixed).trim(),
      };
      return v == null || v.isEmpty ? null : v;
    }

    final profileTitle = text('profile-title') ?? text('subscription-name');
    return SubscriptionMetadata(
      title: FallbackUrl.label(profileTitle?.split(RegExp(r'[\r\n]')).first),
      fileName: FallbackUrl.label(_fileName(h['content-disposition'])),
      updateIntervalHours: _hours(h['profile-update-interval']),
      traffic: _traffic(h['subscription-userinfo']),
      refillAt: _unixTime(h['subscription-refill-date']),
      supportUrl: _safeUrl(text('support-url')),
      webPageUrl: _safeUrl(text('profile-web-page-url') ?? text('homepage')),
      announce: _announcement(text('announce')),
      hwid: HwidStatus(
        active: _flag(h['x-hwid-active']),
        notSupported: _flag(h['x-hwid-not-supported']),
        maxDevicesReached: _flag(h['x-hwid-max-devices-reached']),
        limit: _flag(h['x-hwid-limit']),
      ),
    );
  }

  /// `upload=1; download=2; total=0; expire=0` (пустые значения = 0).
  static TrafficInfo? _traffic(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final values = <String, int>{};
    for (final part in raw.split(';')) {
      final eq = part.indexOf('=');
      if (eq <= 0) continue;
      final key = part.substring(0, eq).trim().toLowerCase();
      final value = part.substring(eq + 1).trim();
      // Некоторые панели пишут числа как 1.5e9 — переводим в целые.
      final parsed = num.tryParse(value);
      if (parsed != null && !parsed.isFinite) continue;
      values[key] = parsed?.round() ?? 0;
    }
    if (values.isEmpty) return null;
    final expire = values['expire'] ?? 0;
    return TrafficInfo(
      uploadBytes: _nonNegative(values['upload']),
      downloadBytes: _nonNegative(values['download']),
      totalBytes: _nonNegative(values['total']),
      neverExpires: expire <= 0,
      expiresAt: expire <= 0 ? null : _fromUnix(expire),
    );
  }

  static int _nonNegative(int? v) => (v ?? 0) < 0 ? 0 : v ?? 0;

  static int? _hours(String? raw) {
    final v = double.tryParse(raw?.trim() ?? '');
    if (v == null || !v.isFinite || v <= 0) return null;
    return v.clamp(1, 168).ceil();
  }

  static DateTime? _unixTime(String? raw) {
    final v = int.tryParse(raw?.trim() ?? '');
    return v == null || v <= 0 ? null : _fromUnix(v);
  }

  /// Время Unix в секундах; панели иногда шлют миллисекунды — различаем
  /// по величине (секунды до 2286 года меньше 10^10).
  static DateTime? _fromUnix(int v) => v > 8640000000000000
      ? null
      : DateTime.fromMillisecondsSinceEpoch(
          v < 10000000000 ? v * 1000 : v,
          isUtc: true,
        );

  static bool _flag(String? raw) =>
      const {'true', '1', 'yes'}.contains(raw?.trim().toLowerCase());

  static String? _announcement(String? value) {
    if (value == null || value.length > 4096) return null;
    final lines = value
        .split(RegExp(r'\r\n?|\n'))
        .where((line) => FallbackUrl.label(line) != null)
        .join('\n')
        .trim();
    return lines.isEmpty ? null : lines;
  }

  /// Пускаем только безопасные схемы: ссылку пользователь откроет кнопкой,
  /// и `javascript:`/`file:` из заголовка открывать нельзя.
  static String? _safeUrl(String? url) {
    if (url == null ||
        url.length > 2048 ||
        url.contains(
          RegExp(
            r'[\s\\\x00-\x1f\x7f]|%(?:25)*(?:[01][\da-f]|7f|5c)|%(?![\da-f]{2})',
            caseSensitive: false,
          ),
        ) ||
        FallbackUrl.primary(url) != url) {
      return null;
    }
    final uri = Uri.tryParse(url);
    const allowed = {'http', 'https', 'tg', 'mailto'};
    if (uri == null ||
        !allowed.contains(uri.scheme.toLowerCase()) ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    if (uri.scheme == 'http' || uri.scheme == 'https') {
      if (SubscriptionUrl.parse(url) == null) return null;
    }
    return url;
  }

  /// URL подписки иногда одновременно указан как домашняя страница.
  /// Для поиска дополнительного JSON это важно, но такой адрес не должен
  /// оказаться в открытой базе или внешнем браузере через карточку.
  static SubscriptionMetadata forCard(
    SubscriptionMetadata source,
    Iterable<Uri> privateUrls,
  ) {
    // У промежуточного адреса процент иногда закодирован как %25.
    // Сравниваем только временную строку. Путь и query разрешённой
    // ссылки возвращаем ровно в том виде, в котором их прислала панель.
    final escaped = RegExp(r'%(?:25)+(?=[\da-fA-F]{2})');
    String inspect(String value) =>
        TextCodecs.percentDecode(value.replaceAll(escaped, '%'));

    String path(Uri uri) {
      final value = inspect(uri.path);
      var end = value.length;
      while (end > 0 && value.codeUnitAt(end - 1) == 47) {
        end--;
      }
      return value.substring(0, end);
    }

    String? publicLink(String? raw) {
      if (raw == null) return null;
      final link = Uri.tryParse(raw);
      if (link == null) return null;
      final decoded = inspect(raw);
      final publicPath = path(link);
      for (final url in privateUrls) {
        final source = url.removeFragment().toString();
        if (link.host == url.host && publicPath == path(url) ||
            decoded.contains(source) ||
            decoded.contains(inspect(source))) {
          return null;
        }
      }
      if (RegExp(
        '(?:^|[?&#;])(?:token|access_token|password|secret|fallback-url)=',
        caseSensitive: false,
      ).hasMatch(decoded)) {
        return null;
      }
      return raw;
    }

    return source.copyWith(
      supportUrl: publicLink(source.supportUrl),
      webPageUrl: publicLink(source.webPageUrl),
    );
  }

  /// `attachment; filename="x"` или `filename*=UTF-8''%D0%9F…`.
  static String? _fileName(String? raw) {
    if (raw == null) return null;
    final star = RegExp(
      r"filename\*\s*=\s*(?:UTF-8'[^']*')?([^;]+)",
      caseSensitive: false,
    ).firstMatch(raw);
    if (star != null) {
      final v = TextCodecs.percentDecode(
        star.group(1)!.trim().replaceAll('"', ''),
      );
      if (v.isNotEmpty) return v;
    }
    final plain = RegExp(
      r'filename\s*=\s*"?([^";]+)"?',
      caseSensitive: false,
    ).firstMatch(raw);
    final v = plain?.group(1)?.trim();
    return v == null || v.isEmpty ? null : _fixUtf8(v);
  }

  /// HTTP-заголовки приходят как Latin-1. Если панель прислала UTF-8 «как
  /// есть» (без base64), русские буквы превратятся в «Ð¢ÐµÑ…» — чиним.
  static String _fixUtf8(String value) {
    if (value.codeUnits.every((c) => c < 0x80) ||
        value.codeUnits.any((c) => c > 0xFF)) {
      return value;
    }
    try {
      return utf8.decode(latin1.encode(value));
    } on FormatException {
      return value;
    }
  }
}
