import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/failure_text.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/server_groups.dart';
import 'package:pvpnass/features/subscriptions/subscription_summary.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';

/// Действие всегда привязано к явно выбранной записи. У двух подписок
/// может быть одно и то же название, а пользователь может сменить сервер
/// или обновить список, пока диалог открыт.
Future<bool> showSubscriptionAction(
  BuildContext context,
  List<SubscriptionRow> rows, {
  required bool removing,
  int? selected,
}) async {
  if (rows.isEmpty) return false;
  final l = AppLocalizations.of(context);
  final target = rows.length == 1
      ? rows.single
      : await showDialog<SubscriptionRow>(
          context: context,
          builder: (ctx) => SimpleDialog(
            title: Text(removing ? l.pickRemoval : l.chooseSub),
            children: [
              for (final row in rows)
                ListTile(
                  key: ValueKey('subscription-choice-${row.id}'),
                  leading: Icon(
                    row.id == selected
                        ? Icons.check_circle_outline_rounded
                        : Icons.link_rounded,
                  ),
                  title: Text(row.name),
                  subtitle: Text(
                    [
                      l.subNumber(row.id.toString()),
                      if (row.id == selected) l.subCurrent,
                    ].join(' · '),
                  ),
                  onTap: () => Navigator.pop(ctx, row),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
                ),
              ),
            ],
          ),
        );
  if (target == null || !context.mounted) return false;
  return await showDialog<bool>(
        context: context,
        barrierDismissible: !removing,
        builder: (ctx) => removing
            ? _RemoveSubscription(row: target, showNumber: rows.length > 1)
            : _Details(target),
      ) ??
      false;
}

class _Details extends ConsumerWidget {
  const _Details(this.target);
  final SubscriptionRow target;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final row = ref
        .watch(subscriptionsProvider)
        .value
        ?.where(
          (r) => r.id == target.id && r.urlSecretKey == target.urlSecretKey,
        )
        .firstOrNull;
    final nodes = ref.watch(serverListProvider).value ?? [];
    final count = ServerGroup.collect(
      nodes.where((r) => r.subscriptionId == target.id).toList(),
    ).where((g) => g.first.kind == NodeRows.kindServer).length;
    return AlertDialog(
      scrollable: true,
      title: Text(l.subDetails),
      contentPadding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      content: SizedBox(
        width: 460,
        child: row == null
            ? Text(l.subGone)
            : _SubscriptionCard(row: row, count: count),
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

class _RemoveSubscription extends ConsumerStatefulWidget {
  const _RemoveSubscription({required this.row, required this.showNumber});
  final SubscriptionRow row;
  final bool showNumber;
  @override
  ConsumerState<_RemoveSubscription> createState() =>
      _RemoveSubscriptionState();
}

class _RemoveSubscriptionState extends ConsumerState<_RemoveSubscription> {
  bool busy = false;
  String? failure;

  Future<void> _remove() async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    final row = widget.row;
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      final db = ref.read(appDatabaseProvider);
      final engine = ref.read(vpnEngineProvider);
      final repo = ref.read(subscriptionRepositoryProvider);
      final fresh = await db.subscriptionsDao.byId(row.id);
      if (!mounted) return;
      if (fresh == null ||
          fresh.urlSecretKey != row.urlSecretKey ||
          fresh.name != row.name) {
        setState(() => failure = l.subGone);
        return;
      }
      final session = engine.current;
      final idle =
          session.phase == VpnPhase.disconnected ||
          session.phase == VpnPhase.error &&
              session.error != VpnError.cleanupFailed;
      if (!idle) {
        final nodeId = session.nodeId;
        final blocked =
            nodeId == null || await db.serverNodesDao.belongsTo(nodeId, row.id);
        if (!mounted) return;
        if (blocked || engine.current.nodeId != nodeId) {
          setState(() => failure = l.forgetActive);
          return;
        }
      }
      await repo.remove(row.id);
      if (mounted) Navigator.pop(context, true);
    } on Object {
      if (mounted) setState(() => failure = l.storageFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final danger = theme.brightness == Brightness.dark
        ? const Color(0xffff8993)
        : const Color(0xffaf2333);
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 21, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: danger.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.delete_outline_rounded, color: danger),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l.forgetSub,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 19,
                ),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 392,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.row.name,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (widget.showNumber)
                Text(
                  l.subNumber(widget.row.id.toString()),
                  style: theme.textTheme.bodySmall,
                ),
              const SizedBox(height: 12),
              Text(
                l.forgetWarning,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.45,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (failure case final message?)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      message,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ),
              if (busy)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: LinearProgressIndicator(),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: busy ? null : () => Navigator.pop(context, false),
            child: Text(l.subKeep),
          ),
          FilledButton(
            key: const Key('confirm-remove-subscription'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xffb52b42),
              foregroundColor: Colors.white,
            ),
            onPressed: busy ? null : _remove,
            child: Text(l.deleteAction),
          ),
        ],
      ),
    );
  }
}

class _SubscriptionCard extends ConsumerStatefulWidget {
  const _SubscriptionCard({required this.row, required this.count});
  final SubscriptionRow row;
  final int count;
  @override
  ConsumerState<_SubscriptionCard> createState() => _SubscriptionCardState();
}

class _SubscriptionCardState extends ConsumerState<_SubscriptionCard> {
  bool busy = false;
  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } on SubscriptionFailure catch (f) {
      if (mounted) {
        final t = subscriptionFailureText(AppLocalizations.of(context), f);
        notice(context, '${t.title} ${t.action}', kind: NoticeKind.error);
      }
    } on Object {
      if (mounted) {
        notice(
          context,
          AppLocalizations.of(context).storageFailed,
          kind: NoticeKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = widget.row;
    final repo = ref.read(subscriptionRepositoryProvider);
    final error = SubscriptionFailureCode.values
        .where((v) => v.name == r.lastError)
        .firstOrNull;
    Widget action(String label, IconData icon, Future<void> Function() fn) =>
        TextButton.icon(
          onPressed: busy ? null : () => run(fn),
          icon: Icon(icon, size: 18),
          label: Text(label),
        );
    Widget? link(String? raw, String label, IconData icon) {
      final u = providerLink(raw);
      return u == null
          ? null
          : action(label, icon, () => openProviderLink(context, u));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Frost(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SubscriptionSummary(r, count: widget.count),
            const Divider(height: 24),
            if (error != null)
              Text(
                subscriptionFailureText(l, SubscriptionFailure(error)).title,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (busy) const LinearProgressIndicator(),
            Wrap(
              children: [
                action(l.refreshAction, Icons.refresh, () async {
                  await repo.refresh(r.id);
                  if (context.mounted) {
                    notice(
                      context,
                      l.refreshDone(r.name),
                      kind: NoticeKind.success,
                    );
                  }
                }),
                action(l.renameAction, Icons.edit, () async {
                  final n = await editText(context, l.renameAction, r.name);
                  if (n != null && n.isNotEmpty) await repo.rename(r.id, n);
                }),
                ?link(r.webPageUrl, l.pageAction, Icons.open_in_new),
              ],
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              leading: const Icon(Icons.tune_rounded),
              title: Text(l.advancedSettings),
              children: [
                SwitchListTile(
                  title: Text(l.hwidLabel),
                  subtitle: Text(l.hwidHint),
                  value: r.hwidEnabled,
                  onChanged: busy
                      ? null
                      : (v) => run(() => repo.setHwidEnabled(r.id, enabled: v)),
                ),
                ListTile(
                  title: Text(l.agentLabel),
                  subtitle: Text(r.userAgentOverride ?? l.providerDefault),
                  onTap: busy
                      ? null
                      : () => run(() async {
                          final db = ref.read(appDatabaseProvider);
                          final v = await editText(
                            context,
                            l.agentLabel,
                            r.userAgentOverride ?? '',
                          );
                          if (v != null && !v.contains(RegExp(r'[\r\n]'))) {
                            await db.subscriptionsDao.patch(
                              r.id,
                              SubscriptionsCompanion(
                                userAgentOverride: Value(v.isEmpty ? null : v),
                              ),
                            );
                          }
                        }),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
