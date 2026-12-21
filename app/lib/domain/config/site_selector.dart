import 'dart:convert';
import 'dart:io';

import 'package:pvpnass/domain/config/routing_geo_catalog.g.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

enum SelectorAction { primary, direct, block, server }

/// Правило хранит действие или ID отдельного сервера, без ссылок и ключей.
class SiteSelector {
  const SiteSelector._(
    this.name,
    this.action,
    this.target,
    this.domains,
    this.ips,
    this.enabled,
  );
  factory SiteSelector.parse(
    String title,
    int? target,
    String input, {
    SelectorAction action = SelectorAction.server,
    bool enabled = true,
  }) {
    final name = title.trim();
    if (name.isEmpty ||
        name.length > 64 ||
        name.contains(RegExp(r'[\x00-\x1f]')) ||
        (action == SelectorAction.server
            ? target == null || target <= 0
            : target != null)) {
      throw const FormatException();
    }
    final (domains, ips) = parseEntries(input);
    return SiteSelector._(name, action, target, domains, ips, enabled);
  }

  /// Проверяем адреса из файла до выбора сервера, без фиктивной привязки.
  static (List<String>, List<String>) parseEntries(String input) {
    if (input.length > 32768) throw const FormatException();
    final domains = <String>{};
    final ips = <String>{};
    for (final item in input.toLowerCase().split(RegExp(r'[\s,;]+'))) {
      if (item.isEmpty) continue;
      // Прежние простые имена могли храниться до появления каталога.
      // Расширенный синтаксис разрешён лишь для реальных пар из приложения.
      if (_geo.hasMatch(item) ||
          (item.startsWith('geosite:') && bundledRouteTags.contains(item))) {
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
        final zone =
            (item.startsWith('domain:') || item.startsWith('*.')) &&
            _zone.hasMatch(host) &&
            _label.hasMatch(host);
        if (!zone && !_validDomain(host)) throw const FormatException();
        domains.add(item.startsWith('full:') ? 'full:$host' : 'domain:$host');
      }
    }
    if (domains.length + ips.length > 256 || (domains.isEmpty && ips.isEmpty)) {
      throw const FormatException();
    }
    return (List<String>.unmodifiable(domains), List<String>.unmodifiable(ips));
  }

  final String name;
  final SelectorAction action;
  final int? target;
  final List<String> domains;
  final List<String> ips;
  final bool enabled;

  static const key = 'vpn.siteSelectors';
  static const maxGroups = 24;
  static final _label = RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$');
  static final _zone = RegExp(r'^(?:[a-z]{2,63}|xn--[a-z0-9-]{1,59})$');
  static final _geo = RegExp(r'^geo(site|ip):[a-z0-9][a-z0-9_-]{0,71}$');
  static bool _validDomain(String host) =>
      host.length <= 253 &&
      host.contains('.') &&
      host.split('.').every(_label.hasMatch) &&
      !RegExp(r'^[0-9.]+$').hasMatch(host);

  // Сохраняем явное domain: для зоны. Ввод голого слова без точки
  // по-прежнему запрещён, чтобы опечатка не стала широким правилом.
  static String displayEntry(String item) =>
      item.startsWith('domain:') && item.contains('.')
      ? item.substring(7)
      : item;

  String get entries => [...domains.map(displayEntry), ...ips].join('\n');

  /// Старые сохранённые группы с отсутствующим тегом можно открыть,
  /// отключить и отредактировать. Для нового выбора нужен тег этого ядра.
  static bool unknownCategory(String raw) => raw
      .toLowerCase()
      .split(RegExp(r'[\s,;]+'))
      .any(
        (entry) =>
            (entry.startsWith('geosite:') || entry.startsWith('geoip:')) &&
            !bundledRouteTags.contains(entry),
      );

  bool get missingCategory =>
      domains.any(
        (entry) =>
            entry.startsWith('geosite:') && !bundledRouteTags.contains(entry),
      ) ||
      ips.any(
        (entry) =>
            entry.startsWith('geoip:') && !bundledRouteTags.contains(entry),
      );

  SiteSelector toggle() =>
      SiteSelector._(name, action, target, domains, ips, !enabled);

  static String encode(List<SiteSelector> groups) => jsonEncode([
    for (final g in groups)
      {
        'name': g.name,
        // У старых правил оставляем числовой ID в прежнем формате.
        'target': g.target ?? g.action.name,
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
        'target': final target,
        'entries': final String input,
        'enabled': final bool enabled,
      }) {
        if (target is int) {
          return SiteSelector.parse(name, target, input, enabled: enabled);
        }
        final action = SelectorAction.values
            .where((a) => a != SelectorAction.server && a.name == target)
            .firstOrNull;
        if (action == null) throw const FormatException();
        return SiteSelector.parse(
          name,
          null,
          input,
          action: action,
          enabled: enabled,
        );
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

typedef ResolvedSelector = ({SiteSelector group, LinkNode? node});
