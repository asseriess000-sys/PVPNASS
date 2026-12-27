import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/connection_label.dart';
import 'package:pvpnass/data/vpn/server_switch.dart';
import 'package:pvpnass/data/vpn/session_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/connection_target.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/server_group_snapshot.dart';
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
  ServerNodeRow shown,
  VoidCallback? selected, {
  Future<bool> Function()? stillCurrent,
  ServerGroupSnapshot? snapshot,
}) async {
  final l = AppLocalizations.of(context);
  final db = ref.read(appDatabaseProvider);
  final coordinator = ref.read(serverSwitchProvider);
  final engine = coordinator.engine;
  final id = shown.id;
  final android = Theme.of(context).platform == TargetPlatform.android;
  // При удалении сервера его строка исчезнет вместе с контекстом.
  final host = Scaffold.maybeOf(context);
  void showChanged() {
    if (host != null && host.mounted) {
      notice(host.context, l.serverListChanged);
    }
  }

  Future<void> save(int target) => db.settingsDao.put(
    SubscriptionRepository.selectedNodeKey,
    target.toString(),
  );
  ConnectionLabel? approved;
  Future<bool> profileCurrent() async {
    final label = approved;
    if (label != null && !await label.sameSource(db, shown)) return false;
    return snapshot != null
        ? await snapshot.matches(db, [shown])
        : sameServerProfile(await db.serverNodesDao.byId(id), shown);
  }

  Future<bool> saveOffline() => db.transaction(() async {
    if (!await profileCurrent()) return false;
    if (stillCurrent != null && !await stillCurrent()) return false;
    await save(id);
    return true;
  });
  VpnError? failure;
  var restore = true;
  try {
    // Регистрируем выбор до чтения БД, чтобы порядок касаний не зависел
    // от времени завершения асинхронных запросов.
    final result = await coordinator.choose(
      id,
      supported: (target) async {
        final row = await db.serverNodesDao.byId(target);
        if (android &&
            target == id &&
            (!sameServerProfile(row, shown) ||
                snapshot != null && !await snapshot.matches(db, [shown]))) {
          return false;
        }
        return row != null &&
            row.address != 'demo.invalid' &&
            NodeRows.toNode(row)?.isSupported == true;
      },
      save: save,
      saveOffline: android ? saveOffline : null,
      stillSelected: android ? profileCurrent : null,
      confirm: () async {
        final prefs = await db.settingsDao.all();
        final hint = coordinator.keepsTunnel
            ? [
                l.linuxSwitchHint,
                if (engine is SessionEngine &&
                    engine.sessionMode == 'android' &&
                    prefs['android.inbound'] == 'combined')
                  l.proxySwap,
              ].join('\n')
            : engine is SessionEngine && engine.sessionMode == 'proxyOnly'
            ? l.proxySwap
            : l.swapHint;
        restore = prefs['vpn.restoreSwitch'] != 'off';
        if (!context.mounted) return false;
        if (prefs['vpn.confirmSwitch'] == 'on') {
          final label = android ? ConnectionLabel.from(shown, prefs) : null;
          final ok = await showDialog<bool>(
            context: context,
            builder: (ctx) => SurfaceAlert(
              title: Text(l.swapNow),
              content: label == null
                  ? Text(hint)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ConnectionTarget(label),
                        const SizedBox(height: 12),
                        Text(hint),
                      ],
                    ),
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
          if (ok != true) return false;
          approved = label;
        }
        // Пока пользователь подтверждал смену сервера, замер мог
        // устареть или подписка могла заменить адрес выбранного сервера.
        if (stillCurrent != null && !await stillCurrent()) {
          if (context.mounted) notice(context, l.pickOutdated);
          return false;
        }
        // Обычное касание не использует проверку результатов пинга.
        // Подписка могла изменить правила, сохранив id и адрес сервера.
        if (android && !await profileCurrent()) {
          showChanged();
          return false;
        }
        if (!context.mounted) return false;
        notice(context, hint);
        return true;
      },
      restore: () => restore,
      onFailure: (error) => failure = error,
    );
    if (android &&
        result == SwitchResult.unavailable &&
        failure == VpnError.selectionChanged) {
      showChanged();
      return;
    }
    if (!context.mounted) return;
    if (result == SwitchResult.selected) {
      selected?.call();
    } else if (result != SwitchResult.cancelled) {
      final message = switch (result) {
        SwitchResult.restored when failure == VpnError.selectionChanged =>
          l.swapBad,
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
