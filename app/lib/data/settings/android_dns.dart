import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:pvpnass/data/settings/public_ip.dart';
import 'package:pvpnass/domain/config/site_selector.dart';

/// Только настройки Android, которые пользователь проверяет при вводе.
/// Профиль не может указать локальный адрес или URL с секретом в пути.
abstract final class AndroidDnsSettings {
  static const bootstrap = 'dns.androidBootstrap';
  static const split = 'dns.androidSplit';
  static const hosts = 'dns.androidHosts';
  static const fake = 'dns.androidFake';
  static const imported = 'dns.androidRoute';
  static const Set<String> editable = {
    bootstrap,
    split,
    hosts,
    fake,
    'dns.direct',
    'dns.remote',
  };
  static const maxHosts = 32;

  static String? resolver(String text) {
    final plain = PublicIp.literal(text);
    if (plain != null) return plain;
    if (text.length > 128 ||
        !RegExp(r'^https://(?:\[[a-fA-F0-9:]+\]|[0-9.]+)(?::443)?/dns-query$')
            .hasMatch(text)) {
      return null;
    }
    final uri = Uri.tryParse(text);
    final ip = uri == null ? null : PublicIp.literal(uri.host);
    return ip == null
        ? null
        : Uri.https(ip.contains(':') ? '[$ip]' : ip, '/dns-query').toString();
  }

  static final _label = RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$');
  static bool _validDomain(String host) {
    final labels = host.split('.');
    return host.length <= 253 &&
        labels.length > 1 &&
        RegExp(r'^[a-z]{2,63}$').hasMatch(labels.last) &&
        !const {
          'local',
          'localhost',
          'internal',
          'lan',
          'home',
          'arpa',
          'onion',
          'corp',
        }.contains(labels.last) &&
        labels.every((e) => !e.startsWith('xn--') && _label.hasMatch(e));
  }

  static Map<String, String> parseHosts(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    if (raw.length > 10000 || raw.contains(RegExp(r'[^\x20-\x7e\n]'))) {
      throw const FormatException();
    }
    final result = <String, String>{};
    for (final line in raw.split('\n')) {
      if (line.trim().isEmpty) continue;
      final parts = line.trim().split(RegExp(' +'));
      final host = parts.first.toLowerCase();
      final ip = PublicIp.literal(parts.last);
      if (parts.length != 2 ||
          !_validDomain(host) ||
          ip == null ||
          result.containsKey(host) ||
          result.length == maxHosts) {
        throw const FormatException();
      }
      result[host] = ip;
    }
    if (result.isEmpty) throw const FormatException();
    return Map.unmodifiable(result);
  }

  static bool validHosts(String value) {
    try {
      parseHosts(value);
      return true;
    } on FormatException {
      return false;
    }
  }

  /// Произвольные поля с неизвестным смыслом не входят в область действия.
  /// Выбор собственного профиля или DNS одной подписки снимает совпадение.
  static String scope(Map<String, String> settings) => sha256
      .convert(
        utf8.encode(
          jsonEncode([
            settings[SiteSelector.key],
            settings['vpn.defaultDirect'],
            settings['vpn.resolveRoutes'],
            for (final key in editable) settings[key],
          ]),
        ),
      )
      .toString();

  static String revision(Map<String, String> settings) =>
      jsonEncode([scope(settings), settings[imported]]);

  static AndroidDnsImport? current(Map<String, String> settings) {
    final raw = settings[imported];
    if (raw == null ||
        settings['vpn.customRouting'] == 'off' ||
        settings['vpn.routingProfile'] != null) {
      return null;
    }
    if (raw.length > 12000) throw const FormatException();
    final prefix = '${scope(settings)}:';
    if (!raw.startsWith(prefix)) return null;
    final Object? data = jsonDecode(raw.substring(prefix.length));
    if (data is! Map<String, Object?>) throw const FormatException();
    final next = AndroidDnsImport.read(data);
    if (next == null || next.bind(settings) != raw) {
      throw const FormatException();
    }
    return next;
  }

  static String? endpoint(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    return resolver(raw) ?? (throw const FormatException());
  }
}

/// Опциональная часть профиля Happ/INCY. Доверяем только значениям, которые
/// можно показать целиком до согласия и применить без дополнительного запроса.
final class AndroidDnsImport {
  AndroidDnsImport._(this.remote, this.direct, this.hosts, this.fake);
  final String? remote;
  final String? direct;
  final Map<String, String> hosts;
  final bool? fake;
  static const fields = {
    'remotednstype',
    'remotednsdomain',
    'remotednsip',
    'remotedns',
    'domesticdnstype',
    'domesticdnsdomain',
    'domesticdnsip',
    'domesticdns',
    'dnshosts',
    'fakedns',
  };

  static String? _server(Map<String, Object?> values, String type) {
    final key = '${type}dns';
    if (!values.keys.any((k) => k.startsWith(key))) return null;
    final name = values['${key}domain'] as String? ?? '';
    final mode =
        (values['${key}type'] as String? ?? (name.isEmpty ? 'DoU' : 'DoH'))
            .toLowerCase();
    final ip = values['${key}ip'] as String? ?? values[key] as String?;
    if (ip == null ||
        PublicIp.literal(ip) == null ||
        values[key] != null && values[key] != ip) {
      throw const FormatException();
    }
    final address = PublicIp.literal(ip)!;
    if (mode == 'dou' && name.isEmpty) return address;
    if (mode != 'doh') throw const FormatException();
    final target = Uri.https(
      address.contains(':') ? '[$address]' : address,
      '/dns-query',
    ).toString();
    if (name.isEmpty || AndroidDnsSettings.resolver(name) == target) {
      return target;
    }
    // Поддерживаем только известные пары с публичной службой DoH по IP.
    // В окне подтверждения виден итоговый HTTPS-адрес, с проверкой TLS по IP.
    const allowed = <String, Set<String>>{
      'https://dns.google/dns-query': {'8.8.8.8', '8.8.4.4'},
      'https://cloudflare-dns.com/dns-query': {'1.1.1.1', '1.0.0.1'},
      'https://one.one.one.one/dns-query': {'1.1.1.1', '1.0.0.1'},
      'https://dns.quad9.net/dns-query': {'9.9.9.9', '149.112.112.112'},
    };
    if (allowed[name]?.contains(address) != true) throw const FormatException();
    return target;
  }

  static AndroidDnsImport? read(Map<String, Object?> values) {
    try {
      final remote = _server(values, 'remote');
      final direct = _server(values, 'domestic');
      final fake = switch (values['fakedns']) {
        null => null,
        'false' || false => false,
        'true' || true => true,
        _ => throw const FormatException(),
      };
      final raw = values['dnshosts'] as Map<String, Object?>? ?? const {};
      if (raw.length > AndroidDnsSettings.maxHosts) return null;
      final hosts = AndroidDnsSettings.parseHosts(
        [
          for (final e in raw.entries)
            if (e.value is String &&
                !RegExp(r'[\s=]').hasMatch(e.key) &&
                !RegExp(r'\s').hasMatch(e.value! as String))
              '${e.key} ${e.value}'
            else
              throw const FormatException(),
        ].join('\n'),
      );
      if (remote == null && direct == null && hosts.isEmpty && fake == null) {
        return null;
      }
      return AndroidDnsImport._(remote, direct, hosts, fake);
    } on Object {
      return null;
    }
  }

  String bind(Map<String, String> settings) {
    final fields = <String, Object?>{
      for (final pair in [('remote', remote), ('domestic', direct)])
        if (pair.$2 case final String server) ...{
          '${pair.$1}dnstype': server.startsWith('https://') ? 'DoH' : 'DoU',
          '${pair.$1}dnsip': server.startsWith('https://')
              ? Uri.parse(server).host
              : server,
        },
      if (hosts.isNotEmpty) 'dnshosts': hosts,
      if (fake != null) 'fakedns': fake,
    };
    return '${AndroidDnsSettings.scope(settings)}:${jsonEncode(fields)}';
  }
}
