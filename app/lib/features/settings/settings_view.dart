import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pvpnass/app/desktop_shell.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/data/vpn/android_runtime.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/windows/windows_broker.dart';
import 'package:pvpnass/data/xray/outbound_builder.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/appearance_settings.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/latency_indicator.dart';
import 'package:pvpnass/features/home/network_filter.dart';
import 'package:pvpnass/features/home/server_folders.dart';
import 'package:pvpnass/features/settings/about_panel.dart';
import 'package:pvpnass/features/settings/android_apps.dart';
import 'package:pvpnass/features/settings/android_automation.dart';
import 'package:pvpnass/features/settings/android_native_options.dart';
import 'package:pvpnass/features/settings/android_vpn_protection.dart';
import 'package:pvpnass/features/settings/app_commands.dart';
import 'package:pvpnass/features/settings/app_icon.dart';
import 'package:pvpnass/features/settings/geo_data_screen.dart';
import 'package:pvpnass/features/settings/ok_http_tile.dart';
import 'package:pvpnass/features/settings/proxy_credentials.dart';
import 'package:pvpnass/features/settings/season_calendar_tile.dart';
import 'package:pvpnass/features/settings/selectors.dart';
import 'package:pvpnass/features/settings/settings_help.dart';
import 'package:pvpnass/features/settings/settings_transfer_tile.dart';
import 'package:pvpnass/features/subscriptions/subscription_schedule_screen.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

final FutureProvider<bool> _startup = FutureProvider.autoDispose<bool>(
  (ref) => launchAtStartup.isEnabled(),
);
final FutureProvider<TunStatus> _tunStatus =
    FutureProvider.autoDispose<TunStatus>((ref) => WindowsBroker.tunStatus());

class _TunServiceTile extends ConsumerStatefulWidget {
  const _TunServiceTile();
  @override
  ConsumerState<_TunServiceTile> createState() => _TunServiceTileState();
}

class _TunServiceTileState extends ConsumerState<_TunServiceTile> {
  bool busy = false;

  Future<void> install() async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    setState(() => busy = true);
    try {
      final result = await Process.run(WindowsBroker.executable, ['setup']);
      if (result.exitCode != 0) throw StateError('setup');
      // Windows запускает службу раньше, чем она открывает канал связи.
      for (var i = 0; i < 6 && mounted; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        if (!mounted) return;
        final status = await ref.refresh(_tunStatus.future);
        if (status == TunStatus.ready) {
          if (mounted) notice(context, l.helperReady, kind: NoticeKind.success);
          return;
        }
      }
      if (mounted) notice(context, l.helperUnavailable, kind: NoticeKind.error);
    } on Object {
      if (mounted) {
        ref.invalidate(_tunStatus);
        notice(context, l.helperFailed, kind: NoticeKind.error);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phase =
        ref.watch(sessionProvider.select((s) => s.value?.phase)) ??
        ref.read(vpnEngineProvider).current.phase;
    // Во время сеанса канал занят, а обновление остановило бы службу.
    if (phase != VpnPhase.disconnected && phase != VpnPhase.error) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    final state = ref.watch(_tunStatus);
    final status = state.isLoading
        ? null
        : state.value ?? TunStatus.unavailable;
    final ready = status == TunStatus.ready;
    final retry = status == TunStatus.unavailable;
    return ListTile(
      leading: Icon(
        ready ? Icons.verified_outlined : Icons.admin_panel_settings_outlined,
      ),
      title: Text(
        busy
            ? l.helperWorking
            : switch (status) {
                null => l.helperChecking,
                TunStatus.unavailable => l.helperRetry,
                TunStatus.missing => l.installHelper,
                TunStatus.stopped => l.helperStopped,
                TunStatus.update => l.updateHelper,
                TunStatus.ready => l.helperReady,
              },
      ),
      subtitle: busy || ready || status == null
          ? null
          : Text(retry ? l.helperUnavailable : l.helperSetupHint),
      onTap: busy || ready || status == null
          ? null
          : retry
          ? () => ref.invalidate(_tunStatus)
          : install,
    );
  }
}

class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({
    this.initialSection,
    this.page,
    this.onPage,
    this.onBack,
    super.key,
  });
  final String? initialSection;
  final int? page;
  final ValueChanged<int>? onPage;
  final VoidCallback? onBack;
  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView> {
  final search = TextEditingController();
  String query = '';
  bool searching = false;
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final desktop = ref.watch(desktopProvider);
    // Показываем настройки службы, которую клиент действительно использует.
    final engine = ref.watch(vpnEngineProvider);
    final isAndroid = engine is AndroidVpnEngine;
    final winPorts =
        !isAndroid && ref.watch(optionProvider('vpn.mode')).value == 'ports';
    final theme = Theme.of(context);
    String? value(String key) => ref.watch(optionProvider(key)).value;
    final proxyOnly = isAndroid && value(AndroidProxy.modeKey) == 'proxy';
    final combined =
        isAndroid && value(AndroidProxy.modeKey) == AndroidProxy.combined;
    final localDns = isAndroid && !proxyOnly && value('dns.local') == 'on';
    final dnsPort = value('dns.localPort') ?? '10853';
    final tun = isAndroid ? !proxyOnly : value('vpn.mode') == 'tun';
    final phase = isAndroid
        ? ref.watch(sessionProvider.select((s) => s.value?.phase)) ??
              engine.current.phase
        : VpnPhase.disconnected;
    final locked = phase != VpnPhase.disconnected && phase != VpnPhase.error;
    final socks =
        value(AndroidProxy.socksKey) ?? '${AndroidProxy.defaultSocks}';
    final http = value(AndroidProxy.httpKey) ?? '${AndroidProxy.defaultHttp}';
    final socksActive = value(AndroidProxy.socksEnabled) != 'off';
    final httpActive = value(AndroidProxy.httpEnabled) != 'off';
    Future<void> save(String key, String v) async {
      try {
        final db = ref.read(appDatabaseProvider);
        if (isAndroid &&
            const {
              AndroidProxy.modeKey,
              AndroidProxy.socksEnabled,
              AndroidProxy.httpEnabled,
              AndroidProxy.httpKey,
              AndroidProxy.socksKey,
              'dns.local',
              'dns.localPort',
            }.contains(key)) {
          // Два быстрых нажатия не должны одновременно выключить оба
          // входа или создать конфликт с локальным DNS.
          final conflict = await db.transaction<String?>(() async {
            final next = {...await db.settingsDao.all(), key: v};
            final proxyOn =
                next[AndroidProxy.modeKey] == 'proxy' ||
                next[AndroidProxy.modeKey] == AndroidProxy.combined;
            if (proxyOn &&
                next[AndroidProxy.socksEnabled] == 'off' &&
                next[AndroidProxy.httpEnabled] == 'off') {
              return l.nativeKeepPort;
            }
            try {
              final ports = AndroidProxy.read(next);
              if (next[AndroidProxy.modeKey] == AndroidProxy.combined &&
                  next['dns.local'] == 'on') {
                final dns = AndroidProxy.parsePort(
                  next['dns.localPort'] ?? '10853',
                );
                if (dns == null || ports?.socks == dns || ports?.http == dns) {
                  return l.proxyPortConflict;
                }
              }
            } on FormatException {
              return l.proxyPortConflict;
            }
            await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
            await db.settingsDao.put(key, v);
            return null;
          });
          if (context.mounted && conflict != null) {
            notice(context, conflict, kind: NoticeKind.error);
          }
          return;
        }
        if (isAndroid &&
            key == 'subs.notify' &&
            v == 'on' &&
            !(await Permission.notification.request()).isGranted &&
            context.mounted) {
          notice(context, l.providerDisabledAlerts);
        }
        if (isAndroid &&
            (key == 'vpn.idleTimeout' ||
                key == 'vpn.defaultDirect' ||
                key == 'vpn.customRouting' ||
                key.startsWith('dns.') ||
                key == 'vpn.fragment' ||
                key == 'vpn.mux' ||
                LinkTuning.keys.contains(key) ||
                key == 'vpn.blockAds' ||
                key == 'vpn.blockUdp' ||
                key == 'vpn.ipType' ||
                key == 'vpn.lan' ||
                key == 'vpn.routeOnly' ||
                key == 'vpn.resolveRoutes' ||
                key == 'vpn.detectDomains' ||
                key == 'android.mtu' ||
                key == 'android.metered' ||
                key == 'vpn.useProfileRules' ||
                key == 'vpn.routing')) {
          await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
        }
        if (key == 'android.boot') {
          await AndroidVpnEngine.channel.invokeMethod<void>('boot', v == 'on');
        }
        if (key.startsWith('android.show') || key == 'android.widgetServers') {
          await AndroidVpnEngine.channel.invokeMethod<void>('notification', {
            'key': key,
            'enabled': v == 'on',
          });
        }
        if (ProbeSettings.keys.contains(key)) {
          await ProbeSettings.save(db, key, v);
        } else if (isAndroid && key == 'dns.direct' && v.isEmpty) {
          // На Android только отсутствие ключа возвращает системный DNS
          // для адресов серверов. Явный адрес всегда остаётся ручным выбором.
          await db.settingsDao.remove(key);
        } else {
          await db.settingsDao.put(key, v);
        }
      } on Object {
        if (context.mounted) {
          notice(context, l.storageFailed, kind: NoticeKind.error);
        }
      }
    }

    Future<void> openSystemPage(String method) async {
      try {
        if (await AndroidVpnEngine.channel.invokeMethod<bool>(method) == true) {
          return;
        }
      } on Object {
        // При смене окна канал Android может закрыться до получения ответа.
      }
      if (context.mounted) {
        notice(context, l.linkFailed, kind: NoticeKind.error);
      }
    }

    Widget choice(String key, String title, Map<String, String> options) {
      final current = value(key);
      final selected = options.containsKey(current)
          ? current
          : switch (key) {
              ProbeSettings.samples => ProbeSettings.counts[1].toString(),
              ProbeSettings.timeout => ProbeSettings.seconds[1].toString(),
              _ => options.keys.first,
            };
      return ListTile(
        title: Text(title),
        subtitle: Wrap(
          spacing: 6,
          children: [
            for (final item in options.entries)
              ChoiceChip(
                showCheckmark: false,
                backgroundColor: theme.colorScheme.onSurface.withValues(
                  alpha: .045,
                ),
                selectedColor: theme.colorScheme.secondary.withValues(
                  alpha: .20,
                ),
                side: BorderSide(
                  color: selected == item.key
                      ? theme.colorScheme.secondary.withValues(alpha: .84)
                      : theme.colorScheme.onSurface.withValues(alpha: .13),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
                // Chip по умолчанию обрезает длинное название в одну строку.
                label: Text(
                  item.value,
                  softWrap: true,
                  overflow: TextOverflow.visible,
                  maxLines: 12,
                ),
                selected: selected == item.key,
                onSelected: (_) async {
                  if (selected != item.key) await save(key, item.key);
                },
              ),
          ],
        ),
      );
    }

    Widget toggle(String key, String title, {String fallback = 'off'}) =>
        GlassSwitch(
          title: Text(title),
          value: (value(key) ?? fallback) == 'on',
          onChanged: (v) => save(key, v ? 'on' : 'off'),
        );
    Widget field(
      String key,
      String title,
      String initial, {
      bool Function(String)? valid,
      bool multiline = false,
      bool allowEmpty = false,
      String? emptyLabel,
    }) {
      final current = value(key) ?? initial;
      return ListTile(
        title: Text(title),
        subtitle: Text(
          current.isEmpty ? emptyLabel ?? l.noneSet : current,
          maxLines: current.isEmpty ? null : 3,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.edit_outlined),
        onTap: () async {
          final changed = await editText(
            context,
            title,
            current,
            multiline: multiline,
            reset: initial,
            valid: (v) => v.isEmpty ? allowEmpty : valid == null || valid(v),
          );
          if (changed == null || !context.mounted || changed == current) return;
          await save(key, changed);
        },
      );
    }

    bool dns(String s) {
      if (InternetAddress.tryParse(s) != null) return true;
      final uri = Uri.tryParse(s);
      return uri != null &&
          {'https', 'tls', 'udp', 'tcp'}.contains(uri.scheme) &&
          uri.host.isNotEmpty &&
          !s.contains(RegExp(r'\s')) &&
          !uri.hasFragment &&
          (!uri.hasPort || (uri.port > 0 && uri.port <= 65535)) &&
          uri.userInfo.isEmpty;
    }

    final pingMode = value(ProbeSettings.mode);
    final method = value(ProbeSettings.method) ?? 'GET';
    final direct = method == 'TCP' || method == 'ICMP';
    final pingHint = direct
        ? l.pingDirectHint
        : switch (pingMode) {
            'fresh' => l.pingFreshHint,
            'double' => l.pingDoubleHint,
            _ => l.pingWarmHint,
          };
    final modes = {
      'keepAlive': l.pingKeep,
      'fresh': l.pingFresh,
      'double': l.pingDouble,
    };
    final target = value(ProbeSettings.service) ?? '';
    final customTarget = ProbeSettings.validTarget(target);
    final budget = int.tryParse(value(ProbeSettings.timeout) ?? '') ?? 10;
    final services = {
      'google': l.serviceGoogle,
      'cloudflare': l.serviceCloudflare,
      'apple': l.serviceApple,
      if (customTarget) target: l.pingAddress,
    };
    final interval = value('subs.interval');
    final preferJson = value('vpn.useProfileRules') != 'off';
    final selectedId = ref.watch(selectedServerProvider).value;
    final selectedRow = ref
        .watch(serverListProvider)
        .value
        ?.where((row) => row.id == selectedId && row.kind == 'server')
        .firstOrNull;
    final hasJson =
        selectedRow != null &&
        (selectedRow.providerJson != null ||
            selectedRow.rawSource.trimLeft().startsWith('{'));
    // Учитываем те же ограничения, что и при сборке рабочего выхода.
    // Для JSON не подменяем параметры панели даже при своих правилах.
    final link = selectedRow != null && !hasJson
        ? NodeRows.toNode(selectedRow)
        : null;
    final canFragment =
        link is LinkNode &&
        link.isSupported &&
        OutboundBuilder.canFragment(link);
    final canMux =
        link is LinkNode && link.isSupported && OutboundBuilder.canMux(link);
    final fragmentOn = value('vpn.fragment') == 'on';
    final muxOn = value('vpn.mux') == 'on';
    final muxUdp = value(LinkTuning.udpModeKey) ?? 'skip';
    Widget linkField(String key, String title, String fallback) =>
        field(key, title, fallback, valid: (v) => LinkTuning.valid(key, v));
    final skipped = [
      if (hasJson)
        l.linkOptionsProfile
      else if (!canFragment &&
          !canMux &&
          (selectedRow != null || fragmentOn || muxOn))
        l.linkOptionsInactive
      else ...[
        if (!canFragment && canMux) l.fragmentInactive,
        if (!canMux && canFragment) l.muxInactive,
      ],
      if ((!canFragment && fragmentOn) || (!canMux && muxOn))
        l.linkOptionsSaved,
    ];
    final nextRoute = !preferJson
        ? l.routingManual
        : selectedRow == null
        ? l.routingHint
        : hasJson
        ? l.routingProvider
        : l.routingLink;
    final hours = int.tryParse(interval ?? '');
    final mode = isAndroid
        ? (proxyOnly
              ? l.proxyOnly
              : combined
              ? l.combinedMode
              : l.androidMode)
        : switch (value('vpn.mode')) {
            'tun' => l.tunMode,
            'ports' => l.portsMode,
            _ => l.systemProxyMode,
          };
    final details = {
      l.connectionSettings: (
        mode,
        [
          l.autoConnect,
          l.startChoice,
          l.startLast,
          l.startFastest,
          l.startRandom,
          l.swapAsk,
          l.swapRestore,
          if (isAndroid) ...[
            l.androidMode,
            l.proxyOnly,
            l.combinedMode,
            l.manualAccess,
            l.proxyCreateAccess,
            l.nativeSocksEnabled,
            l.nativeSeparateProxy,
            l.httpEnabled,
            l.nativeHotspot,
            l.nativeGateway,
            l.proxyAccessWhere,
            if (!proxyOnly) ...[l.nativeWake, l.nativeScreenStop],
            if (proxyOnly || combined) ...[l.proxySocks, l.proxyHttp],
            if (!proxyOnly) ...[l.mobileMtu, l.dynamicMtu, 'MTU', l.meteredVpn],
          ],
          if (!isAndroid) ...[
            l.startupLabel,
            l.trayLabel,
            l.registerLinks,
            l.installHelper,
            l.tunMode,
            l.systemProxyMode,
            l.portsMode,
            l.winPortsHelp,
            l.proxySocks,
            l.proxyHttp,
            l.manualAccess,
          ],
        ],
      ),
      l.pingSettings: (
        [
          method,
          if (!direct) ...[
            services[value(ProbeSettings.service)] ?? l.serviceGoogle,
            modes[pingMode] ?? l.pingKeep,
          ],
        ].join(' · '),
        [
          l.pingMethod,
          l.pingService,
          ...ProbeSettings.methods,
          ...services.values,
          l.pingMode,
          l.pingTimeout,
          l.pingSamples,
          l.pingDisplay,
          l.activeCheck,
          l.activeCheckTitle,
          l.pingBars,
          l.pingDigits,
          l.pingCombined,
          l.pingDot,
          l.pingV2Check,
          l.pingV2ShowTime,
          l.pingAddress,
          'URL',
          ...modes.values,
        ],
      ),
      l.routingSettings: (
        preferJson && hasJson ? l.routeProfile : l.routeApp,
        [
          l.useProfileRules,
          l.adFilter,
          l.resolverMode,
          l.detectDomains,
          l.policySniff,
          l.policyUdp,
          l.policyLan,
          l.policyLanProxy,
          'routeOnly',
          'UDP',
          'sniffing',
          l.routeDefault,
          l.selTitle,
          l.selProfiles,
          l.routingEnableLocal,
          l.routingDefaultDirect,
          l.routingImportTitle,
          l.routingImportHint,
          if (isAndroid && !proxyOnly) ...[
            l.nativeRoutes,
            l.nativeLan,
            'CIDR',
            'IPv4',
            'IPv6',
          ],
          if (isAndroid && !proxyOnly) l.androidApps,
          if (!isAndroid) l.directProcesses,
          l.bypassRoute,
          l.lanRoute,
          l.globalRoute,
        ],
      ),
      l.dnsSettings: (
        [l.directDns, l.vpnDns].join(' · '),
        [
          'DNS',
          'DoH',
          'DoT',
          'Cloudflare',
          'Quad9',
          'Google',
          l.dnsHint,
          l.dnsQuery,
          l.dnsV4,
          l.dnsV6,
          l.dnsFromProfile,
          l.dnsEndpoint,
          l.policyServerIp,
          l.policyIp4,
          l.policyIp6,
          'IPv4',
          'IPv6',
          if (isAndroid && !proxyOnly) ...[l.dnsLoopback, l.dnsListenPort],
        ],
      ),
      l.updateSettings: (
        interval == 'off'
            ? l.refreshOff
            : interval == '30m'
            ? l.providerOptionsHalf
            : hours == null
            ? l.providerDefault
            : l.intervalHours(hours),
        [
          l.intervalLabel,
          l.refreshOff,
          l.refreshHint,
          l.scheduleTitle,
          l.scheduleDue,
          l.scheduleHint,
          if (isAndroid) l.scheduleBackground,
          l.providerOnStart,
          l.providerNotice,
          l.hwidLabel,
          l.agentLabel,
          l.providerAllowCopies,
          l.providerSort,
          l.timeoutRequest,
          l.providerOptionsTitle,
          if (isAndroid) ...[
            l.okHttpLabel,
            l.providerTestStart,
            l.providerTestRefresh,
          ],
        ],
      ),
      l.appearance: (
        [l.settingsTheme, l.settingsLanguage, l.qualityLabel].join(' · '),
        [
          l.animationsLabel,
          l.themeStudio,
          l.styleAmoled,
          l.styleHoliday,
          l.stylePower,
          l.styleLiveRates,
          l.providerOptionsExpand,
          l.decorTitle,
          l.decorAuto,
          l.decorNewYear,
          l.decorHolidays,
          l.decorSeasons,
          l.decorWinter,
          if (isAndroid) ...[
            l.styleIcon,
            l.styleDynamic,
            l.stylePin,
            l.styleOnePage,
          ],
          l.fontSizeLabel,
          if (isAndroid) l.hapticLabel,
          l.folderChoices,
          l.networkFilterLabel,
          if (isAndroid) l.networkFilterNetwork,
          l.networkFilterQuota,
          l.sortLayout,
          l.listDensity,
          l.sortTooltip,
          l.swipeFolders,
          l.themeDayCycle,
          l.dayStartAt,
          l.nightStartAt,
          l.themeDark,
          l.themeLight,
          l.languageRussian,
          l.languageEnglish,
        ],
      ),
      if (isAndroid)
        l.settingsSystemTitle: (
          [l.notificationTitle, if (!proxyOnly) l.androidBoot].join(' · '),
          [
            if (!proxyOnly) ...[l.sysVpn, l.sysVpnHint],
            l.batteryPage,
            l.showServer,
            l.showSpeed,
            l.alertLatency,
            l.alertSwitch,
            l.widgetName,
            l.nativeQuickTile,
            l.nativePinWidget,
            l.nativeSpeedIcon,
            l.nativeTileAdd,
            l.nativeTileDetails,
            l.nativeAutomation,
            l.nativeAutomationRevoke,
            'Tasker',
            'pvpnass://',
          ],
        ),
      l.advancedSettings: (
        isAndroid ? l.prefsTransfer : [l.logLevel, 'SOCKS'].join(' · '),
        [
          if (canFragment || fragmentOn) ...[
            l.fragmentLabel,
            l.fragmentHint,
            l.fragmentBytes,
            l.fragmentDelay,
          ],
          if (canMux || muxOn) ...[
            l.muxLabel,
            l.muxHint,
            l.muxTcpLimit,
            l.muxUdpMode,
            l.muxQuicPolicy,
          ],
          ...skipped,
          if (!isAndroid) ...[l.portLabel, l.logDebug],
          l.prefsTransfer,
          l.prefsExport,
          l.prefsImport,
          l.backupTitle,
          l.backupRestore,
          l.backupReset,
          l.coreIdle,
          l.geoDataTitle,
          l.geoDataFind,
          l.geoDataSummary,
          l.geoDataUpdates,
          'geoip.dat',
          'geosite.dat',
          if (isAndroid) ...[
            l.tunnelMemory,
            l.nativeActiveOutbounds,
            l.nativeActiveOutboundsHint,
            l.nativeMemory,
            l.nativeMemoryDesc,
            l.nativeTcp,
            l.nativeUdp,
          ],
        ],
      ),
      l.aboutApp: (
        l.versionLabel(ref.watch(displayVersionProvider)),
        [
          l.developerEmail,
          l.coreVersion,
          l.xrayApi,
          l.helperProtocol,
          l.licensesAction,
          l.logsTitle,
          l.helpTitle,
          'FAQ',
          l.commandsTitle,
          l.commandsStatus,
          'pvpnass://status',
          l.commandsToggle,
          l.commandsImportCode,
          l.statsTitle,
          l.statsRecording,
          l.statsRetention,
          l.statsClear,
          l.statsSettings,
          l.statsActivity,
          l.statsTunnelTitle,
          l.statsTunnelHint,
          l.distribution,
          l.appBuild,
          l.versionSearch,
          l.appUpdates,
          l.updateCheck,
          l.updateBeta,
          AboutPanel.contact,
        ],
      ),
    };
    final back = widget.onBack;
    final page = widget.page;
    final focused =
        widget.initialSection ??
        (page == null ? null : details.keys.elementAt(page));
    final compact = widget.onPage != null;
    final network = [l.pingSettings, l.routingSettings, l.dnsSettings];
    final words = query.split(RegExp(r'\s+'));
    Widget? section(
      String title,
      IconData icon,
      List<Widget> children, {
      List<List<Widget>>? groups,
    }) {
      final (summary, keywords) = details[title]!;
      final index = [
        title,
        summary,
        ...keywords,
        if (title == l.appearance) l.settingsStyleTitle,
      ].join(' ').toLowerCase();
      if (focused != null ? focused != title : !words.every(index.contains)) {
        return null;
      }
      if (compact &&
          focused == null &&
          query.isEmpty &&
          network.contains(title)) {
        return null;
      }
      final tiles = <Widget>[
        for (final item in groups?.expand((g) => g) ?? children)
          if (item is Text)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              child: DefaultTextStyle(
                style: theme.textTheme.bodyMedium!,
                child: item,
              ),
            )
          else
            item,
      ];
      if (focused != null && groups != null) {
        return Column(
          children: [
            for (final group in groups)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Frost(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: group,
                  ),
                ),
              ),
          ],
        );
      }
      if (focused != null) {
        return Frost(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: tiles,
          ),
        );
      }
      if (back != null) {
        final id = details.keys.toList().indexOf(title);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PressFeedback(
            child: Frost(
              radius: 28,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 4,
                ),
                horizontalTitleGap: 12,
                leading: GlassGlyph(icon),
                title: Text(
                  title == l.appearance ? l.settingsStyleTitle : title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    letterSpacing: .7,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  title == l.connectionSettings && query.isEmpty
                      ? [mode, l.connectionSummary].join(' · ')
                      : title == l.aboutApp
                      ? [l.logsTitle, l.licensesAction].join(' · ')
                      : summary,
                  style: theme.textTheme.bodySmall?.copyWith(
                    letterSpacing: .65,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                onTap: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  widget.onPage?.call(id);
                },
              ),
            ),
          ),
        );
      }
      return Padding(
        key: ValueKey(title),
        padding: const EdgeInsets.only(top: 10),
        child: Frost(
          child: ExpansionTile(
            shape: const Border(),
            collapsedShape: const Border(),
            key: PageStorageKey(title),
            title: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(summary, style: theme.textTheme.bodySmall),
            leading: GlassGlyph(icon),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            childrenPadding: const EdgeInsets.only(bottom: 12),
            children: [const Divider(height: 14), ...tiles],
          ),
        ),
      );
    }

    final start = desktop == null ? null : ref.watch(_startup).value;
    final sections = <Widget>[
      ?section(
        l.appearance,
        Icons.palette_outlined,
        [],
        groups: [
          [const AppearanceSettings()],
          [
            toggle('ui.amoled', l.styleAmoled),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l.styleAmoledNote, style: theme.textTheme.bodySmall),
            ),
            if (isAndroid && engine.device['accent'] != null)
              toggle('ui.dynamicAccent', l.styleDynamic),
            const SeasonCalendarTile(),
            if (isAndroid) const LauncherIconPicker(),
          ],
          [
            FontScale(
              value: (int.tryParse(value('ui.font') ?? '') ?? 100).clamp(
                85,
                130,
              ),
              save: (v) => save('ui.font', v.toString()),
            ),
            if (isAndroid) toggle('ui.haptics', l.hapticLabel, fallback: 'on'),
          ],
          [
            ListTile(
              key: const Key('settings-folders'),
              leading: const GlassGlyph(Icons.folder_outlined),
              title: Text(l.folderChoices),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => configureServerList(
                context,
                ref,
                available: availableTabs(
                  ref.read(serverListProvider).value ?? [],
                ),
                aura: ref.read(auraProvider),
              ),
            ),
            ListTile(
              key: const Key('settings-network-filter'),
              leading: const GlassGlyph(Icons.filter_alt_outlined),
              title: Text(l.networkFilterLabel),
              subtitle: Text(l.networkFilterSelection),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showNetworkFilter(context),
            ),
            toggle('ui.swipeFolders', l.swipeFolders, fallback: 'on'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l.folderHint, style: theme.textTheme.bodySmall),
            ),
          ],
          [
            choice('ui.compactPower', l.stylePower, {
              'off': l.stylePowerClassic,
              'on': l.stylePowerSmall,
            }),
            toggle('ui.showSpeed', l.styleLiveRates, fallback: 'on'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                l.styleLiveRatesHint,
                style: theme.textTheme.bodySmall,
              ),
            ),
            toggle('ui.keepExpanded', l.providerOptionsExpand),
            if (isAndroid) ...[
              toggle('ui.inlineServers', l.styleOnePage),
              if (value('ui.inlineServers') == 'on') ...[
                GlassSwitch(
                  title: Text(l.stylePin),
                  value: value('ui.unpinPower') != 'on',
                  onChanged: (pin) => save('ui.unpinPower', pin ? 'off' : 'on'),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(l.stylePinHint, style: theme.textTheme.bodySmall),
                ),
              ],
            ],
          ],
          [
            choice('ui.glass', l.qualityLabel, {
              'auto': l.qualityAuto,
              'high': l.qualityHigh,
              'balanced': l.qualityBalanced,
              'low': l.qualityLow,
            }),
            toggle('ui.motion', l.animationsLabel, fallback: 'on'),
          ],
        ],
      ),

      ?section(l.connectionSettings, Icons.power_settings_new, [
        Text(l.networkPrefsHint),
        if (isAndroid) ...[
          if (locked)
            Text(l.proxySwitch(mode))
          else
            choice(AndroidProxy.modeKey, l.connectionMode, {
              'vpn': l.androidMode,
              AndroidProxy.combined: l.combinedMode,
              'proxy': l.proxyOnly,
            }),
          if (proxyOnly || combined) ...[
            Text(proxyOnly ? l.proxyHint : l.combinedHint),
            if (!locked) ...[
              Text(l.proxyPortsHint),
              toggle(
                AndroidProxy.socksEnabled,
                l.nativeSocksEnabled,
                fallback: 'on',
              ),
              if (socksActive)
                field(
                  AndroidProxy.socksKey,
                  l.proxySocks,
                  '${AndroidProxy.defaultSocks}',
                  valid: (s) =>
                      AndroidProxy.parsePort(s) != null &&
                      (!httpActive || s != http) &&
                      (!localDns || s != dnsPort),
                ),
              toggle(AndroidProxy.httpEnabled, l.httpEnabled, fallback: 'on'),
              if (httpActive)
                field(
                  AndroidProxy.httpKey,
                  l.proxyHttp,
                  '${AndroidProxy.defaultHttp}',
                  valid: (s) =>
                      AndroidProxy.parsePort(s) != null &&
                      (!socksActive || s != socks) &&
                      (!localDns || s != dnsPort),
                ),
              if (socksActive) Text(l.nativeMixedPort),
              ProxyCredentials(socks: socksActive, http: httpActive),
            ],
            ListTile(
              leading: const Icon(Icons.wifi_tethering_rounded),
              title: Text(l.proxyAccessWhere),
              subtitle: Text(l.proxyAccessSteps),
            ),
          ] else
            Text(l.androidHint),
        ] else
          choice('vpn.mode', l.connectionMode, {
            'proxy': l.systemProxyMode,
            'tun': l.tunMode,
            'ports': l.portsMode,
          }),
        if (winPorts) ...[
          Text(l.winPortsHelp),
          Text(l.winPortsAuto),
          field(
            'vpn.port',
            l.proxySocks,
            '0',
            valid: (s) =>
                s == '0' ||
                AndroidProxy.parsePort(s) != null &&
                    s != ref.read(optionProvider('vpn.httpPort')).value,
          ),
          field(
            'vpn.httpPort',
            l.proxyHttp,
            '0',
            valid: (s) =>
                s == '0' ||
                AndroidProxy.parsePort(s) != null &&
                    s != ref.read(optionProvider('vpn.port')).value,
          ),
          const ProxyCredentials(),
        ],
        if (desktop != null) const _TunServiceTile(),
        toggle('vpn.autoConnect', l.autoConnect),
        choice('vpn.startChoice', l.startChoice, {
          'last': l.startLast,
          'fastest': l.startFastest,
          'random': l.startRandom,
        }),
        Text(l.startChoiceHint),
        Text(l.startRulesHint),
        toggle('vpn.confirmSwitch', l.swapAsk),
        toggle('vpn.restoreSwitch', l.swapRestore, fallback: 'on'),
        Text(proxyOnly ? l.proxySwap : l.swapHint),
        if (isAndroid && !proxyOnly) ...[
          const AndroidWakeLockTile(),
          choice('android.mtu', l.mobileMtu, {
            for (final n in [1500, 1420, 1400, 1380, 1280])
              n.toString(): n.toString(),
            'auto': l.dynamicMtu,
          }),
          if (value('android.mtu') == 'auto') Text(l.dynamicMtuHint),
          if ((int.tryParse(engine.device['sdk'] ?? '') ?? 0) >= 29)
            toggle('android.metered', l.meteredVpn),
        ],
        if (desktop != null) ...[
          SwitchListTile(
            title: Text(l.startupLabel),
            value: start ?? false,
            onChanged: start == null
                ? null
                : (v) async {
                    try {
                      final ok = await (v
                          ? launchAtStartup.enable()
                          : launchAtStartup.disable());
                      if (!ok) throw StateError('startup');
                    } on Object {
                      if (context.mounted) {
                        notice(
                          context,
                          l.storageFailed,
                          kind: NoticeKind.error,
                        );
                      }
                    } finally {
                      if (context.mounted) ref.invalidate(_startup);
                    }
                  },
          ),
          ListTile(
            leading: const Icon(Icons.minimize_rounded),
            title: Text(l.trayLabel),
            onTap: desktop.canHide ? desktop.hideToTray : null,
          ),
          ListTile(
            leading: const Icon(Icons.link_rounded),
            title: Text(l.registerLinks),
            onTap: () {
              try {
                desktop.registerLinks();
                notice(context, l.linksReady, kind: NoticeKind.success);
              } on Object {
                notice(context, l.storageFailed, kind: NoticeKind.error);
              }
            },
          ),
        ],
      ]),
      ?section(l.pingSettings, Icons.speed_outlined, [
        choice(ProbeSettings.method, l.pingMethod, {
          'GET': l.methodGet,
          'HEAD': l.methodHead,
          'TCP': l.methodTcp,
          'ICMP': l.methodIcmp,
        }),
        if (!direct) ...[
          choice(ProbeSettings.service, l.pingService, services),
          ListTile(
            key: const Key('custom-probe-url'),
            title: Text(l.pingAddress),
            subtitle: Text(
              customTarget
                  ? [target, l.pingAddressHint].join('\n')
                  : l.pingAddressHint,
            ),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () async {
              final result = await editText(
                context,
                l.pingAddress,
                customTarget ? target : 'https://www.gstatic.com/generate_204',
                valid: ProbeSettings.validTarget,
              );
              if (result != null && result != target && context.mounted) {
                await save(ProbeSettings.service, result);
              }
            },
          ),
          choice(ProbeSettings.mode, l.pingMode, modes),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(pingHint),
        ),
        choice(ProbeSettings.samples, l.pingSamples, {
          for (final n in ProbeSettings.counts) n.toString(): n.toString(),
        }),
        choice(ProbeSettings.timeout, l.pingTimeout, {
          for (final n in ProbeSettings.seconds) n.toString(): l.pingSeconds(n),
          if (budget >= 1 && budget <= 20)
            budget.toString(): l.pingSeconds(budget),
        }),
        field(
          ProbeSettings.timeout,
          l.pingExact,
          '10',
          valid: (v) {
            final n = int.tryParse(v);
            return n != null && n.toString() == v && n >= 1 && n <= 20;
          },
        ),
        choice(ProbeSettings.display, l.pingDisplay, {
          'time': l.pingDigits,
          'bars': l.pingBars,
          'both': l.pingCombined,
          'dot': l.pingDot,
          'check': l.pingV2Check,
        }),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Wrap(
            spacing: 24,
            runSpacing: 10,
            children: [
              if (value(ProbeSettings.display) == 'check')
                const LatencyLegend()
              else
                for (final ms in const [35, 120, 240, 480])
                  LatencyIndicator(ms),
            ],
          ),
        ),
        toggle(ProbeSettings.showTime, l.pingV2ShowTime),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Text([l.pingV2Hint, l.pingHint].join('\n\n')),
        ),
        toggle('ui.showCheck', l.activeCheckTitle, fallback: 'on'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text(l.activeCheckNote),
        ),
      ]),
      ?section(l.routingSettings, Icons.route_outlined, [
        toggle('vpn.useProfileRules', l.useProfileRules, fallback: 'on'),
        Text(nextRoute),
        toggle('vpn.customRouting', l.routingEnableLocal, fallback: 'on'),
        if (value('vpn.customRouting') == 'off')
          Text(l.routingPaused)
        else ...[
          GlassSwitch(
            title: Text(l.routingDefaultDirect),
            value: value('vpn.defaultDirect') == 'on',
            onChanged: (enabled) async {
              if (enabled &&
                  await showDialog<bool>(
                        context: context,
                        builder: (ctx) => SurfaceAlert(
                          title: Text(l.routingConfirmDirect),
                          content: Text(l.routingDefaultHint),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: Text(
                                MaterialLocalizations.of(ctx).cancelButtonLabel,
                              ),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: Text(l.saveAction),
                            ),
                          ],
                        ),
                      ) !=
                      true) {
                return;
              }
              if (context.mounted) {
                await save('vpn.defaultDirect', enabled ? 'on' : 'off');
              }
            },
          ),
          if (value('vpn.defaultDirect') == 'on') Text(l.routingDefaultHint),
        ],
        ListTile(
          leading: const Icon(Icons.alt_route_rounded),
          title: Text(l.selTitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => openSelectors(context),
        ),
        ListTile(
          key: const Key('routing-import-link'),
          leading: const Icon(Icons.playlist_add_rounded),
          title: Text(l.routingImportTitle),
          subtitle: Text(l.routingImportHint),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => openRoutingImport(context),
        ),
        toggle('vpn.blockAds', l.adFilter),
        toggle('vpn.blockUdp', l.policyUdp),
        Text(l.policyUdpHint),
        if (isAndroid && !proxyOnly) const AndroidExcludedRoutesTile(),
        if (preferJson && hasJson) Text(l.policyAppOnly),
        if (!isAndroid && value('vpn.mode') == 'tun')
          Text(l.tunDetectDomains)
        else ...[
          toggle('vpn.detectDomains', l.detectDomains, fallback: 'on'),
          Text(l.detectDomainsHint),
        ],
        if (!isAndroid && tun || value('vpn.detectDomains') != 'off') ...[
          toggle('vpn.routeOnly', l.policySniff, fallback: 'on'),
          Text(l.policySniffHint),
        ],
        choice('vpn.resolveRoutes', l.resolverMode, {
          'auto': l.resolverAuto,
          'asIs': l.resolverNone,
          'ifNoMatch': l.resolverMiss,
          'onDemand': l.resolverDemand,
        }),
        choice('vpn.routing', l.routeDefault, {
          'global': l.globalRoute,
          'bypassLan': l.lanRoute,
          'bypassLanRu': l.bypassRoute,
        }),
        if (isAndroid && tun && value(AndroidRuntime.lan) == 'on')
          Text(l.policyLanExcluded)
        else ...[
          choice('vpn.lan', l.policyLan, {
            'auto': l.policyLanAuto,
            'proxy': l.policyLanProxy,
            'direct': l.policyLanDirect,
          }),
          Text(l.policyLanHint),
        ],
        if (desktop != null)
          field(
            'vpn.directProcesses',
            l.directProcesses,
            '',
            multiline: true,
            allowEmpty: true,
            valid: (s) =>
                s.split('\n').length <= 128 &&
                s
                    .split('\n')
                    .every(
                      (name) =>
                          name.trim().isEmpty ||
                          RegExp(r'^[\w .-]{1,120}$').hasMatch(name.trim()),
                    ),
          )
        else if (proxyOnly)
          Text(l.proxyInactiveVpn)
        else if (isAndroid)
          const AndroidApps()
        else
          Text(l.perAppLater),
      ]),
      ?section(l.dnsSettings, Icons.dns_outlined, [
        Text(l.dnsScope),
        toggle('dns.useProfile', l.dnsFromProfile, fallback: 'on'),
        Text(l.dnsFromProfileHint),
        choice('vpn.ipType', l.policyServerIp, {
          'auto': l.policyIpAuto,
          'ipv4': l.policyIp4,
          'ipv6': l.policyIp6,
        }),
        Text(l.policyIpHelp),
        if (!tun)
          if (ServerIpOrder.read(value('vpn.ipType')) == ServerIpOrder.auto)
            toggle('dns.resolveServer', l.dnsEndpoint)
          else
            Text(l.policyIpResolution),
        Text(l.dnsEndpointHint),
        if (isAndroid && !proxyOnly) ...[
          toggle('dns.local', l.dnsLoopback),
          if (localDns) ...[
            Text(l.dnsLoopbackHint),
            field(
              'dns.localPort',
              l.dnsListenPort,
              '10853',
              valid: (s) =>
                  AndroidProxy.parsePort(s) != null &&
                  (!combined ||
                      (!socksActive || s != socks) &&
                          (!httpActive || s != http)),
            ),
          ],
        ],
        choice('dns.query', l.dnsQuery, {
          'useIp': l.dnsBoth,
          'useIpv4': l.dnsV4,
          'useIpv6': l.dnsV6,
        }),
        ListTile(
          title: Text(l.dnsPresets),
          subtitle: Wrap(
            spacing: 8,
            children: [
              for (final item in {
                l.resetValue: const DnsOptions().remote.join('\n'),
                '${l.serviceCloudflare} · DoH': const DnsOptions().remote.first,
                '${l.serviceGoogle} · DoH': const DnsOptions().remote.last,
                'Quad9 · DoH': 'https://9.9.9.9/dns-query',
                '${l.serviceGoogle} · UDP': '8.8.8.8',
                '${l.serviceCloudflare} · UDP': '1.1.1.1',
              }.entries)
                ChoiceChip(
                  label: Text(item.key),
                  selected:
                      (value('dns.remote') ??
                          const DnsOptions().remote.join('\n')) ==
                      item.value,
                  onSelected: (selected) async {
                    if (selected) await save('dns.remote', item.value);
                  },
                ),
            ],
          ),
        ),
        Text(l.dnsWarning),
        field(
          'dns.direct',
          l.directDns,
          isAndroid ? '' : const DnsOptions().direct,
          valid: dns,
          allowEmpty: isAndroid,
          emptyLabel: isAndroid ? l.androidDnsAutomatic : null,
        ),
        if (isAndroid && value('dns.direct') != null)
          Text(l.androidDnsResetHint),
        Text(l.dnsHint),
        field(
          'dns.remote',
          l.vpnDns,
          const DnsOptions().remote.join('\n'),
          multiline: true,
          valid: (v) => v.split('\n').every((s) => dns(s.trim())),
        ),
      ]),
      if (isAndroid)
        ?section(
          l.settingsSystemTitle,
          Icons.phone_android_outlined,
          const [],
          groups: [
            [
              const AndroidTileOptions(),
              const AndroidAutomationTile(),
              _WidgetTarget(
                servers: value('android.widgetServers') == 'on',
                onSelect: (list) =>
                    save('android.widgetServers', list ? 'on' : 'off'),
              ),
            ],
            [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                child: Text(
                  l.notificationTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              _AlertExample(
                server: value('android.showServer') != 'off',
                speed: value('android.showSpeed') != 'off',
                speedIcon: value('android.showSpeedIcon') == 'on',
                alwaysOn:
                    !proxyOnly &&
                    (ref.watch(
                          sessionProvider.select((s) => s.value?.alwaysOn),
                        ) ??
                        engine.current.alwaysOn),
                latency: value('android.showDelay') == 'on',
                change: value('android.showSwitch') != 'off',
              ),
              toggle('android.showServer', l.showServer, fallback: 'on'),
              toggle('android.showSpeed', l.showSpeed, fallback: 'on'),
              toggle('android.showSpeedIcon', l.nativeSpeedIcon),
              toggle('android.showDelay', l.alertLatency),
              toggle('android.showSwitch', l.alertSwitch, fallback: 'on'),
            ],
            [
              if (!proxyOnly) ...[
                toggle('android.boot', l.androidBoot),
                AndroidVpnProtectionTile(
                  connected: phase == VpnPhase.connected,
                  onTap: () => openSystemPage('vpnSettings'),
                ),
              ] else
                Text(l.proxyInactiveVpn),
              ListTile(
                title: Text(l.batteryPage),
                subtitle: Text(l.batteryHelp),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => openSystemPage('batterySettings'),
              ),
            ],
          ],
        ),
      ?section(l.updateSettings, Icons.sync, [
        Text(isAndroid ? l.androidRefresh : l.refreshHint),
        choice('subs.interval', l.intervalLabel, {
          'auto': l.providerDefault,
          'off': l.refreshOff,
          '30m': l.providerOptionsHalf,
          for (final h in {
            1,
            2,
            3,
            4,
            6,
            8,
            12,
            24,
            48,
            72,
            168,
            if (hours != null && hours > 0 && hours <= 730) hours,
          })
            h.toString(): l.intervalHours(h),
        }),
        const SubscriptionScheduleTile(),
        field(
          'subs.timeout',
          l.timeoutRequest,
          '',
          allowEmpty: true,
          emptyLabel: l.providerDefault,
          valid: (s) => ProviderOptions.valid('subs.timeout', s),
        ),
        Text(l.timeoutRequestHint),
        if (isAndroid) const OkHttpTile(),
        if (interval != 'off') toggle('subs.startup', l.providerOnStart),
        toggle('subs.notify', l.providerNotice),
        if (isAndroid) ...[
          toggle('subs.pingStart', l.providerTestStart),
          toggle('subs.pingRefresh', l.providerTestRefresh),
          Text(l.providerTestHelp),
        ],
        choice(ServerSort.key, l.providerSort, {
          ServerSort.provider.value: l.sortOrder,
          ServerSort.latency.value: l.sortPing,
          ServerSort.alphabet.value: l.sortName,
        }),
        const Divider(),
        Text(l.providerNewDefaults, style: theme.textTheme.titleMedium),
        Text(l.providerNewHelp),
        toggle('subs.allowDuplicates', l.providerAllowCopies),
        Text(l.providerCopiesHelp),
        toggle('subs.hwid', l.hwidLabel, fallback: 'on'),
        Text(l.hwidHint),
        field(
          'subs.agent',
          l.agentLabel,
          '',
          allowEmpty: true,
          emptyLabel: l.providerDefault,
          valid: SubscriptionRepository.validAgent,
        ),
      ]),
      ?section(l.advancedSettings, Icons.tune, [
        Text(l.providerSettingsHint),
        field(
          'vpn.idleTimeout',
          l.coreIdle,
          '',
          allowEmpty: true,
          valid: (s) => XrayConfigOptions.readIdle(s)?.toString() == s,
        ),
        Text(l.coreIdleHint),
        if (isAndroid) ...[
          const AndroidMemoryTile(),
          toggle('ui.memory', l.tunnelMemory),
          toggle('ui.activeOutbounds', l.nativeActiveOutbounds),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              l.nativeActiveOutboundsHint,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],

        if (!isAndroid && !winPorts && !tun)
          field(
            'vpn.port',
            l.portLabel,
            '0',
            valid: (s) {
              final p = int.tryParse(s);
              return p != null && p >= 0 && p <= 65535;
            },
          ),
        if (skipped.isNotEmpty) Text(skipped.join(' ')),
        if (canFragment || fragmentOn) toggle('vpn.fragment', l.fragmentLabel),
        if (canFragment) Text(l.fragmentHint),
        if (canFragment && fragmentOn) ...[
          linkField(LinkTuning.lengthKey, l.fragmentBytes, '100-200'),
          linkField(LinkTuning.delayKey, l.fragmentDelay, '0'),
          Text(l.fragmentFormat, style: theme.textTheme.bodySmall),
        ],
        if (canMux || muxOn) toggle('vpn.mux', l.muxLabel),
        if (canMux) Text(l.muxHint),
        if (canMux && muxOn) ...[
          linkField(LinkTuning.tcpKey, l.muxTcpLimit, '128'),
          Text(l.muxTcpHelp, style: theme.textTheme.bodySmall),
          if (value('vpn.blockUdp') == 'on')
            Text(l.muxUdpInactive)
          else ...[
            choice(LinkTuning.udpModeKey, l.muxUdpMode, {
              'skip': l.muxUdpSkip,
              'shared': l.muxUdpShare,
              'separate': l.muxUdpSeparate,
            }),
            if (muxUdp == 'separate')
              linkField(LinkTuning.udpKey, l.muxUdpLimit, '16'),
            choice(LinkTuning.quicKey, l.muxQuicPolicy, {
              'skip': l.muxQuicSkip,
              if (muxUdp != 'skip') 'allow': l.muxQuicAllow,
              'reject': l.muxQuicReject,
            }),
          ],
        ],
        if (!isAndroid)
          choice('vpn.logLevel', l.logLevel, {
            'warning': l.logWarn,
            'error': l.logError,
            'info': l.logInfo,
            'debug': l.logDebug,
          }),
        const GeoDataTile(),
        const SettingsTransferTile(),
      ]),
      ?section(l.aboutApp, Icons.info_outline, [
        const AboutPanel(),
        SettingsHelpTile(
          openSection: (ctx, title) {
            Navigator.push<void>(
              ctx,
              MaterialPageRoute(
                builder: (pageContext) => Scaffold(
                  body: GlowBackground(
                    child: SafeArea(
                      child: SettingsView(
                        initialSection: title,
                        onBack: () => Navigator.pop(pageContext),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const CommandsTile(),
      ]),
    ];
    final list = ListView(
      // При вводе первой буквы поле остаётся тем же. Замена ключа
      // списка сбрасывала фокус и закрывала экранную клавиатуру.
      key: PageStorageKey(('settings', focused)),
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        36 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (focused == null) ...[
          if (back == null) ...[
            Text(l.settingsTab, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 14),
          ],
          if (back == null || searching)
            TextField(
              key: const Key('settings-search'),
              autofocus: compact && searching && search.text.isEmpty,
              controller: search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: l.settingsSearch,
                suffixIcon: search.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () => setState(() {
                          search.clear();
                          query = '';
                        }),
                        icon: Icon(
                          Icons.close_rounded,
                          semanticLabel: MaterialLocalizations.of(context)
                              .clearButtonTooltip,
                        ),
                      ),
              ),
              onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
            ),
        ],
        if (sections.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l.settingNone, textAlign: TextAlign.center),
          ),
        if (back != null && focused == null) const SizedBox(height: 14),
        ...sections,
        if (compact && focused == null && query.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              ref.watch(displayVersionProvider),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
    if (back == null) return list;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: GlassHeader(
            focused == l.appearance
                ? l.settingsStyleTitle
                : focused ?? l.settingsTab,
            onBack: back,
            action: focused != null
                ? null
                : PressFeedback(
                    child: Frost(
                      radius: 24,
                      child: IconButton(
                        key: const Key('settings-query'),
                        tooltip: l.settingsSearch,
                        icon: Icon(
                          searching ? Icons.expand_less : Icons.search_rounded,
                        ),
                        onPressed: () => setState(() {
                          searching = !searching;
                          if (!searching) {
                            search.clear();
                            query = '';
                          }
                        }),
                      ),
                    ),
                  ),
          ),
        ),
        Expanded(
          child: Reveal(key: ValueKey(focused), child: list),
        ),
      ],
    );
  }
}

class _AlertExample extends StatelessWidget {
  const _AlertExample({
    required this.server,
    required this.speed,
    required this.speedIcon,
    required this.alwaysOn,
    required this.latency,
    required this.change,
  });
  final bool server;
  final bool speed;
  final bool speedIcon;
  final bool alwaysOn;
  final bool latency;
  final bool change;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final actionStyle = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.secondary,
    );
    // Как в Android speedLabel для значений из sampleTransfer.
    final sample = ((2456 + 310) / 1024).toStringAsFixed(1);
    return Container(
      key: const Key('notification-preview'),
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.fromLTRB(14, 4, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: theme.colorScheme.onSurface.withValues(alpha: .055),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: .12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (speedIcon)
                Text(
                  '$sample\n${l.nativeMiBRate}', // i18n-ignore numeric example
                  key: const Key('notification-speed-icon'),
                  semanticsLabel:
                      '${l.nativeSpeedIcon}, $sample ${l.nativeMiBRate}', // i18n-ignore numeric example
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                )
              else
                const Icon(Icons.shield_outlined, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(l.alertSample, style: theme.textTheme.bodySmall),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            server ? l.balancedProfile : l.appTitle,
            style: theme.textTheme.titleSmall,
          ),
          Text(
            [
              l.statusOn,
              if (speed) l.sampleTransfer(l.speedUnit),
              if (latency) l.delayValue(42),
            ].join(' · '),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 18,
            runSpacing: 6,
            children: [
              if (change) Text(l.swapNow, style: actionStyle),
              Text(
                alwaysOn ? l.sysVpn : l.disconnectAction,
                style: actionStyle,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WidgetTarget extends StatelessWidget {
  const _WidgetTarget({required this.servers, required this.onSelect});
  final bool servers;
  final ValueChanged<bool> onSelect;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
      child: Column(
        children: [
          Row(
            children: [
              const GlassGlyph(Icons.widgets_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l.shortcutTarget,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              color: colors.scrim.withValues(alpha: .23),
            ),
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                for (final list in [false, true])
                  Expanded(
                    child: Semantics(
                      selected: list == servers,
                      button: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(13),
                        onTap: () => onSelect(list),
                        child: AnimatedContainer(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 170),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 10,
                          ),
                          constraints: const BoxConstraints(minHeight: 48),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(13),
                            color: list == servers
                                ? colors.secondary
                                : Colors.transparent,
                          ),
                          child: Text(
                            list ? l.serverList : l.homeTab,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: list == servers
                                  ? colors.onSecondary
                                  : colors.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
