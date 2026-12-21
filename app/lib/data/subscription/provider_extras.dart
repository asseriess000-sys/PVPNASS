import 'dart:convert';

import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';

/// В открытой строке подписки нужны только признаки доступных кнопок.
/// Сами данные, включая адреса из исходных правил, остаются в SecureStore.
final class ProviderExtras {
  const ProviderExtras._({
    this.recommended,
    this.expiryNotice,
    this.description,
    this.email,
    this.announcement,
    this.routes = const [],
    this.skippedRoutes = false,
  });

  factory ProviderExtras.parse({
    ServerSort? recommended,
    String? expiryNotice,
    String? description,
    String? email,
    String? announcement,
    Iterable<String> routing = const [],
    Iterable<Uri> privateUrls = const [],
    bool skipped = false,
  }) {
    final routes = <String>{};
    var bytes = 0;
    var omitted = skipped;
    for (final raw in routing) {
      final normalized = _inline(raw);
      if (normalized == null) {
        omitted = true;
        continue;
      }
      if (routes.contains(normalized)) continue;
      bytes += utf8.encode(normalized).length;
      if (routes.length >= maxRoutes || bytes > maxInput) {
        omitted = true;
        break;
      }
      routes.add(normalized);
    }
    return ProviderExtras._(
      recommended: recommended,
      expiryNotice: expiryNotice == null || expiryNotice.length > 512
          ? null
          : _publicText(expiryNotice),
      description: _publicText(description),
      email: _email(email),
      announcement: _announcement(announcement, privateUrls),
      routes: List.unmodifiable(routes),
      skippedRoutes: omitted,
    );
  }

  static const empty = ProviderExtras._();
  static const prefix = 'pvpnass.provider-extra.';
  static String key(String urlSecretKey) => '$prefix$urlSecretKey';

  // Эти две открытые подсказки не требуют чтения SecureStore для списка.
  // Ссылки, кнопки, цвета и команды из баннера никогда не используем.
  final ServerSort? recommended;
  final String? expiryNotice;
  final String? description;
  final String? email;
  final Uri? announcement;
  final List<String> routes;
  final bool skippedRoutes;

  bool get hasInfo =>
      description != null || email != null || announcement != null;

  String? get hint {
    final actions = [
      if (routes.isNotEmpty) 'r',
      if (skippedRoutes) 's',
      if (hasInfo) 'i',
    ].join();
    return actions.isEmpty ? null : 'provider1:$actions';
  }

  /// Старые версии сохраняли произвольное значение routing. Оно не даёт
  /// разрешения на импорт и не попадает ни в текст, ни в исходник действия.
  static ({bool info, bool routing, bool skipped}) actions(String? hint) {
    final value = hint != null && RegExp(r'^provider1:r?s?i?$').hasMatch(hint)
        ? hint.substring('provider1:'.length)
        : '';
    return (
      info: value.contains('i'),
      routing: value.contains('r'),
      skipped: value.contains('s'),
    );
  }

  String? encode() => !hasInfo && routes.isEmpty
      ? null
      : jsonEncode({
          if (description != null) 'description': description,
          if (email != null) 'email': email,
          if (announcement != null) 'announcement': announcement.toString(),
          if (routes.isNotEmpty) 'routes': routes,
          if (skippedRoutes) 'skipped': true,
        });

  static ProviderExtras? restore(String? value, String? hint) {
    if (value == null || value.length > maxInput * 2 + 65536) return null;
    try {
      final item = jsonDecode(value) as Map<String, Object?>;
      final routes = (item['routes'] as List<Object?>? ?? const [])
          .cast<String>();
      final result = ProviderExtras.parse(
        description: item['description'] as String?,
        email: item['email'] as String?,
        announcement: item['announcement'] as String?,
        routing: routes,
        skipped: item['skipped'] == true,
      );
      return result.hint == hint ? result : null;
    } on Object {
      return null;
    }
  }

  // Ограничиваем суммарный размер ещё до хранения. Содержимое открывает
  // уже имеющийся RoutingImport только по явной команде пользователя.
  static const maxRoutes = 5;
  // SecureStore.keys читает все значения. Лимит кэша ниже предела
  // ручного импорта из файла, чтобы не перегрузить фоновые операции.
  static const int maxInput = 64 * 1024;
  static final _command = RegExp(
    '^(?:(?:happ|incy|pvpnass)?://)?'
    '(?:(?:auto)?routing/(?:(onadd|add)/)?|(onadd)/)',
    caseSensitive: false,
  );

  static bool isRoutingLine(String line) => _command.hasMatch(line);

  static String? _inline(String raw) {
    final text = raw.trim();
    if (text.isEmpty || text.length > maxInput) return null;
    final command = _command.firstMatch(text);
    final action = (command?[1] ?? command?[2] ?? 'add').toLowerCase();
    final payload = text.substring(command?.end ?? 0).trim();
    if (command == null && payload.startsWith('{')) return payload;
    if (payload.length < 4 || payload.toLowerCase() == 'off') return null;
    final source = payload.toLowerCase().startsWith('base64:')
        ? payload.substring(7)
        : payload;
    // Здесь не разбираем JSON и не открываем URI. В частности, формы
    // autorouting/onadd/https://... и их URL-кодирование не сохраняются.
    final decoded = TextCodecs.percentDecode(source);
    if (!RegExp(r'^[A-Za-z0-9+/_-]+={0,2}$').hasMatch(decoded)) return null;
    return 'pvpnass://routing/$action/$decoded';
  }

  static String? _publicText(String? value) {
    if (value == null || value.length > 2048) return null;
    final visible = value
        .split(RegExp(r'\r\n?|\n'))
        .where(
          (line) =>
              FallbackUrl.label(line) != null &&
              !RegExp(
                r'[\x00-\x08\x0b-\x1f\x7f\u202a-\u202e\u2066-\u2069]|'
                r'(?:token|password|secret|authorization)\s*[:=]|'
                r'[A-Za-z0-9_/-]{48,}|(?:www\.|mailto:|tg:|[\w-]+\.[a-z]{2,}(?:/|\b))',
                caseSensitive: false,
              ).hasMatch(line),
        )
        .join('\n')
        .trim();
    return visible.isEmpty ? null : visible;
  }

  // Ровно один обычный адрес. Исключены схема mailto, заголовки, служебные
  // символы, проценты и списки получателей.
  static String? _email(String? raw) {
    if (raw == null || raw.length > 254) return null;
    final address = raw.trim();
    final parts = address.split('@');
    if (parts.length != 2 ||
        !RegExp(r'^[a-zA-Z0-9_+.-]{1,64}$').hasMatch(parts[0]) ||
        parts[0].startsWith('.') ||
        parts[0].endsWith('.') ||
        parts[0].contains('..') ||
        !_domain(parts[1])) {
      return null;
    }
    return address;
  }

  static bool _domain(String host) {
    if (host.length > 253) return false;
    final labels = host.split('.');
    return labels.length >= 2 &&
        RegExp(r'^[A-Za-z]{2,63}$').hasMatch(labels.last) &&
        labels.every(
          (part) =>
              RegExp(r'^[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$')
                  .hasMatch(part),
        );
  }

  static Uri? _announcement(String? raw, Iterable<Uri> privateUrls) {
    if (raw == null ||
        raw.length > 2048 ||
        !RegExp(
          r'^https://[a-zA-Z0-9.-]+(?::443)?(?:/[-a-zA-Z0-9._~/]*)?$',
          caseSensitive: false,
        ).hasMatch(raw)) {
      return null;
    }
    final uri = Uri.tryParse(raw);
    if (uri == null || !_domain(uri.host)) return null;
    for (final url in privateUrls) {
      if (url.host == uri.host && url.path == uri.path) return null;
    }
    return uri;
  }
}
