import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/vpn/session_engine.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/failure_text.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/server_name.dart';
import 'package:pvpnass/features/subscriptions/subscription_summary.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_card.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';

class ConnectionCard extends ConsumerWidget {
  const ConnectionCard({
    required this.node,
    required this.actions,
    this.subscription,
    this.delay,
    this.balanced = false,
    super.key,
  });
  final Widget actions;
  final SubscriptionRow? subscription;
  final int? delay;
  final bool balanced;
  final ServerNodeRow? node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(vpnEngineProvider);
    // Секундные обновления скорости нужны только строке статистики.
    ref.watch(sessionProvider.select((s) => (s.value?.phase, s.value?.error)));
    final session = engine.current;
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final phase = session.phase;
    final mode = engine is SessionEngine
        ? engine.sessionMode ?? ref.watch(optionProvider('vpn.mode')).value
        : null;
    final modeLabel = switch (mode) {
      'android' => l.androidMode,
      'tun' => l.tunMode,
      'ports' => l.portsMode,
      _ => l.systemProxyMode,
    };
    final fromJson = engine is SessionEngine && node != null
        ? engine.profileRules ??
              ((node!.providerJson != null ||
                      node!.rawSource.trimLeft().startsWith('{')) &&
                  ref.watch(optionProvider('vpn.useProfileRules')).value !=
                      'off')
        : null;
    final running = phase == VpnPhase.connected || phase == VpnPhase.connecting;
    final label = switch (phase) {
      VpnPhase.disconnected => l.statusOff,
      VpnPhase.connecting => l.statusBusy,
      VpnPhase.connected => l.statusOn,
      VpnPhase.disconnecting => l.statusStopping,
      VpnPhase.error => switch (session.error) {
        VpnError.connectionFailed when mode == 'android' => l.androidFailure,
        VpnError.permissionDenied => l.androidDenied,
        VpnError.appMissing => l.androidMissing,
        VpnError.helperUnavailable => l.helperUnavailable,
        VpnError.helperOutdated => l.helperOutdated,
        VpnError.coreUnavailable => l.coreUnavailable,
        VpnError.portUnavailable => l.portUnavailable,
        VpnError.cleanupFailed => l.cleanupFailed,
        VpnError.unsupportedProfile => l.tunProfileUnsupported,
        VpnError.sampleNode => l.sampleOffline,
        VpnError.connectionLost => l.statusLost,
        _ => l.statusFailed,
      },
    };
    void toggle() {
      if (running) {
        engine.disconnect();
        return;
      }
      final row = node;
      if (row == null) return;
      final model = NodeRows.toNode(row);
      if (model == null || !model.isSupported) {
        final hint = model is LinkNode
            ? nodeIssueText(l, model.issues.firstWhere((i) => i.blocking))
            : l.unsupportedServer;
        notice(context, hint, kind: NoticeKind.error);
        return;
      }
      engine.connect(row.id);
    }

    final sub = subscription;
    final compact = MediaQuery.sizeOf(context).width < 900;
    final connected = phase == VpnPhase.connected;
    final controls = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (engine is! SessionEngine)
          Text(
            l.demoHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelLarge,
          )
        else
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: PvSpace.sm,
            runSpacing: PvSpace.xs,
            children: [
              Icon(
                mode == 'tun' || mode == 'android'
                    ? Icons.shield_outlined
                    : Icons.lan_outlined,
                size: 18,
                color: theme.colorScheme.secondary,
              ),
              Text(
                modeLabel,
                style: theme.textTheme.labelLarge?.copyWith(fontSize: 13),
              ),
              if (fromJson != null) ...[
                if (!compact) Text('·', style: theme.textTheme.bodySmall),
                Text(
                  fromJson ? l.routeProfile : l.routeApp,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ],
          ),
        SizedBox(height: compact ? 19 : 30),
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                theme.colorScheme.primary.withValues(alpha: .21),
                theme.colorScheme.primary.withValues(alpha: 0),
              ],
            ),
            border: Border.all(
              color: theme.colorScheme.secondary.withValues(
                alpha: node == null ? .04 : .15,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: PowerEffect(
              phase: phase,
              label: running ? l.disconnectAction : l.connectAction,
              onPressed:
                  phase == VpnPhase.disconnecting || (!running && node == null)
                  ? null
                  : toggle,
            ),
          ),
        ),
        SizedBox(height: compact ? 12 : 18),
        Semantics(
          liveRegion: true,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: phase == VpnPhase.error
                ? theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.error,
                  )
                : theme.textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: PvSpace.sm),
        if (node case final row?)
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 7,
            runSpacing: 4,
            children: [
              DefaultTextStyle.merge(
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
                child: ServerName(row.name),
              ),
              Text('·', style: theme.textTheme.bodySmall),
              Text(
                [
                  if (balanced)
                    l.balancedProfile
                  else ...[
                    row.protocol.toUpperCase(),
                    if (row.network != row.protocol) ?row.network,
                  ],
                  if (delay case final ms?) l.delayValue(ms),
                ].join(' · '),
                style: theme.textTheme.bodyMedium,
              ),
            ],
          )
        else
          Text(l.chooseServer),
        if (sub == null) actions,
      ],
    );
    final summary = connected || sub != null
        ? Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(PvRadii.md),
              border: Border.all(color: theme.colorScheme.outlineVariant),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  theme.colorScheme.secondary.withValues(alpha: .062),
                  theme.scaffoldBackgroundColor.withValues(alpha: .44),
                ],
              ),
            ),
            child: Column(
              children: [
                if (sub != null)
                  SubscriptionSummary(sub, home: true, actions: actions),
                if (sub != null && connected) const Divider(height: 22),
                if (connected)
                  Consumer(
                    builder: (context, ref, _) {
                      final session =
                          ref.watch(sessionProvider).value ?? engine.current;
                      return Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 22,
                        runSpacing: 10,
                        children: [
                          for (final (icon, title, value) in [
                            (
                              Icons.timer_outlined,
                              l.sessionTime,
                              _elapsed(session.seconds),
                            ),
                            (
                              Icons.south_rounded,
                              l.rateDown,
                              [session.downloadKiB, l.speedUnit].join(' '),
                            ),
                            (
                              Icons.north_rounded,
                              l.rateUp,
                              [session.uploadKiB, l.speedUnit].join(' '),
                            ),
                          ])
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      icon,
                                      size: 15,
                                      color: theme.colorScheme.secondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        title,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  value,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                        ],
                      );
                    },
                  ),
              ],
            ),
          )
        : null;
    final horizontal =
        compact &&
        MediaQuery.sizeOf(context).width >= 680 &&
        MediaQuery.textScalerOf(context).scale(14) <= 18;
    return GlassCard(
      padding: EdgeInsets.all(compact ? 15 : 22),
      child: summary == null
          ? controls
          : horizontal
          ? Row(
              children: [
                Expanded(child: controls),
                const SizedBox(width: 16),
                Expanded(child: summary),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                controls,
                SizedBox(height: compact ? 16 : 22),
                summary,
              ],
            ),
    );
  }

  static String _elapsed(int seconds) => [
    seconds ~/ 3600,
    seconds ~/ 60 % 60,
    seconds % 60,
  ].map((v) => v.toString().padLeft(2, '0')).join(':');
}
