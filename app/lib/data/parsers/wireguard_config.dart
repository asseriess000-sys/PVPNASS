import 'dart:convert';
import 'dart:io';

import 'package:pvpnass/data/parsers/link_encoder.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

/// Одно подключение WireGuard в Xray. Это не интерпретатор wg-quick:
/// допустимы только данные профиля, без команд и системных настроек.
abstract final class WireguardConfig {
  static const int maxBytes = 64 * 1024;
  static final _section = RegExp(
    r'(?:^|[\r\n])[ \t]*\[(?:interface|peer|device)\]',
    caseSensitive: false,
  );
  static final _domainLabel = RegExp(
    r'^[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$',
  );
  static final _endpoint = RegExp(
    r'^(?:\[([:0-9a-fA-F.]+)\]|([A-Za-z0-9.-]{1,253})):([0-9]{1,5})$',
  );

  static bool looksLike(String text) =>
      text.contains('[') && _section.hasMatch(text);

  static final _interface = RegExp(
    r'(?:^|[\r\n])[ \t]*\[interface\]',
    caseSensitive: false,
  );

  /// Несколько готовых .conf в одном документе. У каждой секции Interface
  /// ровно один Peer. Лимит относится ко всему вводу. Ошибка в любом блоке
  /// останавливает импорт до записи, в том числе при неизвестных полях AWG.
  static Iterable<String> links(String text) sync* {
    if (text.length > maxBytes || utf8.encode(text).length > maxBytes) {
      throw const FormatException();
    }
    var start = 0;
    for (final separator in _interface.allMatches(text).skip(1)) {
      yield toLink(text.substring(start, separator.start));
      start = separator.start;
    }
    yield toLink(text.substring(start));
  }

  /// Храним обычную ссылку WireGuard, которую умеют читать редактор и
  /// восстановление. Комментарии из файла не должны попадать в имя или БД.
  static String toLink(String text) {
    if (text.length > maxBytes ||
        utf8.encode(text).length > maxBytes ||
        text.contains(RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]'))) {
      throw const FormatException();
    }
    const sections = {
      'interface': {'privatekey', 'address', 'mtu', 'dns'},
      'peer': {
        'publickey',
        'presharedkey',
        'allowedips',
        'endpoint',
        'persistentkeepalive',
      },
    };
    final values = <String, String>{};
    var section = '';
    for (final raw in const LineSplitter().convert(text)) {
      final comment = raw.indexOf('#');
      final line = (comment < 0 ? raw : raw.substring(0, comment)).trim();
      if (line.isEmpty) continue;
      if (line.startsWith('[')) {
        section = switch ((section, line.toLowerCase())) {
          ('', '[interface]') => 'interface',
          ('interface', '[peer]') => 'peer',
          _ => throw const FormatException(),
        };
        continue;
      }
      final eq = line.indexOf('=');
      if (eq <= 0) throw const FormatException();
      final name = line.substring(0, eq).trim().toLowerCase();
      final value = line.substring(eq + 1).trim();
      // Не пропускаем неизвестные параметры. В частности, профиль AWG
      // или файл с PostUp нельзя выдать за исправный WireGuard.
      if (sections[section]?.contains(name) != true ||
          value.isEmpty ||
          values.containsKey(name)) {
        throw const FormatException();
      }
      values[name] = value;
    }
    if (section != 'peer') throw const FormatException();
    final endpoint = _endpoint.firstMatch(values['endpoint'] ?? '');
    if (endpoint == null) throw const FormatException();
    final literal = endpoint.group(1);
    final host = literal ?? endpoint.group(2)!;
    final ip = _ip(host);
    if (literal != null) {
      if (ip?.type != InternetAddressType.IPv6) throw const FormatException();
    } else if (ip == null &&
        (RegExp(r'^[0-9.]+$').hasMatch(host) ||
            host.split('.').any((label) => !_domainLabel.hasMatch(label)))) {
      throw const FormatException();
    }
    if ((ip != null && !_unicast(ip)) ||
        host.toLowerCase() == 'localhost' ||
        host.toLowerCase().endsWith('.localhost')) {
      throw const FormatException();
    }
    final port = _integer(endpoint.group(3), 1, 65535);
    final addresses = _cidrs(values['address'], local: true);
    final mtu = values['mtu'];
    final keepAlive = values['persistentkeepalive'];
    final psk = values['presharedkey'];
    return LinkEncoder.encode(
      LinkNode(
        name: 'WireGuard · $host',
        outbound: ProxyOutbound(
          address: host,
          port: port,
          settings: ProtocolSettings.wireguard(
            secretKey: _key(values['privatekey']),
            publicKey: _key(values['publickey']),
            preSharedKey: psk == null ? null : _key(psk),
            addresses: addresses,
            allowedIPs: _cidrs(values['allowedips'], local: false),
            dns: values.containsKey('dns') ? dns(values['dns']!) : const [],
            mtu: mtu == null
                ? null
                : _integer(
                    mtu,
                    addresses.any((v) => v.contains(':')) ? 1280 : 576,
                    9000,
                  ),
            keepAlive: keepAlive == null
                ? null
                : keepAlive.toLowerCase() == 'off'
                ? 0
                : _integer(keepAlive, 0, 65535),
          ),
        ),
        rawSource: '',
      ),
    );
  }

  static int _integer(String? raw, int min, int max) {
    final n = int.tryParse(raw ?? '');
    if (n == null || n < min || n > max || '$n' != raw) {
      throw const FormatException();
    }
    return n;
  }

  static String _key(String? value) {
    if (value == null || !RegExp(r'^[A-Za-z0-9+/]{43}=$').hasMatch(value)) {
      throw const FormatException();
    }
    final bytes = base64.decode(value);
    if (bytes.length != 32 ||
        base64.encode(bytes) != value ||
        bytes.every((b) => b == 0)) {
      throw const FormatException();
    }
    return value;
  }

  static InternetAddress? _ip(String part) {
    if (part.contains('%') || part.contains('[') || part.contains(']')) {
      return null;
    }
    final address = InternetAddress.tryParse(part);
    if (address != null &&
        address.type == InternetAddressType.IPv4 &&
        address.address != part) {
      return null;
    }
    return address;
  }

  static bool _unicast(InternetAddress ip) {
    final bytes = ip.rawAddress;
    if (ip.isLoopback ||
        ip.isLinkLocal ||
        ip.isMulticast ||
        bytes.every((b) => b == 0) ||
        bytes.every((b) => b == 255)) {
      return false;
    }
    return bytes.length != 16 ||
        bytes[10] != 255 ||
        bytes[11] != 255 ||
        bytes.take(10).any((b) => b != 0);
  }

  /// Xray вызывает MustParseAddr. Запрещены домены, порты и зоны IPv6.
  static List<String> dns(String raw) {
    final result = <String>[];
    for (final part in raw.split(',')) {
      final ip = _ip(part.trim());
      if (ip == null || !_unicast(ip) || result.length == 4) {
        throw const FormatException();
      }
      result.add(ip.address);
    }
    return result;
  }

  static List<String> allowedIPs(String raw) => _cidrs(raw, local: false);

  static List<String> _cidrs(String? raw, {required bool local}) {
    if (raw == null) throw const FormatException();
    final output = <String>[];
    for (final item in raw.split(',')) {
      final parts = item.trim().split('/');
      final ip = _ip(parts.first);
      if (ip == null ||
          parts.length > 2 ||
          (!local && parts.length < 2) ||
          (local && !_unicast(ip)) ||
          output.length == (local ? 16 : 128)) {
        throw const FormatException();
      }
      final bits = ip.type == InternetAddressType.IPv4 ? 32 : 128;
      final prefix = parts.length == 1
          ? bits
          : _integer(parts[1], local ? 1 : 0, bits);
      output.add('${ip.address}/$prefix');
    }
    return output;
  }
}
