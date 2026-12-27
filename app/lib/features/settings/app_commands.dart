import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/connection_label.dart';
import 'package:pvpnass/data/vpn/session_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/connection_target.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/vpn_error_text.dart';
import 'package:pvpnass/features/settings/android_vpn_protection.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

enum AppCommand {
  add,
  route,
  status,
  pause,
  connect,
  disconnect,
  toggle;

  static AppCommand? parse(Uri link, {bool? android}) {
    if (link.scheme != 'pvpnass' ||
        link.hasPort ||
        link.userInfo.isNotEmpty ||
        link.toString().length > 1024 * 1024) {
      return null;
    }
    if (link.host == 'add' || link.host == 'import') return add;
    if (link.hasQuery || link.hasFragment) return null;
    if ((android ?? Platform.isAndroid) &&
        link.host == 'autorouting' &&
        RegExp(
          '^/(on)?add/https(:|%3a)',
          caseSensitive: false,
        ).hasMatch(link.path)) {
      return route;
    }
    if (link.host == 'routing') {
      if (link.path == '/off') return pause;
      if (RegExp('^/(on)?add/.+').hasMatch(link.path)) return route;
      return null;
    }
    if (link.path.isNotEmpty && link.path != '/') return null;
    return switch (link.host) {
      'status' => status,
      'connect' || 'open' => connect,
      'disconnect' || 'close' => disconnect,
      'toggle' => toggle,
      _ => null,
    };
  }
}

class CommandsTile extends StatelessWidget {
  const CommandsTile({super.key});
  @override
  Widget build(BuildContext context) => ListTile(
    leading: const GlassGlyph(Icons.link_rounded),
    title: Text(AppLocalizations.of(context).commandsTitle),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: () => Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const _Commands()),
    ),
  );
}

class _Commands extends StatelessWidget {
  const _Commands();
  static String _command(String suffix) => 'pvpnass://$suffix';
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final actions = {
      l.commandsStatus: ['status'],
      l.commandsStart: ['connect', 'open'],
      l.commandsStop: ['disconnect', 'close'],
      l.commandsToggle: ['toggle'],
      l.commandsImport: ['add?url=URL_ENCODED', 'add/URL_ENCODED'],
      l.commandsImportCode: ['import/BASE64'],
      l.commandsRoute: [
        'routing/add/BASE64',
        'routing/onadd/BASE64',
        if (Platform.isAndroid) 'autorouting/add/HTTPS_URL',
      ],
      l.commandsPause: ['routing/off'],
    };
    return Scaffold(
      appBar: AppBar(title: Text(l.commandsTitle)),
      body: GlowBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
                children: [
                  Text(l.commandsHint),
                  const SizedBox(height: 8),
                  Text(l.commandsExample),
                  for (final group in actions.entries)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Frost(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Text(
                                group.key,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            for (final suffix in group.value)
                              ListTile(
                                title: Text(
                                  _command(suffix),
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                trailing: const Icon(
                                  Icons.copy_rounded,
                                  size: 19,
                                ),
                                onTap: () async {
                                  try {
                                    await Clipboard.setData(
                                      ClipboardData(text: _command(suffix)),
                                    );
                                    if (context.mounted) {
                                      notice(
                                        context,
                                        l.commandsCopied,
                                        kind: NoticeKind.success,
                                      );
                                    }
                                  } on Object {
                                    if (context.mounted) {
                                      notice(
                                        context,
                                        l.storageFailed,
                                        kind: NoticeKind.error,
                                      );
                                    }
                                  }
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Результат остаётся внутри приложения. В запросе нет ни callback,
/// ни адреса для отправки сведений, ни выбранного сервера.
class _LocalStatus extends ConsumerWidget {
  const _LocalStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final engine = ref.watch(vpnEngineProvider);
    final session = ref.watch(sessionProvider).value ?? engine.current;
    final mode = engine is SessionEngine ? engine.sessionMode : null;
    final connected = session.phase == VpnPhase.connected;
    final label = connectionStatusText(
      l,
      session,
      proxyOnly: mode == 'proxyOnly' || mode == 'ports',
      waiting: session.waitingForReply,
      mode: mode,
    );
    return SurfaceAlert(
      title: Text(l.commandsStatus),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(label, style: text.titleMedium),
          ),
          if (connected) ...[
            const SizedBox(height: 8),
            Text(l.sessionTime, style: text.bodySmall),
            Text(sessionElapsed(session.seconds), style: text.titleLarge),
          ],
          const SizedBox(height: 16),
          Text(l.commandsStatusLocal, style: text.bodySmall),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    );
  }
}

/// Обычная ссылка может прийти с произвольной страницы. Не меняем сеть,
/// пока человек не видел действие и не подтвердил его именно для этой сессии.
Future<void> confirmCommand(
  BuildContext context,
  WidgetRef ref,
  AppCommand action,
) async {
  if (action == AppCommand.add || action == AppCommand.route) return;
  if (action == AppCommand.status) {
    await showDialog<void>(
      context: context,
      builder: (context) => const _LocalStatus(),
    );
    return;
  }
  final l = AppLocalizations.of(context);
  final engine = ref.read(vpnEngineProvider);
  final db = ref.read(appDatabaseProvider);
  Future<int?> selected() async => int.tryParse(
    await db.settingsDao.get(SubscriptionRepository.selectedNodeKey) ?? '',
  );
  final current = engine.current;
  final stopEpoch = engine is AndroidVpnEngine ? engine.stopEpoch : null;
  final stop =
      current.phase == VpnPhase.connected ||
      current.phase == VpnPhase.connecting;
  final pause = action == AppCommand.pause;
  if (!pause &&
      engine is AndroidVpnEngine &&
      current.error == VpnError.cleanupFailed) {
    notice(context, l.androidCleanupFailed, kind: NoticeKind.error);
    return;
  }
  if (!pause &&
      stop &&
      engine is AndroidVpnEngine &&
      (ref.read(systemManagedVpnProvider).value ?? current.alwaysOn)) {
    notice(context, l.alwaysManaged);
    return;
  }
  if (!pause &&
      (current.phase == VpnPhase.disconnecting ||
          (action == AppCommand.connect && stop) ||
          (action == AppCommand.disconnect && !stop))) {
    notice(context, l.commandsInUse);
    return;
  }
  final target = pause
      ? null
      : stop
      ? current.nodeId
      : await selected();
  final candidate = target == null
      ? null
      : await db.serverNodesDao.byId(target);
  if (!context.mounted) return;
  final row = candidate?.kind == 'server' ? candidate : null;
  if (!pause && !stop && row == null) {
    notice(context, l.commandsNeedServer);
    return;
  }
  final label = !stop && row != null && engine is AndroidVpnEngine
      ? ConnectionLabel.from(row, await db.settingsDao.all())
      : null;
  if (!context.mounted) return;
  if (engine is AndroidVpnEngine && engine.stopEpoch != stopEpoch) return;
  final command = pause
      ? l.commandsPause
      : stop
      ? l.commandsStop
      : l.commandsStart;
  final accepted = await showDialog<bool>(
    context: context,
    builder: (ctx) => SurfaceAlert(
      title: Text(l.commandsConfirm),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(command, style: Theme.of(ctx).textTheme.titleMedium),
          const SizedBox(height: 10),
          if (pause)
            Text(l.commandsOffNote)
          else if (label != null)
            ConnectionTarget(label)
          else if (row != null)
            Text(row.name, maxLines: 4, overflow: TextOverflow.ellipsis),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l.selApply),
        ),
      ],
    ),
  );
  if (accepted != true || !context.mounted) return;
  if (pause) {
    if (engine is AndroidVpnEngine) {
      await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
    }
    await db.settingsDao.put('vpn.customRouting', 'off');
    if (context.mounted) notice(context, l.routingPaused);
    return;
  }
  if (!stop && row != null) {
    final (fresh, now) = await (
      db.serverNodesDao.byId(row.id),
      selected(),
    ).wait;
    final sameSource = label == null || await label.sameSource(db, row);
    if (!context.mounted) return;
    if (!sameSource ||
        fresh?.rawSource != row.rawSource ||
        fresh?.providerJson != row.providerJson ||
        fresh?.name != row.name ||
        now != row.id) {
      notice(context, l.commandsInUse);
      return;
    }
  }
  if ((engine is AndroidVpnEngine && engine.stopEpoch != stopEpoch) ||
      engine.current.phase != current.phase ||
      engine.current.nodeId != current.nodeId ||
      engine.current.error != current.error) {
    notice(context, l.commandsInUse);
    return;
  }
  if (stop) {
    if (engine is AndroidVpnEngine &&
        (ref.read(systemManagedVpnProvider).value ?? engine.current.alwaysOn)) {
      notice(context, l.alwaysManaged);
      return;
    }
    engine.disconnect();
  } else if (row != null) {
    if (engine is AndroidVpnEngine) {
      engine.connectSelected(
        row,
        stillConfirmed: label == null ? null : () => label.sameSource(db, row),
      );
    } else {
      engine.connect(row.id);
    }
  }
}
