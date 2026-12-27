import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app_updates.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/session_engine.dart';
import 'package:pvpnass/domain/nodes/node_name.dart';
import 'package:pvpnass/domain/settings/home_actions.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/failure_text.dart';
import 'package:pvpnass/features/home/active_outbounds.dart';
import 'package:pvpnass/features/home/automatic_choice.dart';
import 'package:pvpnass/features/home/choose_server.dart';
import 'package:pvpnass/features/home/connection_card.dart';
import 'package:pvpnass/features/home/home_actions.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/inline_source.dart';
import 'package:pvpnass/features/home/latency_filter.dart';
import 'package:pvpnass/features/home/latency_indicator.dart';
import 'package:pvpnass/features/home/network_filter.dart';
import 'package:pvpnass/features/home/server_folders.dart';
import 'package:pvpnass/features/home/server_group_snapshot.dart';
import 'package:pvpnass/features/home/server_groups.dart';
import 'package:pvpnass/features/home/server_name.dart';
import 'package:pvpnass/features/home/server_tile.dart';
import 'package:pvpnass/features/home/theme_studio.dart';
import 'package:pvpnass/features/home/welcome.dart';
import 'package:pvpnass/features/home/workspace_shell.dart';
import 'package:pvpnass/features/import/import_dialog.dart';
import 'package:pvpnass/features/settings/about_panel.dart';
import 'package:pvpnass/features/settings/selectors.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _serversOpen = false;
  void _showServers() => setState(() => _serversOpen = true);
  void _showHome() {
    // Уведомление о замере не должно закрывать выбор сервера на главной.
    if (_serversOpen) ScaffoldMessenger.of(context).removeCurrentSnackBar();
    setState(() => _serversOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final servers = ref.watch(serverListProvider);
    Future<void> openImport([
      ImportSource source = ImportSource.input,
      String? initial,
    ]) => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ImportDialog(source: source, initial: initial),
    );
    final hasData =
        servers.value?.isNotEmpty == true ||
        ref.watch(subscriptionsProvider).value?.isNotEmpty == true;
    final loaded =
        servers.hasValue && ref.watch(subscriptionsProvider).hasValue;
    if (_serversOpen && !hasData && loaded) _serversOpen = false;
    final narrow = MediaQuery.sizeOf(context).width < 680;
    final aura =
        ref.watch(auraProvider) && (servers.value?.isNotEmpty ?? false);
    final hideBrand = aura && ref.watch(studioProvider)['logo'] == 'off';
    final listOpen =
        narrow && _serversOpen && (servers.value?.isNotEmpty ?? false);
    final phone = aura && narrow;
    return WorkspaceShell(
      onServers: narrow && (servers.value?.isNotEmpty ?? false)
          ? _showServers
          : null,
      onHome: _showHome,
      unlocked: hasData,
      onImport: openImport,
      home: !hasData
          ? loaded
                ? WelcomeScreen(
                    onImport: (source, [initial]) => showDialog<void>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => ImportDialog(
                        initial: initial,
                        source: source,
                        subscriptionOnly: true,
                      ),
                    ),
                  )
                : Center(
                    child:
                        servers.hasError ||
                            ref.watch(subscriptionsProvider).hasError
                        ? const _StorageFailure()
                        : const CircularProgressIndicator(),
                  )
          : GlowBackground(
              child: SafeArea(
                bottom:
                    !servers.hasValue ||
                    servers.requireValue.isEmpty ||
                    MediaQuery.sizeOf(context).width >= 900,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1280),
                    child: Padding(
                      padding: phone
                          ? listOpen
                                ? const EdgeInsets.fromLTRB(16, 10, 16, 0)
                                : const EdgeInsets.fromLTRB(20, 6, 20, 18)
                          : const EdgeInsets.all(PvSpace.md),
                      child: Column(
                        children: [
                          if (!listOpen)
                            Row(
                              children: [
                                if (!hideBrand)
                                  Image.asset(
                                    'assets/images/logo.png',
                                    cacheWidth:
                                        (48 *
                                                MediaQuery.devicePixelRatioOf(
                                                  context,
                                                ))
                                            .ceil(),
                                    width: phone
                                        ? 30
                                        : aura
                                        ? 32
                                        : 44,
                                    height: phone
                                        ? 30
                                        : aura
                                        ? 32
                                        : 44,
                                    excludeFromSemantics: true,
                                  ),
                                SizedBox(width: phone ? 10 : PvSpace.sm),
                                Expanded(
                                  child: hideBrand
                                      ? const SizedBox.shrink()
                                      : Text(
                                          l.appTitle,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: .6,
                                                fontSize: phone ? 16 : 20,
                                              ),
                                        ),
                                ),
                                if (ref.watch(
                                      updateProvider.select((s) => s.asset),
                                    )
                                    case final asset?)
                                  if (MediaQuery.sizeOf(context).width >= 550)
                                    FilledButton.icon(
                                      onPressed: () =>
                                          showRelease(context, asset),
                                      icon: const Icon(
                                        Icons.system_update_alt_rounded,
                                      ),
                                      label: Text(
                                        [
                                          l.updateReady,
                                          asset.version.name,
                                        ].join(' · '),
                                      ),
                                    )
                                  else
                                    IconButton.filled(
                                      onPressed: () =>
                                          showRelease(context, asset),
                                      icon: Icon(
                                        Icons.system_update_alt_rounded,
                                        semanticLabel: l.updateReady,
                                      ),
                                    ),
                                Builder(
                                  builder: (ctx) => IconButton.outlined(
                                    style: IconButton.styleFrom(
                                      side: BorderSide(
                                        color: theme
                                            .colorScheme
                                            .onSurfaceVariant
                                            .withValues(alpha: .36),
                                      ),
                                    ),
                                    tooltip: l.quickMenu,
                                    icon: const Icon(Icons.menu_rounded),
                                    onPressed: () =>
                                        Scaffold.of(ctx).openEndDrawer(),
                                  ),
                                ),
                              ],
                            ),
                          if (!listOpen)
                            SizedBox(
                              height: MediaQuery.sizeOf(context).width < 900
                                  ? 6
                                  : PvSpace.md,
                            ),
                          Expanded(
                            child: servers.when(
                              error: (_, _) =>
                                  const Center(child: _StorageFailure()),
                              loading: () => const Center(
                                child: CircularProgressIndicator(),
                              ),
                              data: (rows) => _Dashboard(
                                rows: rows,
                                onImport: openImport,
                                listOpen: listOpen,
                                openServers: narrow ? _showServers : null,
                                closeServers: _showHome,
                              ),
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

class _StorageFailure extends ConsumerWidget {
  const _StorageFailure();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l.storageFailed, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: () {
              ref
                ..invalidate(serverListProvider)
                ..invalidate(subscriptionsProvider);
            },
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l.connectionRetry),
          ),
        ],
      ),
    );
  }
}

class _Dashboard extends ConsumerStatefulWidget {
  const _Dashboard({
    required this.rows,
    required this.onImport,
    required this.listOpen,
    required this.openServers,
    required this.closeServers,
  });
  final bool listOpen;
  final VoidCallback? openServers;
  final VoidCallback closeServers;
  final List<ServerNodeRow> rows;
  final VoidCallback onImport;

  @override
  ConsumerState<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<_Dashboard> {
  late final SubscriptionEvents _events;
  late final StreamSubscription<void> _updates;
  Timer? _pendingRefresh;
  Timer? _latencyExpiry;
  @override
  void initState() {
    super.initState();
    _events = ref.read(subscriptionEventsProvider);
    _updates = _events.changes.stream.listen((_) => _scheduleActions());
    if (_events.pending.isNotEmpty) _scheduleActions();
    _scheduleLatencyExpiry();
  }

  // Одно пробуждение в момент истечения ближайшего замера на весь список.
  // При пустой истории или только старых результатах таймер не нужен.
  void _scheduleLatencyExpiry() {
    _latencyExpiry?.cancel();
    _latencyExpiry = null;
    final now = DateTime.now();
    DateTime? oldest;
    for (final row in widget.rows) {
      final at = row.lastDelayAt;
      if (at != null &&
          (oldest == null || at.isBefore(oldest)) &&
          AutomaticChoice.recent(at, now)) {
        oldest = at;
      }
    }
    if (oldest == null) return;
    final remaining = oldest.add(AutomaticChoice.lifetime).difference(now);
    _latencyExpiry = Timer(remaining + const Duration(milliseconds: 1), () {
      if (mounted) setState(_scheduleLatencyExpiry);
    });
  }

  void _scheduleActions() {
    _pendingRefresh?.cancel();
    _pendingRefresh = Timer(const Duration(milliseconds: 600), _afterRefresh);
  }

  Future<void> _afterRefresh() async {
    if (!mounted) return;
    final ids = _events.take();
    final startup = ids.remove(0);
    final engine = ref.read(vpnEngineProvider);
    try {
      final settings = await ref.read(appDatabaseProvider).settingsDao.all();
      if (!mounted) return;
      final l = AppLocalizations.of(context);
      final bySource = <int?, Map<String, String>>{};
      Map<String, String> prefs(int? id) => bySource.putIfAbsent(
        id,
        () => ProviderOptions.effective(settings, id),
      );
      final repo = ref.read(subscriptionRepositoryProvider);
      var newNotice = false;
      var count = 0;
      for (final id in ids) {
        final changed = repo.takeNewNotice(id);
        if (prefs(id)['subs.notify'] != 'on') continue;
        count++;
        newNotice = newNotice || changed;
      }
      if (count > 0) {
        final message = [
          l.providerRefreshDone(count),
          if (newNotice) l.providerBannerNew,
        ].join('\n');
        var delivered = false;
        if (engine is AndroidVpnEngine) {
          try {
            delivered =
                await const MethodChannel('pvpnass/preferences')
                    .invokeMethod<bool>('refreshed', {
                      'title': l.providerReminder,
                      'message': message,
                    }) ??
                false;
          } on Object {
            // Если ОС запретила уведомления, показываем сообщение в окне.
          }
        }
        if (!mounted) return;
        if (!delivered) notice(context, message, kind: NoticeKind.success);
      }
      if (engine is! AndroidVpnEngine) return;
      bool idle() =>
          mounted &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          engine.current.phase == VpnPhase.disconnected;
      if (!idle() || _measuring || _refreshing) return;
      final targets = widget.rows.where((row) {
        if (row.kind != NodeRows.kindServer ||
            row.address == 'demo.invalid' ||
            _filtered.contains(row.id)) {
          return false;
        }
        final options = prefs(row.subscriptionId);
        return startup && options['subs.pingStart'] == 'on' ||
            ids.contains(row.subscriptionId) &&
                options['subs.pingRefresh'] == 'on';
      }).toList();
      if (targets.isNotEmpty) {
        await _run(targets, engine.measure, stillCurrent: idle);
      }
    } on Object {
      if (mounted) {
        notice(
          context,
          AppLocalizations.of(context).storageFailed,
          kind: NoticeKind.error,
        );
      }
    }
  }

  bool _filters = false;
  final _collapsedSources = <int>{};
  LatencyFilter _latencyFilter = LatencyFilter.all;
  bool _showAll = false;
  Set<int> _filtered = const {};
  int _visibility = 0;
  String _query = '';
  int _tab = 0;
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _listController = ScrollController();
  final GlobalKey _searchAnchor = GlobalKey();
  double? _beforeSearch;

  void _updateSearch(String raw) {
    final next = raw.trim().toLowerCase();
    if (_query.isEmpty && next.isNotEmpty) {
      _beforeSearch ??= _listController.hasClients ? _listController.offset : 0;
    }
    final restore = next.isEmpty ? _beforeSearch : 0.0;
    if (next.isEmpty) _beforeSearch = null;
    setState(() => _query = next);
    // После фильтрации короткий список теряет прежнее смещение.
    // Возвращаем его, когда все строки снова участвуют в разметке.
    if (restore == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _query != next || !_listController.hasClients) return;
      final position = _listController.position;
      position.jumpTo(
        restore.clamp(position.minScrollExtent, position.maxScrollExtent),
      );
    });
  }

  void _clearSearch() {
    _search.clear();
    _updateSearch('');
  }

  void _dismissSearch() {
    if (_search.text.isNotEmpty || _beforeSearch != null) _clearSearch();
    _searchFocus.unfocus();
    if (_filters) setState(() => _filters = false);
  }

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
    if (widget.listOpen != oldWidget.listOpen) _showAll = false;
    if (widget.rows == oldWidget.rows) return;
    _scheduleLatencyExpiry();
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
    _pendingRefresh?.cancel();
    _latencyExpiry?.cancel();
    unawaited(_updates.cancel());
    _probes?.cancelMeasurements();
    _search.dispose();
    _searchFocus.dispose();
    _listController.dispose();
    super.dispose();
  }

  SessionEngine? _probes;
  final _testing = <int>{};
  int? _refreshingId;
  bool get _refreshing => _refreshingId != null;

  Future<void> _refresh(List<SubscriptionRow> subs, int? preferred) async {
    if (_refreshing || subs.isEmpty) return;
    final l = AppLocalizations.of(context);
    final target = subs.length == 1
        ? subs.single
        : await showDialog<SubscriptionRow>(
            context: context,
            builder: (ctx) => SurfaceChoices(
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
    setState(() => _refreshingId = target.id);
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
          error.title,
          nextStep: error.action,
          kind: NoticeKind.error,
        );
      }
    } on Object {
      if (mounted) notice(context, l.storageFailed, kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => _refreshingId = null);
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
    Future<int?> Function(ServerNodeRow) measure, {
    Map<int, (int, DateTime)>? selection,
    bool Function()? stillCurrent,
  }) async {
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
        if (stillCurrent?.call() == false) {
          _cancel();
          notice(context, l.pickOutdated);
          return;
        }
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
          if (ms != null && ms > 0) {
            answered++;
            selection?[target.id] = (ms, DateTime.now());
          }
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
      if (mounted && batch == _batch && (selection == null || answered == 0)) {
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
  bool _picking = false;
  void _finishPicking() {
    setState(() {
      _picking = false;
      _tab = 1;
      _latencyFilter = LatencyFilter.all;
      _search.clear();
      _query = '';
    });
  }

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
    ref.listen(pathChangesProvider, (_, next) {
      if (next.hasValue) {
        _visibility++;
        if (_showAll) setState(() => _showAll = false);
      }
      if (_measuring && next.hasValue) {
        _cancel();
        notice(context, l.pingNetworkChanged);
      }
    });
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
    final measuredAt = DateTime.now();
    final filteringLatency = _latencyFilter != LatencyFilter.all;
    bool matchesLatency(ServerNodeRow row) =>
        _latencyFilter.matches(delay(row), row.lastDelayAt, measuredAt);
    int? recent(ServerNodeRow row) {
      final ms = delay(row);
      if (ms == null || ms <= 0) return null;
      if (engine is SessionEngine &&
          !AutomaticChoice.recent(row.lastDelayAt, measuredAt)) {
        return null;
      }
      return ms;
    }

    Future<int?> measure(ServerNodeRow row) async {
      if (engine is SessionEngine) return await engine.measure(row);
      final ms = 18 + row.id * 37 % 160;
      if (mounted) setState(() => _demoDelays[row.id] = ms);
      return ms;
    }

    ref.watch(
      sessionProvider.select(
        (s) => (s.value?.phase, s.value?.nodeId, s.value?.waitingForReply),
      ),
    );
    final phase = engine.current.phase;
    final active =
        phase == VpnPhase.connected ||
        phase == VpnPhase.connecting ||
        phase == VpnPhase.disconnecting;
    final selectedId = active ? engine.current.nodeId : selected;
    final current = _byId[selectedId];
    final recentHint =
        active && engine is AndroidVpnEngine && engine.sessionMode == 'android'
        ? '${l.androidRecentResults}\n${l.linuxSwitchHint}'
        : l.pickRecentHint;
    // У сохранённой подписки могут остаться только заголовки групп.
    // Кнопка остановки активного сеанса доступна и без строки сервера.
    if (phase == VpnPhase.disconnected &&
        !widget.rows.any((row) => row.kind == NodeRows.kindServer)) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.dns_outlined,
                size: 40,
                color: Theme.of(context).colorScheme.secondary,
              ),
              const SizedBox(height: 16),
              Text(
                l.noResults,
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('empty-add-subscription'),
                icon: const Icon(Icons.add_rounded),
                onPressed: widget.onImport,
                label: Text(l.subAdd, textAlign: TextAlign.center),
              ),
            ],
          ),
        ),
      );
    }
    final subs = ref.watch(subscriptionsProvider).value ?? [];
    final filter = NetworkFilter.watch(
      ref,
      subs,
      android: engine is AndroidVpnEngine,
    );
    final filteredIds = filter.active
        ? {
            for (final row in widget.rows)
              if (filter.hides(row)) row.id,
          }
        : const <int>{};
    if (filteredIds.length != _filtered.length ||
        !_filtered.containsAll(filteredIds)) {
      _visibility++;
      _filtered = filteredIds;
    }
    if (!filter.active) _showAll = false;
    bool visibleOnNetwork(ServerNodeRow row) =>
        _showAll || !_filtered.contains(row.id);
    final separate = widget.openServers != null;
    final homeOnly = separate && !widget.listOpen;
    final inlineEnabled =
        homeOnly && ref.watch(optionProvider('ui.inlineServers')).value == 'on';
    final hidden = <int>{
      for (final sub in subs)
        if (ref.watch(
              subscriptionChoicesProvider(sub.id)
                  .select((o) => o['ui.hiddenHome']),
            ) ==
            'on')
          sub.id,
    };
    final inline =
        inlineEnabled &&
        widget.rows.any((r) => !hidden.contains(r.subscriptionId));
    if (inline && hidden.contains(_group)) _group = -1;
    final theme = Theme.of(context);
    final homeList = inline && theme.platform == TargetPlatform.android;
    final sources = {
      if (widget.rows.any((r) => r.subscriptionId == null)) 0: l.manualGroup,
      for (final s in subs)
        if (!inline || !hidden.contains(s.id)) s.id: s.name,
    };
    final folders = decodeFolders(ref.watch(optionProvider(folderKey)).value);
    final titles = folders.keys.toList();
    final selectedFolder =
        _tab >= customTabStart && _tab - customTabStart < titles.length
        ? titles[_tab - customTabStart]
        : null;
    final ids = folders[selectedFolder];
    Future<void> changeFolder([String? name]) async {
      final result = await editServerFolder(
        context,
        folders,
        widget.rows,
        sources,
        name: name,
      );
      if (result == null || !mounted) return;
      try {
        await ref
            .read(appDatabaseProvider)
            .settingsDao
            .put(
              folderKey,
              jsonEncode(
                result.map((key, value) => MapEntry(key, value.toList())),
              ),
            );
        if (mounted) {
          setState(() {
            _tab = result.length < folders.length
                ? 0
                : customTabStart +
                      (name == null ? result.length - 1 : titles.indexOf(name));
            _picking = false;
            _latencyFilter = LatencyFilter.all;
            _query = '';
            _search.clear();
            _group = -1;
          });
        }
      } on Object {
        if (context.mounted) {
          notice(context, l.storageFailed, kind: NoticeKind.error);
        }
      }
    }

    final available = availableTabs(
      widget.rows.where(
        (row) =>
            (!inline || !hidden.contains(row.subscriptionId)) &&
            (_group == -1 || (row.subscriptionId ?? 0) == _group),
      ),
    );
    final hiddenValue = ref.watch(optionProvider('ui.hiddenTabs')).value;
    if (hiddenTabs(hiddenValue).contains(_tab) ||
        _tab < customTabStart && !available.contains(_tab) ||
        _tab >= customTabStart && selectedFolder == null) {
      _tab = 0;
    }
    final filteredSub = subs.where((s) => s.id == _group).firstOrNull;
    // У единственной подписки нет кнопки фильтра. Её собственный порядок
    // должен сохраняться и после удаления соседней подписки.
    final sortSource = _group == -1 && sources.length == 1
        ? subs.where((s) => sources.containsKey(s.id)).singleOrNull
        : filteredSub;
    final customSort = sortSource == null
        ? null
        : ServerSort.parse(
            ref
                .watch(
                  optionProvider(ServerSort.forSubscription(sortSource.id)),
                )
                .value,
          );
    final globalSort = ServerSort.parse(
      ref.watch(optionProvider(ServerSort.key)).value,
    );
    final sort = ServerSort.resolve(
      personal: customSort,
      global: globalSort,
      recommended:
          sortSource == null || customSort != null || globalSort != null
          ? null
          : ServerSort.parse(
              ref
                  .watch(
                    optionProvider(ServerSort.recommendation(sortSource.id)),
                  )
                  .value,
            ),
    );
    final preferJson =
        ref.watch(optionProvider('vpn.useProfileRules')).value != 'off';
    final automatic = AutomaticChoice(
      current: current,
      preferJson: preferJson,
      protectPairs: theme.platform == TargetPlatform.android,
      runningProfile: active && engine is SessionEngine
          ? engine.profileRules
          : null,
    );
    final eligible = <ServerNodeRow>[];
    final options = <int, ServerGroup>{};
    final candidates = <ServerNodeRow>[];
    final targets = <ServerNodeRow>[];
    final profileCaptions = automatic.protectPairs;
    final snapshot = automatic.protectPairs
        ? ServerGroupSnapshot(widget.rows)
        : null;
    final automaticSnapshot = automatic.protectPairs
        ? ServerGroupSnapshot(widget.rows, current)
        : null;
    var networkHidden = 0;
    for (final group in ProviderOptions.ordered(
      _groups,
      subs,
      (g) => g.first.subscriptionId,
    )) {
      final first = group.first;
      if (inline && hidden.contains(first.subscriptionId)) continue;
      if (_group != -1 && (first.subscriptionId ?? 0) != _group) continue;
      if (first.kind != NodeRows.kindServer) {
        if (_tab == 0 &&
            sort == ServerSort.provider &&
            _query.isEmpty &&
            !filteringLatency) {
          candidates.add(first);
        }
        continue;
      }
      final variants = <ServerNodeRow>[];
      for (final variant in group.variants) {
        if (!inFolder(variant, _tab, ids)) continue;
        if (_filtered.contains(variant.id)) networkHidden++;
        if (visibleOnNetwork(variant) && matchesLatency(variant)) {
          variants.add(variant);
        }
      }
      if (variants.isEmpty) continue;
      final matches = variants
          .where(
            (v) =>
                _query.isEmpty ||
                [
                  _name(v.name).display,
                  ?NodeRows.description(v, metadata: profileCaptions),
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
      if (automatic.candidate(group, matches) case final candidate?) {
        eligible.add(candidate);
      }
      if (_tab == 2) {
        matches.sort(
          (a, b) =>
              (recent(a) ?? 0x7fffffff).compareTo(recent(b) ?? 0x7fffffff),
        );
      }
      final preferred = automatic.preferredVariant(group);
      final row = preferred != null && matches.any((r) => r.id == preferred)
          ? matches.firstWhere((r) => r.id == preferred)
          : _tab == 2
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
      options[row.id] =
          group.balancer != null &&
              (!visibleOnNetwork(group.first) ||
                  !visibleOnNetwork(group.balancer!) ||
                  !matchesLatency(group.first) ||
                  !matchesLatency(group.balancer!))
          ? group.visibleOnly(row)
          : group;
    }
    if (networkHidden > 0 && !_showAll) {
      final remaining = {
        for (final row in candidates)
          if (row.kind == NodeRows.kindServer) row.subscriptionId,
      };
      candidates.removeWhere(
        (row) =>
            row.kind != NodeRows.kindServer &&
            !remaining.contains(row.subscriptionId),
      );
    }
    final visible = candidates
        .where((r) => _tab != 2 || recent(r) != null)
        .toList();
    if (sort != ServerSort.provider || _tab == 2) {
      final names = {
        for (final row in visible) row.id: _name(row.name).sortKey,
      };
      visible.sort((a, b) {
        if (sort == ServerSort.latency || _tab == 2) {
          final d = (recent(a) ?? 0x7fffffff).compareTo(
            recent(b) ?? 0x7fffffff,
          );
          if (d != 0) return d;
        }
        return names[a.id]!.compareTo(names[b.id]!);
      });
      if (_tab == 2 && visible.length > 5) visible.length = 5;
    }
    final best = _tab >= 2 && !_measuring
        ? automatic.best(eligible, recent)
        : null;
    final scope = (
      _group,
      _tab,
      _query,
      _latencyFilter,
      widget.listOpen,
      _showAll,
      _visibility,
    );
    final db = ref.read(appDatabaseProvider);
    Map<int?, int> generationsForList() => {
      for (final row in eligible)
        row.subscriptionId: db.serverNodesDao.generation(row.subscriptionId),
    };
    // Меню может остаться открытым после перестроения списка. Поколение
    // относится к показанным кандидатам, а не к будущему нажатию.
    final shownGenerations = snapshot == null ? null : generationsForList();
    Future<bool> sameSelection() async {
      if (!active) {
        final saved = await db.settingsDao.get(
          SubscriptionRepository.selectedNodeKey,
        );
        if (int.tryParse(saved ?? '') != selectedId) return false;
      }
      final rules = await db.settingsDao.get('vpn.useProfileRules');
      return (rules != 'off') == preferJson;
    }

    Future<void> pick({ServerNodeRow? shortcut}) async {
      if (!mounted || _measuring || _refreshing) return;
      final generations = shownGenerations ?? generationsForList();
      bool inScope() =>
          mounted &&
          scope ==
              (
                _group,
                _tab,
                _query,
                _latencyFilter,
                widget.listOpen,
                _showAll,
                _visibility,
              ) &&
          !_picking &&
          TickerMode.valuesOf(context).enabled &&
          engine.current.phase == phase &&
          (active
                  ? engine.current.nodeId
                  : ref.read(selectedServerProvider).value) ==
              selectedId &&
          (ref.read(optionProvider('vpn.useProfileRules')).value != 'off') ==
              preferJson;
      bool valid() =>
          inScope() &&
          generations.entries.every(
            (e) => db.serverNodesDao.generation(e.key) == e.value,
          );
      if (phase == VpnPhase.connecting || phase == VpnPhase.disconnecting) {
        notice(context, l.swapBusy);
        return;
      }
      if (!valid()) {
        notice(context, l.pickOutdated);
        return;
      }
      final compatible = eligible.where(automatic.supported).toList();
      if (compatible.isEmpty) {
        notice(context, l.pickNoCompatible);
        return;
      }
      final fresh = <int, (int, DateTime)>{};
      final remeasure = shortcut == null && !active;
      if (remeasure) {
        if (automaticSnapshot != null) {
          try {
            if (!await sameSelection() ||
                !await automaticSnapshot.matches(db, compatible) ||
                !valid()) {
              if (context.mounted) notice(context, l.pickOutdated);
              return;
            }
          } on Object {
            if (context.mounted) {
              notice(context, l.storageFailed, kind: NoticeKind.error);
            }
            return;
          }
          if (!mounted || _measuring || _refreshing) return;
        }
        final batch = _batch + 1;
        // _run уже проверяет поколение источника перед каждым запросом.
        // Повторно обходить все источники для каждого сервера не нужно.
        await _run(
          compatible,
          measure,
          selection: fresh,
          stillCurrent: snapshot == null ? valid : inScope,
        );
        if (!mounted || batch != _batch || fresh.isEmpty) return;
      }
      int? result(ServerNodeRow row) {
        if (!remeasure) return recent(row);
        final sample = fresh[row.id];
        return sample != null &&
                AutomaticChoice.recent(sample.$2, DateTime.now())
            ? sample.$1
            : null;
      }

      final winner = shortcut ?? automatic.best(compatible, result);
      if (!context.mounted) return;
      final ms = winner == null ? null : result(winner);
      if (winner == null || ms == null) {
        notice(context, active ? l.pickNoRecent : l.pickOutdated);
        return;
      }
      Future<bool> stillCurrent() async {
        if (automaticSnapshot != null && !await sameSelection()) return false;
        final actual = await db.serverNodesDao.byId(winner.id);
        return valid() &&
            actual != null &&
            actual.rawSource == winner.rawSource &&
            actual.providerJson == winner.providerJson &&
            inFolder(actual, _tab, ids) &&
            (engine is! SessionEngine ||
                AutomaticChoice.recent(actual.lastDelayAt, DateTime.now()) &&
                    actual.lastDelayMs == ms);
      }

      try {
        if (!await stillCurrent() ||
            automaticSnapshot != null &&
                !await automaticSnapshot.matches(db, [winner])) {
          if (context.mounted) notice(context, l.pickOutdated);
          return;
        }
        if (!context.mounted) return;
        await chooseServer(
          context,
          ref,
          winner,
          () {
            if (!mounted) return;
            if (widget.listOpen) {
              widget.closeServers();
            } else {
              notice(
                context,
                l.pickedServer(winner.name, ms),
                kind: NoticeKind.success,
              );
            }
          },
          stillCurrent: stillCurrent,
          snapshot: automaticSnapshot,
        );
      } on Object {
        if (context.mounted) {
          notice(context, l.storageFailed, kind: NoticeKind.error);
        }
      }
    }

    final subscription = subs
        .where((s) => s.id == current?.subscriptionId)
        .firstOrNull;
    final shownSub = current == null
        ? (filteredSub ??
              (subs.length == 1 && _group != 0 ? subs.single : null))
        : subscription;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final desktopListActions = wide && ref.watch(auraProvider);
    // В заголовке списка фильтр важнее подписки на соседней карточке.
    // Без фильтра на ПК сохраняем быстрое обновление выбранной подписки.
    final useListSource = widget.listOpen || desktopListActions && _group != -1;
    final refreshTargets = !useListSource && shownSub != null
        ? [shownSub]
        : _group == 0
        ? <SubscriptionRow>[]
        : filteredSub != null
        ? [filteredSub]
        : subs;
    final pingTargets = homeOnly && !homeList && !(inline && filteringLatency)
        ? widget.rows
              .where(
                (row) =>
                    row.kind == NodeRows.kindServer &&
                    visibleOnNetwork(row) &&
                    (current == null ||
                        row.subscriptionId == current.subscriptionId) &&
                    (row.address != 'demo.invalid' || engine is! SessionEngine),
              )
              .toList()
        : targets;
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (refreshTargets.isNotEmpty)
          IconButton(
            style: widget.listOpen
                ? IconButton.styleFrom(
                    side: BorderSide(
                      color: theme.colorScheme.onSurface.withValues(alpha: .23),
                    ),
                  )
                : null,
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
              ? l.pingScope(pingTargets.length)
              : l.demoPing,
          child: IconButton(
            style: widget.listOpen
                ? IconButton.styleFrom(
                    side: BorderSide(
                      color: theme.colorScheme.onSurface.withValues(alpha: .23),
                    ),
                  )
                : null,
            onPressed: _measuring
                ? _cancel
                : pingTargets.isEmpty || _refreshing
                ? null
                : () => _run(pingTargets, measure),
            icon: Icon(
              _measuring
                  ? Icons.stop_circle_outlined
                  : widget.listOpen
                  ? Icons.bolt_rounded
                  : Icons.speed,
              color: _measuring ? theme.colorScheme.secondary : null,
              semanticLabel: _measuring
                  ? l.pingProgress(_completed, _total)
                  : l.pingButton,
            ),
          ),
        ),
      ],
    );
    final waitingForReply =
        phase == VpnPhase.connected && engine.current.waitingForReply;
    final failedProbe =
        current != null &&
        AutomaticChoice.recent(current.lastDelayAt, measuredAt) &&
        (current.lastDelayMs ?? 0) <= 0;
    // Никогда не меняем правила маршрутизации и вариант, выбранный вручную,
    // без действия пользователя. Отсутствие результата пинга не меняет статус VPN.
    VoidCallback? tryBalanced;
    if (current != null &&
        (waitingForReply || failedProbe) &&
        !_measuring &&
        !_refreshing &&
        (phase == VpnPhase.connected ||
            phase == VpnPhase.disconnected ||
            phase == VpnPhase.error) &&
        ref
                .watch(optionProvider('vpn.useProfileRules'))
                .whenData((value) => value != 'off')
                .value ==
            true) {
      final pair = _groups.where((g) => g.first.id == current.id).firstOrNull;
      final alternative = pair?.balancer;
      if (alternative != null &&
          alternative.address != 'demo.invalid' &&
          NodeRows.toNode(alternative)?.isSupported == true) {
        tryBalanced = () async {
          if (engine.current.phase != phase ||
              (active && engine.current.nodeId != current.id) ||
              _byId[alternative.id]?.rawSource != alternative.rawSource) {
            return;
          }
          await chooseServer(
            context,
            ref,
            alternative,
            null,
            snapshot: snapshot,
            stillCurrent: snapshot == null ? null : sameSelection,
          );
        };
      }
    }
    final networkNotice = NetworkFilterNotice(
      filter: filter,
      current: current,
      hiddenCount: networkHidden,
      showingAll: _showAll,
      onToggle: () => setState(() => _showAll = !_showAll),
    );
    final style = ref.watch(studioProvider);
    final shortcuts = style['shortcuts'] == 'on';
    final showFolders = style['folders'] == 'on' && homeOnly && !inline;
    void startSearch() {
      if (_searchAnchor.currentContext == null && _listController.hasClients) {
        _beforeSearch ??= _listController.offset;
        _listController.jumpTo(0);
      }
      setState(() => _filters = true);
      if (homeOnly && !inline) widget.openServers?.call();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_searchAnchor.currentContext case final field? when mounted) {
          _searchFocus.requestFocus();
          Scrollable.ensureVisible(
            field,
            duration: MediaQuery.disableAnimationsOf(field)
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          );
        }
      });
    }

    final connection = ConnectionCard(
      homeList: homeList,
      quickBar: !shortcuts && !showFolders
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (shortcuts)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: ActionShelf(
                      style: style,
                      commands: {
                        HomeAction.search: startSearch,
                        HomeAction.routes: () => openSelectors(context),
                        HomeAction.filter: () => showNetworkFilter(context),
                        HomeAction.themes: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ThemeStudio(),
                          ),
                        ),
                        if (refreshTargets.isNotEmpty)
                          HomeAction.refresh: _refreshing || _measuring
                              ? null
                              : () => _refresh(
                                  refreshTargets,
                                  current?.subscriptionId,
                                ),
                        HomeAction.ping: _measuring
                            ? _cancel
                            : pingTargets.isEmpty || _refreshing
                            ? null
                            : () => _run(pingTargets, measure),
                      },
                    ),
                  ),
                if (showFolders)
                  ServerTabs(
                    key: const Key('home-quick-folders'),
                    available: available,
                    index: _tab,
                    folders: titles,
                    onAdd: changeFolder,
                    onEdit: selectedFolder == null
                        ? null
                        : () => changeFolder(selectedFolder),
                    onChanged: (i) {
                      setState(() {
                        _tab = i;
                        _query = '';
                        _search.clear();
                      });
                      widget.openServers?.call();
                    },
                  ),
              ],
            ),
      waitingForReply: waitingForReply,
      tryBalanced: tryBalanced,
      node: current,
      openServers: widget.openServers,
      pingCurrent:
          current == null ||
              _measuring ||
              _refreshing ||
              (current.address == 'demo.invalid' && engine is SessionEngine)
          ? null
          : () => _run([current], measure),
      subscription: hidden.contains(shownSub?.id) ? null : shownSub,
      actions: desktopListActions ? const SizedBox.shrink() : actions,
      hasPendingAction: _measuring || _refreshing,
      testingCurrent: current != null && _testing.contains(current.id),
      delay: delay(current),
      balanced:
          current != null && _groups.any((g) => g.balancer?.id == current.id),
    );
    final unpin =
        inline && ref.watch(optionProvider('ui.unpinPower')).value == 'on';
    if (inline) {
      // При переносе кнопки из закреплённой области внутрь списка она
      // должна остаться видимой, даже если список был прокручен.
      ref.listen(optionProvider('ui.unpinPower'), (before, after) {
        if (before?.value != 'on' &&
            after.value == 'on' &&
            _listController.hasClients) {
          _listController.jumpTo(0);
        }
      });
    }
    if (homeOnly && !inline) {
      return Reveal(
        back: true,
        key: const ValueKey('aura-home'),
        child: LayoutBuilder(
          builder: (context, box) {
            final bottom = MediaQuery.paddingOf(context).bottom;
            return SingleChildScrollView(
              key: const PageStorageKey('connection-view'),
              padding: EdgeInsets.only(bottom: bottom + 6),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (box.maxHeight - bottom - 6).clamp(
                    0,
                    double.infinity,
                  ),
                ),
                child: filter.warning(l, current) == null
                    ? connection
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          connection,
                          TextButton.icon(
                            onPressed: () => showNetworkFilter(context),
                            icon: const Icon(Icons.info_outline_rounded),
                            label: Text(filter.warning(l, current)!),
                          ),
                        ],
                      ),
              ),
            );
          },
        ),
      );
    }
    final header = Padding(
      padding: wide
          ? const EdgeInsets.fromLTRB(16, 8, 12, 14)
          : homeList
          ? EdgeInsets.zero
          : const EdgeInsets.fromLTRB(0, 2, 0, 10),
      child: Column(
        children: [
          Row(
            children: [
              if (widget.listOpen)
                IconButton.outlined(
                  key: const Key('back-home'),
                  onPressed: _picking ? _finishPicking : widget.closeServers,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
              if (widget.listOpen) const SizedBox(width: 2),
              Expanded(
                child: Text(
                  l.serverList,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    letterSpacing: .62,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (widget.listOpen || desktopListActions) actions,
              if (homeList && _measuring)
                IconButton(
                  onPressed: _cancel,
                  tooltip: l.pingStop,
                  icon: const Icon(Icons.stop_circle_outlined),
                ),
              if (!wide && !widget.listOpen)
                IconButton(
                  key: homeList ? const Key('inline-search') : null,
                  onPressed: _filters ? _dismissSearch : startSearch,
                  icon: Icon(
                    homeList && _filters ? Icons.close_rounded : Icons.search,
                    semanticLabel: l.searchServers,
                    color:
                        _filters ||
                            _query.isNotEmpty ||
                            _tab != 0 ||
                            filteringLatency
                        ? theme.colorScheme.secondary
                        : null,
                  ),
                ),
              if (sources.length > 1 &&
                  (!widget.listOpen || MediaQuery.sizeOf(context).width >= 410))
                SurfaceMenuButton<int>(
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
              IconButton.outlined(
                icon: Icon(
                  widget.listOpen ? Icons.swap_vert_rounded : Icons.sort,
                  semanticLabel: l.sortTooltip,
                ),
                onPressed: () => configureServerList(
                  context,
                  ref,
                  subscription: sortSource,
                  filter: (
                    title: l.networkFilterLabel,
                    hint: filter.hint(l),
                    run: () => showNetworkFilter(context),
                  ),
                  automatic:
                      _picking ||
                          _measuring ||
                          _refreshing ||
                          (best != null && recent(best) != null) ||
                          targets.isEmpty
                      ? null
                      : (
                          title: active ? l.bestMeasured : l.measureAndPick,
                          hint: active ? recentHint : l.measureAndPickHint,
                          run: pick,
                        ),
                  fast: _tab == 2,
                  available: available,
                  aura: ref.read(auraProvider),
                ),
              ),
              if (!widget.listOpen && !wide)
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
          if (sources.length > 1 &&
              widget.listOpen &&
              MediaQuery.sizeOf(context).width < 410)
            SurfaceDropdown<int>(
              value: _group,
              items: {
                for (final item in {-1: l.allGroups, ...sources}.entries)
                  item.key: Text(
                    item.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              },
              onChanged: (v) => setState(() => _group = v),
            ),
          if (_measuring) ...[
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  l.pingProgress(_completed, _total),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
            LinearProgressIndicator(
              value: _completed / _total,
              semanticsLabel: l.measureLatency,
            ),
          ],
          if (filteringLatency || sources.containsKey(_group))
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Wrap(
                spacing: 6,
                children: [
                  if (sources[_group] case final title?
                      when !widget.listOpen ||
                          MediaQuery.sizeOf(context).width >= 410)
                    InputChip(
                      label: Text(title, overflow: TextOverflow.ellipsis),
                      onDeleted: () => setState(() => _group = -1),
                    ),
                  if (filteringLatency)
                    InputChip(
                      key: const Key('latency-filter-active'),
                      deleteIcon: const Icon(
                        Icons.close,
                        key: Key('clear-latency-filter'),
                      ),
                      label: Text(
                        _latencyFilter.label(l),
                        overflow: TextOverflow.ellipsis,
                      ),
                      onDeleted: () =>
                          setState(() => _latencyFilter = LatencyFilter.all),
                    ),
                ],
              ),
            ),
          if (wide || widget.listOpen || _filters) ...[
            SizedBox(
              height: widget.listOpen
                  ? 20
                  : homeList
                  ? 5
                  : 15,
            ),
            if (_picking)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.favorite_border_rounded),
                  title: Text(l.selectFavorites),
                  trailing: FilledButton(
                    onPressed: _finishPicking,
                    child: Text(
                      MaterialLocalizations.of(context).okButtonLabel,
                    ),
                  ),
                ),
              )
            else
              ServerTabs(
                available: available,
                index: _tab,
                folders: titles,
                onAdd: changeFolder,
                onEdit: selectedFolder == null
                    ? null
                    : () => changeFolder(selectedFolder),
                onChanged: (i) => setState(() => _tab = i),
              ),
            SizedBox(height: widget.listOpen ? 13 : 12),
            KeyedSubtree(
              key: _searchAnchor,
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.escape):
                      _dismissSearch,
                },
                child: TextField(
                  key: const Key('server-search'),
                  controller: _search,
                  focusNode: _searchFocus,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.search,
                  onChanged: _updateSearch,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: widget.listOpen ? 16 : 12,
                    ),
                    fillColor: theme.colorScheme.surface.withValues(alpha: .21),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(26),
                      borderSide: BorderSide(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: .22,
                        ),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(26),
                      borderSide: BorderSide(
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                    hintText: widget.listOpen ? l.queryHint : l.searchServers,
                    hintStyle: theme.textTheme.bodyMedium?.copyWith(
                      letterSpacing: .8,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    prefixIcon: IconButton(
                      key: const Key('focus-server-search'),
                      tooltip: l.searchServers,
                      onPressed: startSearch,
                      icon: const Icon(Icons.search, size: 20),
                    ),
                    prefixIconConstraints: const BoxConstraints(minWidth: 48),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_search.text.isNotEmpty)
                          IconButton(
                            key: const Key('clear-server-search'),
                            icon: Icon(
                              Icons.close,
                              size: 18,
                              semanticLabel: MaterialLocalizations.of(context)
                                  .clearButtonTooltip,
                            ),
                            onPressed: _clearSearch,
                          ),
                        LatencyFilterButton(
                          filter: _latencyFilter,
                          onChanged: (v) => setState(() => _latencyFilter = v),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
    final bestOption = SliverToBoxAdapter(
      child: Semantics(
        hint: active ? null : l.measuredHint,
        child: ListTile(
          key: const Key('pick-best'),
          leading: Icon(Icons.bolt_rounded, color: theme.colorScheme.secondary),
          title: Text(l.bestMeasured),
          subtitle: best == null
              ? null
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ServerName(best.name, maxLines: 1),
                    if (active) Text(recentHint),
                  ],
                ),
          trailing: best == null
              ? null
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 96),
                  child: LatencyIndicator(
                    recent(best),
                    lastDelayAt: best.lastDelayAt,
                    estimated: isEstimatedSample(ref, best),
                    subscriptionId: best.subscriptionId,
                    longPress: true,
                  ),
                ),
          onTap: best == null || _measuring || _refreshing
              ? null
              : () => pick(shortcut: best),
        ),
      ),
    );
    Widget serverRows(List<ServerNodeRow> items) => SliverList.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        final row = items[index];
        if (row.kind != NodeRows.kindServer) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
          // Ссылка и JSON занимают одну строку. Сохраняем её контекст
          // до возврата на главный экран после смены варианта.
          key: ValueKey(options[row.id]!.first.id),
          child: ServerTile(
            pickFavorites: _picking,
            homeList: homeList,
            endOfSource: homeList && index == items.length - 1,
            row: row,
            snapshot: snapshot,
            onSelected: widget.listOpen
                ? widget.closeServers
                : homeList && _filters
                ? _searchFocus.unfocus
                : null,
            group: options[row.id]!,
            selected: selectedId == row.id,
            active: active,
            delay: delay(row),
            measure: _measuring || _refreshing
                ? null
                : (target) async {
                    await _run([target], measure);
                    return delay(_byId[target.id]);
                  },
            testing: options[row.id]!.variants.any(
              (v) => _testing.contains(v.id),
            ),
          ),
        );
      },
    );

    final rows = visible.isEmpty
        ? SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    _tab == 1
                        ? Icons.favorite_border_rounded
                        : _tab == 2
                        ? Icons.speed_rounded
                        : Icons.search_off_rounded,
                    size: 30,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    filteringLatency
                        ? l.noResults
                        : _tab == 2 && candidates.isNotEmpty
                        ? l.noMeasurements
                        : _tab == 1 && _query.isEmpty && _group == -1
                        ? l.emptyFavorites
                        : l.noResults,
                    textAlign: TextAlign.center,
                  ),
                  if (_tab == 1 &&
                      _query.isEmpty &&
                      _group == -1 &&
                      !filteringLatency)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: FilledButton.icon(
                        key: const Key('add-favorites'),
                        icon: const Icon(Icons.add),
                        label: Text(l.addLocations),
                        onPressed: () => setState(() {
                          _tab = 0;
                          _picking = true;
                        }),
                      ),
                    )
                  else if (filteringLatency ||
                      _query.isNotEmpty ||
                      _group != -1 ||
                      _tab != 0)
                    TextButton(
                      onPressed: () => setState(() {
                        _tab = 0;
                        _group = -1;
                        _latencyFilter = LatencyFilter.all;
                        _query = '';
                        _search.clear();
                      }),
                      child: Text(l.resetFilters),
                    ),
                ],
              ),
            ),
          )
        : serverRows(visible);

    // Для общей группы «Быстрые» важен общий рейтинг. Обычный список
    // делим по источнику, включая добавленные вручную профили.
    List<Widget> inlineSections({required bool pin}) {
      if (!homeList || visible.isEmpty || _tab == 2 && sources.length > 1) {
        return [rows];
      }
      final sections = <int, List<ServerNodeRow>>{};
      final probes = <int, List<ServerNodeRow>>{};
      final bySource = {for (final sub in subs) sub.id: sub};
      for (final row in visible) {
        (sections[row.subscriptionId ?? 0] ??= []).add(row);
      }
      for (final target in targets) {
        (probes[target.subscriptionId ?? 0] ??= []).add(target);
      }
      final search =
          _query.isNotEmpty ||
          _tab != 0 ||
          filteringLatency ||
          _group != -1 ||
          _picking;
      final result = <Widget>[];
      for (final entry in sections.entries) {
        final id = entry.key;
        final sub = bySource[id];
        final items = entry.value;
        final tests = probes[id] ?? const <ServerNodeRow>[];
        final expanded = search || !_collapsedSources.contains(id);
        final heading = InlineSource(
          id: id,
          source: sub,
          count: items.where((r) => r.kind == NodeRows.kindServer).length,
          expanded: expanded,
          toggle: search
              ? null
              : () => setState(() {
                  if (!_collapsedSources.remove(id)) _collapsedSources.add(id);
                }),
          ping: _measuring
              ? _cancel
              : _refreshing || tests.isEmpty
              ? null
              : () => _run(tests, measure),
          targets: tests.length,
          measuring: _measuring,
          refresh: sub == null || _measuring || _refreshing
              ? null
              : () => _refresh([sub], sub.id),
          refreshing: _refreshingId == id,
        );
        result
          ..add(
            SliverMainAxisGroup(
              key: ValueKey('source-list-$id'),
              slivers: [
                if (pin && expanded)
                  PinnedHeaderSliver(child: heading)
                else
                  SliverToBoxAdapter(child: heading),
                if (expanded) ...[
                  if (sub != null)
                    SliverToBoxAdapter(child: InlineSourceInfo(sub)),
                  serverRows(items),
                ],
              ],
            ),
          )
          ..add(const SliverToBoxAdapter(child: SizedBox(height: 10)));
      }
      return result;
    }

    if (widget.listOpen) {
      final bottom = MediaQuery.paddingOf(context).bottom;
      return Reveal(
        key: const ValueKey('aura-servers'),
        child: PopScope(
          canPop: !TickerMode.valuesOf(context).enabled,
          onPopInvokedWithResult: (popped, _) {
            if (!popped && TickerMode.valuesOf(context).enabled) {
              if (_picking) {
                _finishPicking();
                return;
              }
              widget.closeServers();
            }
          },
          child: LayoutBuilder(
            builder: (context, box) {
              final keyboard = MediaQuery.viewInsetsOf(context).bottom;
              final fixed =
                  box.maxHeight - bottom > (keyboard > 0 ? 300 : 460) &&
                  MediaQuery.textScalerOf(context).scale(14) <= 18;
              final list = CustomScrollView(
                key: const PageStorageKey('server-list'),
                controller: _listController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  if (!fixed) SliverToBoxAdapter(child: header),
                  if (active)
                    const SliverToBoxAdapter(child: ActiveOutbounds()),
                  if (filter.active) SliverToBoxAdapter(child: networkNotice),
                  if (best != null && _tab >= 2) bestOption,
                  rows,
                  SliverToBoxAdapter(child: SizedBox(height: bottom + 8)),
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
      );
    }
    if (wide) {
      return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyF, control: true):
              startSearch,
        },
        child: Focus(
          autofocus: true,
          skipTraversal: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (_, box) => SingleChildScrollView(
                    primary: false,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: connection,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Frost(
                  radius: 28,
                  child: BackdropGroup(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final fixed =
                            constraints.maxHeight > 450 &&
                            MediaQuery.textScalerOf(context).scale(14) <= 18;
                        final list = CustomScrollView(
                          controller: _listController,
                          slivers: [
                            if (!fixed) SliverToBoxAdapter(child: header),
                            if (filter.active)
                              SliverToBoxAdapter(child: networkNotice),
                            if (best != null && _tab >= 2) bestOption,
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
                              sliver: rows,
                            ),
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
              ),
            ],
          ),
        ),
      );
    }
    // Отдельная область прокрутки для длинного объявления и крупного шрифта.
    // Список узлов не двигает кнопку и сводку подписки.
    return LayoutBuilder(
      builder: (context, box) {
        final bottom = MediaQuery.paddingOf(context).bottom;
        final available = box.maxHeight - bottom;
        final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
        // В низком окне Android нет места двум областям прокрутки.
        // Оставляем управление VPN достижимым в начале списка.
        final scrollTogether =
            unpin ||
            (engine is AndroidVpnEngine && available < 230 && !keyboard);
        final pinTools =
            homeList &&
            !scrollTogether &&
            available >= 470 &&
            !keyboard &&
            !_filters &&
            MediaQuery.textScalerOf(context).scale(14) <= 18;
        final list = CustomScrollView(
          key: const PageStorageKey('server-list'),
          controller: _listController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            if (scrollTogether && !(homeList && keyboard))
              SliverToBoxAdapter(child: connection),
            if (!pinTools) SliverToBoxAdapter(child: header),
            if (filter.active) SliverToBoxAdapter(child: networkNotice),
            if (best != null && _tab >= 2) bestOption,
            ...inlineSections(pin: pinTools),
            SliverToBoxAdapter(child: SizedBox(height: bottom + 6)),
          ],
        );
        if (scrollTogether || available < 230 || keyboard) {
          return list;
        }
        return Column(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: available * (homeList ? .43 : .73),
              ),
              child: SingleChildScrollView(primary: false, child: connection),
            ),
            if (pinTools) header,
            const SizedBox(height: 4),
            Expanded(child: list),
          ],
        );
      },
    );
  }
}
