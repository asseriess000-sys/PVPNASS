import 'package:pvpnass/data/parsers/link_uri.dart';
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
  static bool isManual(String? raw) => raw?.startsWith(_manualPrefix) ?? false;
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
