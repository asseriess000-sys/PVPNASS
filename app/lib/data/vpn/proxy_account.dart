import 'dart:convert';

import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';

/// null заменяется случайной парой при подключении. Пустого пароля нет.
typedef ProxyPair = ({LocalAuth? socks, LocalAuth? http});

/// Секреты остаются на устройстве. У Windows и старых версий Android одна
/// общая пара. Для отдельных портов Android сохраняем обе пары одной записью.
abstract final class ProxyAccount {
  static const enabled = 'vpn.proxyManual';
  static const secret = 'pvpnass.proxy.auth';
  static const split = 'split';

  static bool valid(String user, String password) =>
      RegExp(r'^[a-zA-Z0-9._-]{3,48}$').hasMatch(user) &&
      RegExp(r'^[!-~]{12,96}$').hasMatch(password);

  static Future<Object?> _load(SecureStore secrets) async {
    final data = await secrets.read(secret);
    if (data != null && data.length < 1024) {
      try {
        return jsonDecode(data);
      } on FormatException {
        // Исключение декодера может содержать фрагмент секрета.
      }
    }
    throw const FormatException();
  }

  static LocalAuth _account(Object? data) {
    if (data case [final String user, final String password]
        when valid(user, password)) {
      return LocalAuth(user, password);
    }
    throw const FormatException();
  }

  static Future<LocalAuth> read(SecureStore secrets) async =>
      _account(await _load(secrets));

  static Future<ProxyPair> readSplit(SecureStore secrets) async {
    final data = await _load(secrets);
    if (data is! Map<String, Object?> ||
        data.length != 3 ||
        data['version'] != 2 ||
        !data.containsKey('socks') ||
        !data.containsKey('http')) {
      throw const FormatException();
    }
    LocalAuth? optional(Object? value) =>
        value == null ? null : _account(value);
    return (socks: optional(data['socks']), http: optional(data['http']));
  }

  static String encodeSplit(ProxyPair pair) {
    List<String>? encode(LocalAuth? account) {
      if (account == null) return null;
      if (!valid(account.user, account.password)) throw const FormatException();
      return [account.user, account.password];
    }

    return jsonEncode({
      'version': 2,
      'socks': encode(pair.socks),
      'http': encode(pair.http),
    });
  }
}
