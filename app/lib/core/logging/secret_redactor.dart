/// Убирает секреты из текста ДО того, как он попадёт в журнал (план §6.7).
///
/// Почему это важно: пользователь может отправить журнал в поддержку или
/// выложить его в чат. В журнале не должно быть ничего, что позволит
/// подключиться к его серверу: ссылок подписок (в них токен), ссылок узлов,
/// UUID, паролей, ключей Reality, HWID.
///
/// Правило: лучше замаскировать лишнее, чем пропустить секрет.
abstract final class SecretRedactor {
  static const mask = '***';

  // Ссылки узлов целиком: в них UUID/пароль и ключи.
  static final _proxyLink = RegExp(
    r'\b(vless|vmess|trojan|ss|ssr|hysteria2|hy2|hysteria|tuic|wireguard|wg|socks5?|anytls)://[^\s"<>]+',
    caseSensitive: false,
  );

  // Обычные http(s)-ссылки: хост оставляем (полезно для диагностики),
  // путь и параметры — нет (там токен подписки).
  static final _httpUrl = RegExp(
    r'\b(https?)://([^\s/"<>?#]+)([/?#][^\s"<>]*)?',
    caseSensitive: false,
  );

  // Наши и чужие deep links (pvpnass://add?url=..., happ://add/...).
  static final _deepLink = RegExp(
    r'\b(pvpnass|pvpnass-pair|happ|v2rayn|v2raytun|v2rayng|clash|clashx|clash-meta|sing-box|hiddify|incy|streisand|shadowrocket)://[^\s"<>]+',
    caseSensitive: false,
  );

  static final _uuid = RegExp(
    r'\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b',
    caseSensitive: false,
  );

  // Секретные поля в JSON-конфигах Xray и ответах: "password": "..." и т.п.
  static final _jsonSecretField = RegExp(
    r'"(id|password|pass|auth|publicKey|privateKey|shortId|shortIds|secretKey|preSharedKey|psk|token|uuid|obfsPassword|obfs-password|mldsa65Verify|seed|x-hwid|authorization|proxy-authorization|cookie|set-cookie|x-api-key|access_token|refresh_token)"\s*:\s*("(?:[^"\\]|\\.)*"|\[[^\]]*\])',
    caseSensitive: false,
  );

  // Параметры вида key=value в строках запросов и ссылках.
  static final _queryParam = RegExp(
    r'\b(pbk|sid|password|pass|auth|token|key|obfs-password|obfs_password|psk|secret|hwid|access_token|refresh_token|api_key)=([^&\s"#]+)',
    caseSensitive: false,
  );

  // HTTP-заголовки с идентификаторами устройства и авторизацией.
  static final _header = RegExp(
    r'\b(x-hwid|authorization|cookie|set-cookie|proxy-authorization|x-api-key)([ \t]*[:=][ \t]*)([^\r\n}]+)',
    caseSensitive: false,
  );

  // Длинные base64-подобные блоки: тело подписки, ключи, vmess-JSON.
  static final _base64Blob = RegExp(r'[A-Za-z0-9+/_\-]{48,}={0,2}');

  // Путь профиля Windows раскрывает имя пользователя ПК.
  static final _userDir = RegExp(
    r'([A-Za-z]:[\\/]Users[\\/]|/(?:home|Users)/)([^\\/"\r\n]+)',
    caseSensitive: false,
  );

  static String redact(String input) {
    if (input.isEmpty) return input;
    var s = input;
    s = s.replaceAllMapped(_proxyLink, (m) => '${m[1]}://$mask');
    s = s.replaceAllMapped(_deepLink, (m) => '${m[1]}://$mask');
    s = s.replaceAllMapped(_httpUrl, (m) {
      // user:password@host — логин и пароль тоже секрет.
      final authority = m[2]!;
      final at = authority.lastIndexOf('@');
      final host = at < 0 ? authority : '$mask@${authority.substring(at + 1)}';
      return m[3] == null ? '${m[1]}://$host' : '${m[1]}://$host/$mask';
    });
    s = s.replaceAllMapped(_jsonSecretField, (m) => '"${m[1]}": "$mask"');
    s = s.replaceAllMapped(_queryParam, (m) => '${m[1]}=$mask');
    s = s.replaceAllMapped(_header, (m) => '${m[1]}${m[2]}$mask');
    s = s.replaceAll(_uuid, '<uuid>');
    s = s.replaceAllMapped(_base64Blob, (m) => '<blob:${m[0]!.length}>');
    s = s.replaceAllMapped(_userDir, (m) => '${m[1]}<user>');
    return s;
  }
}
