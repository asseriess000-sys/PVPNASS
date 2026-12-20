import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/xray/outbound_builder.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/import/qr_image.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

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
    if (hysteria)
      'HYSTERIA'
    else if (network != null &&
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
}) async {
  final l = AppLocalizations.of(context);
  final colors = Theme.of(context).colorScheme;
  final box = context.findRenderObject()! as RenderBox;
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final corner = box.localToGlobal(
    Offset(box.size.width - 10, box.size.height * .45),
    ancestor: overlay,
  );
  final result = await showMenu<NodeAction>(
    context: context,
    position: RelativeRect.fromRect(
      Rect.fromLTWH(corner.dx, corner.dy, 0, 0),
      Offset.zero & overlay.size,
    ),
    color: colors.surfaceContainerHighest.withValues(alpha: .98),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: colors.outlineVariant),
    ),
    items: [
      for (final (action, icon, label, enabled) in [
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
          (NodeAction.share, Icons.share_outlined, l.shareAction, true),
        ],
      ])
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
                    child: Text(
                      label,
                      style: TextStyle(color: tint, fontSize: 14),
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
    final input = await editText(
      context,
      manual ? l.editAction : l.saveCopy,
      row.providerJson ?? row.rawSource,
      multiline: true,
    );
    if (input == null || !context.mounted) return;
    if (active()) return;
    final parsed = ImportService.analyze(input);
    if (parsed is! ImportNodes || parsed.parsed.nodes.length != 1) {
      notice(context, l.unsupportedServer, kind: NoticeKind.error);
      return;
    }
    final node = parsed.parsed.nodes.single.node;
    final saved = manual
        ? await repo.editManualNode(row.id, node)
        : (await repo.addManualNodes([node])).isNotEmpty;
    if (!context.mounted) return;
    if (!saved) {
      notice(context, l.dupNode, kind: NoticeKind.error);
    }
  }

  Future<void> qr() async {
    try {
      final bytes = await compute(drawQrImage, row.rawSource);
      if (context.mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l.showQr),
            content: Image.memory(bytes, filterQuality: FilterQuality.none),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(MaterialLocalizations.of(ctx).closeButtonLabel),
              ),
            ],
          ),
        );
      }
    } on Object {
      if (context.mounted) {
        notice(context, l.qrTooLong, kind: NoticeKind.error);
      }
    }
  }

  Future<void> copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) {
      notice(context, l.copiedNotice, kind: NoticeKind.success);
    }
  }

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
        await copy(row.rawSource);
      case NodeAction.json:
      case NodeAction.link:
        final profile = NodeRows.toNode(row);
        final json = action == NodeAction.json;
        final text = json
            ? switch (profile) {
                XrayJsonNode() => Json.pretty(profile.config),
                LinkNode() when profile.isSupported => Json.pretty({
                  'outbounds': [OutboundBuilder.build(profile)],
                }),
                _ => null,
              }
            : row.rawSource;
        if (text == null) {
          notice(context, l.unsupportedServer, kind: NoticeKind.error);
          return;
        }
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(json ? l.viewJson : l.profileLink),
            scrollable: true,
            content: SizedBox(
              width: 550,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.linkPrivate, style: Theme.of(ctx).textTheme.bodySmall),
                  const SizedBox(height: 10),
                  SelectableText(
                    text,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => copy(text),
                child: Text(json ? l.copyJson : l.copyAction),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(MaterialLocalizations.of(ctx).closeButtonLabel),
              ),
            ],
          ),
        );
      case NodeAction.qr:
        await qr();
      case NodeAction.share:
        await SharePlus.instance.share(ShareParams(text: row.rawSource));
      case NodeAction.more:
      case NodeAction.ping:
        break;
    }
  } on Object {
    if (context.mounted) {
      notice(context, l.storageFailed, kind: NoticeKind.error);
    }
  }
}
