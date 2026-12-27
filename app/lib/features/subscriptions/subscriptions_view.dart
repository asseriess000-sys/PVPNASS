import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/failure_text.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/server_groups.dart';
import 'package:pvpnass/features/subscriptions/fallback_editor.dart';
import 'package:pvpnass/features/subscriptions/provider_details.dart';
import 'package:pvpnass/features/subscriptions/provider_options_screen.dart';
import 'package:pvpnass/features/subscriptions/provider_share.dart';
import 'package:pvpnass/features/subscriptions/subscription_address_dialog.dart';
import 'package:pvpnass/features/subscriptions/subscription_schedule_screen.dart';
import 'package:pvpnass/features/subscriptions/subscription_summary.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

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
          builder: (ctx) => Consumer(
            builder: (context, ref, _) {
              final current = ref.watch(subscriptionsProvider).value ?? rows;
              return SurfaceChoices(
                title: Text(removing ? l.pickRemoval : l.chooseSub),
                children: [
                  for (final (index, row) in current.indexed)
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
                      trailing: removing || current.length < 2
                          ? null
                          : IconButton(
                              key: ValueKey('provider-order-${row.id}'),
                              tooltip: l.providerOptionsMove(row.name),
                              icon: const Icon(Icons.swap_vert_rounded),
                              onPressed: () => _moveSource(
                                context,
                                ref,
                                row,
                                index,
                                current.length,
                              ),
                            ),
                      onTap: () => Navigator.pop(ctx, row),
                    ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(
                        MaterialLocalizations.of(ctx).cancelButtonLabel,
                      ),
                    ),
                  ),
                ],
              );
            },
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

Future<void> _moveSource(
  BuildContext context,
  WidgetRef ref,
  SubscriptionRow source,
  int index,
  int total,
) async {
  final l = AppLocalizations.of(context);
  final op = await showDialog<ProviderMove>(
    context: context,
    builder: (ctx) => SurfaceChoices(
      title: Text(l.providerOptionsMove(source.name)),
      children: [
        Text(l.providerOptionsPosition(index + 1, total)),
        for (final (action, icon, label) in [
          if (index > 0)
            (
              ProviderMove.first,
              Icons.vertical_align_top_rounded,
              l.providerOptionsMoveFirst,
            ),
          if (index > 0)
            (
              ProviderMove.up,
              Icons.arrow_upward_rounded,
              l.providerOptionsMoveUp,
            ),
          if (index + 1 < total)
            (
              ProviderMove.down,
              Icons.arrow_downward_rounded,
              l.providerOptionsMoveDown,
            ),
          if (index + 1 < total)
            (
              ProviderMove.last,
              Icons.vertical_align_bottom_rounded,
              l.providerOptionsMoveLast,
            ),
        ])
          ListTile(
            key: ValueKey('provider-move-${action.name}'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 6),
            leading: Icon(icon),
            title: Text(label),
            onTap: () => Navigator.pop(ctx, action),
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
  if (op == null || !context.mounted) return;
  try {
    final moved = await ref
        .read(subscriptionRepositoryProvider)
        .move(source, op);
    if (!moved && context.mounted) {
      notice(context, l.subGone, kind: NoticeKind.error);
    }
  } on Object {
    if (context.mounted) {
      notice(context, l.storageFailed, kind: NoticeKind.error);
    }
  }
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
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final inset = MediaQuery.sizeOf(context).width < 380 ? 14.0 : 20.0;
    final title = Row(
      children: [
        Expanded(
          child: Text(
            l.subDetails,
            style: theme.textTheme.titleLarge?.copyWith(
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          key: const Key('close-subscription'),
          style: IconButton.styleFrom(
            backgroundColor: c.onSurface.withValues(alpha: .065),
          ),
          onPressed: () => Navigator.pop(context),
          tooltip: MaterialLocalizations.of(context).closeButtonLabel,
          icon: const Icon(Icons.close_rounded, size: 20),
        ),
      ],
    );
    final body = row == null
        ? Text(l.subGone)
        : _SubscriptionCard(
            row: row,
            count: count,
            changeAddress: () async {
              // При успешной замене ключ секрета меняется. Старую карточку
              // закрываем из родительского окна, которое переживает замену.
              final clean = await showSubscriptionAddressDialog(
                context,
                row,
                ref.read(subscriptionRepositoryProvider),
                ref.read(vpnEngineProvider),
              );
              if (clean == null ||
                  !context.mounted ||
                  ModalRoute.of(context)?.isCurrent != true) {
                return;
              }
              notice(
                context,
                clean ? l.replaceDone : l.backupCleanup,
                kind: clean ? NoticeKind.success : NoticeKind.error,
              );
              Navigator.pop(context);
            },
          );
    return SurfaceDialog(
      key: const Key('subscription-details'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      constraints: const BoxConstraints(maxWidth: 476, maxHeight: 780),
      child: Padding(
        padding: EdgeInsets.zero,
        child: LayoutBuilder(
          builder: (context, box) {
            final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
            final all =
                box.maxHeight < 360 * scale || box.maxWidth < 220 * scale;
            final header = Padding(
              padding: EdgeInsets.fromLTRB(inset, 12, 12, 12),
              child: title,
            );
            final content = Padding(
              padding: EdgeInsets.fromLTRB(inset, 0, inset, 18),
              child: body,
            );
            if (all) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [header, content],
                ),
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                header,
                Flexible(child: SingleChildScrollView(child: content)),
              ],
            );
          },
        ),
      ),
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
    } on SubscriptionFailure catch (e) {
      if (mounted) {
        setState(
          () => failure = e.code == SubscriptionFailureCode.activeProfileChanged
              ? l.forgetActive
              : e.code == SubscriptionFailureCode.cancelled
              ? l.subGone
              : subscriptionFailureText(l, e).title,
        );
      }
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
      child: SurfaceAlert(
        insetPadding: const EdgeInsets.symmetric(horizontal: 21, vertical: 24),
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
  const _SubscriptionCard({
    required this.row,
    required this.count,
    required this.changeAddress,
  });
  final SubscriptionRow row;
  final int count;
  final Future<void> Function() changeAddress;
  @override
  ConsumerState<_SubscriptionCard> createState() => _SubscriptionCardState();
}

class _SubscriptionCardState extends ConsumerState<_SubscriptionCard> {
  bool busy = false;
  bool _progress = false;
  SubscriptionFailure? _failure;

  @override
  void didUpdateWidget(_SubscriptionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.row.lastUpdatedAt != oldWidget.row.lastUpdatedAt ||
        widget.row.urlSecretKey != oldWidget.row.urlSecretKey) {
      _failure = null;
    }
  }

  Future<void> run(
    Future<void> Function() action, {
    bool progress = true,
  }) async {
    if (busy) return;
    setState(() {
      busy = true;
      _progress = progress;
      _failure = null;
    });
    try {
      await action();
    } on SubscriptionFailure catch (f) {
      if (mounted) {
        setState(() => _failure = f);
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
    final sources =
        ref.watch(subscriptionsProvider).value ?? const <SubscriptionRow>[];
    final index = sources.indexWhere(
      (s) => s.id == r.id && s.urlSecretKey == r.urlSecretKey,
    );
    final repo = ref.read(subscriptionRepositoryProvider);
    final error = SubscriptionFailureCode.values
        .where((v) => v.name == r.lastError)
        .firstOrNull;
    final failure =
        _failure ?? (error == null ? null : SubscriptionFailure(error));
    final explanation = failure == null
        ? null
        : subscriptionFailureText(l, failure);
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final support = providerLink(r.supportUrl);
    final page = providerLink(r.webPageUrl);
    final hidden =
        ref.watch(optionProvider(SubscriptionHeaders.hideUrlKey(r.id))).value ==
        'on';
    Future<void> inspect() async {
      final db = ref.read(appDatabaseProvider);
      final inspection = await repo.inspect(r.id);
      final response = inspection.response;
      final stored = await db.serverNodesDao.bySubscription(r.id);
      final enabled = await db.settingsDao.get('vpn.useProfileRules') != 'off';
      if (!context.mounted) return;
      final meta = response.metadata;
      final missing = SubscriptionRepository.missingProfiles(
        stored,
        inspection,
      );
      final parsed = response.parsed;
      final nodes = parsed.nodes;
      final before = stored.where((n) => n.kind == NodeRows.kindServer);
      final saved = before
          .map((n) => n.providerJson ?? n.rawSource)
          .where((raw) => raw.trimLeft().startsWith('{'));
      final received = [
        ...response.providerProfiles.values,
        for (final e in nodes)
          if (e.node is XrayJsonNode) e.node.rawSource,
      ];
      int countRules(Iterable<String> profiles) {
        var total = 0;
        for (final raw in profiles) {
          final route = Json.map(Json.map(Json.tryDecode(raw))?['routing']);
          total += Json.list(route?['rules'])?.length ?? 0;
        }
        return total;
      }

      final format = switch (parsed.format) {
        SubscriptionFormat.xrayJsonArray ||
        SubscriptionFormat.xrayJsonObject => 'JSON',
        SubscriptionFormat.plainLinks => l.inspectPlain,
        SubscriptionFormat.base64Links => 'Base64',
        SubscriptionFormat.wireguardConfig => 'WireGuard (.conf)',
      };
      final lines = [
        if (response.viaFallback) l.fallbackUsed,
        l.inspectStored(saved.length, countRules(saved), before.length),
        l.inspectResponse(received.length, countRules(received), nodes.length),
        l.inspectFormat([format, ?response.contentType].join(' · ')),
        if (response.additionalFormat != null ||
            response.additionalFailure != null)
          l.inspectSupplement(response.extraCount),
        l.inspectMetadata(
          meta.hwid.active ? l.inspectYes : l.inspectNo,
          meta.refillAt != null ? l.inspectYes : l.inspectNo,
        ),
        if (parsed.failures.isNotEmpty)
          l.invalidEntries(
            parsed.failures.take(10).map((f) => f.position).join(', '),
          ),
        if (response.additionalFailure case final code?) ...[
          l.inspectNotFound,
          if (const {
            SubscriptionFailureCode.noConnection,
            SubscriptionFailureCode.dnsFailure,
            SubscriptionFailureCode.timeout,
            SubscriptionFailureCode.tlsError,
            SubscriptionFailureCode.rateLimited,
            SubscriptionFailureCode.serverError,
          }.contains(code))
            subscriptionFailureText(l, SubscriptionFailure(code)).title,
        ] else if (received.isEmpty)
          l.inspectLinks,
        if (!enabled) l.inspectRulesDisabled,
        if (missing.isNotEmpty)
          l.fillExplanation
        else if (received.isNotEmpty && parsed.failures.isEmpty)
          l.inspectChange,
      ];
      // Не оставляем за результатом бесконечную анимацию загрузки.
      setState(() => busy = false);
      final fill = await showDialog<bool>(
        context: context,
        builder: (ctx) => SurfaceAlert(
          title: Text(l.inspectSubscription),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final line in lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(line),
                ),
            ],
          ),
          actions: [
            if (missing.isNotEmpty)
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l.fillProfiles(missing.length)),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(MaterialLocalizations.of(ctx).closeButtonLabel),
            ),
          ],
        ),
      );
      if (fill == true && context.mounted) {
        await repo.fillMissing(r, missing);
        if (context.mounted) {
          notice(context, l.refreshDone(r.name), kind: NoticeKind.success);
        }
      }
    }

    Future<void> refresh() async {
      await repo.refresh(r.id);
      if (context.mounted) {
        notice(context, l.refreshDone(r.name), kind: NoticeKind.success);
      }
    }

    Future<void> rename() async {
      final n = await editText(context, l.renameAction, r.name);
      if (n != null && n.isNotEmpty) await repo.rename(r.id, n);
    }

    Widget link(Uri uri, String label, IconData icon) => ListTile(
      leading: Icon(icon, size: 21, color: c.secondary),
      title: Text(label),
      trailing: const Icon(Icons.open_in_new_rounded, size: 18),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      onTap: busy
          ? null
          : () => run(
              () =>
                  confirmProviderLink(context, r, uri, account: uri != support),
              progress: false,
            ),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(15),
    );
    final update = FilledButton.icon(
      key: const Key('subscription-refresh'),
      onPressed: busy ? null : () => run(refresh),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 49),
        backgroundColor: c.secondary,
        foregroundColor: c.onSecondary,
        shape: shape,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      ),
      icon: const Icon(Icons.refresh_rounded, size: 19),
      label: Text(l.refreshAction, textAlign: TextAlign.center),
    );
    final edit = OutlinedButton.icon(
      onPressed: busy ? null : () => run(rename),
      style: OutlinedButton.styleFrom(
        foregroundColor: c.onSurface,
        shape: shape,
        side: BorderSide(color: c.onSurface.withValues(alpha: .17)),
        minimumSize: const Size(0, 49),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12),
      ),
      icon: const Icon(Icons.edit_outlined, size: 18),
      label: Text(l.renameAction, textAlign: TextAlign.center),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SubscriptionSummary(r, count: widget.count),
        if (explanation != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: FailureDescription(explanation.title, explanation.action),
          ),
        if (busy && _progress) const LinearProgressIndicator(),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth <
                292 * MediaQuery.textScalerOf(context).scale(14) / 14) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [update, const SizedBox(height: 8), edit],
              );
            }
            return Row(
              children: [
                Expanded(flex: 45, child: update),
                const SizedBox(width: 9),
                Expanded(flex: 55, child: edit),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        Material(
          color: c.onSurface.withValues(alpha: .045),
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                key: const Key('inspect-subscription'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                leading: Icon(
                  Icons.fact_check_outlined,
                  size: 21,
                  color: c.secondary,
                ),
                title: Text(l.inspectSubscription),
                subtitle: Text(l.inspectNote),
                onTap: busy ? null : () => run(inspect),
              ),
              OptionHelp(
                title: l.providerOptionsTitle,
                message: l.providerOptionsHint,
                child: ListTile(
                  key: const Key('subscription-options'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  leading: Icon(
                    Icons.settings_outlined,
                    size: 21,
                    color: c.secondary,
                  ),
                  title: Text(l.providerOptionsTitle),
                  subtitle: Text(l.providerOptionsHint),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: busy ? null : () => openProviderOptions(context, r),
                ),
              ),
              SubscriptionScheduleTile(initial: r, enabled: !busy),
              OptionHelp(
                title: l.replaceAddress,
                message: l.replaceHint,
                child: ListTile(
                  key: const Key('subscription-replace'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  leading: Icon(
                    Icons.edit_note_rounded,
                    size: 21,
                    color: c.secondary,
                  ),
                  title: Text(l.replaceAddress),
                  subtitle: Text(l.replaceHint),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: busy
                      ? null
                      : () => run(widget.changeAddress, progress: false),
                ),
              ),
              FallbackAddressTile(source: r, repository: repo, enabled: !busy),
              if (r.routingHint != null)
                ProviderDetails(
                  source: r,
                  repository: repo,
                  run: busy ? null : (action) => run(action, progress: false),
                ),
              if (index >= 0 && sources.length > 1)
                OptionHelp(
                  title: l.providerOptionsOrder,
                  message: l.tipOrder,
                  child: ListTile(
                    key: const Key('subscription-order'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    leading: Icon(
                      Icons.swap_vert_rounded,
                      size: 21,
                      color: c.secondary,
                    ),
                    title: Text(l.providerOptionsOrder),
                    subtitle: Text(
                      l.providerOptionsPosition(index + 1, sources.length),
                    ),
                    onTap: busy
                        ? null
                        : () => _moveSource(
                            context,
                            ref,
                            r,
                            index,
                            sources.length,
                          ),
                  ),
                ),
              ListTile(
                key: const Key('subscription-share'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                leading: Icon(
                  hidden ? Icons.lock_outline_rounded : Icons.devices_rounded,
                  size: 21,
                  color: c.secondary,
                ),
                title: Text(
                  hidden ? l.providerPrivateTitle : l.providerOptionsShare,
                ),
                subtitle: Text(
                  hidden ? l.providerPrivateHint : l.providerOptionsShareHint,
                ),
                onTap: busy
                    ? null
                    : () => run(
                        () => shareSubscription(context, r, repo),
                        progress: false,
                      ),
              ),
              if (support != null)
                link(support, l.supportAction, Icons.support_agent_rounded),
              if (page != null && page != support)
                link(page, l.pageAction, Icons.open_in_new_rounded),
              if (page != null || support != null)
                Divider(
                  indent: 12,
                  endIndent: 12,
                  color: c.onSurface.withValues(alpha: .09),
                ),
              ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                childrenPadding: const EdgeInsets.only(bottom: 8),
                iconColor: c.secondary,
                leading: Icon(Icons.tune_rounded, size: 21, color: c.secondary),
                title: Text(l.advancedSettings),
                children: [
                  OptionHelp(
                    title: l.hwidLabel,
                    message: l.tipHwid,
                    child: SwitchListTile(
                      title: Text(l.hwidLabel),
                      subtitle: Text(l.hwidHint),
                      value: r.hwidEnabled,
                      onChanged: busy
                          ? null
                          : (v) => run(
                              () => repo.setHwidEnabled(r.id, enabled: v),
                            ),
                    ),
                  ),
                  OptionHelp(
                    title: l.agentLabel,
                    message: l.tipAgent,
                    child: ListTile(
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
                                valid: (text) =>
                                    text.isEmpty ||
                                    SubscriptionRepository.validAgent(text),
                              );
                              if (v != null && !v.contains(RegExp(r'[\r\n]'))) {
                                await db.subscriptionsDao.patch(
                                  r.id,
                                  SubscriptionsCompanion(
                                    userAgentOverride: Value(
                                      v.isEmpty ? null : v,
                                    ),
                                  ),
                                );
                              }
                            }),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
