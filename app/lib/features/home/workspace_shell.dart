import 'dart:async';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/desktop_shell.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/floating_navigation.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/import/import_dialog.dart';
import 'package:pvpnass/features/settings/settings_view.dart';
import 'package:pvpnass/features/subscriptions/subscription_summary.dart';
import 'package:pvpnass/features/subscriptions/subscriptions_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

class WorkspaceShell extends ConsumerStatefulWidget {
  const WorkspaceShell({required this.home, required this.onImport, super.key});
  final Widget home;
  final VoidCallback onImport;
  @override
  ConsumerState<WorkspaceShell> createState() => _WorkspaceShellState();
}

class _WorkspaceShellState extends ConsumerState<WorkspaceShell>
    with WidgetsBindingObserver {
  int index = 0;
  final Key _contentKey = GlobalKey();
  StreamSubscription<Uri>? links;
  Future<void> queue = Future<void>.value();
  @override
  void initState() {
    super.initState();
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
    unawaited(links?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
        ..subscriptionAction(
          l,
          sub == null ? null : TrafficUsage.of(context, sub).label,
        )
        ..onSubscriptions = () {
          if (mounted) {
            setState(() => index = 1);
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
            desktop.show();
          }
        };
    }
    final destinations = [
      (Icons.home_outlined, l.homeTab),
      (Icons.confirmation_number_outlined, l.subsTab),
      (Icons.settings_outlined, l.settingsTab),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final floating =
        !wide && Theme.of(context).platform == TargetPlatform.android;
    final view = switch (index) {
      1 => SubscriptionsView(onImport: widget.onImport),
      2 => const SettingsView(),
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
            onTap: () => setState(() => index = i),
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
          SafeArea(
            bottom: !floating,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: view,
              ),
            ),
          ),
      ],
    );
    return Scaffold(
      extendBody: floating,
      body: wide
          ? Row(
              children: [
                SizedBox(
                  width: MediaQuery.textScalerOf(context)
                      .scale(104)
                      .clamp(104, 170),
                  child: ListView(
                    padding: const EdgeInsets.only(top: 8),
                    children: [
                      for (var i = 0; i < destinations.length; i++) item(i),
                    ],
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ],
            )
          : content,
      bottomNavigationBar:
          wide || (floating && MediaQuery.viewInsetsOf(context).bottom > 0)
          ? null
          : floating
          ? FloatingNavigation(
              destinations: destinations,
              selected: index,
              onSelected: (i) => setState(() => index = i),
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
    );
  }
}
