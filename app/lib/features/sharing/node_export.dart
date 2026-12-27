import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/sharing/pair_invite.dart';
import 'package:pvpnass/data/sharing/pair_server.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/sharing/pair_dialog.dart';
import 'package:pvpnass/features/subscriptions/provider_share.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

enum NodeExport { copy, share, qr, pair }

/// До подтверждения не записываем в буфер, не строим QR и не передаём
/// данные ОС. После подтверждения сверяем профиль с актуальной записью.
Future<void> exportNode(
  BuildContext context,
  AppDatabase db,
  ServerNodeRow row,
  NodeExport action, {
  String? copyText,
  SubscriptionShare sharing = const SubscriptionShare(),
}) async {
  final l = AppLocalizations.of(context);
  var interrupted = false;
  bool active() =>
      !interrupted &&
      context.mounted &&
      ModalRoute.of(context)?.isCurrent == true &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  if (!active()) return;

  Future<String?> current() async {
    final actual = await db.serverNodesDao.byId(row.id);
    if (actual == null ||
        actual.kind != NodeRows.kindServer ||
        actual.subscriptionId != row.subscriptionId ||
        actual.stableKey != row.stableKey ||
        actual.rawSource != row.rawSource ||
        actual.providerJson != row.providerJson ||
        actual.name != row.name ||
        actual.rawSource.trim().isEmpty) {
      return null;
    }
    // Не подменяем выбранную ссылку профилем провайдера с другими узлами.
    return actual.rawSource;
  }

  if (action == NodeExport.pair) {
    if (!Platform.isAndroid || PairServer.preview(row.rawSource) == null) {
      notice(context, l.pairServerRejected, kind: NoticeKind.error);
      return;
    }
    await sendToReceiver(
      context,
      kind: PairKind.server,
      loadConfirmed: current,
    );
    return;
  }
  if (action == NodeExport.share && !sharing.available) {
    notice(context, l.providerOptionsShareNoMenu, kind: NoticeKind.error);
    return;
  }
  final (title, warning) = switch (action) {
    NodeExport.copy => (l.copyConfig, l.nodeExportClipboard),
    NodeExport.share => (l.shareAction, l.nodeExportSystem),
    NodeExport.qr => (l.showQr, l.nodeExportQr),
    NodeExport.pair => throw StateError('pair'),
  };
  final accepted = await showDialog<bool>(
    context: context,
    builder: (ctx) => ExpiringNodeView(
      child: SurfaceAlert(
        title: Text(title),
        content: Text([l.linkPrivate, warning].join('\n\n')),
        actions: [
          TextButton(
            key: const Key('node-export-cancel'),
            autofocus: true,
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('node-export-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(title),
          ),
        ],
      ),
    ),
  );
  if (accepted != true || !active()) return;
  final lifecycle = AppLifecycleListener(
    onStateChange: (state) {
      if (state != AppLifecycleState.resumed) interrupted = true;
    },
  );
  try {
    final raw = await current();
    if (!context.mounted || !active()) return;
    if (raw == null) {
      notice(context, l.wizardChanged, kind: NoticeKind.error);
      return;
    }
    switch (action) {
      case NodeExport.copy:
        await sharing.copy(copyText ?? raw);
        if (context.mounted && active()) {
          notice(context, l.copiedNotice, kind: NoticeKind.success);
        }
      case NodeExport.share:
        await sharing.share(raw);
      case NodeExport.qr:
        final bytes = await sharing.qr(raw);
        var displayed = false;
        try {
          if (!context.mounted || !active()) return;
          final unchanged = await current() == raw;
          if (!context.mounted || !active()) return;
          if (!unchanged) {
            notice(context, l.wizardChanged, kind: NoticeKind.error);
            return;
          }
          displayed = true;
          await showPrivateQr(context, bytes);
        } finally {
          if (!displayed) bytes.fillRange(0, bytes.length, 0);
        }
      case NodeExport.pair:
        break;
    }
  } on Object {
    if (!context.mounted || !active()) return;
    notice(context, switch (action) {
      NodeExport.copy => l.providerLinkCopyFailed,
      NodeExport.qr => l.qrTooLong,
      NodeExport.share => l.providerOptionsShareFailed,
      NodeExport.pair => l.pairFailed,
    }, kind: NoticeKind.error);
  } finally {
    lifecycle.dispose();
  }
}

/// Ограничивает время просмотра исходника и срок действия самого вопроса.
/// Смена приложения закрывает оба окна, даже если они открыты друг над другом.
class ExpiringNodeView extends StatefulWidget {
  const ExpiringNodeView({required this.child, super.key});
  final Widget child;

  @override
  State<ExpiringNodeView> createState() => _ExpiringNodeViewState();
}

class _ExpiringNodeViewState extends State<ExpiringNodeView>
    with WidgetsBindingObserver {
  late final Timer timer;
  bool hidden = false;
  @override
  void initState() {
    super.initState();
    timer = Timer(const Duration(minutes: 2), _hide);
    WidgetsBinding.instance.addObserver(this);
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      hidden = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _hide());
    }
  }

  void _hide() {
    if (!mounted) return;
    if (!hidden) setState(() => hidden = true);
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    if (route.isCurrent) {
      Navigator.pop(context);
    } else {
      route.navigator?.removeRoute(route);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !hidden) _hide();
  }

  @override
  void dispose() {
    timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      hidden ? const SizedBox.shrink() : widget.child;
}
