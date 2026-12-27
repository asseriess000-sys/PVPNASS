import 'dart:io';
import 'dart:math';

import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/settings/android_dns.dart';
import 'package:pvpnass/data/subscription/xray_json_node.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/data/vpn/android_runtime.dart';
import 'package:pvpnass/data/xray/xray_config_builder.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/config/xray_profile_policy.dart';

/// Изменяем только рабочую копию Android. У полного JSON нет доступа к
/// настройкам телефона, а его собственные правила и DNS имеют приоритет.
final class AndroidDnsPlan {
  const AndroidDnsPlan._(
    this.options,
    this._bootstrap,
    this._split,
    this._hosts,
    this._fake,
    this._panel,
  );

  factory AndroidDnsPlan.read(
    Map<String, String> settings, {
    required bool panel,
  }) {
    final useProfile = settings['dns.useProfile'] != 'off';
    final custom = !panel || !useProfile;
    final imported = panel ? null : AndroidDnsSettings.current(settings);
    final endpoint = custom
        ? AndroidDnsSettings.endpoint(settings[AndroidDnsSettings.bootstrap])
        : null;
    final direct = imported?.direct;
    final remote = imported?.remote;
    final hosts = custom
        ? {
            ...AndroidDnsSettings.parseHosts(
              settings[AndroidDnsSettings.hosts],
            ),
            ...?imported?.hosts,
          }
        : const <String, String>{};
    final fake =
        !panel &&
        (imported?.fake ?? settings[AndroidDnsSettings.fake] == 'on') &&
        const {null, 'vpn'}.contains(settings[AndroidProxy.modeKey]) &&
        settings['dns.local'] != 'on';
    final split =
        !panel &&
        (direct != null || settings[AndroidDnsSettings.split] == 'on');
    // Указанный пользователем адрес сервера и его DNS не должны стать
    // известны новому резолверу при импорте DomesticDNS.
    final bootstrap =
        endpoint ?? (direct == null ? null : settings['dns.direct']);
    final options = DnsOptions(
      useProfile: useProfile,
      resolveServer: settings['dns.resolveServer'] == 'on' || endpoint != null,
      queryStrategy: DnsQueryStrategy.fromSetting(settings['dns.query']),
      direct: direct ?? settings['dns.direct'] ?? const DnsOptions().direct,
      remote: remote != null
          ? [remote]
          : settings['dns.remote']
                    ?.split('\n')
                    .map((v) => v.trim())
                    .where((v) => v.isNotEmpty)
                    .toList() ??
                const DnsOptions().remote,
      systemForEndpoints: bootstrap != null || settings['dns.direct'] == null,
    );
    return AndroidDnsPlan._(options, bootstrap, split, hosts, fake, panel);
  }

  final DnsOptions options;
  final String? _bootstrap;
  final bool _split;
  final Map<String, String> _hosts;
  final bool _fake;
  final bool _panel;

  static const _v4 = '198.19.0.0/16';
  static const _v6 = '2001:2:0:5056::/112';

  static bool _overlap(String left, String right) {
    final a = left.split('/');
    final b = right.split('/');
    final ip = InternetAddress.tryParse(a.first)?.rawAddress;
    final network = InternetAddress(b.first).rawAddress;
    if (ip == null || ip.length != network.length) return false;
    final width = min(
      a.length == 1 ? ip.length * 8 : int.parse(a.last),
      int.parse(b.last),
    );
    for (var i = 0; i < width; i++) {
      final mask = 128 >> (i % 8);
      if ((ip[i ~/ 8] & mask) != (network[i ~/ 8] & mask)) return false;
    }
    return true;
  }

  static bool _intersects(String a, String b) {
    if (a.startsWith('geosite:') || b.startsWith('geosite:')) return true;
    final x = a.split(':').last;
    final y = b.split(':').last;
    return x == y ||
        a.startsWith('domain:') && y.endsWith('.$x') ||
        b.startsWith('domain:') && x.endsWith('.$y');
  }

  /// Доменные группы могут перекрываться. Не разрешаем дополнительный
  /// прямой запрос при конфликте с предшествующим правилом VPN или запрета.
  /// При неизвестном содержимом GeoSite оставляем запрос в туннеле.
  static Set<String> _directDomains(
    List<ResolvedSelector> selectors,
    Map<String, String> settings,
  ) {
    final result = <String>{};
    final earlier = <String>[];
    if (settings['vpn.blockAds'] == 'on') return result;
    var unsafe = false;
    void append(List<String> names) {
      if (unsafe) return;
      for (final name in names) {
        if (!earlier.any((rule) => _intersects(rule, name))) result.add(name);
      }
    }

    for (final item in selectors) {
      final group = item.group;
      if (!group.enabled) continue;
      if (group.action == SelectorAction.direct) {
        append(group.domains);
      } else {
        earlier.addAll(group.domains);
        unsafe = unsafe || group.ips.isNotEmpty || earlier.length > 256;
      }
    }
    if (settings['vpn.routing'] == RoutingPreset.bypassLanRu.name) {
      append(XrayConfigBuilder.ruDomains);
    }
    return result;
  }

  void apply(
    Map<String, Object?> config,
    Map<String, String> settings,
    List<ResolvedSelector> selectors,
  ) {
    if (_bootstrap == null && !_split && _hosts.isEmpty && !_fake) return;
    final dns = Json.map(config['dns']) ?? (throw const FormatException());
    final route =
        Json.map(config['routing']) ?? (throw const FormatException());
    final rules = List<Object?>.of(Json.list(route['rules']) ?? const []);
    final outbounds = Json.list(config['outbounds'])!
        .map((raw) => Json.map(raw)!)
        .toList();
    final endpoints = {
      for (final out in outbounds)
        if (XrayJsonNodes.summarize(out)?.address case final name?)
          name.toLowerCase(),
    };
    if (_hosts.keys.any(endpoints.contains)) throw const FormatException();
    if (_hosts.isNotEmpty) dns['hosts'] = _hosts;
    final servers = <Object?>[];
    final direct = _split ? _directDomains(selectors, settings) : <String>{};
    // Условие direct для целой зоны может включать адрес самого узла.
    // В частности, при сбое локального DNS запрос к адресу VPN не должен
    // перенаправиться на DomesticDNS, который только что предложил профиль.
    final serviceNames = endpoints.where(
      (name) => InternetAddress.tryParse(name) == null,
    );
    if (options.systemForEndpoints) {
      direct.removeWhere(
        (name) =>
            serviceNames.any((target) => _intersects(name, 'full:$target')),
      );
    }
    const directTag = XrayConfigBuilder.dnsDirectTag;
    const bootstrapTag = 'pvpnass-endpoint-dns';
    var changedBootstrap = false;
    var hadDirect = false;
    for (final raw in Json.list(dns['servers']) ?? const []) {
      final server = Json.map(raw);
      final targets = Json.list(server?['domains']) ?? const [];
      if ((_bootstrap != null || _split) &&
          server?['address'] == 'localhost' &&
          server?['skipFallback'] == true &&
          targets.isNotEmpty &&
          targets.every(
            (s) =>
                s is String &&
                s.startsWith('full:') &&
                endpoints.contains(s.substring(5).toLowerCase()),
          )) {
        changedBootstrap = _bootstrap != null;
        servers.add({
          ...server!,
          if (_bootstrap != null) 'address': _bootstrap,
          if (changedBootstrap && !_panel) 'tag': bootstrapTag,
          'finalQuery': true,
        });
      } else if (_split && server?['tag'] == directTag) {
        hadDirect = true;
        for (final name in targets.whereType<String>()) {
          if (name.startsWith('full:') &&
              endpoints.contains(name.substring(5).toLowerCase())) {
            direct.add(name);
          }
        }
      } else {
        servers.add(raw);
      }
    }
    if (changedBootstrap) {
      if (!_panel) {
        rules.insert(0, {
          'inboundTag': [bootstrapTag],
          'outboundTag': XrayConfigBuilder.directTag,
        });
      }
      for (final out in outbounds) {
        final stream = Json.map(out['streamSettings']);
        final socket = Json.map(stream?['sockopt']);
        final strategy = Json.string(socket?['domainStrategy']);
        final address = XrayJsonNodes.summarize(out)?.address;
        if (strategy != null &&
            strategy.startsWith('UseIP') &&
            socket?['dialerProxy'] == null &&
            address != null &&
            InternetAddress.tryParse(address) == null) {
          out['streamSettings'] = {
            ...?stream,
            'sockopt': {
              ...?socket,
              'domainStrategy': strategy.replaceFirst('UseIP', 'ForceIP'),
            },
          };
        }
      }
      config['outbounds'] = outbounds;
    }
    if (direct.isNotEmpty) {
      servers.add({
        'address': options.direct,
        'domains': direct.toList(),
        'skipFallback': true,
        'tag': directTag,
      });
      if (!hadDirect) {
        rules.insert(0, {
          'inboundTag': [directTag],
          'outboundTag': XrayConfigBuilder.directTag,
        });
      }
    }
    if (_split || changedBootstrap) dns['disableFallbackIfMatch'] = true;
    if (_fake) {
      final pools = [
        if (options.queryStrategy != DnsQueryStrategy.useIpv6) _v4,
        if (options.queryStrategy != DnsQueryStrategy.useIpv4) _v6,
      ];
      final assigned = [
        ...AndroidRuntime.parseRoutes(settings[AndroidRuntime.routes] ?? ''),
        ...endpoints,
        for (final item in selectors) ...item.group.ips,
        for (final raw in [...options.remote, options.direct, ?_bootstrap])
          if (raw.contains('://')) Uri.parse(raw).host else raw,
      ];
      if (pools.any((p) => assigned.any((s) => _overlap(s, p)))) {
        throw const FormatException();
      }
      config['fakedns'] = [
        for (final pool in pools) {'ipPool': pool, 'poolSize': 8192},
      ];
      // Запросы к адресам VPN и явно прямым сайтам по-прежнему имеют
      // приоритет. Фиктивные ответы выдаются только для остальных сайтов.
      servers.insert(0, 'fakedns');
      final inbound =
          Json.list(config['inbounds'])!.single! as Map<String, Object?>;
      final sniffing = Json.map(inbound['sniffing']);
      inbound['sniffing'] = {
        ...?sniffing,
        'enabled': true,
        'destOverride': ['fakedns', ...?Json.list(sniffing?['destOverride'])],
        if (sniffing == null) 'metadataOnly': true,
      };
      // У старого или неизвестного адреса нет имени в новой таблице.
      // Не позволяем ему дойти до произвольного выхода по умолчанию.
      rules.insert(0, {
        'inboundTag': ['tun-in'],
        'ip': pools,
        'outboundTag': XrayConfigBuilder.blockTag,
      });
    }
    config['dns'] = {...dns, 'servers': servers};
    config['routing'] = {...route, 'rules': rules};
    XrayProfilePolicy.validate(config);
  }
}
