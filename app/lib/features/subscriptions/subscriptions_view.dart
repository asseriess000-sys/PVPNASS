import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/failure_text.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/server_groups.dart';
import 'package:pvpnass/features/subscriptions/subscription_summary.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';

class SubscriptionsView extends ConsumerWidget {
  const SubscriptionsView({required this.onImport, this.onBack, super.key});
  final VoidCallback onImport;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final counts = <int, int>{};
    final nodes = ServerGroup.collect(ref.watch(serverListProvider).value ?? [])
        .map((g) => g.first);
    for (final n in nodes) {
      if (n.kind == NodeRows.kindServer && n.subscriptionId != null) {
        counts.update(n.subscriptionId!, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (onBack case final back?) ...[
          GlassHeader(
            l.subsTab,
            onBack: back,
            action: PressFeedback(
              child: Frost(
                radius: 24,
                child: IconButton(
                  tooltip: l.importTitle,
                  onPressed: onImport,
                  icon: const Icon(Icons.add),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ] else
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l.subsTab,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              FilledButton.icon(
                onPressed: onImport,
                icon: const Icon(Icons.add),
                label: Text(l.importTitle),
              ),
            ],
          ),
        ...ref
            .watch(subscriptionsProvider)
            .when(
              data: (rows) => [
                if (rows.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(Icons.subscriptions_outlined, size: 40),
                        const SizedBox(height: 12),
                        Text(l.noSubscription, textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        Text(l.homeEmptyBody, textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                for (final row in rows)
                  _SubscriptionCard(
                    key: ValueKey(row.id),
                    row: row,
                    count: counts[row.id] ?? 0,
                  ),
              ],
              error: (_, _) => [Text(l.storageFailed)],
              loading: () => [const LinearProgressIndicator()],
            ),
      ],
    );
  }
}

class _SubscriptionCard extends ConsumerStatefulWidget {
  const _SubscriptionCard({required this.row, required this.count, super.key});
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

                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: busy
                      ? null
                      : () => run(() async {
                          if (await confirmRemoval(context, r.name)) {
                            await repo.remove(r.id);
                          }
                        }),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text(l.deleteAction),
                ),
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
