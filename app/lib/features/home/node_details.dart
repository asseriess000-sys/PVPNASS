import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/import/manual_transport.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/site_selectors.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/windows/windows_vpn_engine.dart';
import 'package:pvpnass/data/vpn/windows/windows_xray_sidecar.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/latency_indicator.dart';
import 'package:pvpnass/features/home/server_name.dart';
import 'package:pvpnass/features/import/manual_profile.dart';
import 'package:pvpnass/features/sharing/node_export.dart';
import 'package:pvpnass/features/subscriptions/provider_share.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

part 'profile_overview.dart';

enum NodeAction {
  ping,
  edit,
  favorite,
  remove,
  copy,
  json,
  more,
  link,
  qr,
  share,
  pair,
}

Future<void> toggleFavorite(
  BuildContext context,
  WidgetRef ref,
  ServerNodeRow row,
) async {
  final db = ref.read(appDatabaseProvider);
  final l = AppLocalizations.of(context);
  // В «Избранном» сама строка исчезает сразу после записи.
  // Уведомление остаётся привязано к окну, а не к исчезнувшей строке.
  final host = Scaffold.of(context);
  final added = !row.isFavorite;
  try {
    await db.serverNodesDao.setFavorite(row.id, favorite: added);
    if (!host.mounted) return;
    notice(
      host.context,
      added ? l.favoriteAdded(row.name) : l.favoriteRemoved(row.name),
      undo: () async {
        if (!host.mounted) return;
        try {
          await db.transaction(() async {
            final current = await db.serverNodesDao.byId(row.id);
            if (current?.stableKey == row.stableKey &&
                current?.isFavorite == added) {
              await db.serverNodesDao.setFavorite(row.id, favorite: !added);
            }
          });
        } on Object {
          if (host.mounted) {
            notice(host.context, l.storageFailed, kind: NoticeKind.error);
          }
        }
      },
    );
  } on Object {
    if (host.mounted) {
      notice(host.context, l.storageFailed, kind: NoticeKind.error);
    }
  }
}

List<String> profileFields(ServerNodeRow row) {
  final protocol = row.protocol.toLowerCase();
  final hysteria = const {'hysteria', 'hysteria2', 'hy2'}.contains(protocol);
  final network = row.network?.toUpperCase();
  final security = row.security?.toUpperCase();
  return [
    if (hysteria) 'Hysteria2' else protocol.toUpperCase(),
    if (!hysteria &&
        network != null &&
        network.isNotEmpty &&
        network != 'NONE' &&
        !(network == 'RAW' &&
            const {
              'wireguard',
              'shadowsocks',
              'socks',
              'http',
            }.contains(protocol)))
      if (network == 'RAW') 'TCP' else network,
    if (security != null && security != 'NONE' && security.isNotEmpty) security,
    if (row.providerJson != null || row.rawSource.trimLeft().startsWith('{'))
      'JSON',
  ];
}

String profileCaption(
  ServerNodeRow row,
  AppLocalizations l, {
  required bool balanced,
}) => balanced ? l.balancedProfile : profileFields(row).join(' | ');

Future<void> showNodeActions(
  BuildContext context,
  ServerNodeRow row, {
  required bool active,
  required bool canPing,
  required ValueChanged<NodeAction> onAction,
  bool more = false,
  bool testing = false,
  bool estimated = false,
  bool overview = false,
}) async {
  final l = AppLocalizations.of(context);
  final colors = Theme.of(context).colorScheme;
  final sample = LatencySample(
    row.lastDelayMs,
    row.lastDelayAt,
    testing: testing,
    estimated: estimated,
  );
  final summary = sample.describe(context, sample.status(DateTime.now()));
  final options = [
    if (!more) ...[
      (NodeAction.ping, Icons.bolt_outlined, l.quickPing, canPing),
      (NodeAction.edit, Icons.edit_outlined, l.editAction, !active),
      (
        NodeAction.favorite,
        row.isFavorite ? Icons.star_rounded : Icons.star_outline,
        l.favoriteAction,
        true,
      ),
      (NodeAction.remove, Icons.delete_outline, l.deleteAction, !active),
      (NodeAction.copy, Icons.link, l.copyConfig, true),
      (NodeAction.json, Icons.data_object, l.viewJson, true),
      (NodeAction.more, Icons.more_horiz, l.nodeMore, true),
    ] else ...[
      if (!row.rawSource.trimLeft().startsWith('{'))
        (NodeAction.link, Icons.visibility_outlined, l.profileLink, true),
      (NodeAction.qr, Icons.qr_code, l.showQr, true),
      if (Platform.isAndroid)
        (NodeAction.pair, Icons.cast_rounded, l.pairSend, true),
      if (const SubscriptionShare().available)
        (NodeAction.share, Icons.share_outlined, l.shareAction, true),
    ],
  ];
  final result = overview
      ? await _profileOverview(
          context,
          row: row,
          active: active,
          summary: summary,
          options: options,
        )
      : await showSurfaceMenu<NodeAction>(
          context: context,
          items: [
            for (final (action, icon, label, enabled) in options)
              PopupMenuItem(
                value: action,
                enabled: enabled,
                height: 44,
                child: Builder(
                  builder: (context) {
                    final tint = !enabled
                        ? Theme.of(context).disabledColor
                        : action == NodeAction.remove
                        ? colors.secondary
                        : colors.onSurface;
                    return Row(
                      children: [
                        Icon(icon, size: 19, color: tint),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                label,
                                style: TextStyle(color: tint, fontSize: 14),
                              ),
                              if (action == NodeAction.ping)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    summary,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        );
  if (!context.mounted || result == null) return;
  if (result == NodeAction.more) {
    await showNodeActions(
      context,
      row,
      active: active,
      canPing: canPing,
      testing: testing,
      estimated: estimated,
      onAction: onAction,
      more: true,
    );
    return;
  }
  onAction(result);
}

Future<void> runNodeAction(
  BuildContext context,
  WidgetRef ref,
  ServerNodeRow row,
  NodeAction action,
) async {
  final l = AppLocalizations.of(context);
  final repo = ref.read(subscriptionRepositoryProvider);
  bool active() =>
      ref.read(vpnEngineProvider).current.nodeId == row.id &&
      !{
        VpnPhase.disconnected,
        VpnPhase.error,
      }.contains(ref.read(vpnEngineProvider).current.phase);
  Future<void> edit() async {
    final manual = row.subscriptionId == null;
    ManualTransportChange? transport;
    final node = await showManualServer(
      context,
      initial: NodeRows.toNode(row),
      source: row.providerJson ?? row.rawSource,
      copy: !manual,
      onTransportConfirmed:
          Platform.isAndroid && manual && row.providerJson == null
          ? (change) => transport = change
          : null,
    );
    bool locked() {
      if (!active()) return false;
      if (transport != null && context.mounted) {
        notice(context, l.tipLockedProfile, kind: NoticeKind.error);
      }
      return true;
    }

    if (node == null || !context.mounted || locked()) return;
    final db = ref.read(appDatabaseProvider);
    final current = await db.serverNodesDao.byId(row.id);
    if (!context.mounted || locked()) return;
    if (current == null ||
        current.subscriptionId != row.subscriptionId ||
        current.rawSource != row.rawSource ||
        current.providerJson != row.providerJson ||
        current.name != row.name) {
      notice(context, l.wizardChanged, kind: NoticeKind.error);
      return;
    }
    final bool saved;
    try {
      final change = transport;
      saved = change != null
          ? await change.save(db, repo, row)
          : manual
          ? await repo.editManualNode(row.id, node)
          : (await repo.addManualNodes([node])).isNotEmpty;
    } on ManualTransportProblem catch (problem) {
      if (context.mounted) {
        notice(
          context,
          problem == ManualTransportProblem.bound
              ? l.manualTransportBound
              : l.wizardChanged,
          kind: NoticeKind.error,
        );
      }
      return;
    }
    if (!context.mounted) return;
    if (!saved) {
      notice(context, l.dupNode, kind: NoticeKind.error);
    }
  }

  final db = ref.read(appDatabaseProvider);

  try {
    switch (action) {
      case NodeAction.edit:
        if (!active()) await edit();
      case NodeAction.remove:
        if (!active() &&
            await confirmRemoval(context, row.name) &&
            context.mounted &&
            !active()) {
          await repo.removeNode(row.id);
        }
      case NodeAction.favorite:
        await toggleFavorite(context, ref, row);
      case NodeAction.copy:
        await exportNode(context, db, row, NodeExport.copy);
      case NodeAction.json:
      case NodeAction.link:
        final profile = NodeRows.toNode(row);
        final json = action == NodeAction.json;
        final android = defaultTargetPlatform == TargetPlatform.android;
        final source = json && profile is XrayJsonNode
            ? Json.pretty(profile.config)
            : null;
        String? prepared;
        if (json && profile != null && profile.isSupported) {
          try {
            prepared = Json.pretty(
              await previewConfig(
                ref.read(appDatabaseProvider),
                profile,
                android: android,
                subscriptionId: row.subscriptionId,
              ),
            );
          } on Object {
            // Даже при ошибке локальных настроек исходный JSON остаётся доступен.
          }
        }
        if (!context.mounted) return;
        if (json && source == null && prepared == null) {
          notice(
            context,
            profile?.isSupported == true
                ? l.previewFailed
                : l.unsupportedServer,
            kind: NoticeKind.error,
          );
          return;
        }
        var original = source != null;
        await showPrivateDialog<void>(
          context: context,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, update) {
              final text = json
                  ? (original ? source! : prepared!)
                  : row.rawSource;
              return ExpiringNodeView(
                child: SurfaceAlert(
                  title: Text(json ? l.viewJson : l.profileLink),
                  content: SizedBox(
                    width: 550,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (json && source != null && prepared != null)
                          Wrap(
                            spacing: 6,
                            children: [
                              for (final showSource in [true, false])
                                ChoiceChip(
                                  label: Text(
                                    showSource ? l.profileJson : l.preparedJson,
                                    softWrap: true,
                                  ),
                                  selected: original == showSource,
                                  onSelected: (_) =>
                                      update(() => original = showSource),
                                ),
                            ],
                          ),
                        if (json && (!original || prepared == null))
                          Text(
                            prepared == null
                                ? l.previewFailed
                                : source == null
                                ? l.generatedFromLink
                                : l.preparedJsonInfo,
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                        if (json && !android && !original)
                          Text(
                            l.previewPorts,
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                        Text(
                          l.linkPrivate,
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        ExcludeSemantics(
                          child: SelectableText(
                            text,
                            enableInteractiveSelection: false,
                            key: ValueKey(original),
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => exportNode(
                        ctx,
                        db,
                        row,
                        NodeExport.copy,
                        copyText: text,
                      ),
                      child: Text(json ? l.copyJson : l.copyAction),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(
                        MaterialLocalizations.of(ctx).closeButtonLabel,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      case NodeAction.qr:
        await exportNode(context, db, row, NodeExport.qr);
      case NodeAction.share:
        await exportNode(context, db, row, NodeExport.share);
      case NodeAction.pair:
        await exportNode(context, db, row, NodeExport.pair);
      case NodeAction.more:
      case NodeAction.ping:
        break;
    }
  } on SubscriptionFailure catch (failure) {
    if (context.mounted) {
      final message =
          failure.code == SubscriptionFailureCode.activeProfileChanged
          ? l.tipLockedProfile
          : l.wizardChanged;
      notice(context, message, kind: NoticeKind.error);
    }
  } on Object {
    if (context.mounted) {
      notice(context, l.storageFailed, kind: NoticeKind.error);
    }
  }
}

// Предпросмотр не резервирует порт, не создаёт адаптер и не обращается к сети.
Future<Map<String, Object?>> previewConfig(
  AppDatabase db,
  ServerNode node, {
  required bool android,
  int? subscriptionId,
}) async {
  final settings = ProviderOptions.forNodeConnection(
    await db.settingsDao.all(),
    subscriptionId,
    node,
  );
  if (android) {
    return AndroidProfile.build(
      node,
      settings,
      proxyAuth: const LocalAuth('preview', 'preview'),
      networkMtu: await AndroidProfile.readNetworkMtu(settings),
      selectors: await resolveSelectors(db, settings, node),
    );
  }
  final port = int.tryParse(settings['vpn.port'] ?? '') ?? 0;
  final chosenHttp = settings['vpn.mode'] == 'ports'
      ? int.tryParse(settings['vpn.httpPort'] ?? '') ?? 0
      : 0;
  final socks = port > 0
      ? port
      : chosenHttp == 10808
      ? 10809
      : 10808;
  final http = chosenHttp > 0
      ? chosenHttp
      : socks == 10809
      ? 10810
      : 10809;
  return await buildWindowsProfile(
    db,
    node,
    settings,
    SidecarPorts(
      LocalProxyInbound(
        socksPort: socks,
        httpPort: http,
        auth: settings['vpn.mode'] == 'ports'
            ? const LocalAuth('preview', 'preview')
            : null,
      ),
      [10811, 10812, 10813].firstWhere((p) => p != socks && p != http),
    ),
  );
}
