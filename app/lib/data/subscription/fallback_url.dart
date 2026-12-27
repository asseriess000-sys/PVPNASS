import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:pvpnass/data/parsers/link_uri.dart';
import 'package:pvpnass/data/parsers/subscription_url.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';

/// Секрет принадлежит именно этой ссылке, даже если id строки использован
/// повторно. Адрес не попадает в базу настроек или резервную копию.
abstract final class FallbackUrl {
  static const prefix = 'pvpnass.fallback.';
  static String key(String urlSecretKey) => '$prefix$urlSecretKey';

  static const disabled = 'off';
  static const _manualPrefix = 'manual:';
  static const _providerPrefix = 'provider:';
  static const _importPrefix = 'import:';

  static String manual(Uri address) => '$_manualPrefix$address';
  static String provider(Uri address) => '$_providerPrefix$address';
  static String imported(Uri address) => '$_importPrefix$address';
  static bool isManual(String? raw) =>
      raw != null &&
      (raw.startsWith(_manualPrefix) ||
          raw.startsWith(ConfirmedFallback._prefix));
  static bool isImported(String? raw) =>
      raw?.startsWith(_importPrefix) ?? false;

  /// Старые версии сохраняли URL целиком. Удаляем фрагмент с резервным
  /// адресом и перед экспортом, и перед отправкой основной ссылки в запрос.
  static String primary(String url) {
    final hash = url.indexOf('#');
    return hash < 0 || !hasDirective(url.substring(hash + 1))
        ? url
        : url.substring(0, hash);
  }

  static bool hasDirective(String fragment) =>
      fragment.toLowerCase().contains('fallback-url') ||
      TextCodecs.percentDecode(fragment)
          .toLowerCase()
          .contains('fallback-url') ||
      _addresses(fragment).isNotEmpty;

  /// Старый deep link мог целиком использовать фрагмент как видимое имя.
  /// При сомнениях оставляем выбор названия панели или домена.
  static String? label(String? name) {
    if (name == null) return null;
    final title = name.trim();
    final link = RegExp('fallback-url|://|%3a%2f%2f', caseSensitive: false);
    return link.hasMatch(title) ||
            link.hasMatch(TextCodecs.percentDecode(title))
        ? null
        : title;
  }

  static List<String> _addresses(String fragment) {
    final start = fragment.indexOf('?');
    if (start < 0) return const [];
    return QueryParams.parse(fragment.substring(start + 1))
        .takeAll('fallback-url');
  }

  static Uri? fromFragment(String url) {
    final hash = url.indexOf('#');
    if (hash < 0) return null;
    final values = _addresses(url.substring(hash + 1));
    if (values.length != 1) return null;
    return resolve(url, values.single);
  }

  /// Не сравниваем по окончанию домена. Совпасть должны схема HTTPS,
  /// весь хост и фактический порт. Запасной URL задаётся полностью.
  static Uri? _https(String text) {
    if (!text.toLowerCase().startsWith('https://') ||
        text.length > 8192 ||
        RegExp(
          r'[\x00-\x20\x7f\\]|%(?:[01][\da-f]|7f|5c|(?![\da-f]{2}))',
          caseSensitive: false,
        ).hasMatch(text)) {
      return null;
    }
    final authority = text.substring(8).split(RegExp('[/?#]')).first;
    if (authority.isEmpty ||
        authority.contains(RegExp('[%@]')) ||
        authority.endsWith(':')) {
      return null;
    }
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !uri.isAbsolute ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.port < 1 ||
        uri.port > 65535) {
      return null;
    }
    return uri;
  }

  static Uri? resolve(String primary, String? candidate) {
    if (candidate == null || candidate.contains('#')) return null;
    final main = _https(primary.split('#').first);
    final next = _https(candidate);
    if (main == null ||
        next == null ||
        main.origin != next.origin ||
        main == next) {
      return null;
    }
    return next;
  }

  /// Метка для интерфейса. Никогда не возвращаем путь и параметры ссылки.
  static String? domain(String primary) =>
      _https(primary.split('#').first)?.authority;

  static Uri? active(String primary, String? stored) {
    // Фрагмент, сохранённый прежней версией без отдельной настройки,
    // не становится разрешением на дополнительные запросы после сброса.
    if (stored == null) return null;
    for (final tag in const [_manualPrefix, _providerPrefix, _importPrefix]) {
      if (stored.startsWith(tag)) {
        return resolve(primary, stored.substring(tag.length));
      }
    }
    return null;
  }
}

/// Согласие на запасной адрес другой панели хранится под тем же секретным
/// ключом, что и обычный резерв. У старых ручных, импортированных и выданных
/// панелью адресов такого права нет. Смена исходной ссылки отменяет согласие.
final class ConfirmedFallback {
  const ConfirmedFallback._(this._base, this._target);

  static const _prefix = 'approved-v1:';
  final Uri _base;
  final Uri _target;
  String get source => _base.authority;
  String get destination => _target.authority;
  Uri? forPrimary(Uri main) => main == _base ? _target : null;

  static String _stamp(Uri base) =>
      sha256.convert(utf8.encode(base.toString())).toString();

  /// Записывать можно только после отдельного подтверждения двух доменов.
  String get stored => '$_prefix${_stamp(_base)}:$_target';

  static ConfirmedFallback? read(String primary, String? stored) {
    if (stored == null || !stored.startsWith(_prefix)) return null;
    final main = FallbackUrl._https(primary.split('#').first);
    if (main == null) return null;
    final prefix = '$_prefix${_stamp(main)}:';
    if (!stored.startsWith(prefix)) return null;
    return prepare(primary, stored.substring(prefix.length));
  }

  static final _label = RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$');
  static bool _domain(String host) {
    final labels = host.split('.');
    return host.length <= 253 &&
        labels.length > 1 &&
        RegExp(r'^[a-z]{2,63}$').hasMatch(labels.last) &&
        !const {
          'localhost',
          'local',
          'internal',
          'lan',
          'onion',
          'home',
          'arpa',
          'corp',
        }.contains(labels.last) &&
        labels.every(
          (label) => !label.startsWith('xn--') && _label.hasMatch(label),
        );
  }

  static ConfirmedFallback? prepare(String primary, String candidate) {
    final main = FallbackUrl._https(primary.split('#').first);
    final next = FallbackUrl._https(candidate);
    if (main == null ||
        next == null ||
        next.hasFragment ||
        main.host == next.host ||
        next.port != 443 ||
        !_domain(main.host) ||
        !_domain(next.host) ||
        (next.path.isEmpty || next.path == '/') && !next.hasQuery ||
        candidate.contains(RegExp(r'[^\x21-\x7e]')) ||
        SubscriptionUrl.parse(candidate) != next ||
        SubscriptionUrl.exposesCredentials(main, next)) {
      return null;
    }
    return ConfirmedFallback._(main, next);
  }
}
