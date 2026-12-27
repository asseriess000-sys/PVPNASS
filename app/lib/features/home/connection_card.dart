import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/session_engine.dart';
import 'package:pvpnass/data/vpn/windows/windows_vpn_engine.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/failure_text.dart';
import 'package:pvpnass/features/home/active_check_button.dart';
import 'package:pvpnass/features/home/active_outbounds.dart';
import 'package:pvpnass/features/home/android_session_readings.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/latency_indicator.dart';
import 'package:pvpnass/features/home/node_details.dart';
import 'package:pvpnass/features/home/server_name.dart';
import 'package:pvpnass/features/home/vpn_error_text.dart';
import 'package:pvpnass/features/settings/android_background.dart';
import 'package:pvpnass/features/settings/android_vpn_protection.dart';
import 'package:pvpnass/features/settings/proxy_access.dart';
import 'package:pvpnass/features/settings/windows_proxy_access.dart';
import 'package:pvpnass/features/subscriptions/subscription_summary.dart';
import 'package:pvpnass/features/subscriptions/subscriptions_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/seasonal/seasonal_sky.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';

part 'aura_connection.dart';

class ConnectionCard extends ConsumerWidget {
  const ConnectionCard({
    required this.node,
    required this.actions,
    this.quickBar,
    this.homeList = false,
    this.hasPendingAction = false,
    this.subscription,
    this.openServers,
    this.pingCurrent,
    this.testingCurrent = false,
    this.delay,
    this.balanced = false,
    this.waitingForReply = false,
    this.tryBalanced,
    super.key,
  });
  final Widget actions;
  final Widget? quickBar;
  final bool homeList;
  final bool hasPendingAction;
  final VoidCallback? openServers;
  final VoidCallback? pingCurrent;
  final bool testingCurrent;
  final SubscriptionRow? subscription;
  final int? delay;
  final bool balanced;
  final bool waitingForReply;
  final VoidCallback? tryBalanced;
  final ServerNodeRow? node;

  // На широком экране список уже виден. Вместо неактивной строки
  // открываем действия именно этого профиля.
  Future<void> inspect(
    BuildContext context,
    WidgetRef ref,
    ServerNodeRow row,
  ) async {
    final session = ref.read(vpnEngineProvider).current;
    await showNodeActions(
      context,
      row,
      active:
          session.nodeId == row.id &&
          session.phase != VpnPhase.disconnected &&
          session.phase != VpnPhase.error,
      canPing: pingCurrent != null && !testingCurrent,
      testing: testingCurrent,
      estimated: isEstimatedSample(ref, row),
      overview: true,
      onAction: (action) {
        if (action == NodeAction.ping) {
          pingCurrent?.call();
        } else {
          unawaited(runNodeAction(context, ref, row, action));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(vpnEngineProvider);
    // Секундные обновления скорости нужны только строке статистики.
    ref.watch(
      sessionProvider.select(
        (s) => (s.value?.phase, s.value?.error, s.value?.alwaysOn),
      ),
    );
    final session = engine.current;
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final phase = session.phase;
    final winPorts =
        engine is WindowsVpnEngine &&
        (phase == VpnPhase.connected || phase == VpnPhase.disconnecting
            ? engine.sessionMode == 'ports'
            : ref.watch(optionProvider('vpn.mode')).value == 'ports');
    final proxyOnly =
        winPorts ||
        engine is AndroidVpnEngine &&
            (phase == VpnPhase.connected || phase == VpnPhase.disconnecting
                ? engine.sessionMode == 'proxyOnly'
                : ref.watch(optionProvider(AndroidProxy.modeKey)).value ==
                      'proxy');
    final combined =
        engine is AndroidVpnEngine &&
        !proxyOnly &&
        (phase == VpnPhase.connected
            ? engine.hasLocalProxy
            : ref.watch(optionProvider(AndroidProxy.modeKey)).value ==
                  AndroidProxy.combined);
    final mode = winPorts
        ? 'ports'
        : proxyOnly
        ? 'proxyOnly'
        : engine is SessionEngine
        ? engine.sessionMode ?? ref.watch(optionProvider('vpn.mode')).value
        : null;
    final running = phase == VpnPhase.connected || phase == VpnPhase.connecting;
    final managed =
        running &&
        !proxyOnly &&
        engine is AndroidVpnEngine &&
        (ref.watch(systemManagedVpnProvider).value ?? session.alwaysOn);
    // После выбора другого сервера служба ещё хранит ошибку предыдущего.
    // Нельзя предлагать редактирование нового профиля из-за старой ошибки.
    final previousProfile =
        engine is AndroidVpnEngine &&
        phase == VpnPhase.error &&
        session.error == VpnError.unsupportedProfile &&
        session.nodeId != null &&
        node != null &&
        session.nodeId != node!.id;
    final label = previousProfile
        ? l.androidPreviousUnsupported
        : connectionStatusText(
            l,
            session,
            proxyOnly: proxyOnly,
            waiting: waitingForReply,
            mode: mode,
          );
    // На Linux после потери помощника старого канала управления уже нет.
    // Повторная попытка запуска заново проверит отсутствие конфликтов.
    final incompleteStop =
        phase == VpnPhase.error &&
        session.error == VpnError.cleanupFailed &&
        mode != 'linux';
    final resetAndroid = incompleteStop && engine is AndroidVpnEngine;
    void toggle() {
      // Пока на экране старый кадр, повторное касание не должно ни
      // отменять только что начатый запуск, ни стартовать после остановки.
      if (engine.current.phase != phase ||
          engine.current.nodeId != session.nodeId ||
          engine.current.error != session.error) {
        return;
      }
      if (resetAndroid) {
        unawaited(openAndroidAppDetails(context));
        return;
      }
      if (managed) {
        unawaited(openManagedVpnSettings(context));
        return;
      }
      if (running || incompleteStop) {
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
      if (engine is AndroidVpnEngine) {
        engine.connectSelected(row);
      } else {
        engine.connect(row.id);
      }
    }

    final repair =
        session.error == VpnError.unsupportedProfile &&
        node != null &&
        !previousProfile;
    final recovery = MotionSize(
      duration: const Duration(milliseconds: 170),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          if (phase == VpnPhase.error && (node != null || incompleteStop))
            FilledButton.tonalIcon(
              key: const Key('connection-retry'),
              onPressed: repair
                  ? () => runNodeAction(context, ref, node!, NodeAction.edit)
                  : toggle,
              icon: Icon(
                resetAndroid
                    ? Icons.open_in_new_rounded
                    : repair
                    ? Icons.edit_outlined
                    : Icons.refresh_rounded,
                size: 20,
              ),
              label: Text(
                repair || resetAndroid ? l.connectionFix : l.connectionRetry,
              ),
            ),
          if (tryBalanced != null)
            TextButton.icon(
              key: const Key('try-balanced-profile'),
              onPressed: tryBalanced,
              icon: const Icon(Icons.swap_horiz_rounded, size: 20),
              label: Text(l.tryBalanced, textAlign: TextAlign.center),
            ),
        ],
      ),
    );
    final powerAction = phase == VpnPhase.disconnecting
        ? null
        : !running && !incompleteStop && node == null
        ? openServers
        : toggle;
    final powerLabel = managed
        ? l.sysVpn
        : resetAndroid
        ? l.connectionFix
        : incompleteStop
        ? l.disconnectAction
        : proxyOnly && (running || node != null)
        ? (running ? l.proxyStop : l.proxyStart)
        : running
        ? l.disconnectAction
        : node == null && openServers != null
        ? l.chooseServer
        : l.connectAction;
    final sub = subscription;
    final compact = MediaQuery.sizeOf(context).width < 900;
    final connected = phase == VpnPhase.connected;
    final warning =
        phase == VpnPhase.error ||
        waitingForReply ||
        (phase == VpnPhase.connecting &&
            engine is AndroidVpnEngine &&
            session.error != null);
    final colors = theme.colorScheme;
    final small = compact && MediaQuery.sizeOf(context).height < 760;
    final signal = theme.brightness == Brightness.dark
        ? PvColors.signal
        : PvLightColors.signal;
    final condensed =
        homeOption(ref, 'ui.compactPower', node?.subscriptionId ?? sub?.id) ==
        'on';
    final style = ref.watch(studioProvider);
    final size = condensed
        ? 78.0
        : compact
        ? (small ? 116.0 : 156.0)
        : 158.0;
    if (homeList ||
        ref.watch(auraProvider) && (!compact || openServers != null)) {
      return _AuraConnection(
        card: this,
        managed: managed,
        proxyOnly: proxyOnly,
        phase: phase,
        label: label,
        powerLabel: powerLabel,
        recovery: recovery,
        toggle: powerAction,
      );
    }
    final controls = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (engine is! SessionEngine) ...[
          Text(
            l.demoHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
        ],
        const FittedBox(fit: BoxFit.scaleDown, child: _SessionClock()),
        SizedBox(height: compact ? 12 : 16),
        SizedBox.square(
          dimension: size * buttonSize(style),
          child: FittedBox(
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: (connected ? signal : colors.secondary).withValues(
                    alpha: .18,
                  ),
                ),
              ),
              child: SeasonPower(
                style: style,
                phase: phase,
                child: PowerEffect(
                  phase: phase,
                  label: powerLabel,
                  onPressed: powerAction,
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: compact ? 5 : 15),
        Semantics(
          liveRegion: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (connected) ...[
                Icon(
                  waitingForReply ? Icons.info_outline : Icons.circle,
                  size: waitingForReply ? 17 : 12,
                  color: waitingForReply ? colors.error : signal,
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: warning
                      ? theme.textTheme.titleMedium?.copyWith(
                          color: colors.error,
                        )
                      : theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: compact ? 25 : 29,
                        ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: compact ? 4 : 10),
        if (managed)
          Text(
            l.alwaysOpen,
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        if (connected) const _LiveMemory(),
        if (connected &&
            ref.watch(optionProvider('ui.showSpeed')).value != 'off')
          _LiveRates(compact: compact),
        if (connected) const ActiveOutbounds(),
        if (connected) ActiveCheckButton(node),
        if (winPorts && connected)
          const WindowsProxyAccess()
        else if ((proxyOnly || combined) && connected)
          const ProxyAccessButton()
        else
          recovery,
        if (sub == null) actions,
      ],
    );
    final selector = _CurrentServer(
      row: node,
      open:
          openServers ??
          (node == null ? null : () => inspect(context, ref, node!)),
      delay: delay,
      ping: pingCurrent,
      testing: testingCurrent,
      balanced: balanced,
    );
    final summary = sub == null
        ? const SizedBox.shrink()
        : Container(
            constraints: const BoxConstraints(maxWidth: 510),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 12 : 16,
              vertical: compact ? 8 : 14,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: colors.secondary.withValues(alpha: .32),
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.secondary.withValues(alpha: .17),
                  colors.onSurface.withValues(alpha: .045),
                  colors.primary.withValues(alpha: .21),
                ],
              ),
            ),
            child: SubscriptionSummary(sub, home: true, actions: actions),
          );
    if (compact &&
        MediaQuery.sizeOf(context).width >= 680 &&
        MediaQuery.textScalerOf(context).scale(14) <= 18) {
      return Row(
        children: [
          Expanded(child: controls),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                selector,
                if (sub != null) ...[const SizedBox(height: 12), summary],
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        controls,
        const SizedBox(height: 12),
        selector,
        if (sub != null) ...[const SizedBox(height: 12), summary],
      ],
    );
  }
}

class _LiveRates extends ConsumerStatefulWidget {
  const _LiveRates({required this.compact});
  final bool compact;
  @override
  ConsumerState<_LiveRates> createState() => _LiveRatesState();
}

// Riverpod не экспортирует тип фабрики параметризованного провайдера.
// ignore: specify_nonobvious_property_types
final _coreMemory = StreamProvider.autoDispose.family<int?, int>(
  (ref, node) => sessionReadings<int>(
    ref,
    node,
    period: 5,
    load: () async {
      final values = await AndroidVpnEngine.channel
          .invokeMapMethod<String, int>('coreStats', node);
      return values?['memoryMiB'];
    },
  ),
);

class _LiveMemory extends StatelessWidget {
  const _LiveMemory();

  @override
  Widget build(BuildContext context) => AndroidSessionReading(
    setting: 'ui.memory',
    builder: (context, ref, node) {
      final memory = ref.watch(_coreMemory(node)).value;
      if (memory == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(
          AppLocalizations.of(context).tunnelMemoryValue(memory),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    },
  );
}

class _LiveRatesState extends ConsumerState<_LiveRates> {
  final history = <VpnSession>[];
  String? _locale;
  late NumberFormat _format;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final compact = widget.compact;
    // На телефоне нет графика. Таймер соединения обновляется отдельно,
    // поэтому не строим заново обе скорости при каждом тике секундомера.
    if (TickerMode.valuesOf(context).enabled) {
      if (compact) {
        ref.watch(
          sessionProvider.select(
            (v) => (v.value?.downloadKiB, v.value?.uploadKiB),
          ),
        );
      } else {
        ref.watch(sessionProvider);
        ref.listen(sessionProvider, (_, next) {
          if (next.value case final sample?) {
            history.add(sample);
            if (history.length > 28) history.removeAt(0);
          }
        });
      }
    }
    final s =
        ref.read(sessionProvider).value ?? ref.read(vpnEngineProvider).current;
    if (_locale != l.localeName) {
      _locale = l.localeName;
      _format = NumberFormat('0.0', l.localeName);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 4),
        SizedBox(height: compact ? 5 : 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: compact ? 18 : 36,
          children: [
            for (final down in [true, false])
              Builder(
                builder: (context) {
                  final tint = down
                      ? (theme.brightness == Brightness.dark
                            ? PvColors.signal
                            : PvLightColors.signal)
                      : theme.colorScheme.secondary;
                  int rate(VpnSession entry) =>
                      down ? entry.downloadKiB : entry.uploadKiB;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            down ? Icons.south_rounded : Icons.north_rounded,
                            size: 17,
                            color: tint,
                            semanticLabel: down ? l.rateDown : l.rateUp,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              [
                                _format.format(rate(s) * .008192),
                                l.mbps,
                              ].join(' '),
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontSize: compact ? 13 : 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (!compact)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: CustomPaint(
                            size: const Size(124, 30),
                            painter: _RateChart(
                              history.map(rate).toList(),
                              tint,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _SessionClock extends ConsumerWidget {
  const _SessionClock({this.size = 32});

  final double size;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.read(vpnEngineProvider).current;
    final (phase, elapsed) = TickerMode.valuesOf(context).enabled
        ? ref.watch(
            sessionProvider.select((v) => (v.value?.phase, v.value?.seconds)),
          )
        : (current.phase, current.seconds);
    final seconds = (phase ?? current.phase) == VpnPhase.connected
        ? elapsed ?? current.seconds
        : 0;
    final value = sessionElapsed(seconds);
    return Text(
      value,
      semanticsLabel: [
        AppLocalizations.of(context).sessionTime,
        value,
      ].join(' '),
      style: clockStyle(
        ref.watch(studioProvider),
        Theme.of(context).textTheme.headlineMedium!,
        size,
      ),
    );
  }
}

class _RateChart extends CustomPainter {
  const _RateChart(this.data, this.color);
  final List<int> data;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    final peak = data.fold(1, (a, b) => a > b ? a : b);
    final path = Path();
    for (final (i, n) in data.indexed) {
      final x = i * size.width / (data.length - 1);
      final y = size.height * (1 - n / peak);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        final dx = size.width / (data.length - 1);
        final mid = x - dx / 2;
        path.cubicTo(mid, size.height * (1 - data[i - 1] / peak), mid, y, x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 1.6,
    );
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .26), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_RateChart old) =>
      old.color != color || !listEquals(old.data, data);
}

class _CurrentServer extends ConsumerWidget {
  const _CurrentServer({
    required this.row,
    required this.open,
    required this.delay,
    required this.ping,
    required this.testing,
    required this.balanced,
  });
  final ServerNodeRow? row;
  final VoidCallback? open;
  final VoidCallback? ping;
  final bool testing;
  final int? delay;
  final bool balanced;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = row;
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final radius = BorderRadius.circular(20);
    final compact = MediaQuery.sizeOf(context).width < 380;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 510),
      child: Frost(
        radius: 20,
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                key: const Key('server-picker'),
                onTap: open,
                borderRadius: radius,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
                  child: Row(
                    children: [
                      if (current != null &&
                          ServerName.singleFlag(current.name) != null)
                        ServerFlag(ServerName.singleFlag(current.name)!)
                      else
                        Icon(Icons.public_rounded, color: c.secondary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (current == null)
                              Text(l.chooseServer)
                            else ...[
                              DefaultTextStyle(
                                style: theme.textTheme.titleSmall!,
                                child: ServerName(
                                  current.name,
                                  maxLines: 2,
                                  separateFlag: true,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                profileCaption(current, l, balanced: balanced),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (open != null)
                        const Icon(Icons.chevron_right_rounded, size: 19),
                    ],
                  ),
                ),
              ),
            ),
            if (current != null) ...[
              if (!testing && delay == null && current.lastDelayAt == null)
                IconButton(
                  key: const Key('ping-current'),
                  onPressed: ping,
                  icon: Icon(Icons.bolt_rounded, semanticLabel: l.quickPing),
                )
              else
                TextButton(
                  key: const Key('ping-current'),
                  onPressed: ping,
                  style: compact
                      ? TextButton.styleFrom(
                          minimumSize: const Size.square(48),
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                        )
                      : null,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: compact ? 48 : 100),
                    child: LatencyIndicator(
                      delay,
                      lastDelayAt: current.lastDelayAt,
                      estimated: isEstimatedSample(ref, current),
                      subscriptionId: current.subscriptionId,
                      testing: testing,
                      longPress: true,
                      label: l.pingNode(current.name),
                    ),
                  ),
                ),
              IconButton(
                key: const Key('favorite-current'),
                icon: Icon(
                  current.isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: current.isFavorite ? c.secondary : c.onSurfaceVariant,
                  semanticLabel: l.favoriteAction,
                ),
                isSelected: current.isFavorite,
                onPressed: () => toggleFavorite(context, ref, current),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
