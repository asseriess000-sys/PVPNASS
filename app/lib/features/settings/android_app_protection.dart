part of 'android_apps.dart';

typedef _AppReport = ({
  String mode,
  int count,
  bool sameSelection,
  bool? alwaysOn,
  bool? lockdown,
});

class _AppProtection extends ConsumerStatefulWidget {
  const _AppProtection({required this.mode, required this.packages});

  final String mode;
  final List<String> packages;

  @override
  ConsumerState<_AppProtection> createState() => _AppProtectionState();
}

class _AppProtectionState extends ConsumerState<_AppProtection>
    with WidgetsBindingObserver {
  Future<_AppReport?>? status;
  bool foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    status = read();
    ref.listenManual(
      sessionProvider.select((event) {
        final s = event.value;
        return (s?.phase, s?.nodeId, s?.error, s?.alwaysOn);
      }),
      (_, _) {
        if (foreground) refresh();
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    // После возврата из системных настроек сеанс может остаться тем же.
    // Скрываем старый ответ ещё при уходе из приложения.
    setState(() {
      status = foreground ? read() : null;
    });
  }

  void refresh() => setState(() {
    status = read();
  });

  Future<_AppReport?>? read() {
    final engine = ref.read(vpnEngineProvider);
    final current = engine.current;
    final node = current.nodeId;
    if (engine is! AndroidVpnEngine ||
        engine.sessionMode != 'android' ||
        current.phase != VpnPhase.connected ||
        current.error != null ||
        node == null ||
        node <= 0) {
      return null;
    }
    return request(node);
  }

  Future<_AppReport?> request(int node) async {
    try {
      final result = await AndroidVpnEngine.channel
          .invokeMapMethod<String, Object?>('appProtection', {
            'node': node,
            'mode': widget.mode,
            'packages': widget.packages,
          })
          .timeout(const Duration(seconds: 3));
      final mode = result?['mode'];
      final count = result?['count'];
      final same = result?['sameSelection'];
      if (mode is! String ||
          count is! int ||
          count < 0 ||
          same is! bool ||
          !const {'all', 'allow', 'deny'}.contains(mode) ||
          mode == 'all' && count != 0 ||
          mode == 'allow' && count == 0 ||
          same && (mode != widget.mode || count != widget.packages.length)) {
        return null;
      }
      return (
        mode: mode,
        count: count,
        sameSelection: same,
        alwaysOn: result?['alwaysOn'] as bool?,
        lockdown: result?['lockdown'] as bool?,
      );
    } on Object {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SurfaceAlert(
      title: Text(l.androidAppsProtection),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FutureBuilder<_AppReport?>(
            future: status,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LinearProgressIndicator();
              }
              final active = snapshot.connectionState == ConnectionState.done
                  ? snapshot.data
                  : null;
              final flags = (active?.alwaysOn, active?.lockdown);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (active == null)
                    Text(l.androidAppsNoSession)
                  else ...[
                    Text(
                      l.androidAppsActive,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      [
                        _labels(l)[active.mode]!,
                        if (active.mode != 'all') active.count.toString(),
                      ].join(' · '),
                    ),
                    if (active.sameSelection)
                      Text(l.androidAppsMatched)
                    else
                      Text(
                        l.androidAppsChanged,
                        key: const Key('app-policy-changed'),
                      ),
                  ],
                  const SizedBox(height: PvSpace.md),
                  Text(switch (flags) {
                    (false, false) => l.androidProtectionOff,
                    (true, false) => l.androidProtectionAlways,
                    (true, true) => l.androidProtectionLocked,
                    _ => l.androidProtectionUnknown,
                  }),
                  if (flags == (true, true)) Text(l.androidProtectionWarning),
                ],
              );
            },
          ),
          const SizedBox(height: PvSpace.md),
          Text(l.androidAppsLockHint),
          const SizedBox(height: PvSpace.sm),
          Text(l.androidAppsShared),
          TextButton.icon(
            onPressed: () => openManagedVpnSettings(context),
            icon: const Icon(Icons.open_in_new),
            label: Text(l.sysVpn),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: refresh, child: Text(l.refreshAction)),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    );
  }
}
