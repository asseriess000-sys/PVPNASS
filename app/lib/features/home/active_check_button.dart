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
    return _ManualCheck(node, key: ValueKey(node.id));
  }
}

class _ManualCheck extends ConsumerStatefulWidget {
  const _ManualCheck(this.node, {super.key});
  final ServerNodeRow node;
  @override
  ConsumerState<_ManualCheck> createState() => _ManualCheckState();
}

class _ManualCheckState extends ConsumerState<_ManualCheck> {
  ActiveCheck? check;
  int? delay;
  bool failed = false;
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
      failed = false;
    });
  }

  Future<void> start() async {
    if (check != null) {
      stop();
      return;
    }
    final engine = ref.read(vpnEngineProvider);
    final db = ref.read(appDatabaseProvider);
    final node = widget.node;
    final request = ActiveCheck();
    setState(() {
      check = request;
      delay = null;
      failed = false;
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
      failed = ms == null;
      check = null;
    });
    if (ms == null) {
      final l = AppLocalizations.of(context);
      final message = switch (request.issue) {
        CheckIssue.direct => l.activeCheckDirect,
        CheckIssue.blocked => l.activeCheckBlocked,
        CheckIssue.timeout => l.activeCheckTimeout,
        CheckIssue.inactive => l.activeCheckInactive,
        CheckIssue.invalid => l.activeCheckInvalid,
        CheckIssue.limit => l.activeCheckLimit,
        CheckIssue.noReply => l.activeCheckNoReply,
        CheckIssue.unknown => l.activeCheckFailed,
      };
      notice(
        context,
        message,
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
    return TextButton.icon(
      key: const Key('check-active'),
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 40),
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
            : failed
            ? l.activeCheckAgain
            : l.activeCheck,
        textAlign: TextAlign.center,
      ),
    );
  }
}
