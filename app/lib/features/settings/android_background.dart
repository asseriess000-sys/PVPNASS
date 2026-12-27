import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/android_switch_plan.dart';
import 'package:pvpnass/features/settings/diagnostics_page.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';

Future<void> openAndroidAppDetails(BuildContext context) async {
  try {
    final page = await AndroidVpnEngine.channel
        .invokeMethod<String>('openBackground', 'app')
        .timeout(const Duration(seconds: 4));
    if (page == 'app' || page == 'opened') return;
  } on Object {
    // У некоторых прошивок нет отдельной страницы сведений о приложении.
  }
  if (context.mounted) notice(context, AppLocalizations.of(context).linkFailed);
}

class AndroidBackgroundTile extends StatelessWidget {
  const AndroidBackgroundTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return OptionHelp(
      title: l.backgroundWorkTitle,
      message: l.backgroundWorkHelp,
      child: ListTile(
        key: const Key('background-open'),
        title: Text(l.backgroundWorkTitle),
        subtitle: Text(l.backgroundWorkHint),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => const _BackgroundPage()),
        ),
      ),
    );
  }
}

class _BackgroundPage extends ConsumerStatefulWidget {
  const _BackgroundPage();

  @override
  ConsumerState<_BackgroundPage> createState() => _BackgroundPageState();
}

class _BackgroundPageState extends ConsumerState<_BackgroundPage>
    with WidgetsBindingObserver {
  int _revision = 0;
  bool _loading = true;
  bool _opening = false;
  bool _savingWifi = false;
  String? _fallback;
  Map<String, Object?>? _status;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_read());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _refresh() {
    // Во время повторной проверки прежний снимок уже может быть ложным.
    setState(() {
      _loading = true;
      _status = null;
    });
    unawaited(_read());
  }

  Future<void> _read() async {
    final revision = ++_revision;
    Map<String, Object?>? result;
    try {
      result = await AndroidVpnEngine.channel
          .invokeMapMethod<String, Object?>('backgroundStatus')
          .timeout(const Duration(seconds: 4));
    } on Object {
      // Экран системных настроек остаётся доступен при ошибке чтения.
    }
    if (!mounted || revision != _revision) return;
    setState(() {
      _status = result;
      _loading = false;
    });
  }

  Future<void> _open(String setting) async {
    if (_opening) return;
    _opening = true;
    String? destination;
    try {
      destination = await AndroidVpnEngine.channel
          .invokeMethod<String>('openBackground', setting)
          .timeout(const Duration(seconds: 4));
    } on Object {
      // В прошивке может не оказаться даже карточки приложения.
    } finally {
      _opening = false;
    }
    if (!mounted) return;
    // Результат перехода никогда не используется в качестве разрешения.
    setState(() => _fallback = destination == 'app' ? setting : null);
    if (destination != 'app' && destination != 'opened') {
      notice(context, AppLocalizations.of(context).linkFailed);
    }
  }

  Future<void> _setWifiReminder(bool next) async {
    if (_savingWifi) return;
    setState(() => _savingWifi = true);
    bool? saved;
    try {
      saved = await AndroidVpnEngine.channel
          .invokeMethod<bool>('wifiReminder', next)
          .timeout(const Duration(seconds: 4));
    } on Object {
      // При отказе Android ещё раз читаем фактическое состояние настройки.
    }
    if (!mounted) return;
    _savingWifi = false;
    if (saved != true) {
      notice(context, AppLocalizations.of(context).storageFailed);
    }
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      sessionProvider.select((s) => (s.value?.phase, s.value?.nodeId)),
      (old, next) {
        if (old?.$1 != null &&
            WidgetsBinding.instance.lifecycleState ==
                AppLifecycleState.resumed) {
          _refresh();
        }
      },
    );
    final l = AppLocalizations.of(context);
    final data = _status;
    final xiaomi = data?['xiaomi'] == true;
    final canNotify = data?['notifications'] == 'allowed';
    final battery = switch ((data?['restricted'], data?['exempt'])) {
      (true, _) => l.backgroundRestricted,
      (_, true) => l.backgroundExempt,
      (_, false) => l.backgroundOptimized,
      _ => l.backgroundCheckSettings,
    };
    final wide =
        MediaQuery.sizeOf(context).width > 360 &&
        MediaQuery.textScalerOf(context).scale(16) <= 24;
    Widget option(String id, String title, String help, String status) =>
        OptionHelp(
          key: Key('background-$id'),
          title: title,
          message: help,
          child: ListTile(
            title: Text(title),
            subtitle: Text(
              [status, if (_fallback == id) l.backgroundFallback].join('\n'),
            ),
            trailing: wide
                ? const Icon(Icons.open_in_new_rounded, size: 19)
                : null,
            onTap: () => _open(id),
          ),
        );

    return DiagnosticsPage(
      title: l.backgroundWorkTitle,
      action: IconButton(
        key: const Key('background-refresh'),
        tooltip: l.refreshAction,
        onPressed: _loading ? null : _refresh,
        icon: const Icon(Icons.refresh_rounded),
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_loading || data == null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 0, 6, 14),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        _loading
                            ? l.backgroundLoading
                            : l.backgroundUnavailable,
                      ),
                    ),
                  ),
                Frost(
                  radius: 22,
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(
                    children: [
                      option(
                        'vpn',
                        l.backgroundVpn,
                        l.backgroundVpnHelp,
                        switch (data?['vpn']) {
                          true => l.backgroundVpnActive,
                          false => l.backgroundVpnDenied,
                          _ =>
                            '${l.backgroundVpnPending}\n${l.backgroundCheckSettings}',
                        },
                      ),
                      option(
                        'notifications',
                        l.notificationTitle,
                        l.backgroundNotificationsHelp,
                        switch (data?['notifications']) {
                          'allowed' => l.backgroundNotificationsOn,
                          'appBlocked' => l.backgroundNotificationsOff,
                          'channelBlocked' => l.backgroundChannelOff,
                          _ => l.backgroundCheckSettings,
                        },
                      ),
                      option(
                        'battery',
                        l.batteryPage,
                        l.backgroundBatteryHelp,
                        [
                          battery,
                          if (data?['saving'] == true) l.backgroundPowerSaving,
                          if (xiaomi) l.backgroundBatteryXiaomi,
                        ].join('\n'),
                      ),
                      option(
                        'autostart',
                        l.backgroundAutostart,
                        l.backgroundAutostartHelp,
                        [
                          l.backgroundCheckSettings,
                          if (xiaomi) l.backgroundXiaomiStart,
                        ].join('\n'),
                      ),
                      if (data?['wifiReminder'] case final bool enabled)
                        OptionHelp(
                          title: l.backgroundWifiTitle,
                          message: l.backgroundWifiHelp,
                          child: SwitchListTile(
                            key: const Key('background-wifi-reminder'),
                            title: Text(l.backgroundWifiTitle),
                            subtitle: Text(
                              canNotify
                                  ? l.backgroundWifiHint
                                  : l.backgroundWifiDenied,
                            ),
                            value: enabled,
                            onChanged: !_savingWifi && (canNotify || enabled)
                                ? _setWifiReminder
                                : null,
                          ),
                        ),
                      if (data?['plan'] case final Map<Object?, Object?> plan)
                        AndroidReservePanel(data: plan, refresh: _refresh),
                    ],
                  ),
                ),
                if (data != null) _Readings(data),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// В отличие от счётчиков и локального интерфейса только ручной запрос
// проверяет конкретный адрес. Снимок настроек никогда не запускает его.
class _Readings extends StatelessWidget {
  const _Readings(this.data);
  final Map<String, Object?> data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    final muted = theme.textTheme.bodySmall?.copyWith(color: color);
    final events = data['events'];
    final proxy = data['proxyOnly'] == true;
    final exit = _event(data['exit'], l, exit: true);
    final sampled = _time(data['sampledAt'], l);

    Widget heading(String label) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
      child: Semantics(
        header: true,
        child: Text(label, style: theme.textTheme.titleMedium),
      ),
    );

    Widget reading(String id, String title, String yes, String no) {
      final value = switch (data[id]) {
        true => yes,
        false => no,
        _ => l.backgroundUnknown,
      };
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: MergeSemantics(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(title, style: theme.textTheme.bodyMedium),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(color: color),
              ),
            ],
          ),
        ),
      );
    }

    Widget line(_Event event) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(event.label),
            Text(event.time, style: muted),
          ],
        ),
      ),
    );

    final recent = <_Event>[
      if (events is List<Object?>)
        for (final item in events.take(16)) ?_event(item, l),
    ];
    Widget card(List<Widget> children) => Frost(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(proxy ? l.proxyOnly : l.backgroundDiagnostics),
        card([
          if (sampled != null)
            Text(
              [l.backgroundSampled, sampled].join(' '),
              key: const Key('background-sampled'),
              style: muted,
            ),
          reading(
            'service',
            proxy ? l.portsMode : l.backgroundService,
            l.backgroundRunning,
            l.backgroundStopped,
          ),
          reading(
            'core',
            l.backgroundCore,
            l.backgroundRunning,
            l.backgroundStopped,
          ),
          reading(
            'tun',
            l.backgroundTunnel,
            l.backgroundOpen,
            l.backgroundClosed,
          ),
          if (!proxy && data['service'] == true)
            reading(
              'network',
              l.backgroundNetwork,
              l.backgroundReady,
              l.backgroundWaiting,
            ),
          reading(
            'posted',
            l.backgroundNotification,
            l.backgroundPosted,
            l.backgroundNotPosted,
          ),
          const SizedBox(height: 8),
          Text(l.backgroundDiagnosticHelp, style: muted),
        ]),
        if (recent.isNotEmpty) ...[
          heading(l.backgroundEvents),
          card([
            for (final event in recent) line(event),
            const SizedBox(height: 8),
            Text(l.backgroundEventsHelp, style: muted),
          ]),
        ],
        if (exit != null) ...[
          heading(l.backgroundLastExit),
          card([line(exit)]),
        ],
      ],
    );
  }
}

typedef _Event = ({String label, String time});

String? _time(Object? time, AppLocalizations l) {
  if (time is! int || time <= 0 || time > 253402300799999) return null;
  final local = DateTime.fromMillisecondsSinceEpoch(time);
  return DateFormat.yMd(l.localeName).add_Hms().format(local);
}

// Даже повреждённый или более новый ответ платформы не должен выводить
// на экран содержимое Intent, имя процесса или системный текст исключения.
_Event? _event(Object? entry, AppLocalizations l, {bool exit = false}) {
  if (entry is! Map<Object?, Object?>) return null;
  final time = _time(entry['time'], l);
  if (time == null) return null;
  final label = exit
      ? switch (entry['event']) {
          'MEMORY' => l.backgroundExitMemory,
          'CRASH' => l.backgroundExitCrash,
          'ANR' => l.backgroundExitHang,
          'PERMISSION' => l.backgroundExitPermission,
          'UPDATE' => l.backgroundExitUpdate,
          'USER' => l.backgroundExitUser,
          'OTHER' => l.backgroundExitOther,
          _ => null,
        }
      : switch (entry['event']) {
          'STARTED' => l.backgroundStarted,
          'OFFLINE' => l.backgroundOffline,
          'RETRY' => l.backgroundRetry,
          'CORE_LOST' => l.backgroundCoreLost,
          'TUN_LOST' => l.backgroundTunLost,
          'REVOKED' => l.backgroundRevoked,
          'STOPPED' => l.backgroundManualStop,
          'SCREEN_STOP' => l.backgroundScreenStop,
          'REMOVED' => l.backgroundRemoved,
          'DESTROYED' => l.backgroundDestroyed,
          'NOTIFY_FAILED' => l.backgroundNotifyFailed,
          'CLEANUP_FAILED' => l.androidCleanupFailed,
          'START_FAILED' => l.backgroundStartFailed,
          'CHECK_OK' => l.backgroundCheckOk,
          'CHECK_FAILED' => l.backgroundCheckFailed,
          'CHECK_DIRECT' => l.backgroundCheckDirect,
          'CHECK_BLOCKED' => l.backgroundCheckBlocked,
          'RESTORE_SKIPPED' => l.backgroundRestoreSkipped,
          'SWITCH_WIFI' => l.reserveUsedWifi,
          'SWITCH_RECOVERED' => l.reserveUsedRecovery,
          'SWITCH_FAILED' => l.reserveFailed,
          _ => null,
        };
  if (label == null) return null;
  return (label: label, time: time);
}
