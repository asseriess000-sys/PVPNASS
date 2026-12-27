import 'package:pvpnass/data/parsers/text_codecs.dart';

/// Один и тот же разбор до предпросмотра, запроса и после перенаправления.
/// Uri.tryParse сам нормализует обратный слеш и пустые учётные данные.
/// Два HTTP-клиента не должны видеть в такой строке разные адреса.
abstract final class SubscriptionUrl {
  static final _unsafe = RegExp(
    r'[\x00-\x20\x7f\\\u202a-\u202e\u2066-\u2069]|'
    r'%(?:[01][\da-f]|7f|5c|(?![\da-f]{2}))',
    caseSensitive: false,
  );
  static final _endOfAuthority = RegExp('[/?#]');
  static final _encodedPercent = RegExp(r'%(?:25)+(?=[\da-fA-F]{2})');
  static const _secretKeys = {
    'token',
    'access_token',
    'accesstoken',
    'refresh_token',
    'refreshtoken',
    'password',
    'pass',
    'secret',
    'auth',
    'authorization',
    'apikey',
    'api_key',
  };

  static String _inspect(String value) =>
      TextCodecs.percentDecode(value.replaceAll(_encodedPercent, '%'));

  /// Снятия заголовков недостаточно, если Location содержит исходный URL
  /// или значение его явного параметра доступа. Сравниваем целые поля.
  /// Другой токен CDN и совпадения подстрок к подписке не привязываем.
  static bool exposesCredentials(Uri source, Uri target) {
    if (target.origin == source.origin || !target.hasQuery) return false;
    final original = _inspect(source.removeFragment().toString());
    final secrets = <String>{};
    if (source.hasQuery) {
      for (final part in source.query.split('&')) {
        final eq = part.indexOf('=');
        if (eq < 1 || eq == part.length - 1) continue;
        if (_secretKeys.contains(
          _inspect(part.substring(0, eq)).toLowerCase(),
        )) {
          secrets.add(_inspect(part.substring(eq + 1)));
        }
      }
    }
    for (final part in target.query.split('&')) {
      final value = _inspect(part.substring(part.indexOf('=') + 1));
      if (value == original || secrets.contains(value)) return true;
    }
    // У вложенной ссылки параметры иногда оставляют без экранирования.
    // Сверяем границы параметра даже в таком представлении.
    final query = _inspect(target.query);
    final nested = '=$original';
    for (final match in nested.allMatches(query)) {
      if (match.end == query.length || query.codeUnitAt(match.end) == 38) {
        return true;
      }
    }
    return false;
  }

  static Uri? parse(String value) {
    if (value.length < 8 ||
        value.length > 65536 ||
        !value.startsWith(RegExp('^https?://', caseSensitive: false)) ||
        _unsafe.hasMatch(value)) {
      return null;
    }
    final start = value.indexOf('://') + 3;
    final end = value.indexOf(_endOfAuthority, start);
    final authority = value.substring(start, end == -1 ? null : end);
    if (authority.isEmpty ||
        authority.endsWith(':') ||
        authority.contains('@') ||
        authority.contains('%')) {
      return null;
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.port < 1 ||
        uri.port > 65535) {
      return null;
    }
    return uri;
  }

  static Uri? redirect(Uri base, String location) {
    if (location.isEmpty ||
        location.length > 65536 ||
        _unsafe.hasMatch(location)) {
      return null;
    }
    final next = Uri.tryParse(location);
    if (next == null) return null;
    if (next.hasScheme) return parse(location)?.removeFragment();
    if (location.startsWith('//')) {
      return parse('${base.scheme}:$location')?.removeFragment();
    }
    return parse(base.resolveUri(next).toString())?.removeFragment();
  }
}
