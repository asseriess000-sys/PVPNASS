import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/vpn/session_engine.dart';
import 'package:pvpnass/domain/nodes/node_name.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/failure_text.dart';
import 'package:pvpnass/features/home/appearance_settings.dart';
import 'package:pvpnass/features/home/connection_card.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/server_groups.dart';
import 'package:pvpnass/features/home/server_name.dart';
import 'package:pvpnass/features/home/server_tile.dart';
import 'package:pvpnass/features/home/workspace_shell.dart';
import 'package:pvpnass/features/import/import_dialog.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_card.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final servers = ref.watch(serverListProvider);
    Future<void> openImport([ImportSource source = ImportSource.input]) =>
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => ImportDialog(source: source),
        );
    return WorkspaceShell(
      onImport: openImport,
      home: GlowBackground(
        child: SafeArea(
          bottom:
              !servers.hasValue ||
              servers.requireValue.isEmpty ||
              MediaQuery.sizeOf(context).width >= 900,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Padding(
                padding: const EdgeInsets.all(PvSpace.md),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/images/logo.png',
                          cacheWidth:
                              (48 * MediaQuery.devicePixelRatioOf(context))
                                  .ceil(),
                          width: 44,
                          height: 44,
                          excludeFromSemantics: true,
                        ),
                        const SizedBox(width: PvSpace.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.appTitle,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontSize: 22,
                                ),
                              ),
                              Text(
                                l.appSubtitle,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.tune, semanticLabel: l.appearance),
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(
                                AppLocalizations.of(context).appearance,
                              ),
                              scrollable: true,
                              content: const AppearanceSettings(),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: Text(
                                    MaterialLocalizations.of(context)
                                        .closeButtonLabel,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: PvSpace.md),
                    Expanded(
                      child: servers.when(
                        error: (_, _) => Center(child: Text(l.storageFailed)),
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        data: (rows) => rows.isEmpty
                            ? _Welcome(openImport)
                            : _Dashboard(rows: rows, onImport: openImport),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Welcome extends ConsumerWidget {
  const _Welcome(this.open);
  final void Function(ImportSource) open;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.introTitle,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: c.secondary,
                        ),
                      ),
                    ),
                    PopupMenuButton<LanguagePreference>(
                      initialValue: ref.watch(appPreferencesProvider).language,
                      onSelected: ref
                          .read(appPreferencesProvider.notifier)
                          .setLanguage,
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: LanguagePreference.system,
                          child: Text(l.languageSystem),
                        ),
                        PopupMenuItem(
                          value: LanguagePreference.russian,
                          child: Text(l.languageRussian),
                        ),
                        PopupMenuItem(
                          value: LanguagePreference.english,
                          child: Text(l.languageEnglish),
                        ),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 6,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.language_rounded,
                              size: 18,
                              semanticLabel: l.settingsLanguage,
                            ),
                            const SizedBox(width: 6),
                            Text(lang.toUpperCase()),
                            const Icon(Icons.expand_more, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        c.primary.withValues(alpha: .26),
                        c.primary.withValues(alpha: 0),
                      ],
                    ),
                  ),
                  child: Image.asset(
                    'assets/images/logo.png',
                    cacheWidth: (96 * MediaQuery.devicePixelRatioOf(context))
                        .ceil(),
                    width: 80,
                    height: 80,
                    excludeFromSemantics: true,
                  ),
                ),
                Text(
                  l.homeEmptyTitle,
                  style: theme.textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 404),
                  child: Text(
                    l.homeEmptyBody,
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, box) {
                    final width =
                        box.maxWidth >=
                            MediaQuery.textScalerOf(context).scale(410)
                        ? (box.maxWidth - 12) / 2
                        : box.maxWidth;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        for (final (source, icon, label) in [
                          (
                            ImportSource.clipboard,
                            Icons.content_paste_rounded,
                            l.pasteLink,
                          ),
                          (
                            ImportSource.input,
                            Icons.add_link_rounded,
                            l.importTitle,
                          ),
                          (
                            ImportSource.qr,
                            Icons.qr_code_rounded,
                            Platform.isAndroid ? l.qrAction : l.qrImage,
                          ),
                          (
                            ImportSource.file,
                            Icons.folder_open_rounded,
                            l.filesAction,
                          ),
                        ])
                          SizedBox(
                            width: width,
                            child: source == ImportSource.clipboard
                                ? GlassButton(
                                    onPressed: () => open(source),
                                    icon: Icon(icon),
                                    label: Text(
                                      label,
                                      textAlign: TextAlign.center,
                                    ),
                                  )
                                : OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: c.onSurface,
                                      minimumSize: const Size(0, 48),
                                      side: BorderSide(color: c.outlineVariant),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    onPressed: () => open(source),
                                    icon: Icon(icon, color: c.secondary),
                                    label: Text(
                                      label,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_outline_rounded, size: 16),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l.privateLink,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dashboard extends ConsumerStatefulWidget {
  const _Dashboard({required this.rows, required this.onImport});
  final List<ServerNodeRow> rows;
  final VoidCallback onImport;

  @override
  ConsumerState<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<_Dashboard> {
  String _query = '';
  int _tab = 0;
  final _search = TextEditingController();
  late List<ServerGroup> _groups = ServerGroup.collect(widget.rows);
  late Map<int, ServerNodeRow> _byId = {
    for (final row in widget.rows) row.id: row,
  };
  final _names = <String, NodeName>{};
  NodeName _name(String raw) =>
      _names.putIfAbsent(raw, () => NodeName.parse(raw));

  @override
  void didUpdateWidget(_Dashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rows == oldWidget.rows) return;
    _groups = ServerGroup.collect(widget.rows);
    _byId = {for (final row in widget.rows) row.id: row};
    if (_names.isNotEmpty) {
      final live = widget.rows.map((r) => r.name).toSet();
      _names.removeWhere((name, _) => !live.contains(name));
    }
    if (_group != -1 &&
        !widget.rows.any((r) => (r.subscriptionId ?? 0) == _group)) {
      _group = -1;
    }
  }

  @override
  void dispose() {
    _probes?.cancelMeasurements();
    _search.dispose();
    super.dispose();
  }

  SessionEngine? _probes;
  final _testing = <int>{};
  bool _refreshing = false;

  Future<void> _refresh(List<SubscriptionRow> subs, int? preferred) async {
    if (_refreshing || subs.isEmpty) return;
    final l = AppLocalizations.of(context);
    final target = subs.length == 1
        ? subs.single
        : await showDialog<SubscriptionRow>(
            context: context,
            builder: (ctx) => SimpleDialog(
              title: Text(l.refreshSubscription),
              children: [
                for (final sub in subs)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(ctx, sub),
                    child: Row(
                      children: [
                        Icon(
                          sub.id == preferred
                              ? Icons.check_circle_outline
                              : Icons.refresh,
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(sub.name)),
                      ],
                    ),
                  ),
              ],
            ),
          );
    if (!mounted || target == null) return;
    setState(() => _refreshing = true);
    try {
      await ref.read(subscriptionRepositoryProvider).refresh(target.id);
      if (mounted) {
        for (final row in widget.rows.where(
          (r) => r.subscriptionId == target.id,
        )) {
          _demoDelays.remove(row.id);
        }
        notice(context, l.refreshDone(target.name), kind: NoticeKind.success);
      }
    } on SubscriptionFailure catch (f) {
      final error = subscriptionFailureText(l, f);
      if (mounted) {
        notice(
          context,
          '${error.title} ${error.action}',
          kind: NoticeKind.error,
        );
      }
    } on Object {
      if (mounted) notice(context, l.storageFailed, kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _cancel() {
    _probes?.cancelMeasurements();
    setState(() {
      _batch++;
      _testing.clear();
      _measuring = false;
    });
  }

  Future<void> _run(
    List<ServerNodeRow> targets,
    Future<int?> Function(ServerNodeRow) measure,
  ) async {
    if (targets.isEmpty || _measuring) return;
    final l = AppLocalizations.of(context);
    final dao = ref.read(appDatabaseProvider).serverNodesDao;
    final generations = {
      for (final row in targets)
        row.subscriptionId: dao.generation(row.subscriptionId),
    };
    final batch = ++_batch;
    setState(() {
      _total = targets.length;
      _completed = 0;
      _measuring = true;
    });
    var next = 0;
    var answered = 0;
    Future<void> worker() async {
      while (mounted && batch == _batch && next < targets.length) {
        final target = targets[next++];
        final current = _byId[target.id];
        final valid =
            generations[target.subscriptionId] ==
                dao.generation(target.subscriptionId) &&
            current != null &&
            current.rawSource == target.rawSource &&
            current.providerJson == target.providerJson;
        if (valid) {
          setState(() => _testing.add(target.id));
          final ms = await measure(target);
          if (!mounted || batch != _batch) return;
          if (ms != null) answered++;
        }
        setState(() {
          _testing.remove(target.id);
          _completed++;
        });
      }
    }

    try {
      await Future.wait(
        List.generate(SessionEngine.probeLimit, (_) => worker()),
        eagerError: true,
      );
      if (mounted && batch == _batch) {
        notice(
          context,
          answered == 0 ? l.pingNone : l.pingSummary(answered, _total),
          kind: answered == 0
              ? NoticeKind.error
              : answered == _total
              ? NoticeKind.success
              : NoticeKind.info,
        );
      }
    } on Object {
      if (mounted && batch == _batch) {
        notice(context, l.storageFailed, kind: NoticeKind.error);
        _cancel();
      }
    } finally {
      if (mounted && batch == _batch) setState(() => _measuring = false);
    }
  }

  int _group = -1;
  int _sort = 0;
  bool _measuring = false;
  int _batch = 0;
  int _completed = 0;
  int _total = 0;
  final _demoDelays = <int, int>{};

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final selected = ref.watch(selectedServerProvider).value;
    final engine = ref.watch(vpnEngineProvider);
    _probes = engine is SessionEngine ? engine : null;
    for (final key in ProbeSettings.keys) {
      ref.listen(optionProvider(key), (previous, next) {
        if (!_measuring || previous?.hasValue != true || !next.hasValue) return;
        // Первая запись режима при замере просто помечает новый кэш.
        if (previous?.value == null &&
            key == ProbeSettings.mode &&
            next.value == 'keepAlive') {
          return;
        }
        if (previous?.value != next.value) _cancel();
      });
    }
    int? delay(ServerNodeRow? row) =>
        engine is SessionEngine ? row?.lastDelayMs : _demoDelays[row?.id];
    Future<int?> measure(ServerNodeRow row) async {
      if (engine is SessionEngine) return await engine.measure(row);
      final ms = 18 + row.id * 37 % 160;
      if (mounted) setState(() => _demoDelays[row.id] = ms);
      return ms;
    }

    final phase =
        ref.watch(sessionProvider.select((s) => s.value?.phase)) ??
        engine.current.phase;
    final active =
        phase == VpnPhase.connected ||
        phase == VpnPhase.connecting ||
        phase == VpnPhase.disconnecting;
    final selectedId = active ? engine.current.nodeId : selected;
    final current = _byId[selectedId];
    final subs = ref.watch(subscriptionsProvider).value ?? [];
    final theme = Theme.of(context);
    final sources = {
      if (widget.rows.any((r) => r.subscriptionId == null)) 0: l.manualGroup,
      for (final s in subs) s.id: s.name,
    };
    final options = <int, ServerGroup>{};
    final candidates = <ServerNodeRow>[];
    final targets = <ServerNodeRow>[];
    for (final group in _groups) {
      final first = group.first;
      if (_group != -1 && (first.subscriptionId ?? 0) != _group) continue;
      if (first.kind != NodeRows.kindServer) {
        if (_tab == 0 && _sort == 0 && _query.isEmpty) candidates.add(first);
        continue;
      }
      final variants = group.variants
          .where((r) => _tab != 1 || r.isFavorite)
          .toList();
      if (variants.isEmpty) continue;
      final matches = variants
          .where(
            (v) =>
                _query.isEmpty ||
                [
                  v.name,
                  v.protocol,
                  ?v.network,
                  ..._name(v.name).countryCodes,
                  if (v.id == group.balancer?.id) l.balancedProfile,
                  if (v.providerJson != null ||
                      v.rawSource.trimLeft().startsWith('{'))
                    'JSON',
                ].any((value) => value.toLowerCase().contains(_query)),
          )
          .toList();
      if (matches.isEmpty) continue;
      if (_tab == 2) {
        matches.sort(
          (a, b) => (delay(a) ?? 0x7fffffff).compareTo(delay(b) ?? 0x7fffffff),
        );
      }
      final row = _tab == 2
          ? matches.first
          : matches.where((r) => r.id == selectedId).firstOrNull ??
                matches.where((r) => r.isFavorite).firstOrNull ??
                matches.where((r) => r.id == group.balancer?.id).firstOrNull ??
                matches.first;
      targets.addAll(
        matches.where(
          (v) => v.address != 'demo.invalid' || engine is! SessionEngine,
        ),
      );
      candidates.add(row);
      options[row.id] = group;
    }
    final visible = candidates
        .where((r) => _tab != 2 || delay(r) != null)
        .toList();
    if (_sort != 0 || _tab == 2) {
      final names = {
        for (final row in visible) row.id: _name(row.name).sortKey,
      };
      visible.sort((a, b) {
        if (_sort == 2 || _tab == 2) {
          final d = (delay(a) ?? 0x7fffffff).compareTo(delay(b) ?? 0x7fffffff);
          if (d != 0) return d;
        }
        return names[a.id]!.compareTo(names[b.id]!);
      });
      if (_tab == 2 && visible.length > 5) visible.length = 5;
    }
    final subscription = subs
        .where((s) => s.id == current?.subscriptionId)
        .firstOrNull;
    final filteredSub = subs.where((s) => s.id == _group).firstOrNull;
    final shownSub = current == null
        ? (filteredSub ??
              (subs.length == 1 && _group != 0 ? subs.single : null))
        : subscription;
    // Стрелка относится к показанной подписке. Когда карточки нет,
    // сохраняем выбор источника и замер вручную добавленных серверов.
    final refreshTargets = shownSub != null
        ? [shownSub]
        : _group == 0
        ? <SubscriptionRow>[]
        : filteredSub != null
        ? [filteredSub]
        : subs;
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (refreshTargets.isNotEmpty)
          IconButton(
            onPressed: _refreshing || _measuring
                ? null
                : () => _refresh(refreshTargets, current?.subscriptionId),
            icon: _refreshing
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      semanticsLabel: l.refreshBusy,
                    ),
                  )
                : Icon(
                    Icons.refresh_rounded,
                    semanticLabel: refreshTargets.length == 1
                        ? l.refreshNamed(refreshTargets.single.name)
                        : l.refreshSubscription,
                  ),
          ),
        Semantics(
          hint: _measuring
              ? l.pingStop
              : engine is SessionEngine
              ? l.pingScope(targets.length)
              : l.demoPing,
          child: IconButton(
            onPressed: _measuring
                ? _cancel
                : targets.isEmpty || _refreshing
                ? null
                : () => _run(targets, measure),
            icon: Icon(
              _measuring ? Icons.stop_circle_outlined : Icons.speed,
              color: _measuring ? theme.colorScheme.secondary : null,
              semanticLabel: _measuring
                  ? l.pingProgress(_completed, _total)
                  : l.pingButton,
            ),
          ),
        ),
      ],
    );
    final connection = ConnectionCard(
      node: current,
      subscription: shownSub,
      actions: actions,
      delay: delay(current),
      balanced:
          current != null && _groups.any((g) => g.balancer?.id == current.id),
    );
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.serverList,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (sources.length > 1)
                PopupMenuButton<int>(
                  icon: Icon(
                    Icons.filter_list,
                    semanticLabel: l.sourceTooltip,
                    color: _group == -1 ? null : theme.colorScheme.secondary,
                  ),
                  initialValue: _group,
                  onSelected: (id) => setState(() => _group = id),
                  itemBuilder: (_) => [
                    for (final item in {-1: l.allGroups, ...sources}.entries)
                      CheckedPopupMenuItem(
                        value: item.key,
                        checked: item.key == _group,
                        child: Text(item.value),
                      ),
                  ],
                ),
              PopupMenuButton<int>(
                initialValue: _sort,
                icon: Icon(Icons.sort, semanticLabel: l.sortTooltip),
                enabled: _tab != 2,
                onSelected: (v) => setState(() => _sort = v),
                itemBuilder: (_) => [
                  for (final (i, t) in [
                    l.sortOrder,
                    l.sortName,
                    l.sortPing,
                  ].indexed)
                    PopupMenuItem(value: i, child: Text(t)),
                ],
              ),
              IconButton(
                onPressed: widget.onImport,
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                ),
                icon: Icon(Icons.add, semanticLabel: l.importTitle),
              ),
            ],
          ),
          if (_measuring) ...[
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _cancel,
                child: Text(l.pingProgress(_completed, _total)),
              ),
            ),
            LinearProgressIndicator(
              value: _completed / _total,
              semanticsLabel: l.measureLatency,
            ),
          ],
          if (sources[_group] case final title?)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: InputChip(
                label: Text(title, overflow: TextOverflow.ellipsis),
                onDeleted: () => setState(() => _group = -1),
              ),
            ),
          const SizedBox(height: 8),
          ServerTabs(index: _tab, onChanged: (i) => setState(() => _tab = i)),
          const SizedBox(height: 12),
          TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface,
            ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              hintText: l.searchServers,
              hintStyle: theme.textTheme.bodyMedium,
              prefixIcon: const Icon(Icons.search, size: 20),
              prefixIconConstraints: const BoxConstraints(minWidth: 40),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      icon: Icon(
                        Icons.close,
                        size: 18,
                        semanticLabel: MaterialLocalizations.of(context)
                            .clearButtonTooltip,
                      ),
                      onPressed: () => setState(() {
                        _search.clear();
                        _query = '';
                      }),
                    ),
            ),
          ),
        ],
      ),
    );
    final rows = visible.isEmpty
        ? SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    _tab == 1
                        ? Icons.star_outline_rounded
                        : _tab == 2
                        ? Icons.speed_rounded
                        : Icons.search_off_rounded,
                    size: 30,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _tab == 2 && candidates.isNotEmpty
                        ? l.noMeasurements
                        : _tab == 1 && _query.isEmpty && _group == -1
                        ? l.emptyFavorites
                        : l.noResults,
                    textAlign: TextAlign.center,
                  ),
                  if (_query.isNotEmpty || _group != -1 || _tab != 0)
                    TextButton(
                      onPressed: () => setState(() {
                        _tab = 0;
                        _group = -1;
                        _query = '';
                        _search.clear();
                      }),
                      child: Text(l.resetFilters),
                    ),
                ],
              ),
            ),
          )
        : SliverList.builder(
            itemCount: visible.length,
            itemBuilder: (context, index) {
              final row = visible[index];
              if (row.kind != NodeRows.kindServer) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  color: theme.colorScheme.onSurface.withValues(alpha: .035),
                  child: DefaultTextStyle(
                    style: theme.textTheme.bodySmall!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    child: ServerName(row.name, section: true),
                  ),
                );
              }
              return Material(
                type: MaterialType.transparency,
                key: ValueKey(row.id),
                child: ServerTile(
                  row: row,
                  group: options[row.id]!,
                  selected: selectedId == row.id,
                  active: active,
                  delay: delay(row),
                  measure: _measuring ? null : measure,
                  testing: options[row.id]!.variants.any(
                    (v) => _testing.contains(v.id),
                  ),
                ),
              );
            },
          );
    if (MediaQuery.sizeOf(context).width >= 900) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SingleChildScrollView(primary: false, child: connection),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: GlassCard(
              padding: EdgeInsets.zero,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final fixed =
                      constraints.maxHeight > 450 &&
                      MediaQuery.textScalerOf(context).scale(14) <= 18;
                  final list = CustomScrollView(
                    slivers: [
                      if (!fixed) SliverToBoxAdapter(child: header),
                      rows,
                    ],
                  );
                  return fixed
                      ? Column(
                          children: [
                            header,
                            Expanded(child: list),
                          ],
                        )
                      : list;
                },
              ),
            ),
          ),
        ],
      );
    }
    // Один список на всю высоту окна — колёсико не застревает между панелями.
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: connection),
        const SliverToBoxAdapter(child: SizedBox(height: 14)),
        DecoratedSliver(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(PvRadii.md),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(child: header),
              rows,
              const SliverToBoxAdapter(child: SizedBox(height: 6)),
            ],
          ),
        ),
        // extendBody сообщает высоту меню вместе с областью системных жестов.
        SliverToBoxAdapter(
          child: SizedBox(height: MediaQuery.paddingOf(context).bottom),
        ),
      ],
    );
  }
}
