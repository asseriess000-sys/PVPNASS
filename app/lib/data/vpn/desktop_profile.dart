import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/site_selectors.dart';
import 'package:pvpnass/data/xray/xray_config_builder.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

/// Подписки и местные правила собираются одинаково на обеих настольных ОС.
/// Входы и доступ к статистике выбирает конкретный помощник.
Future<Map<String, Object?>> buildDesktopProfile(
  AppDatabase db,
  ServerNode node,
  Map<String, String> settings, {
  required InboundMode inbound,
  int? statsApiPort,
  bool forceDetection = false,
  List<String> directProcesses = const [],
}) async {
  final useProfile =
      node is XrayJsonNode && settings['vpn.useProfileRules'] != 'off';
  return XrayConfigBuilder.build(
    node,
    XrayConfigOptions(
      inbound: inbound,
      statsApiPort: statsApiPort,
      idleTimeout: XrayConfigOptions.readIdle(settings['vpn.idleTimeout']),
      mux: settings['vpn.mux'] == 'on',
      linkTuning: LinkTuning.read(settings),
      useSubscriptionRules: useProfile,
      blockAds: settings['vpn.blockAds'] == 'on',
      blockUdp: settings['vpn.blockUdp'] == 'on',
      routeOnly: settings['vpn.routeOnly'] != 'off',
      lan: LanPolicy.read(settings['vpn.lan']),
      ipOrder: ServerIpOrder.read(settings['vpn.ipType']),
      defaultDirect:
          settings['vpn.customRouting'] != 'off' &&
          settings['vpn.defaultDirect'] == 'on',
      resolveRoutes: RouteResolution.read(settings['vpn.resolveRoutes']),
      detectDomains: forceDetection || settings['vpn.detectDomains'] != 'off',
      fragment: settings['vpn.fragment'] == 'on',
      selectors: await resolveSelectors(db, settings, node),
      routing:
          RoutingPreset.values
              .where((p) => p.name == settings['vpn.routing'])
              .firstOrNull ??
          RoutingPreset.global,
      logLevel:
          XrayLogLevel.values
              .where((p) => p.name == settings['vpn.logLevel'])
              .firstOrNull ??
          XrayLogLevel.warning,
      dns: DnsOptions(
        useProfile: settings['dns.useProfile'] != 'off',
        resolveServer: settings['dns.resolveServer'] == 'on',
        queryStrategy: DnsQueryStrategy.fromSetting(settings['dns.query']),
        direct: settings['dns.direct'] ?? const DnsOptions().direct,
        remote:
            settings['dns.remote']
                ?.split('\n')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList() ??
            const DnsOptions().remote,
      ),
      directProcesses: directProcesses,
    ),
  );
}
