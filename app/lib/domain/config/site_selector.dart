import 'dart:convert';
import 'dart:io';

import 'package:pvpnass/domain/nodes/server_node.dart';

/// Только явные назначения на уже имеющиеся серверы. Ссылок и ключей здесь нет.
class SiteSelector {
  const SiteSelector._(
    this.name,
    this.target,
    this.domains,
    this.ips,
    this.enabled,
  );
  factory SiteSelector.parse(
    String title,
    int target,
    String input, {
    bool enabled = true,
  }) {
    final name = title.trim();
    if (name.isEmpty ||
        name.length > 64 ||
        name.contains(RegExp(r'[\x00-\x1f]')) ||
        target <= 0 ||
        input.length > 32768) {
      throw const FormatException();
    }
    final domains = <String>{};
    final ips = <String>{};
    for (final item in input.toLowerCase().split(RegExp(r'[\s,;]+'))) {
      if (item.isEmpty) continue;
      if (_geo.hasMatch(item)) {
        (item.startsWith('geosite:') ? domains : ips).add(item);
        continue;
      }
      final parts = item.split('/');
      final ip = InternetAddress.tryParse(parts.first);
      if (ip != null && !item.contains('%')) {
        final width = ip.rawAddress.length * 8;
        final bits = parts.length == 1 ? width : int.tryParse(parts.last);
        if (parts.length > 2 ||
            bits == null ||
            bits < 0 ||
            bits > width ||
            parts.length == 2 && parts.last != bits.toString()) {
          throw const FormatException();
        }
        ips.add(parts.length == 1 ? ip.address : '${ip.address}/$bits');
      } else {
        final host = item.replaceFirst(RegExp(r'^(?:\*\.|domain:|full:)'), '');
        if (!_validDomain(host)) throw const FormatException();
        domains.add(item.startsWith('full:') ? 'full:$host' : 'domain:$host');
      }
    }
    if (domains.length + ips.length > 256 || (domains.isEmpty && ips.isEmpty)) {
      throw const FormatException();
    }
    return SiteSelector._(
      name,
      target,
      domains.toList(),
      ips.toList(),
      enabled,
    );
  }

  final String name;
  final int target;
  final List<String> domains;
  final List<String> ips;
  final bool enabled;

  static const key = 'vpn.siteSelectors';
  static const maxGroups = 24;
  static final _label = RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$');
  static final _geo = RegExp(r'^geo(site|ip):[a-z0-9][a-z0-9_-]{0,71}$');
  static bool _validDomain(String host) =>
      host.length <= 253 &&
      host.contains('.') &&
      host.split('.').every(_label.hasMatch) &&
      !RegExp(r'^[0-9.]+$').hasMatch(host);

  String get entries => [
    ...domains.map((d) => d.replaceFirst(RegExp('^domain:'), '')),
    ...ips,
  ].join('\n');

  SiteSelector toggle() => SiteSelector._(name, target, domains, ips, !enabled);

  static String encode(List<SiteSelector> groups) => jsonEncode([
    for (final g in groups)
      {
        'name': g.name,
        'target': g.target,
        'entries': g.entries,
        'enabled': g.enabled,
      },
  ]);

  static List<SiteSelector> decode(String? raw) {
    if (raw == null) return [];
    final data = jsonDecode(raw);
    if (data is! List<Object?> || data.length > maxGroups) {
      throw const FormatException();
    }
    return data.map((e) {
      if (e case {
        'name': final String name,
        'target': final int id,
        'entries': final String input,
        'enabled': final bool enabled,
      }) {
        return SiteSelector.parse(name, id, input, enabled: enabled);
      }
      throw const FormatException();
    }).toList();
  }

  /// Локальный просмотр явных правил без отправки адреса в сеть.
  /// GeoSite и GeoIP раскрываются только самим ядром.
  bool? matches(String value) {
    final host = value.toLowerCase().trim();
    final address = InternetAddress.tryParse(host);
    if (address == null) {
      if (!_validDomain(host)) throw const FormatException();
      for (final d in domains) {
        if (d == 'full:$host' ||
            d == 'domain:$host' ||
            (d.startsWith('domain:') && host.endsWith('.${d.substring(7)}'))) {
          return true;
        }
      }
      return domains.any((d) => d.startsWith('geosite:')) ? null : false;
    }
    final bytes = address.rawAddress;
    for (final cidr in ips) {
      if (cidr.startsWith('geoip:')) continue;
      final parts = cidr.split('/');
      final base = InternetAddress(parts.first).rawAddress;
      if (base.length != bytes.length) continue;
      final bits = parts.length == 1 ? base.length * 8 : int.parse(parts.last);
      var ok = true;
      for (var i = 0; i < bits; i += 8) {
        if ((base[i ~/ 8] ^ bytes[i ~/ 8]) >> (8 - (bits - i).clamp(0, 8)) !=
            0) {
          ok = false;
          break;
        }
      }
      if (ok) return true;
    }
    return ips.any((i) => i.startsWith('geoip:')) ? null : false;
  }
}

typedef ResolvedSelector = ({SiteSelector group, LinkNode node});
