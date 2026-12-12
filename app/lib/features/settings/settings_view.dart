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
import 'package:pvpnass/features/settings/about_panel.dart';
import 'package:pvpnass/features/settings/android_apps.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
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
  const SettingsView({super.key});
  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView> {
  final search = TextEditingController();
  String query = '';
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
                key == 'vpn.useProfileRules' ||
                key == 'vpn.routing')) {
          await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
        }
        if (key == 'android.boot') {
          await AndroidVpnEngine.channel.invokeMethod<void>('boot', v == 'on');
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

    final fresh = value(ProbeSettings.mode) == 'fresh';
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
          if (Platform.isAndroid) l.androidBoot,
          l.startupLabel,
          l.trayLabel,
          l.registerLinks,
          l.installHelper,
          l.tunMode,
          l.systemProxyMode,
        ],
      ),
      l.pingSettings: (
        [l.pingMode, if (fresh) l.pingFresh else l.pingKeep].join(' · '),
        [l.pingMode, l.pingTimeout, l.pingSamples, l.pingFresh, l.pingKeep],
      ),
      l.routingSettings: (
        value('vpn.useProfileRules') == 'off' ? l.routeApp : l.routeProfile,
        [
          l.useProfileRules,
          if (Platform.isAndroid) l.androidApps,
          l.directProcesses,
          l.bypassRoute,
          l.globalRoute,
        ],
      ),
      l.dnsSettings: (
        [l.directDns, l.vpnDns].join(' · '),
        ['DNS', 'DoH', l.dnsHint],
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
          l.themeDark,
          l.themeLight,
          l.languageRussian,
          l.languageEnglish,
        ],
      ),
      l.advancedSettings: (
        Platform.isAndroid ? l.hwidLabel : [l.logLevel, 'SOCKS'].join(' · '),
        [l.portLabel, l.agentLabel, l.hwidLabel, l.logDebug],
      ),
      l.aboutApp: (
        l.versionLabel(ref.watch(appVersionProvider)),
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
          AboutPanel.contact,
        ],
      ),
    };
    final words = query.split(RegExp(r'\s+'));
    Widget? section(String title, IconData icon, List<Widget> children) {
      final (summary, keywords) = details[title]!;
      final index = [title, summary, ...keywords].join(' ').toLowerCase();
      if (!words.every(index.contains)) return null;
      return Card(
        key: ValueKey(title),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          key: PageStorageKey(title),
          title: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(summary, style: theme.textTheme.bodySmall),
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: theme.colorScheme.secondary.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: theme.colorScheme.secondary, size: 21),
          ),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          childrenPadding: const EdgeInsets.only(bottom: 12),
          children: [
            const Divider(height: 14),
            for (final item in children)
              if (item is Text)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: DefaultTextStyle(
                    style: theme.textTheme.bodyMedium!,
                    child: item,
                  ),
                )
              else
                item,
          ],
        ),
      );
    }

    final start = desktop == null ? null : ref.watch(_startup).value;
    final sections = <Widget>[
      ?section(l.connectionSettings, Icons.power_settings_new, [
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
        if (Platform.isAndroid) toggle('android.boot', l.androidBoot),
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
        choice(ProbeSettings.mode, l.pingMode, {
          'keepAlive': l.pingKeep,
          'fresh': l.pingFresh,
        }),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(fresh ? l.pingFreshHint : l.pingWarmHint),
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
        toggle('vpn.useProfileRules', l.useProfileRules, fallback: 'on'),
        choice('vpn.routing', l.routeDefault, {
          'global': l.globalRoute,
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
        field('dns.direct', l.directDns, const DnsOptions().direct, valid: dns),
        field(
          'dns.remote',
          l.vpnDns,
          const DnsOptions().remote.join('\n'),
          multiline: true,
          valid: (v) => v.split('\n').every((s) => dns(s.trim())),
        ),
      ]),
      ?section(l.updateSettings, Icons.sync, [
        Text(Platform.isAndroid ? l.androidRefresh : l.refreshHint),
        choice('subs.interval', l.intervalLabel, {
          'auto': l.providerDefault,
          'off': l.refreshOff,
          for (final h in [1, 6, 12, 24, 72]) h.toString(): l.intervalHours(h),
        }),
      ]),
      ?section(l.appearance, Icons.palette_outlined, [
        const AppearanceSettings(),
        choice('ui.glass', l.qualityLabel, {
          'auto': l.qualityAuto,
          'high': l.qualityHigh,
          'balanced': l.qualityBalanced,
          'low': l.qualityLow,
        }),
        toggle('ui.motion', l.animationsLabel, fallback: 'on'),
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
    return ListView(
      padding: EdgeInsets.fromLTRB(
        18,
        18,
        18,
        36 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Text(l.settingsTab, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 14),
        TextField(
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
        if (sections.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l.settingNone, textAlign: TextAlign.center),
          ),
        ...sections,
      ],
    );
  }
}
