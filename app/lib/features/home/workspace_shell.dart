import 'dart:async';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app_updates.dart';
import 'package:pvpnass/app/desktop_shell.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/import/import_link_gate.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/floating_navigation.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/sticker_inbox.dart';
import 'package:pvpnass/features/import/import_dialog.dart';
import 'package:pvpnass/features/settings/about_panel.dart';
import 'package:pvpnass/features/settings/app_commands.dart';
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
    required this.unlocked,
    required this.onImport,
    required this.onServers,
    required this.onHome,
    super.key,
  });
  final bool unlocked;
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
    if (!widget.unlocked && tab != 0) return;
    if (tab == 0) widget.onHome();
    setState(() {
      index = tab;
      _section = section;
      _pages.clear();
    });
  }

  @override
  void didUpdateWidget(WorkspaceShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.unlocked && !widget.unlocked) {
      index = 0;
      _drawerVisible = false;
      _updateRequested = false;
      _section = null;
      _pages.clear();
    }
  }

  bool _subscriptionDialog = false;
  Future<void> _subscription({required bool removing}) async {
    if (_subscriptionDialog || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final sources = ref.read(subscriptionsProvider).value;
    if (sources == null || sources.isEmpty) {
      if (!removing && widget.unlocked) widget.onImport();
      return;
    }
    _subscriptionDialog = true;
    try {
      final id = ref.read(selectedServerProvider).value;
      final selected = ref
          .read(serverListProvider)
          .value
          ?.where((r) => r.id == id)
          .firstOrNull
          ?.subscriptionId;
      final removed = await showSubscriptionAction(
        context,
        sources,
        removing: removing,
        selected: selected,
      );
      if (mounted && removed) {
        _navigate(0);
        notice(
          context,
          AppLocalizations.of(context).forgetDone,
          kind: NoticeKind.success,
        );
      }
    } finally {
      _subscriptionDialog = false;
    }
  }

  final Key _contentKey = GlobalKey();
  StreamSubscription<Uri>? links;
  Future<void> queue = Future<void>.value();
  static const _shortcuts = MethodChannel('pvpnass/shortcuts');
  StickerInbox? _stickers;

  bool _updateRequested = false;

  Future<void> _openShortcut() async {
    try {
      final dest = await _shortcuts.invokeMethod<String>('take');
      if (!mounted || dest == null) return;
      await ref.read(serverListProvider.future);
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!widget.unlocked) return;
        if (dest == 'updates') {
          // Из уведомления берём только назначение. Версию, файл и сумму
          // заново проверяем через GitHub до показа кнопки обновления.
          _navigate(1, 'updates');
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(showReleaseRecovery(context));
    });
    if (Platform.isAndroid) {
      _shortcuts.setMethodCallHandler((_) => _openShortcut());
      _stickers = StickerInbox(
        context: context,
        enqueue: (task) => queue = queue.then((_) => task()),
        unlocked: () => widget.unlocked,
        load: () async {
          await (
            ref.read(serverListProvider.future),
            ref.read(subscriptionsProvider.future),
          ).wait;
        },
      )..open();
      unawaited(_openShortcut());
    }
    if (Platform.isAndroid || ref.read(desktopProvider) != null) {
      WidgetsBinding.instance.addObserver(this);
      final imports = ImportLinkGate();
      links = AppLinks().uriLinkStream.listen((uri) {
        final action = AppCommand.parse(uri);
        if (action == null) return;
        final release = action == AppCommand.add
            ? imports.reserve(uri.toString())
            : null;
        if (action == AppCommand.add && release == null) return;
        queue = queue
            .then((_) async {
              if (!mounted) return;
              ref.read(desktopProvider)?.show();
              // При холодном запуске ссылка может прийти до загрузки подписок.
              if (!widget.unlocked) {
                await (
                  ref.read(serverListProvider.future),
                  ref.read(subscriptionsProvider.future),
                ).wait;
                await WidgetsBinding.instance.endOfFrame;
                if (!mounted) return;
              }
              if (action != AppCommand.add) {
                if (!widget.unlocked) return;
                if (action == AppCommand.route) {
                  await openRoutingImport(context, initial: uri.toString());
                  return;
                }
                await confirmCommand(context, ref, action);
                return;
              }
              await showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => ImportDialog(
                  initial: uri.toString(),
                  subscriptionOnly: !widget.unlocked,
                ),
              );
            })
            .whenComplete(() => release?.call())
            .catchError((Object _) {
              if (mounted) {
                notice(
                  context,
                  AppLocalizations.of(context).invalidSetting,
                  kind: NoticeKind.error,
                );
              }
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
    if (Platform.isAndroid) {
      _shortcuts.setMethodCallHandler(null);
      _stickers?.close();
    }
    unawaited(links?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(updateProvider, (_, next) {
      if (!_updateRequested || next.status == UpdateStatus.checking) return;
      _updateRequested = false;
      if (_section == 'updates' && next.asset != null) {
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
    final savedId = ref.watch(selectedServerProvider).value;
    final sources = ref.watch(subscriptionsProvider).value;
    final servers = ref.watch(serverListProvider);
    final rows = servers.value;
    final saved = savedId == null
        ? null
        : rows?.where((r) => r.id == savedId).firstOrNull;
    final provider = savedId == null && sources?.length == 1
        ? sources!.single
        : sources?.where((v) => v.id == saved?.subscriptionId).firstOrNull;
    if (desktop != null) {
      final engine = ref.watch(vpnEngineProvider);
      final phase =
          ref.watch(sessionProvider.select((s) => s.value?.phase)) ??
          engine.current.phase;
      final active =
          phase == VpnPhase.connected || phase == VpnPhase.connecting;
      final id = active || phase == VpnPhase.disconnecting
          ? engine.current.nodeId
          : savedId;
      final current = id == savedId
          ? saved
          : rows?.where((r) => r.id == id).firstOrNull;
      final selected = current?.id;
      final sub = id == savedId
          ? provider
          : id == null && sources?.length == 1
          ? sources!.single
          : sources?.where((s) => s.id == current?.subscriptionId).firstOrNull;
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
            desktop.show();
            unawaited(_subscription(removing: false));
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
    final destinations = [
      (Icons.home_outlined, l.homeTab),
      (Icons.settings_outlined, l.settingsTab),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final aura = ref.watch(auraProvider);
    final welcome = !widget.unlocked;
    final compact = welcome || (aura && widget.onServers != null);
    final focus = compact || (!wide && index == 1 && _section != null);
    final direct = switch (_section) {
      'routing' => l.routingSettings,
      'dns' => l.dnsSettings,
      'ping' => l.pingSettings,
      'about' => l.aboutApp,
      'updates' => l.appUpdates,
      _ => null,
    };
    final floating =
        !wide && Theme.of(context).platform == TargetPlatform.android;
    final view = switch (index) {
      1 => SettingsView(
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
    final account = providerLink(provider?.webPageUrl);
    final support = providerLink(provider?.supportUrl);
    final androidMenu = Theme.of(context).platform == TargetPlatform.android;
    Widget settingsShortcut() =>
        shortcut(Icons.settings_outlined, l.settingsTab, () => _navigate(1));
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
        endDrawer: welcome
            ? null
            : Drawer(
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
                              constraints: BoxConstraints(
                                minHeight: box.maxHeight,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  10,
                                  14,
                                  14,
                                ),
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            left: 8,
                                          ),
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
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  child: Text(
                                                    l.appTitle,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleMedium
                                                        ?.copyWith(
                                                          letterSpacing: .75,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                              IconButton.outlined(
                                                tooltip:
                                                    MaterialLocalizations.of(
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
                                        shortcut(
                                          Icons.add_link_rounded,
                                          l.subAdd,
                                          widget.onImport,
                                        ),
                                        if (sources?.isNotEmpty ?? false)
                                          shortcut(
                                            Icons.manage_accounts_outlined,
                                            l.subDetails,
                                            () =>
                                                _subscription(removing: false),
                                          ),
                                        if (compact) ...[
                                          shortcut(
                                            Icons.route_outlined,
                                            l.routingSettings,
                                            () => _navigate(1, 'routing'),
                                          ),
                                          shortcut(
                                            Icons.dns_outlined,
                                            l.dnsSettings,
                                            () => _navigate(1, 'dns'),
                                          ),
                                          shortcut(
                                            Icons.speed_outlined,
                                            l.pingSettings,
                                            () => _navigate(1, 'ping'),
                                          ),
                                        ],
                                        // Адрес из панели не должен сдвигать
                                        // привычную кнопку настроек на телефоне.
                                        if (compact && androidMenu)
                                          settingsShortcut(),
                                        if (provider != null &&
                                            support != null &&
                                            support != account)
                                          shortcut(
                                            Icons.chat_bubble_outline_rounded,
                                            l.supportAction,
                                            () => confirmProviderLink(
                                              context,
                                              provider,
                                              support,
                                            ),
                                            external: true,
                                          ),
                                        if (compact && !androidMenu)
                                          settingsShortcut(),
                                        const SizedBox(height: 20),
                                      ],
                                    ),
                                    if (account != null ||
                                        (sources?.isNotEmpty ?? false))
                                      Column(
                                        children: [
                                          const Divider(height: 24),
                                          if (provider != null &&
                                              account != null)
                                            shortcut(
                                              Icons.person_outline_rounded,
                                              l.accountLink,
                                              () => confirmProviderLink(
                                                context,
                                                provider,
                                                account,
                                                account: true,
                                              ),
                                              external: true,
                                            ),
                                          if (sources?.isNotEmpty ?? false)
                                            ListTile(
                                              key: const Key(
                                                'remove-subscription',
                                              ),
                                              minTileHeight: 60,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                  ),
                                              horizontalTitleGap: 14,
                                              textColor:
                                                  Theme.of(context)
                                                          .brightness ==
                                                      Brightness.dark
                                                  ? const Color(0xffff8993)
                                                  : const Color(0xffaf2333),
                                              iconColor:
                                                  Theme.of(context)
                                                          .brightness ==
                                                      Brightness.dark
                                                  ? const Color(0xffff8993)
                                                  : const Color(0xffaf2333),
                                              leading: const Icon(
                                                Icons.delete_outline_rounded,
                                              ),
                                              title: Text(l.forgetSub),
                                              onTap: () {
                                                Navigator.pop(context);
                                                unawaited(
                                                  _subscription(removing: true),
                                                );
                                              },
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
        body: wide && !welcome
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
