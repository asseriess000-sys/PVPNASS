import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/vpn/active_check.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/windows/windows_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

class ActiveCheckButton extends ConsumerWidget {
  const ActiveCheckButton(this.row, {super.key});
  final ServerNodeRow? row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final node = row;
    final engine = ref.watch(vpnEngineProvider);
    if (node == null ||
        engine is! AndroidVpnEngine &&
            engine is! WindowsVpnEngine ||
        engine.current.phase != VpnPhase.connected ||
        engine.current.nodeId != node.id ||
        !TickerMode.valuesOf(context).enabled ||
        ModalRoute.isCurrentOf(context) == false) {
      return const SizedBox.shrink();
    }
    final setting = ref.watch(optionProvider('ui.showCheck'));
    if (!setting.hasValue || setting.value == 'off') {
      return const SizedBox.shrink();
    }
    if (node.subscriptionId case final id?) {
      final hidden = ref.watch(
        optionProvider(SubscriptionHeaders.hideCheckKey(id)),
      );
      if (!hidden.hasValue || hidden.hasError || hidden.value == 'on') {
        return const SizedBox.shrink();
      }
    }
    return _ManualCheck(
      node,
      inlineResult: engine is AndroidVpnEngine,
      key: ValueKey(node.id),
    );
  }
}

class _ManualCheck extends ConsumerStatefulWidget {
  const _ManualCheck(this.node, {required this.inlineResult, super.key});
  final ServerNodeRow node;
  final bool inlineResult;
  @override
  ConsumerState<_ManualCheck> createState() => _ManualCheckState();
}

class _ManualCheckState extends ConsumerState<_ManualCheck> {
  ActiveCheck? check;
  int? delay;
  CheckIssue? issue;
  bool expanded = false;
  final GlobalKey _explanation = GlobalKey();
  ({ScrollPosition position, double before, double after})? _scroll;
  ({Size window, TextScaler scaler, double height})? _slot;
  late final AppLifecycleListener life;

  @override
  void initState() {
    super.initState();
    life = AppLifecycleListener(onPause: stop, onHide: stop);
  }

  @override
  void dispose() {
    check?.cancel();
    life.dispose();
    super.dispose();
  }

  void stop() {
    if (!mounted) return;
    check?.cancel();
    setState(() {
      check = null;
      delay = null;
      issue = null;
      expanded = false;
      _scroll = null;
      _slot = null;
    });
  }

  void _restoreScroll() {
    final saved = _scroll;
    _scroll = null;
    if (saved == null) return;
    final position = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    if (position == null ||
        position != saved.position ||
        !position.hasContentDimensions ||
        (position.pixels - saved.after).abs() > 1) {
      return;
    }
    position.jumpTo(
      saved.before.clamp(position.minScrollExtent, position.maxScrollExtent),
    );
  }

  Future<void> _toggleDetails() async {
    setState(() => expanded = !expanded);
    if (!expanded) {
      _restoreScroll();
      return;
    }
    // Увеличенный текст на коротком экране может уходить под нижний край.
    // Прокручиваем только после явного раскрытия, не при ответе службы.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !expanded || ModalRoute.isCurrentOf(context) == false) {
      return;
    }
    final card = _explanation.currentContext;
    final position = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    if (card == null ||
        !card.mounted ||
        position == null ||
        !position.hasContentDimensions) {
      return;
    }
    final before = position.pixels;
    await Scrollable.ensureVisible(
      card,
      alignmentPolicy: (card.size?.height ?? 0) > position.viewportDimension
          ? ScrollPositionAlignmentPolicy.explicit
          : ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
    if (mounted && expanded && position.hasPixels && position.pixels > before) {
      _scroll = (position: position, before: before, after: position.pixels);
    }
  }

  Future<void> start() async {
    if (expanded) _restoreScroll();
    if (check != null) {
      stop();
      return;
    }
    // Надпись в исходной кнопке может занимать две строки. Резервируем
    // её фактическую высоту до ответа и сбрасываем при смене масштаба.
    if (widget.inlineResult && issue == null) {
      _slot = (
        window: MediaQuery.sizeOf(context),
        scaler: MediaQuery.textScalerOf(context),
        height: context.size?.height ?? 48,
      );
    }
    final engine = ref.read(vpnEngineProvider);
    final db = ref.read(appDatabaseProvider);
    final node = widget.node;
    final request = ActiveCheck();
    setState(() {
      check = request;
      delay = null;
      issue = null;
      expanded = false;
    });
    int? ms;
    try {
      final opts = await ProbeSettings.read(
        db,
        subscriptionId: node.subscriptionId,
      );
      if (!mounted || request != check) return;
      ms = await request.run(engine, node.id, opts);
    } on Object {
      ms = null;
    }
    if (!mounted || request != check) return;
    if (engine.current.nodeId != node.id ||
        engine.current.phase != VpnPhase.connected) {
      stop();
      return;
    }
    setState(() {
      delay = ms;
      issue = ms == null ? request.issue : null;
      check = null;
    });
    if (ms == null && !widget.inlineResult) {
      notice(
        context,
        _message(AppLocalizations.of(context), request.issue),
        kind: request.issue == CheckIssue.direct
            ? NoticeKind.info
            : NoticeKind.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(pathChangesProvider, (_, next) {
      if (next.hasValue) stop();
    });
    final l = AppLocalizations.of(context);
    final slot = _slot;
    final reserved =
        slot != null &&
            slot.window == MediaQuery.sizeOf(context) &&
            slot.scaler == MediaQuery.textScalerOf(context)
        ? slot.height
        : 40.0;
    if (widget.inlineResult && issue != null) {
      return _AndroidCheckResult(
        explanationKey: _explanation,
        title: _shortMessage(l, issue!),
        message: _message(l, issue!),
        info: issue == CheckIssue.direct,
        height: reserved < 48 ? 48 : reserved,
        expanded: expanded,
        retry: start,
        toggle: _toggleDetails,
      );
    }
    return TextButton.icon(
      key: const Key('check-active'),
      style: TextButton.styleFrom(
        minimumSize: Size(0, reserved),
        foregroundColor: Theme.of(context).colorScheme.secondary,
      ),
      onPressed: start,
      icon: check == null
          ? Icon(
              delay == null
                  ? Icons.network_check_rounded
                  : Icons.check_circle_outline_rounded,
              size: 19,
            )
          : Icon(
              Icons.close_rounded,
              semanticLabel: l.activeCheckCancel,
              size: 19,
            ),
      label: Text(
        check != null
            ? l.activeCheckWaiting
            : delay != null
            ? l.activeChecked(delay!)
            : issue != null
            ? l.activeCheckAgain
            : l.activeCheck,
        textAlign: TextAlign.center,
      ),
    );
  }
}

String _message(AppLocalizations l, CheckIssue issue) => switch (issue) {
  CheckIssue.direct => l.activeCheckDirect,
  CheckIssue.blocked => l.activeCheckBlocked,
  CheckIssue.timeout => l.activeCheckTimeout,
  CheckIssue.inactive => l.activeCheckInactive,
  CheckIssue.invalid => l.activeCheckInvalid,
  CheckIssue.limit => l.activeCheckLimit,
  CheckIssue.noReply => l.activeCheckNoReply,
  CheckIssue.unknown => l.activeCheckFailed,
};

String _shortMessage(AppLocalizations l, CheckIssue issue) => switch (issue) {
  CheckIssue.direct => l.activeCheckDirectShort,
  CheckIssue.blocked => l.activeCheckBlockedShort,
  CheckIssue.timeout => l.activeCheckTimeoutShort,
  CheckIssue.inactive => l.activeCheckInactiveShort,
  CheckIssue.invalid => l.activeCheckInvalidShort,
  CheckIssue.limit => l.activeCheckLimitShort,
  CheckIssue.noReply => l.activeCheckNoReplyShort,
  CheckIssue.unknown => l.activeCheckFailedShort,
};

/// На телефоне всплывающее сообщение закрывало выбор сервера. Вместо него
/// занимаем ту же строку, что и кнопка проверки. Полный текст открывается
/// отдельно от повтора и остаётся доступен, пока актуален результат.
class _AndroidCheckResult extends StatelessWidget {
  const _AndroidCheckResult({
    required this.explanationKey,
    required this.title,
    required this.message,
    required this.info,
    required this.height,
    required this.expanded,
    required this.retry,
    required this.toggle,
  });

  final Key explanationKey;
  final String title;
  final String message;
  final bool info;
  final double height;
  final bool expanded;
  final VoidCallback retry;
  final VoidCallback toggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final large = scaler.scale(14) > 18;
    final ink = info
        ? colors.secondary
        : theme.brightness == Brightness.dark
        ? colors.error
        : Color.lerp(colors.error, colors.onSurface, .22)!;
    return MotionSize(
      duration: const Duration(milliseconds: 220),
      child: Frost(
        key: explanationKey,
        row: true,
        radius: 16,
        padding: const EdgeInsetsDirectional.only(start: 8, end: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Semantics(
                    liveRegion: true,
                    button: true,
                    expanded: expanded,
                    child: InkWell(
                      key: const Key('active-check-details'),
                      borderRadius: BorderRadius.circular(16),
                      onTap: toggle,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: height),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                expanded ? l.activeCheckCollapse : title,
                                semanticsLabel: message,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: ink,
                                  fontSize: 13,
                                  height: 1.16,
                                  letterSpacing: 0,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Icon(
                              expanded ? Icons.expand_less : Icons.expand_more,
                              color: ink,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (large)
                  IconButton(
                    key: const Key('check-active'),
                    onPressed: retry,
                    icon: Icon(
                      Icons.replay_rounded,
                      color: colors.secondary,
                      semanticLabel: l.activeCheckAgain,
                    ),
                  )
                else
                  Expanded(
                    flex: 5,
                    child: TextButton(
                      key: const Key('check-active'),
                      onPressed: retry,
                      style: TextButton.styleFrom(
                        foregroundColor: colors.secondary,
                        textStyle: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 13,
                          height: 1.15,
                          letterSpacing: 0,
                        ),
                        minimumSize: const Size.square(48),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      child: Text(
                        l.activeCheckAgain,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            if (expanded)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6, bottom: 10),
                // TalkBack уже получил всё пояснение на кнопке раскрытия.
                child: ExcludeSemantics(
                  child: Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
