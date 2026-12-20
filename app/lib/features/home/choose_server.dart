import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/server_switch.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

final serverSwitchProvider = Provider<ServerSwitch>((ref) {
  final coordinator = ServerSwitch(ref.watch(vpnEngineProvider));
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

Future<void> chooseServer(
  BuildContext context,
  WidgetRef ref,
  int id,
  VoidCallback? selected,
) async {
  final l = AppLocalizations.of(context);
  final db = ref.read(appDatabaseProvider);
  final coordinator = ref.read(serverSwitchProvider);
  final before = coordinator.engine.current;
  try {
    final prefs = await db.settingsDao.all();
    if (!context.mounted) return;
    if (before.phase != coordinator.engine.current.phase ||
        before.nodeId != coordinator.engine.current.nodeId) {
      notice(context, l.swapBusy);
      return;
    }
    final result = await coordinator.choose(
      id,
      supported: (target) async {
        final row = await db.serverNodesDao.byId(target);
        return row != null &&
            row.address != 'demo.invalid' &&
            NodeRows.toNode(row)?.isSupported == true;
      },
      save: (target) => db.settingsDao.put(
        SubscriptionRepository.selectedNodeKey,
        target.toString(),
      ),
      confirm: () async {
        if (!context.mounted) return false;
        if (prefs['vpn.confirmSwitch'] == 'on') {
          final ok = await showDialog<bool>(
            context: context,
            builder: (ctx) => SurfaceAlert(
              title: Text(l.swapNow),
              content: Text(l.swapHint),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(l.swapNow),
                ),
              ],
            ),
          );
          if (ok != true || !context.mounted) return false;
        }
        notice(context, l.swapHint);
        return true;
      },
      restore: prefs['vpn.restoreSwitch'] != 'off',
    );
    if (!context.mounted) return;
    if (result == SwitchResult.selected) {
      selected?.call();
    } else if (result != SwitchResult.cancelled) {
      notice(context, switch (result) {
        SwitchResult.restored => l.swapReturned,
        SwitchResult.busy => l.swapBusy,
        SwitchResult.unavailable => l.swapBad,
        _ => l.swapError,
      });
    }
  } on Object {
    if (context.mounted) {
      notice(context, l.storageFailed, kind: NoticeKind.error);
    }
  }
}
