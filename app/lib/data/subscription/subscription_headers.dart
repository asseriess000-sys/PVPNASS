import 'dart:convert';

import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/domain/subscription/subscription_metadata.dart';

/// Разбор заголовков ответа подписки (план 2.4, §5.6).
///
/// Заголовки — это «служебные строки» HTTP-ответа: панель кладёт туда
/// название подписки, остаток трафика, срок, ссылку на поддержку и
/// объявление. Регистр имён не важен (`Profile-Title` = `profile-title`).
abstract final class SubscriptionHeaders {
  static SubscriptionMetadata parse(Map<String, String> headers) {
    final h = {
      for (final e in headers.entries) e.key.trim().toLowerCase(): e.value,
    };
    String? text(String name) {
      final raw = h[name];
      if (raw == null) return null;
      final v = TextCodecs.decodeHeaderValue(_fixUtf8(raw)).trim();
      return v.isEmpty ? null : v;
    }

    return SubscriptionMetadata(
      title: text('profile-title'),
      fileName: _fileName(h['content-disposition']),
      updateIntervalHours: _hours(h['profile-update-interval']),
      traffic: _traffic(h['subscription-userinfo']),
      refillAt: _unixTime(h['subscription-refill-date']),
      supportUrl: _safeUrl(text('support-url')),
      webPageUrl: _safeUrl(text('profile-web-page-url')),
      announce: text('announce'),
      routing: text('routing'),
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

  /// Пускаем только безопасные схемы: ссылку пользователь откроет кнопкой,
  /// и `javascript:`/`file:` из заголовка открывать нельзя.
  static String? _safeUrl(String? url) {
    if (url == null) return null;
    final uri = Uri.tryParse(url);
    const allowed = {'http', 'https', 'tg', 'mailto'};
    return uri != null && allowed.contains(uri.scheme.toLowerCase())
        ? url
        : null;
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
