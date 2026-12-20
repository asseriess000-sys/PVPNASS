import 'dart:async';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app_updates.dart';
import 'package:pvpnass/app/desktop_shell.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/floating_navigation.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/import/import_dialog.dart';
import 'package:pvpnass/features/settings/about_panel.dart';
import 'package:pvpnass/features/settings/selectors.dart';
import 'package:pvpnass/features/settings/settings_view.dart';
import 'package:pvpnass/features/subscriptions/subscription_summary.dart';
import 'package:pvpnass/features/subscriptions/subscriptions_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';

class WorkspaceShell extends ConsumerStatefulWidget {
  const WorkspaceShell({
    required this.home,
    required this.onImport,
    required this.onServers,
    required this.onHome,
    super.key,
  });
  static void openSettings(BuildContext context) =>
      context.findAncestorStateOfType<_WorkspaceShellState>()?._navigate(2);

  final VoidCallback? onServers;
  final VoidCallback onHome;
  final Widget home;
  final VoidCallback onImport;
  @override
  ConsumerState<WorkspaceShell> createState() => _WorkspaceShellState();
}

class _WorkspaceShellState extends ConsumerState<WorkspaceShell>
    with WidgetsBindingObserver {
  int index = 0;
  bool _drawerVisible = false;
  final _scaffold = GlobalKey<ScaffoldState>();
  String? _section;
  final _pages = <int>[];
  void _back() {
    if (_pages.isNotEmpty) {
      setState(_pages.removeLast);
    } else {
      _navigate(0);
    }
  }

  void _navigate(int tab, [String? section]) {
    if (tab == 0) widget.onHome();
    setState(() {
      index = tab;
      _section = section;
      _pages.clear();
    });
  }

  final Key _contentKey = GlobalKey();
  StreamSubscription<Uri>? links;
  Future<void> queue = Future<void>.value();
  static const _shortcuts = MethodChannel('pvpnass/shortcuts');
  bool _updateRequested = false;

  Future<void> _openShortcut() async {
    try {
      final dest = await _shortcuts.invokeMethod<String>('take');
      if (!mounted || dest == null) return;
      if (dest == 'servers') await ref.read(serverListProvider.future);
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (dest == 'updates') {
          // Из уведомления берём только назначение. Версию, файл и сумму
          // заново проверяем через GitHub до показа кнопки обновления.
          _navigate(2, 'about');
          _updateRequested = true;
          unawaited(ref.read(updateProvider.notifier).check());
          return;
        }
        _navigate(0);
        if (dest == 'servers') widget.onServers?.call();
      });
      WidgetsBinding.instance.scheduleFrame();
    } on Object {
      // Внешний ярлык не меняет сессию и не должен мешать обычному запуску.
    }
  }

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid) {
      _shortcuts.setMethodCallHandler((_) => _openShortcut());
      unawaited(_openShortcut());
    }
    if (Platform.isAndroid || ref.read(desktopProvider) != null) {
      WidgetsBinding.instance.addObserver(this);
      links = AppLinks().uriLinkStream.listen((uri) {
        if (uri.scheme != 'pvpnass' || uri.host != 'add') return;
        queue = queue.then((_) async {
          if (!mounted) return;
          ref.read(desktopProvider)?.show();
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => ImportDialog(initial: uri.toString()),
          );
        });
      });
    }
  }

  @override
  void didChangePlatformBrightness() {
    ref.read(desktopProvider)?.updateIcon();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ref.read(desktopProvider)?.localize(AppLocalizations.of(context));
  }

  @override
  void dispose() {
    if (Platform.isAndroid) _shortcuts.setMethodCallHandler(null);
    unawaited(links?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(updateProvider, (_, next) {
      if (!_updateRequested || next.status == UpdateStatus.checking) return;
      _updateRequested = false;
      if (_section == 'about' && next.asset != null) {
        unawaited(showRelease(context, next.asset!));
      }
    });
    ref.listen(serverListProvider, (_, next) {
      if (next.hasError || !next.hasValue) return;
      final engine = ref.read(vpnEngineProvider);
      final id = engine.current.nodeId;
      if (id != null && !next.requireValue.any((row) => row.id == id)) {
        engine.disconnect();
      }
    });
    final desktop = ref.watch(desktopProvider);
    final l = AppLocalizations.of(context);
    if (desktop != null) {
      final engine = ref.watch(vpnEngineProvider);
      final phase =
          ref.watch(sessionProvider.select((s) => s.value?.phase)) ??
          engine.current.phase;
      final saved = ref.watch(selectedServerProvider).value;
      final rows = ref.watch(serverListProvider).value;
      final active =
          phase == VpnPhase.connected || phase == VpnPhase.connecting;
      final id = active || phase == VpnPhase.disconnecting
          ? engine.current.nodeId
          : saved;
      final current = rows?.where((r) => r.id == id).firstOrNull;
      final selected = current?.id;
      final subs = ref.watch(subscriptionsProvider).value;
      final sub = current == null && id == null && subs?.length == 1
          ? subs!.single
          : subs?.where((s) => s.id == current?.subscriptionId).firstOrNull;
      desktop
        ..releaseAction(
          l,
          ref.watch(updateProvider.select((s) => s.asset?.version.name)),
        )
        ..subscriptionAction(
          l,
          sub == null ? null : TrafficUsage.of(context, sub).label,
        )
        ..onSubscriptions = () {
          if (mounted) {
            _navigate(1);
            desktop.show();
          }
        }
        ..connectionAction(
          active ? l.disconnectAction : l.connectAction,
          enabled:
              phase != VpnPhase.disconnecting && (active || selected != null),
        )
        ..onToggle = () {
          if (active) {
            engine.disconnect();
          } else if (selected != null) {
            engine.connect(selected);
          }
        }
        ..onServers = () {
          if (mounted) {
            setState(() => index = 0);
            widget.onServers?.call();
            desktop.show();
          }
        };
    }
    final savedId = ref.watch(selectedServerProvider).value;
    final sources = ref.watch(subscriptionsProvider).value;
    final sourceId = ref
        .watch(serverListProvider)
        .value
        ?.where((r) => r.id == savedId)
        .firstOrNull
        ?.subscriptionId;
    final provider = savedId == null && sources?.length == 1
        ? sources!.single
        : sources?.where((v) => v.id == sourceId).firstOrNull;
    final destinations = [
      (Icons.home_outlined, l.homeTab),
      (Icons.confirmation_number_outlined, l.subsTab),
      (Icons.settings_outlined, l.settingsTab),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final aura = ref.watch(auraProvider);
    final welcome =
        MediaQuery.sizeOf(context).width < 680 &&
        ref.watch(serverListProvider).asData?.value.isEmpty == true;
    final compact =
        (welcome && index == 0) || (aura && widget.onServers != null);
    final focus = compact || (!wide && index == 2 && _section != null);
    final direct = switch (_section) {
      'routing' => l.routingSettings,
      'dns' => l.dnsSettings,
      'ping' => l.pingSettings,
      'about' => l.aboutApp,
      _ => null,
    };
    final floating =
        !wide && Theme.of(context).platform == TargetPlatform.android;
    final view = switch (index) {
      1 => SubscriptionsView(
        onImport: widget.onImport,
        onBack: compact ? _back : null,
      ),
      2 => SettingsView(
        initialSection: direct,
        page: compact ? _pages.lastOrNull : null,
        onPage: compact ? (i) => setState(() => _pages.add(i)) : null,
        onBack: focus || direct != null ? _back : null,
      ),
      _ => const SizedBox.shrink(),
    };
    final colors = Theme.of(context).colorScheme;
    Widget item(int i) {
      final (icon, label) = destinations[i];
      final selected = i == index;
      final color = selected ? colors.secondary : colors.onSurfaceVariant;
      return Semantics(
        selected: selected,
        button: true,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: wide ? 6 : 3, vertical: 4),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _navigate(i),
            child: Container(
              constraints: const BoxConstraints(minHeight: 64),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
              decoration: BoxDecoration(
                color: selected
                    ? colors.secondary.withValues(alpha: .095)
                    : null,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 23, color: color),
                  const SizedBox(height: 5),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected && wide ? colors.onSurface : color,
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget shortcut(
      IconData icon,
      String label,
      VoidCallback action, {
      bool external = false,
    }) => ListTile(
      minTileHeight: 60,
      leading: GlassGlyph(icon),
      horizontalTitleGap: 14,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      title: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          letterSpacing: .75,
        ),
      ),
      trailing: Icon(
        external ? Icons.open_in_new_rounded : Icons.chevron_right_rounded,
        size: external ? 18 : 22,
        color: colors.onSurfaceVariant,
      ),
      onTap: () {
        Navigator.pop(context);
        action();
      },
    );
    final selectable =
        ref
            .watch(serverListProvider)
            .value
            ?.any(
              (row) =>
                  row.kind == 'server' &&
                  !row.rawSource.trimLeft().startsWith('{') &&
                  row.address != 'demo.invalid',
            ) ??
        false;
    final account = providerLink(provider?.webPageUrl);
    final support = providerLink(provider?.supportUrl);
    // Смена вкладки не сбрасывает поиск и не обрывает очередь замеров.
    final content = Stack(
      key: _contentKey,
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: index != 0,
          child: ExcludeFocus(
            excluding: index != 0,
            child: TickerMode(enabled: index == 0, child: widget.home),
          ),
        ),
        if (index != 0)
          PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _back();
            },
            child: GlowBackground(
              child: SafeArea(
                bottom: !floating || focus,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 920),
                    child: Reveal(
                      key: ValueKey((index, _section)),
                      child: view,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    return PopScope(
      canPop: !_drawerVisible,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _drawerVisible) _scaffold.currentState?.closeEndDrawer();
      },
      child: Scaffold(
        key: _scaffold,
        onEndDrawerChanged: (open) => setState(() => _drawerVisible = open),
        extendBody: floating,
        drawerScrimColor: Colors.black.withValues(alpha: .28),
        endDrawerEnableOpenDragGesture: false,
        endDrawer: Drawer(
          width: (MediaQuery.sizeOf(context).width * .85).clamp(0, 366),
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(2, 8, 10, 8),
              child: Frost(
                menu: true,
                radius: 29,
                child: Material(
                  type: MaterialType.transparency,
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(left: 8),
                                    child: Row(
                                      children: [
                                        Image.asset(
                                          'assets/images/logo.png',
                                          cacheWidth:
                                              (48 *
                                                      MediaQuery.devicePixelRatioOf(
                                                        context,
                                                      ))
                                                  .ceil(),
                                          width: 30,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              l.appTitle,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    letterSpacing: .75,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ),
                                        ),
                                        IconButton.outlined(
                                          tooltip: MaterialLocalizations.of(
                                            context,
                                          ).closeButtonTooltip,
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                          ),
                                          onPressed: () =>
                                              Navigator.pop(context),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  if (compact)
                                    shortcut(
                                      Icons.confirmation_number_outlined,
                                      l.subsTab,
                                      () => _navigate(1),
                                    ),
                                  shortcut(
                                    Icons.route_outlined,
                                    l.routingSettings,
                                    () => _navigate(2, 'routing'),
                                  ),
                                  if (selectable)
                                    shortcut(
                                      Icons.alt_route_rounded,
                                      l.selTitle,
                                      () => openSelectors(context),
                                    ),
                                  shortcut(
                                    Icons.dns_outlined,
                                    l.dnsSettings,
                                    () => _navigate(2, 'dns'),
                                  ),
                                  shortcut(
                                    Icons.speed_outlined,
                                    l.pingSettings,
                                    () => _navigate(2, 'ping'),
                                  ),
                                  if (support != null && support != account)
                                    shortcut(
                                      Icons.chat_bubble_outline_rounded,
                                      l.supportAction,
                                      () => openProviderLink(context, support),
                                      external: true,
                                    ),
                                  if (compact)
                                    shortcut(
                                      Icons.settings_outlined,
                                      l.settingsTab,
                                      () => _navigate(2),
                                    ),
                                  const SizedBox(height: 20),
                                ],
                              ),
                              if (account != null)
                                Column(
                                  children: [
                                    const Divider(height: 24),
                                    shortcut(
                                      Icons.person_outline_rounded,
                                      l.accountLink,
                                      () => openProviderLink(context, account),
                                      external: true,
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        body: wide
            ? Row(
                children: [
                  SizedBox(
                    width: MediaQuery.textScalerOf(context)
                        .scale(104)
                        .clamp(104, 170),
                    child: Column(
                      children: [
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.only(top: 8),
                            children: [
                              for (var i = 0; i < destinations.length; i++)
                                item(i),
                            ],
                          ),
                        ),
                        if (index != 0 &&
                            MediaQuery.sizeOf(context).height > 460)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(6, 8, 6, 16),
                            child: Text(
                              ref.watch(displayVersionProvider),
                              semanticsLabel: l.versionLabel(
                                ref.watch(displayVersionProvider),
                              ),
                              style: Theme.of(context).textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: content),
                ],
              )
            : content,
        bottomNavigationBar:
            wide ||
                focus ||
                (floating && MediaQuery.viewInsetsOf(context).bottom > 0)
            ? null
            : floating
            ? FloatingNavigation(
                destinations: destinations,
                selected: index,
                onSelected: _navigate,
              )
            : Material(
                color: colors.surface,
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Divider(),
                      Row(
                        children: [
                          for (var i = 0; i < destinations.length; i++)
                            Expanded(child: item(i)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
