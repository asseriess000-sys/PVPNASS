import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/server_switch.dart';
import 'package:pvpnass/data/vpn/session_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/vpn_error_text.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

final serverSwitchProvider = Provider<ServerSwitch>((ref) {
  final coordinator = ServerSwitch(ref.watch(vpnEngineProvider));
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

final switchTargetProvider = StreamProvider<int?>(
  (ref) => ref.watch(serverSwitchProvider).targets,
);

Future<void> chooseServer(
  BuildContext context,
  WidgetRef ref,
  int id,
  VoidCallback? selected, {
  Future<bool> Function()? stillCurrent,
}) async {
  final l = AppLocalizations.of(context);
  final db = ref.read(appDatabaseProvider);
  final coordinator = ref.read(serverSwitchProvider);
  final engine = coordinator.engine;
  VpnError? failure;
  var restore = true;
  try {
    // Регистрируем выбор до чтения БД, чтобы порядок касаний не зависел
    // от времени завершения асинхронных запросов.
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
        final prefs = await db.settingsDao.all();
        final hint =
            engine is SessionEngine && engine.sessionMode == 'proxyOnly'
            ? l.proxySwap
            : l.swapHint;
        restore = prefs['vpn.restoreSwitch'] != 'off';
        if (!context.mounted) return false;
        if (prefs['vpn.confirmSwitch'] == 'on') {
          final ok = await showDialog<bool>(
            context: context,
            builder: (ctx) => SurfaceAlert(
              title: Text(l.swapNow),
              content: Text(hint),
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
        // Пока пользователь подтверждал разрыв соединения, замер мог
        // устареть или подписка могла заменить адрес выбранного сервера.
        if (stillCurrent != null && !await stillCurrent()) {
          if (context.mounted) notice(context, l.pickOutdated);
          return false;
        }
        if (!context.mounted) return false;
        notice(context, hint);
        return true;
      },
      restore: () => restore,
      onFailure: (error) => failure = error,
    );
    if (!context.mounted) return;
    if (result == SwitchResult.selected) {
      selected?.call();
    } else if (result != SwitchResult.cancelled) {
      final message = switch (result) {
        SwitchResult.restored => l.swapReturned,
        SwitchResult.busy => l.swapBusy,
        SwitchResult.unavailable => failure == null ? l.swapBad : l.swapInvalid,
        _ => l.swapError,
      };
      final mode = engine is SessionEngine ? engine.sessionMode : null;
      notice(
        context,
        [
          message,
          if (failure != null) vpnErrorText(l, failure, mode),
        ].join('\n'),
        kind: result == SwitchResult.busy ? NoticeKind.info : NoticeKind.error,
      );
    }
  } on Object {
    if (context.mounted) {
      notice(context, l.storageFailed, kind: NoticeKind.error);
    }
  }
}
