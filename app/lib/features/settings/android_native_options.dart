import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/data/vpn/android_runtime.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

int _sdk(WidgetRef ref) {
  final engine = ref.watch(vpnEngineProvider);
  return engine is AndroidVpnEngine
      ? int.tryParse(engine.device['sdk'] ?? '') ?? 0
      : 0;
}

Future<void> _save(
  BuildContext context,
  WidgetRef ref,
  Map<String, String> updates,
) async {
  final db = ref.read(appDatabaseProvider);
  final l = AppLocalizations.of(context);
  try {
    // Быстрая плитка не должна восстановить старые исключения при
    // следующем запуске. Активный сеанс не меняем на ходу.
    await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
    await db.transaction(() async {
      for (final item in updates.entries) {
        await db.settingsDao.put(item.key, item.value);
      }
    });
    if (context.mounted) notice(context, l.nativeApplyNext);
  } on Object {
    if (context.mounted) {
      notice(context, l.storageFailed, kind: NoticeKind.error);
    }
  }
}

Widget _cancel(BuildContext context) => TextButton(
  onPressed: () => Navigator.pop(context),
  child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
);

class AndroidExcludedRoutesTile extends ConsumerWidget {
  const AndroidExcludedRoutesTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sdk = _sdk(ref);
    final local = ref.watch(optionProvider(AndroidRuntime.lan));
    final prefixes = ref.watch(optionProvider(AndroidRuntime.routes));
    final ready = local.hasValue && prefixes.hasValue;
    final lan = local.value == 'on';
    final raw = prefixes.value ?? '';
    final count = raw.split('\n').where((s) => s.isNotEmpty).length;
    return OptionHelp(
      title: l.nativeRoutes,
      message: l.nativeRouteWarning,
      child: ListTile(
        key: const Key('native-routes'),
        title: Text(l.nativeRoutes),
        subtitle: Text(
          sdk < 29
              ? l.nativeAndroid10
              : local.hasError || prefixes.hasError
              ? l.storageFailed
              : !lan && count == 0
              ? l.noneSet
              : [
                  if (lan) l.nativeLan,
                  if (count > 0) l.nativeRouteCount(count),
                ].join('\n'),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: !ready || sdk < 29
            ? null
            : () async {
                final changes = await showDialog<Map<String, String>>(
                  context: context,
                  builder: (_) => _RoutesEditor(raw: raw, lan: lan, sdk: sdk),
                );
                if (!context.mounted || changes == null) return;
                if (changes[AndroidRuntime.routes] == raw &&
                    (changes[AndroidRuntime.lan] == 'on') == lan) {
                  return;
                }
                await _save(context, ref, changes);
              },
      ),
    );
  }
}

class _RoutesEditor extends StatefulWidget {
  const _RoutesEditor({
    required this.raw,
    required this.lan,
    required this.sdk,
  });
  final String raw;
  final bool lan;
  final int sdk;

  @override
  State<_RoutesEditor> createState() => _RoutesEditorState();
}

class _RoutesEditorState extends State<_RoutesEditor> {
  late bool lan = widget.lan;
  final input = GlobalKey<FormFieldState<String>>();
  bool busy = false;
  bool legacyOverflow = false;

  Future<void> save() async {
    final field = input.currentState!;
    if (!field.validate()) return;
    final routes = AndroidRuntime.parseRoutes(field.value ?? '');
    if (widget.sdk < 33 && routes.isNotEmpty) {
      setState(() => busy = true);
      var ok = false;
      try {
        ok =
            await AndroidVpnEngine.channel.invokeMethod<bool>('checkRoutes', {
              'routes': routes,
              'lan': lan,
            }) ??
            false;
      } on Object {
        // Если проверка на старом Android недоступна, не подменяем список.
      }
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (!ok) {
        setState(() {
          legacyOverflow = true;
          busy = false;
        });
        return;
      }
    }
    if (mounted) {
      Navigator.pop(context, {
        AndroidRuntime.lan: lan ? 'on' : 'off',
        AndroidRuntime.routes: routes.join('\n'),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SurfaceAlert(
      title: Text(l.nativeRoutes),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          OptionHelp(
            title: l.nativeLan,
            message: l.nativeLanHint,
            child: GlassSwitch(
              key: const Key('native-lan'),
              title: Text(l.nativeLan),
              value: lan,
              onChanged: busy ? null : (v) => setState(() => lan = v),
            ),
          ),
          Text(l.nativeLanHint, style: theme.textTheme.bodySmall),
          const SizedBox(height: 16),
          OptionHelpLabel(
            title: l.nativeRouteHint,
            message: l.nativeRouteWarning,
          ),
          const SizedBox(height: 10),
          TextFormField(
            key: input,
            initialValue: widget.raw,
            enabled: !busy,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.multiline,
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(errorMaxLines: 10),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            onChanged: (_) {
              if (legacyOverflow) setState(() => legacyOverflow = false);
            },
            validator: (value) {
              try {
                AndroidRuntime.parseRoutes(value ?? '');
                return null;
              } on FormatException catch (e) {
                return e.offset == null
                    ? l.nativeRouteLimit
                    : l.nativeRouteError(e.offset!);
              }
            },
          ),
          if (legacyOverflow)
            Text(
              l.nativeLegacyRoutes,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          const SizedBox(height: 16),
          Text(l.nativeRouteWarning),
          const SizedBox(height: 8),
          Text(l.nativeApplyNext, style: theme.textTheme.bodySmall),
        ],
      ),
      actions: [
        _cancel(context),
        TextButton(
          onPressed: busy
              ? null
              : () => setState(() {
                  input.currentState?.didChange('');
                  lan = false;
                  legacyOverflow = false;
                }),
          child: Text(l.resetValue),
        ),
        FilledButton(onPressed: busy ? null : save, child: Text(l.saveAction)),
      ],
    );
  }
}

class AndroidMemoryTile extends ConsumerWidget {
  const AndroidMemoryTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final memory = ref.watch(optionProvider(AndroidRuntime.memory));
    final tcp = ref.watch(optionProvider(AndroidRuntime.tcp));
    final udp = ref.watch(optionProvider(AndroidRuntime.udp));
    final mode = ref.watch(optionProvider(AndroidProxy.modeKey));
    final entries = [memory, tcp, udp, mode];
    final proxyOnly = mode.value == 'proxy';
    final mib = int.tryParse(memory.value ?? '') ?? 0;
    final limits = [
      if (mib != 0) l.nativeMiB(mib),
      if ((tcp.value ?? '0') != '0') 'TCP · ${tcp.value}',
      if (!proxyOnly && (udp.value ?? '0') != '0') 'UDP · ${udp.value}',
    ];
    return OptionHelp(
      title: l.nativeMemory,
      message: l.tipNativeLimits,
      child: ListTile(
        key: const Key('native-limits'),
        title: Text(l.nativeMemory),
        subtitle: Text(
          entries.any((e) => e.hasError)
              ? l.storageFailed
              : limits.isEmpty
              ? l.nativeNoLimit
              : limits.join(' · '),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: !entries.every((e) => e.hasValue)
            ? null
            : () async {
                final changes = await showDialog<Map<String, String>>(
                  context: context,
                  builder: (_) => _LimitsEditor(
                    memory: mib,
                    tcp: tcp.value ?? '0',
                    udp: proxyOnly ? null : udp.value ?? '0',
                  ),
                );
                if (!context.mounted || changes == null) return;
                if (changes[AndroidRuntime.memory] == '$mib' &&
                    changes[AndroidRuntime.tcp] == (tcp.value ?? '0') &&
                    (proxyOnly ||
                        changes[AndroidRuntime.udp] == (udp.value ?? '0'))) {
                  return;
                }
                await _save(context, ref, changes);
              },
      ),
    );
  }
}

class _LimitsEditor extends StatefulWidget {
  const _LimitsEditor({
    required this.memory,
    required this.tcp,
    required this.udp,
  });
  final int memory;
  final String tcp;
  final String? udp;
  @override
  State<_LimitsEditor> createState() => _LimitsEditorState();
}

class _LimitsEditorState extends State<_LimitsEditor> {
  late int memory = AndroidRuntime.memoryOptions.contains(widget.memory)
      ? widget.memory
      : 0;
  final tcp = GlobalKey<FormFieldState<String>>();
  final udp = GlobalKey<FormFieldState<String>>();
  late Future<Map<String, int>?> stats = _readStats();

  Future<Map<String, int>?> _readStats() async {
    try {
      return await AndroidVpnEngine.channel.invokeMapMethod<String, int>(
        'coreStats',
      );
    } on Object {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget limit(
      String title,
      String initial,
      GlobalKey<FormFieldState<String>> key,
    ) => Padding(
      padding: const EdgeInsets.only(top: 14),
      child: OptionHelp(
        title: title,
        message: l.tipFlowLimit,
        child: TextFormField(
          key: key,
          initialValue: initial,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: title, errorMaxLines: 5),
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (text) =>
              AndroidRuntime.parseFlowLimit(text?.trim() ?? '') == null
              ? l.nativeFlowError
              : null,
        ),
      ),
    );
    return SurfaceAlert(
      title: Text(l.nativeMemory),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          FutureBuilder<Map<String, int>?>(
            future: stats,
            builder: (context, snap) => switch (snap.data) {
              {'memoryMiB': final mib, 'tcp': final tcp, 'udp': final udp} =>
                TextButton.icon(
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l.nativeStats(mib, tcp, udp)),
                  onPressed: () => setState(() => stats = _readStats()),
                ),
              _ => const SizedBox.shrink(),
            },
          ),
          OptionHelpLabel(
            title: l.nativeMemoryDesc,
            message: l.tipMemoryLimit,
            style: theme.textTheme.titleSmall,
          ),
          Wrap(
            spacing: 6,
            children: [
              for (final mib in AndroidRuntime.memoryOptions)
                ChoiceChip(
                  key: Key('native-mib-$mib'),
                  showCheckmark: false,
                  selected: memory == mib,
                  label: Text(
                    mib == 0 ? l.nativeNoLimit : l.nativeMiB(mib),
                    softWrap: true,
                    overflow: TextOverflow.visible,
                    maxLines: 4,
                  ),
                  onSelected: (_) => setState(() => memory = mib),
                ),
            ],
          ),
          Text(l.nativeMemoryHint, style: theme.textTheme.bodySmall),
          limit(l.nativeTcp, widget.tcp, tcp),
          if (widget.udp case final initial?) limit(l.nativeUdp, initial, udp),
          const SizedBox(height: 10),
          Text(l.nativeFlowsHint),
          const SizedBox(height: 8),
          Text(l.nativeApplyNext, style: theme.textTheme.bodySmall),
        ],
      ),
      actions: [
        _cancel(context),
        TextButton(
          onPressed: () => setState(() {
            memory = 0;
            tcp.currentState?.didChange('0');
            udp.currentState?.didChange('0');
          }),
          child: Text(l.resetValue),
        ),
        FilledButton(
          onPressed: () {
            final tcpOK = tcp.currentState!.validate();
            final udpOK = udp.currentState?.validate() ?? true;
            if (tcpOK && udpOK) {
              Navigator.pop(context, {
                AndroidRuntime.memory: '$memory',
                AndroidRuntime.tcp: tcp.currentState!.value!.trim(),
                if (widget.udp != null)
                  AndroidRuntime.udp: udp.currentState!.value!.trim(),
              });
            }
          },
          child: Text(l.saveAction),
        ),
      ],
    );
  }
}

class AndroidWakeLockTile extends ConsumerWidget {
  const AndroidWakeLockTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sdk = _sdk(ref);
    final awake = ref.watch(optionProvider(AndroidRuntime.wake));
    final stop = ref.watch(optionProvider(AndroidRuntime.screenStop));
    final keepCpu = awake.value == 'on';
    final ready = awake.hasValue && stop.hasValue;
    Widget option({required bool keepAwake}) {
      final key = keepAwake ? AndroidRuntime.wake : AndroidRuntime.screenStop;
      final other = keepAwake ? AndroidRuntime.screenStop : AndroidRuntime.wake;
      final title = keepAwake ? l.nativeWake : l.nativeScreenStop;
      final warning = keepAwake ? l.nativeWakeHint : l.nativeScreenWarning;
      final enabled = (keepAwake ? awake : stop).value == 'on';
      final conflicting = (keepAwake ? stop : awake).value == 'on';
      return OptionHelp(
        title: title,
        message: keepAwake ? l.nativeWakeHint : l.tipScreenStop,
        child: GlassSwitch(
          key: Key(key),
          title: Text(title),
          value: enabled,
          onChanged: !ready
              ? null
              : (value) async {
                  if (value) {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => SurfaceAlert(
                        title: Text(title),
                        content: Text(
                          [
                            warning,
                            if (conflicting)
                              l.nativeExclusive(
                                keepAwake ? l.nativeScreenStop : l.nativeWake,
                              ),
                            l.nativeApplyNext,
                          ].join('\n\n'),
                        ),
                        actions: [
                          _cancel(c),
                          FilledButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: Text(l.nativeConfirm),
                          ),
                        ],
                      ),
                    );
                    if (ok != true || !context.mounted) return;
                  }
                  await _save(context, ref, {
                    key: value ? 'on' : 'off',
                    if (value) other: 'off',
                  });
                },
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        option(keepAwake: true),
        if (sdk >= 29) option(keepAwake: false),
        if (stop.value == 'on' || keepCpu)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              keepCpu ? l.nativeWakeHint : l.nativeScreenWarning,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

class AndroidTileOptions extends ConsumerWidget {
  const AndroidTileOptions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sdk = _sdk(ref);
    const key = AndroidRuntime.tileDetails;
    final details = ref.watch(optionProvider(key));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OptionHelp(
          title: l.nativeQuickTile,
          message: l.tipTile,
          child: ListTile(
            key: const Key('native-request-tile'),
            title: Text(l.nativeQuickTile),
            subtitle: Text(sdk < 33 ? l.nativeTileManual : l.nativeTileAdd),
            trailing: sdk < 33 ? null : const Icon(Icons.add_circle_outline),
            onTap: sdk < 33
                ? null
                : () async {
                    String? response;
                    try {
                      response = await AndroidVpnEngine.channel
                          .invokeMethod<String>('requestTile');
                    } on Object {
                      response = 'manual';
                    }
                    if (!context.mounted || response == 'declined') return;
                    notice(context, switch (response) {
                      'added' => l.nativeTileDone,
                      'exists' => l.nativeTileExists,
                      _ => l.nativeTileManual,
                    });
                  },
          ),
        ),
        OptionHelp(
          title: l.nativeTileDetails,
          message: l.tipTileDetails,
          child: GlassSwitch(
            key: const Key(key),
            title: Text(l.nativeTileDetails),
            value: details.value == 'on',
            onChanged: !details.hasValue
                ? null
                : (v) async {
                    final db = ref.read(appDatabaseProvider);
                    try {
                      await db.transaction(() async {
                        await db.settingsDao.put(key, v ? 'on' : 'off');
                        await AndroidVpnEngine.channel.invokeMethod<void>(
                          'notification',
                          {'key': key, 'enabled': v},
                        );
                      });
                    } on Object {
                      if (context.mounted) {
                        notice(
                          context,
                          l.storageFailed,
                          kind: NoticeKind.error,
                        );
                      }
                    }
                  },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            l.nativeTilePrivacy,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        OptionHelp(
          title: l.nativePinWidget,
          message: l.tipPinWidget,
          child: ListTile(
            key: const Key('native-pin-widget'),
            title: Text(l.nativePinWidget),
            subtitle: Text(
              sdk < 26 ? l.nativeWidgetManual : l.nativeWidgetRequest,
            ),
            trailing: sdk < 26 ? null : const Icon(Icons.add_circle_outline),
            onTap: sdk < 26
                ? null
                : () async {
                    try {
                      if (await AndroidVpnEngine.channel.invokeMethod<bool>(
                            'pinWidget',
                          ) ==
                          true) {
                        return;
                      }
                    } on Object {
                      // Лаунчер может не поддерживать добавление из приложения.
                    }
                    if (context.mounted) notice(context, l.nativeWidgetManual);
                  },
          ),
        ),
      ],
    );
  }
}
