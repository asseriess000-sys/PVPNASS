import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/vpn/proxy_account.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';

/// Порты относятся только к Android. Доступ извне не задаётся в конфиге
/// Xray и не может появиться из содержимого импортированной подписки.
final class AndroidProxy {
  const AndroidProxy._(this.socks, this.http);

  static const modeKey = 'android.inbound';
  static const socksKey = 'android.socksPort';
  static const httpKey = 'android.httpPort';
  static const socksEnabled = 'android.socksEnabled';
  static const httpEnabled = 'android.httpEnabled';
  static const String authKey = ProxyAccount.enabled;
  static const String secret = ProxyAccount.secret;
  static const combined = 'combined';
  static const defaultSocks = 10808;
  static const defaultHttp = 10809;

  final int socks;
  final int http;

  static Future<LocalAuth> credentials(SecureStore secrets) =>
      ProxyAccount.read(secrets);

  /// Старые настройки с одной парой остаются доступны. В раздельном
  /// режиме каждый автоматический пароль создаётся независимо от второго.
  static Future<ProxyPair> sessionAccounts(
    Map<String, String> settings,
    SecureStore secrets,
  ) async {
    switch (settings[authKey]) {
      case null:
      case 'off':
        return (socks: null, http: null);
      case 'on':
        final common = await credentials(secrets);
        return (socks: common, http: common);
      case ProxyAccount.split:
        final stored = await ProxyAccount.readSplit(secrets);
        return (
          socks: stored.socks ?? LocalAuth.random(),
          http: stored.http ?? LocalAuth.random(),
        );
      default:
        throw const FormatException();
    }
  }

  static int? parsePort(String text) {
    if (!RegExp(r'^[1-9][0-9]{3,4}$').hasMatch(text)) return null;
    final value = int.parse(text);
    return value >= 1024 && value <= 65535 ? value : null;
  }

  static AndroidProxy? read(Map<String, String> settings) {
    switch (settings[modeKey]) {
      case null:
      case 'vpn':
        return null;
      case combined:
      case 'proxy':
        int? port(String flag, String key, int fallback) =>
            switch (settings[flag]) {
              null || 'on' => parsePort(settings[key] ?? '$fallback'),
              'off' => 0,
              _ => null,
            };
        final socks = port(socksEnabled, socksKey, defaultSocks);
        final http = port(httpEnabled, httpKey, defaultHttp);
        // Нулевой порт обозначает отключённый вход. Два нуля запрещены.
        if (socks == null || http == null || socks == http) {
          throw const FormatException();
        }
        return AndroidProxy._(socks, http);
      default:
        throw const FormatException();
    }
  }

  LocalProxyInbound inbound(LocalAuth auth, {LocalAuth? httpAuth}) =>
      LocalProxyInbound(
        socksPort: socks,
        httpPort: http == 0 ? null : http,
        auth: auth,
        httpAuth: httpAuth,
      );
}
