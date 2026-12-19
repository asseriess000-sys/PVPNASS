import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/desktop_shell.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/windows/windows_broker.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/appearance_settings.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/server_folders.dart';
import 'package:pvpnass/features/settings/about_panel.dart';
import 'package:pvpnass/features/settings/android_apps.dart';
import 'package:pvpnass/features/settings/selectors.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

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
    final theme = Theme.of(context);
    String? value(String key) => ref.watch(optionProvider(key)).value;
    Future<void> save(String key, String v) async {
      try {
        final db = ref.read(appDatabaseProvider);
        if (Platform.isAndroid &&
            (key.startsWith('dns.') ||
                key == 'vpn.blockAds' ||
                key == 'vpn.resolveRoutes' ||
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
        } else {
          await db.settingsDao.put(key, v);
        }
      } on Object {
        if (context.mounted) {
          notice(context, l.storageFailed, kind: NoticeKind.error);
        }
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
                label: Text(item.value, maxLines: 3),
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
    }) {
      final current = value(key) ?? initial;
      return ListTile(
        title: Text(title),
        subtitle: Text(
          current.isEmpty ? l.noneSet : current,
          maxLines: 3,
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
            valid: (v) =>
                (allowEmpty || v.isNotEmpty) && (valid == null || valid(v)),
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
    final services = {
      'google': l.serviceGoogle,
      'cloudflare': l.serviceCloudflare,
      'apple': l.serviceApple,
    };
    final interval = value('subs.interval');
    final hours = int.tryParse(interval ?? '');
    final mode = Platform.isAndroid
        ? l.androidMode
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
          l.swapAsk,
          l.swapRestore,
          if (Platform.isAndroid) ...[l.mobileMtu, l.meteredVpn],
          if (!Platform.isAndroid) ...[
            l.startupLabel,
            l.trayLabel,
            l.registerLinks,
            l.installHelper,
            l.tunMode,
            l.systemProxyMode,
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
          ...modes.values,
        ],
      ),
      l.routingSettings: (
        value('vpn.useProfileRules') == 'off' ? l.routeApp : l.routeProfile,
        [
          l.useProfileRules,
          l.adFilter,
          l.resolverMode,
          l.routeDefault,
          l.selTitle,
          if (Platform.isAndroid) l.androidApps,
          if (!Platform.isAndroid) l.directProcesses,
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
        ],
      ),
      l.updateSettings: (
        interval == 'off'
            ? l.refreshOff
            : hours == null
            ? l.providerDefault
            : l.intervalHours(hours),
        [l.intervalLabel, l.refreshOff, l.refreshHint],
      ),
      l.appearance: (
        [l.settingsTheme, l.settingsLanguage, l.qualityLabel].join(' · '),
        [
          l.animationsLabel,
          l.themeStudio,
          l.fontSizeLabel,
          if (Platform.isAndroid) l.hapticLabel,
          l.folderChoices,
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
      if (Platform.isAndroid)
        l.settingsSystemTitle: (
          [l.notificationTitle, l.androidBoot].join(' · '),
          [
            l.sysVpn,
            l.batteryPage,
            l.showServer,
            l.showSpeed,
            l.alertLatency,
            l.alertSwitch,
            l.widgetName,
          ],
        ),
      l.advancedSettings: (
        Platform.isAndroid ? l.hwidLabel : [l.logLevel, 'SOCKS'].join(' · '),
        [
          if (!Platform.isAndroid) ...[l.portLabel, l.logDebug],
          l.agentLabel,
          l.hwidLabel,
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
                      ? [mode, l.dnsSettings].join(' · ')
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
            FontScale(
              value: (int.tryParse(value('ui.font') ?? '') ?? 100).clamp(
                85,
                130,
              ),
              save: (v) => save('ui.font', v.toString()),
            ),
            if (Platform.isAndroid)
              toggle('ui.haptics', l.hapticLabel, fallback: 'on'),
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
            toggle('ui.swipeFolders', l.swipeFolders, fallback: 'on'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l.folderHint, style: theme.textTheme.bodySmall),
            ),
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
        if (compact)
          for (final (i, label) in network.indexed)
            ListTile(
              leading: GlassGlyph(
                [
                  Icons.speed_outlined,
                  Icons.route_outlined,
                  Icons.dns_outlined,
                ][i],
              ),
              title: Text(label),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () =>
                  widget.onPage?.call(details.keys.toList().indexOf(label)),
            ),
        Text(l.networkPrefsHint),
        if (Platform.isAndroid)
          Text(l.androidHint)
        else
          choice('vpn.mode', l.connectionMode, {
            'proxy': l.systemProxyMode,
            'tun': l.tunMode,
            if (value('vpn.mode') == 'ports') 'ports': l.portsMode,
          }),
        if (desktop != null) const _TunServiceTile(),
        toggle('vpn.autoConnect', l.autoConnect),
        toggle('vpn.confirmSwitch', l.swapAsk),
        toggle('vpn.restoreSwitch', l.swapRestore, fallback: 'on'),
        Text(l.swapHint),
        if (Platform.isAndroid) ...[
          choice('android.mtu', l.mobileMtu, {
            for (final n in [1500, 1420, 1400, 1380, 1280])
              n.toString(): n.toString(),
          }),
          if (ref.watch(vpnEngineProvider) case final AndroidVpnEngine android)
            if ((int.tryParse(android.device['sdk'] ?? '') ?? 0) >= 29)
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
        }),
        Padding(padding: const EdgeInsets.all(16), child: Text(l.pingHint)),
      ]),
      ?section(l.routingSettings, Icons.route_outlined, [
        Text(l.routingHint),
        ListTile(
          leading: const Icon(Icons.alt_route_rounded),
          title: Text(l.selTitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => openSelectors(context),
        ),
        toggle('vpn.useProfileRules', l.useProfileRules, fallback: 'on'),
        Text(l.localOptionsHint),
        toggle('vpn.blockAds', l.adFilter),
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
        else if (Platform.isAndroid)
          const AndroidApps()
        else
          Text(l.perAppLater),
      ]),
      ?section(l.dnsSettings, Icons.dns_outlined, [
        Text(l.dnsHint),
        Text(l.dnsScope),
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
        field('dns.direct', l.directDns, const DnsOptions().direct, valid: dns),
        field(
          'dns.remote',
          l.vpnDns,
          const DnsOptions().remote.join('\n'),
          multiline: true,
          valid: (v) => v.split('\n').every((s) => dns(s.trim())),
        ),
      ]),
      if (Platform.isAndroid)
        ?section(
          l.settingsSystemTitle,
          Icons.phone_android_outlined,
          const [],
          groups: [
            [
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
                latency: value('android.showDelay') == 'on',
                change: value('android.showSwitch') != 'off',
              ),
              toggle('android.showServer', l.showServer, fallback: 'on'),
              toggle('android.showSpeed', l.showSpeed, fallback: 'on'),
              toggle('android.showDelay', l.alertLatency),
              toggle('android.showSwitch', l.alertSwitch, fallback: 'on'),
            ],
            [
              toggle('android.boot', l.androidBoot),
              ListTile(
                title: Text(l.sysVpn),
                subtitle: Text(l.sysVpnHint),
                trailing: const Icon(Icons.open_in_new),
                onTap: () async {
                  final ok = await AndroidVpnEngine.channel.invokeMethod<bool>(
                    'vpnSettings',
                  );
                  if (ok != true && context.mounted) {
                    notice(context, l.linkFailed, kind: NoticeKind.error);
                  }
                },
              ),
              ListTile(
                title: Text(l.batteryPage),
                subtitle: Text(l.batteryHelp),
                trailing: const Icon(Icons.open_in_new),
                onTap: () async {
                  final ok = await AndroidVpnEngine.channel.invokeMethod<bool>(
                    'batterySettings',
                  );
                  if (ok != true && context.mounted) {
                    notice(context, l.linkFailed, kind: NoticeKind.error);
                  }
                },
              ),
            ],
          ],
        ),
      ?section(l.updateSettings, Icons.sync, [
        Text(Platform.isAndroid ? l.androidRefresh : l.refreshHint),
        choice('subs.interval', l.intervalLabel, {
          'auto': l.providerDefault,
          'off': l.refreshOff,
          for (final h in [1, 6, 12, 24, 72]) h.toString(): l.intervalHours(h),
        }),
      ]),
      ?section(l.advancedSettings, Icons.tune, [
        Text(l.providerSettingsHint),

        if (!Platform.isAndroid)
          field(
            'vpn.port',
            l.portLabel,
            '0',
            valid: (s) {
              final p = int.tryParse(s);
              return p != null && p >= 0 && p <= 65535;
            },
          ),
        if (!Platform.isAndroid)
          choice('vpn.logLevel', l.logLevel, {
            'warning': l.logWarn,
            'error': l.logError,
            'info': l.logInfo,
            'debug': l.logDebug,
          }),

        Text(l.geoHint),
      ]),
      ?section(l.aboutApp, Icons.info_outline, [const AboutPanel()]),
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
                fillColor: theme.colorScheme.surface,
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
    required this.latency,
    required this.change,
  });
  final bool server;
  final bool speed;
  final bool latency;
  final bool change;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Container(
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
          Text(l.alertSample, style: theme.textTheme.bodySmall),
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
          Text(
            [if (change) l.swapNow, l.disconnectAction].join('     '),
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.secondary,
            ),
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
                          constraints: const BoxConstraints(minHeight: 43),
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
