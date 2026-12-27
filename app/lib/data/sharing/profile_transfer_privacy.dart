part of 'profile_transfer.dart';

/// При переносе без ссылки нельзя полагаться на отсутствие поля url в
/// файле. Панель может повторить ссылку или токен в названии, описании,
/// пути или HTTP-заголовке самого профиля. При сомнениях отклоняем весь
/// набор, не вырезая параметры, которые могут понадобиться подключению.
final class _TransferPrivacy {
  _TransferPrivacy((String, String?) addresses) {
    final (raw, stored) = addresses;
    final main = FallbackUrl.primary(raw);
    final uri = SubscriptionUrl.parse(main);
    if (uri == null) throw BackupIssue.missingSecret;
    _remember(uri);
    if (FallbackUrl.fromFragment(raw) case final fallback?) _remember(fallback);
    if (stored != null && stored != FallbackUrl.disabled) {
      final fallback =
          FallbackUrl.active(main, stored) ??
          ConfirmedFallback.read(
            main,
            stored,
          )?.forPrimary(uri.removeFragment());
      if (fallback == null) throw BackupIssue.missingSecret;
      _remember(fallback);
    }
  }

  final _hosts = <String>{};
  final _secrets = <String>{};
  int _remaining = 24 * 1024 * 1024;

  static final _web = RegExp('https?://', caseSensitive: false);
  static final _encoded = RegExp('[A-Za-z0-9+/_-]{12,}={0,2}');
  static final _escape = RegExp('%[a-fA-F0-9]{2}');
  static final _header = RegExp(
    r'(?:^|[\s"&?,;{])(?:authorization|proxy-authorization|cookie|set-cookie|'
    'x-hwid|x-device-id|x-api-key|x-auth-token|subscription-userinfo|'
    r'profile-web-page-url|new-url|fallback-url)"?\s*[:=]',
    caseSensitive: false,
  );
  static const _sensitive = {
    'authorization',
    'proxyauthorization',
    'cookie',
    'setcookie',
    'xhwid',
    'xdeviceid',
    'xapikey',
    'xauthtoken',
    'subscriptionuserinfo',
    'profilewebpageurl',
    'newurl',
    'fallbackurl',
    'supporturl',
    'subscriptionurl',
    'subscriptions',
    'profiletitle',
    'profiledescription',
    'profileupdateinterval',
    'hwid',
    'refreshtoken',
    'accesstoken',
    'apikey',
    'token',
    'requestheaders',
    'responseheaders',
  };
  static final _punctuation = RegExp('[^a-z0-9]');

  void _remember(Uri uri) {
    _hosts.add(uri.host.toLowerCase());
    final parts = uri.pathSegments.where((p) => p.isNotEmpty).toList();
    for (final part in parts) {
      if (part.length >= 8) _secrets.add(part);
    }
    if (parts.isNotEmpty) _secrets.add(parts.last);
    for (final entry in uri.queryParametersAll.entries) {
      for (final value in entry.value) {
        if (value.isNotEmpty) _secrets.add(value);
      }
    }
    if (uri.hasQuery) {
      for (final part in uri.query.split('&')) {
        final eq = part.indexOf('=');
        if (eq >= 0 && eq + 1 < part.length) {
          _secrets.add(TextCodecs.percentDecode(part.substring(eq + 1)));
        }
      }
    }
    if (_secrets.length > 32) throw BackupIssue.invalid;
  }

  void check(ServerNode node) {
    switch (node) {
      case XrayJsonNode(:final config):
        _inspect(config);
      case LinkNode(:final rawSource):
        final split = rawSource.indexOf('://');
        if (split < 1) throw BackupIssue.invalid;
        // Схема http может принадлежать самому прокси. Его параметры и
        // фрагмент всё равно проверяем как отдельные строки.
        _text(rawSource.substring(split + 3));
        _text(node.name);
        final uri = Uri.tryParse(rawSource);
        if (uri != null) {
          _inspect(uri.queryParametersAll);
          _text(uri.userInfo);
        }
    }
  }

  void _inspect(
    Object? item, {
    String field = '',
    bool inbound = false,
    int nesting = 0,
  }) {
    if (item is String) {
      _text(item, field: field, nesting: nesting);
    } else if (item is List<Object?>) {
      for (final value in item) {
        _inspect(value, field: field, inbound: inbound, nesting: nesting);
      }
    } else if (item is Map<String, Object?>) {
      for (final entry in item.entries) {
        final key = entry.key.toLowerCase().replaceAll(_punctuation, '');
        if (_sensitive.contains(key) ||
            inbound &&
                const {
                  'accounts',
                  'clients',
                  'users',
                  'password',
                  'pass',
                  'secret',
                  'key',
                  'id',
                }.contains(key) ||
            (key == 'headers' && entry.value is! Map) ||
            (field == 'headers' && key != 'host')) {
          throw BackupIssue.invalid;
        }
        _text(entry.key, nesting: nesting);
        _inspect(
          entry.value,
          field: key,
          inbound: inbound || key == 'inbounds',
          nesting: nesting,
        );
      }
    }
  }

  bool _publicEndpoint(String value, String field) {
    final uri = SubscriptionUrl.parse(value);
    if (uri == null ||
        uri.hasQuery ||
        uri.hasFragment ||
        _hosts.contains(uri.host)) {
      return false;
    }
    return (field == 'servers' || field == 'address') &&
            uri.scheme == 'https' &&
            uri.path == '/dns-query' ||
        (field == 'probeurl' ||
                field == 'destination' ||
                field == 'connectivity') &&
            const {'/generate_204', '/gen_204'}.contains(uri.path);
  }

  void _text(String input, {String field = '', int nesting = 0}) {
    if (input.isEmpty) return;
    if (nesting > 4 || (_remaining -= input.length) < 0) {
      throw BackupIssue.invalid;
    }
    var value = input;
    for (var i = 0; i < 4 && _escape.hasMatch(value); i++) {
      value = TextCodecs.percentDecode(value);
    }
    value = value.replaceAll(r'\/', '/');
    if (_escape.hasMatch(value) ||
        _header.hasMatch(value) ||
        _web.hasMatch(value) && !_publicEndpoint(value, field)) {
      throw BackupIssue.invalid;
    }
    for (final secret in _secrets) {
      if (value == secret || secret.length >= 6 && value.contains(secret)) {
        throw BackupIssue.invalid;
      }
    }

    final trimmed = value.trim();
    if (trimmed.startsWith('{') ||
        trimmed.startsWith('[') && trimmed.endsWith(']')) {
      final inner = Json.tryDecode(trimmed, uniqueKeys: true);
      if (inner != null) _inspect(inner, nesting: nesting + 1);
    }
    for (final token in _encoded.allMatches(value)) {
      final decoded = TextCodecs.base64Text(token.group(0)!);
      if (decoded != null) _text(decoded, nesting: nesting + 1);
    }
  }
}
