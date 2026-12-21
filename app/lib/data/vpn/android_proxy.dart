import 'package:pvpnass/domain/config/xray_config_options.dart';

/// Порты относятся только к Android. Доступ извне не задаётся в конфиге
/// Xray и не может появиться из содержимого импортированной подписки.
final class AndroidProxy {
  const AndroidProxy._(this.socks, this.http);

  static const modeKey = 'android.inbound';
  static const socksKey = 'android.socksPort';
  static const httpKey = 'android.httpPort';
  static const defaultSocks = 10808;
  static const defaultHttp = 10809;

  final int socks;
  final int http;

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
      case 'proxy':
        final socks = parsePort(settings[socksKey] ?? '$defaultSocks');
        final http = parsePort(settings[httpKey] ?? '$defaultHttp');
        if (socks == null || http == null || socks == http) {
          throw const FormatException();
        }
        return AndroidProxy._(socks, http);
      default:
        throw const FormatException();
    }
  }

  LocalProxyInbound inbound(LocalAuth auth) =>
      LocalProxyInbound(socksPort: socks, httpPort: http, auth: auth);
}
