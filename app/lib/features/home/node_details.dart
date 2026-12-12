import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/server_name.dart';
import 'package:pvpnass/features/import/qr_image.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

class NodeDetails extends ConsumerWidget {
  const NodeDetails(
    this.row, {
    required this.active,
    required this.onTest,
    super.key,
  });
  final Future<int?> Function()? onTest;
  final ServerNodeRow row;
  final bool active;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final repo = ref.read(subscriptionRepositoryProvider);
    final host = row.address.contains(':') ? '[${row.address}]' : row.address;
    final endpoint = '$host:${row.port}';
    final profile = NodeRows.toNode(row);
    final hasLink = !row.rawSource.trimLeft().startsWith('{');
    Future<void> guard(Future<void> Function() action) async {
      try {
        await action();
      } on Object {
        if (context.mounted) {
          notice(context, l.storageFailed, kind: NoticeKind.error);
        }
      }
    }

    Future<void> edit() async {
      final manual = row.subscriptionId == null;
      final input = await editText(
        context,
        manual ? l.editAction : l.saveCopy,
        row.providerJson ?? row.rawSource,
        multiline: true,
      );
      if (input == null || !context.mounted) return;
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
      if (saved) {
        Navigator.pop(context);
      } else {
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

    return AlertDialog(
      scrollable: true,
      title: ServerName(row.name),
      content: SizedBox(
        width: 460,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              [
                row.protocol.toUpperCase(),
                ?row.network,
                ?row.security,
              ].join(' · '),
            ),
            SelectableText(endpoint),
            const SizedBox(height: 8),
            Text(l.linkPrivate, style: Theme.of(context).textTheme.bodySmall),
            if (hasLink)
              ExpansionTile(
                leading: const Icon(Icons.link_rounded),
                title: Text(l.profileLink),
                children: [SelectableText(row.rawSource)],
              ),
            if (profile is XrayJsonNode)
              ExpansionTile(
                leading: const Icon(Icons.data_object_rounded),
                title: Text(l.profileJson),
                children: [SelectableText(Json.pretty(profile.config))],
              )
            else
              Text(l.profileLinkOnly),
            Wrap(
              children: [
                TextButton.icon(
                  onPressed: () => guard(() async {
                    await Clipboard.setData(ClipboardData(text: row.rawSource));
                    if (context.mounted) {
                      notice(context, l.copiedNotice, kind: NoticeKind.success);
                    }
                  }),
                  icon: const Icon(Icons.copy),
                  label: Text(l.copyAction),
                ),
                if (hasLink && row.providerJson != null)
                  TextButton.icon(
                    onPressed: () => guard(() async {
                      await Clipboard.setData(
                        ClipboardData(text: row.providerJson!),
                      );
                      if (context.mounted) {
                        notice(
                          context,
                          l.copiedNotice,
                          kind: NoticeKind.success,
                        );
                      }
                    }),
                    icon: const Icon(Icons.data_object_rounded),
                    label: Text(l.copyJson),
                  ),
                _TestNode(onTest),
                TextButton.icon(
                  onPressed: qr,
                  icon: const Icon(Icons.qr_code),
                  label: Text(l.showQr),
                ),
                TextButton.icon(
                  onPressed: () => guard(() async {
                    await SharePlus.instance.share(
                      ShareParams(text: row.rawSource),
                    );
                  }),
                  icon: const Icon(Icons.share),
                  label: Text(l.shareAction),
                ),
                TextButton.icon(
                  onPressed: active ? null : () => guard(edit),
                  icon: const Icon(Icons.edit),
                  label: Text(
                    row.subscriptionId == null ? l.editAction : l.saveCopy,
                  ),
                ),
                TextButton.icon(
                  onPressed: active
                      ? null
                      : () => guard(() async {
                          if (await confirmRemoval(context, row.name)) {
                            await repo.removeNode(row.id);
                            if (context.mounted) Navigator.pop(context);
                          }
                        }),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l.deleteAction),
                ),
              ],
            ),
          ],
        ),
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

class _TestNode extends StatefulWidget {
  const _TestNode(this.run);
  final Future<int?> Function()? run;
  @override
  State<_TestNode> createState() => _TestNodeState();
}

class _TestNodeState extends State<_TestNode> {
  bool busy = false;
  String? result;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TextButton.icon(
      onPressed: busy || widget.run == null
          ? null
          : () async {
              setState(() => busy = true);
              try {
                final ms = await widget.run!();
                result = ms == null ? l.probeFailed : l.delayValue(ms);
              } on Object {
                result = l.storageFailed;
              } finally {
                if (mounted) setState(() => busy = false);
              }
            },
      icon: const Icon(Icons.speed),
      label: Text(busy ? l.pingRunning : result ?? l.measureLatency),
    );
  }
}
