import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/subscription_refresh.dart';
import 'package:pvpnass/app/subscription_worker.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/subscription_schedule.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/failure_text.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/subscriptions/provider_options_screen.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class SubscriptionScheduleTile extends StatelessWidget {
  const SubscriptionScheduleTile({
    this.initial,
    this.enabled = true,
    super.key,
  });
  final SubscriptionRow? initial;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return OptionHelp(
      title: l.scheduleTitle,
      message: l.tipSchedule,
      child: ListTile(
        key: const Key('subscription-schedule'),
        enabled: enabled,
        leading: const Icon(Icons.schedule_rounded),
        title: Text(l.scheduleTitle),
        subtitle: Text(l.scheduleHint),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: !enabled
            ? null
            : () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => SubscriptionScheduleScreen(initial: initial),
                ),
              ),
      ),
    );
  }
}

class SubscriptionScheduleScreen extends ConsumerStatefulWidget {
  const SubscriptionScheduleScreen({this.initial, super.key});
  final SubscriptionRow? initial;

  @override
  ConsumerState<SubscriptionScheduleScreen> createState() =>
      _SubscriptionScheduleState();
}

class _SubscriptionScheduleState
    extends ConsumerState<SubscriptionScheduleScreen>
    with WidgetsBindingObserver {
  late final Stream<Map<String, String>> settings;
  late final StreamSubscription<VpnSession> sessions;
  final selected = <int, String>{};
  RefreshBatch? running;
  RefreshBatch? last;
  int total = 0;
  bool writing = false;
  bool available = true;
  Timer? ticker;
  bool get busy => writing || running != null;

  @override
  void initState() {
    super.initState();
    settings = SubscriptionSchedule.watch(ref.read(appDatabaseProvider));
    sessions = ref.read(vpnEngineProvider).changes.listen((session) {
      if (!canServiceSubscriptions(session)) running?.stop();
    });
    if (widget.initial case final source?) {
      selected[source.id] = source.urlSecretKey;
    }
    WidgetsBinding.instance.addObserver(this);
    _tick();
  }

  // Достаточно обновлять относительную подпись в открытом окне раз в минуту.
  void _tick() {
    ticker?.cancel();
    ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _tick();
      if (mounted) setState(() {});
    } else {
      ticker?.cancel();
      if (state == AppLifecycleState.paused) running?.stop();
    }
  }

  @override
  void dispose() {
    ticker?.cancel();
    running?.stop();
    unawaited(sessions.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<bool> confirm(String title, String detail, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => SurfaceAlert(
          title: Text(title),
          content: Text(detail),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              key: const Key('schedule-confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> preference(String key, bool enabled) async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    final db = ref.read(appDatabaseProvider);
    final now = ref.read(subscriptionClockProvider);
    if (key == SubscriptionSchedule.background &&
        enabled &&
        !await confirm(l.scheduleBackground, l.scheduleConsent, l.saveAction)) {
      return;
    }
    if (!mounted) return;
    setState(() => writing = true);
    try {
      await db.settingsDao.put(key, enabled ? 'on' : 'off');
      final values = await SubscriptionSchedule.read(db);
      final next = SubscriptionSchedule.next(
        await db.subscriptionsDao.all(),
        values,
        now(),
      );
      available = await SubscriptionJobs.schedule(values, next);
      if (!available && key == SubscriptionSchedule.background && enabled) {
        // Не показываем фоновую работу как включённую, когда ОС отклонила
        // первый запрос. Более строгий выбор сети при этом сохраняется.
        await db.settingsDao.put(key, 'off');
      }
    } on Object {
      if (mounted) notice(context, l.storageFailed, kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => writing = false);
    }
  }

  Future<void> refresh(List<SubscriptionRow> rows) async {
    if (busy || rows.isEmpty) return;
    final l = AppLocalizations.of(context);
    final engine = ref.read(vpnEngineProvider);
    bool idle() => mounted && canServiceSubscriptions(engine.current);
    if (!await confirm(
          l.scheduleConfirm,
          l.scheduleDetails(rows.length),
          l.refreshAction,
        ) ||
        !mounted) {
      return;
    }
    if (!idle()) {
      notice(context, l.scheduleActive, kind: NoticeKind.error);
      return;
    }
    final batch = RefreshBatch();
    setState(() {
      total = rows.length;
      last = null;
      running = batch;
    });
    try {
      await batch.run(
        ref.read(subscriptionRepositoryProvider),
        rows,
        scheduled: false,
        idle: idle,
        progress: () {
          if (mounted) setState(() {});
        },
      );
    } on Object {
      batch.stop();
      if (mounted) notice(context, l.storageFailed, kind: NoticeKind.error);
    } finally {
      if (mounted) {
        setState(() {
          selected.removeWhere((id, _) => batch.success.contains(id));
          running = null;
          last = batch;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = ref.watch(subscriptionsProvider);
    final session = ref.watch(sessionProvider.select((s) => s.value?.phase));
    final idle = canServiceSubscriptions(ref.read(vpnEngineProvider).current);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.scheduleTitle),
        actions: [
          IconButton(
            tooltip: l.scheduleRecheck,
            onPressed: busy
                ? null
                : () {
                    ref.invalidate(subscriptionsProvider);
                    setState(() {});
                  },
            icon: const Icon(Icons.replay_rounded),
          ),
        ],
      ),
      body: GlowBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: StreamBuilder<Map<String, String>>(
                stream: settings,
                builder: (context, state) {
                  if (state.hasError || rows.hasError) {
                    return Center(child: Text(l.storageFailed));
                  }
                  if (!state.hasData || !rows.hasValue) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return body(
                    state.requireData,
                    rows.requireValue,
                    idle && session != VpnPhase.connecting,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget body(
    Map<String, String> values,
    List<SubscriptionRow> rows,
    bool idle,
  ) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final android = theme.platform == TargetPlatform.android;
    final now = ref.read(subscriptionClockProvider)();
    final list = rows.map((r) => SubscriptionDue(r, values)).toList();
    bool marked(SubscriptionRow row) => selected[row.id] == row.urlSecretKey;
    final selection = rows.where(marked).toList();
    final background = values[SubscriptionSchedule.background] == 'on';
    void choose(bool Function(SubscriptionDue item) keep) {
      setState(() {
        selected.clear();
        for (final item in list.where(keep)) {
          selected[item.row.id] = item.row.urlSecretKey;
        }
      });
    }

    Widget select(
      String key,
      String text,
      bool Function(SubscriptionDue) keep,
    ) => OutlinedButton(
      key: ValueKey('schedule-$key'),
      onPressed: busy ? null : () => choose(keep),
      child: Text(text, textAlign: TextAlign.center),
    );

    final tools = Frost(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(l.scheduleHint, style: theme.textTheme.bodyMedium),
          if (android) ...[
            OptionHelp(
              title: l.scheduleBackground,
              message: l.tipRefreshBackground,
              child: SwitchListTile(
                key: const Key('schedule-background'),
                contentPadding: EdgeInsets.zero,
                title: Text(l.scheduleBackground),
                value: background,
                onChanged: busy
                    ? null
                    : (v) => preference(SubscriptionSchedule.background, v),
              ),
            ),
            Text(l.scheduleBackgroundHint, style: theme.textTheme.bodySmall),
            if (background) ...[
              OptionHelp(
                title: l.scheduleUnmetered,
                message: l.scheduleUnmeteredHint,
                child: SwitchListTile(
                  key: const Key('schedule-unmetered'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.scheduleUnmetered),
                  value: values[SubscriptionSchedule.unmetered] == 'on',
                  onChanged: busy
                      ? null
                      : (v) => preference(SubscriptionSchedule.unmetered, v),
                ),
              ),
              Text(l.scheduleUnmeteredHint, style: theme.textTheme.bodySmall),
            ],
            if (!available)
              Text(
                l.scheduleUnavailable,
                style: TextStyle(color: theme.colorScheme.error),
              ),
          ],
          if (list.isEmpty)
            Text(l.scheduleEmpty)
          else ...[
            if (!idle) Text(l.scheduleDelayed),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                select('due', l.scheduleDue, (item) => item.dueAt(now)),
                select(
                  'errors',
                  l.scheduleErrors,
                  (item) => item.row.lastError != null,
                ),
                select('all', l.scheduleAll, (_) => true),
                if (selection.isNotEmpty)
                  select('clear', l.scheduleClear, (_) => false),
              ],
            ),
            if (running case final batch?) ...[
              LinearProgressIndicator(value: batch.completed / total),
              Text(l.scheduleProgress(batch.completed, total)),
              OutlinedButton(
                key: const Key('schedule-stop'),
                onPressed: batch.stop,
                child: Text(l.scheduleStop),
              ),
            ] else ...[
              FilledButton(
                key: const Key('schedule-update'),
                onPressed: busy || selection.isEmpty || !idle
                    ? null
                    : () => refresh(selection),
                child: Text(
                  l.scheduleRefresh(selection.length),
                  textAlign: TextAlign.center,
                ),
              ),
              if (last case final result?) ...[
                if (result.stopped) Text(l.scheduleStopped),
                Text(
                  l.scheduleResults(
                    result.success.length,
                    result.failed.length,
                    total - result.success.length - result.failed.length,
                  ),
                ),
              ],
            ],
          ],
        ],
      ),
    );

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
      itemCount: list.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, index) {
        if (index == 0) return tools;
        final item = list[index - 1];
        final row = item.row;
        return _ScheduleCard(
          key: ValueKey('schedule-entry-${row.id}'),
          item: item,
          now: now,
          busy: busy,
          selected: marked(row),
          toggle: (value) => setState(() {
            if (value) {
              selected[row.id] = row.urlSecretKey;
            } else {
              selected.remove(row.id);
            }
          }),
        );
      },
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.item,
    required this.now,
    required this.busy,
    required this.selected,
    required this.toggle,
    super.key,
  });
  final SubscriptionDue item;
  final DateTime now;
  final bool busy;
  final bool selected;
  final ValueChanged<bool> toggle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final m = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final row = item.row;
    String stamp(DateTime value) {
      final local = value.toLocal();
      return [
        m.formatCompactDate(local),
        m.formatTimeOfDay(
          TimeOfDay.fromDateTime(local),
          alwaysUse24HourFormat: true,
        ),
      ].join('  ');
    }

    final error = SubscriptionFailureCode.values
        .where((code) => code.name == row.lastError)
        .firstOrNull;
    final source = item.provider
        ? l.scheduleFromProvider
        : item.personal
        ? l.scheduleFromPersonal
        : l.scheduleFromGlobal;
    final period = item.period.inMinutes == 30
        ? l.providerOptionsHalfSchedule
        : l.intervalHours(item.period.inHours);
    final next = !item.enabled
        ? l.refreshOff
        : item.dueAt(now)
        ? l.scheduleDue
        : error != null
        ? l.scheduleRetry(stamp(item.next!))
        : l.scheduleNext(stamp(item.next!));
    return Frost(
      highlight: selected,
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          CheckboxListTile(
            key: ValueKey('schedule-select-${row.id}'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: selected,
            title: Text(row.name, maxLines: 3, overflow: TextOverflow.ellipsis),
            subtitle: Text(l.subNumber(row.id.toString())),
            onChanged: busy ? null : (value) => toggle(value ?? false),
          ),
          Text(
            next,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.secondary,
            ),
          ),
          if (item.enabled) Text([source, period].join(' · ')),
          Text(
            row.lastUpdatedAt == null
                ? l.schedulePending
                : l.scheduleLast(stamp(row.lastUpdatedAt!)),
          ),
          if (error != null) ...[
            if (row.lastAttemptAt case final attempt?)
              Text(l.scheduleAttempt(stamp(attempt))),
            Text(
              subscriptionFailureText(l, SubscriptionFailure(error)).title,
              style: TextStyle(color: theme.colorScheme.error),
            ),
            Text(
              subscriptionFailureText(l, SubscriptionFailure(error)).action,
              style: theme.textTheme.bodySmall,
            ),
          ],
          TextButton(
            key: ValueKey('schedule-options-${row.id}'),
            onPressed: busy ? null : () => openProviderOptions(context, row),
            child: Text(
              l.providerOptionsTitle,
              semanticsLabel: l.scheduleSource(row.name),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
