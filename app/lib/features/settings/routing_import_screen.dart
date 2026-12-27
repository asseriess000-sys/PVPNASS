part of 'selectors.dart';

String _routeError(AppLocalizations l, RoutingImportIssue issue) =>
    switch (issue) {
      RoutingImportIssue.invalid => l.routingImportInvalid,
      RoutingImportIssue.empty => l.routingImportEmpty,
      RoutingImportIssue.unsupported => l.routingImportUnsupported,
      RoutingImportIssue.tooLarge => l.routingImportLarge,
      RoutingImportIssue.geoUnavailable => l.routingImportGeoError,
      RoutingImportIssue.storage => l.selFileError,
      RoutingImportIssue.outdated => l.selOutdated,
      RoutingImportIssue.full => l.selSetLimit,
      RoutingImportIssue.incompatibleExport => l.routingExportNotSupported,
    };

RoutingPreset _preset(SelectorRevision revision) =>
    RoutingPreset.values.where((v) => v.name == revision.preset).firstOrNull ??
    RoutingPreset.global;

String _policyText(
  AppLocalizations l,
  SelectorPolicy policy,
  RoutingPreset preset,
) {
  final strategy = policy.strategy.xrayName(preset);
  return l.routingImportPolicy(
    policy.direct ? l.selDirect : l.selPrimary,
    policy.strategy == RouteResolution.auto
        ? '${l.resolverAuto} · $strategy'
        : strategy,
  );
}

String _routingConfirm(
  AppLocalizations l,
  SelectorPolicy policy,
  SelectorRevision revision,
) => [
  if (policy.direct) l.routingImportBypass,
  _policyText(l, policy, _preset(revision)),
  if (!revision.enabled) l.routingImportEnable,
  l.selReplaceHint,
].join('\n\n');

/// Обе версии клиента открывают этот экран без автоматического сохранения.
/// Первичный источник по внешней ссылке не выводим на экран и не копируем.
class RoutingImportScreen extends ConsumerStatefulWidget {
  const RoutingImportScreen({
    this.initial,
    this.stillCurrent,
    this.files = const RoutingImportFiles(),
    super.key,
  });
  final String? initial;
  final Future<bool> Function()? stillCurrent;
  final RoutingImportFiles files;

  @override
  ConsumerState<RoutingImportScreen> createState() => _RoutingImportState();
}

String _dnsReview(AppLocalizations l, AndroidDnsImport dns) => [
  if (dns.remote case final value?) '${l.vpnDns} · $value',
  if (dns.direct case final value?) '${l.directDns} · $value',
  if (dns.hosts.isNotEmpty) l.androidDnsHosts,
  for (final entry in dns.hosts.entries) '${entry.key}   ${entry.value}',
  if (dns.fake case final enabled?)
    '${l.androidDnsFake} · ${enabled ? l.previewOn : l.previewOff}',
  if (dns.fake == true) l.androidDnsFakeHint,
].join('\n');

class _RoutingImportState extends ConsumerState<RoutingImportScreen>
    with WidgetsBindingObserver {
  final input = TextEditingController();
  RoutingPlan? plan;
  RoutingRequest? request;
  RoutingSource? remote;
  RoutingBinding? assigned;
  int? hours;
  bool replacing = false;
  bool useDns = false;
  String? error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final initial = widget.initial;
    if (initial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (mounted) await review(() async => initial);
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    request?.cancel();
    input.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) request?.cancel();
  }

  Future<void> _verifyProposal(RoutingSource source) async {
    final check = widget.stillCurrent;
    if (check == null ||
        RoutingSource.parse(widget.initial ?? '')?.uri != source.uri) {
      return;
    }
    if (!await check()) throw RoutingImportIssue.outdated;
  }

  Future<RoutingImport?> download(
    RoutingSource source,
    RoutingBinding? feed,
  ) async {
    final l = AppLocalizations.of(context);
    final engine = ref.read(vpnEngineProvider);
    input.clear();
    FocusManager.instance.primaryFocus?.unfocus();
    if (!ref.read(routingOnlineProvider)) throw RoutingImportIssue.unsupported;
    if (!routingMayConnect(engine.current)) {
      setState(() => error = l.routingSourceBlocked);
      return null;
    }
    final approved = await _confirm(
      context,
      l.routingSourceAsk(source.uri.host),
      l.routingSourceNotice,
      l.routingSourceDownload,
    );
    if (!mounted || !approved) return null;
    await _verifyProposal(source);
    if (!mounted) return null;
    if (feed != null &&
        (await ref.read(routingFeedsProvider).source(feed)).uri != source.uri) {
      throw RoutingImportIssue.outdated;
    }
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return null;
    if (!routingMayConnect(engine.current)) {
      setState(() => error = l.routingSourceBlocked);
      return null;
    }
    final current = ref.read(routingRequestProvider)();
    setState(() => request = current);
    final changes = engine.changes.listen((session) {
      if (!routingMayConnect(session)) current.cancel();
    }, onError: (Object _) => current.cancel());
    try {
      final result = await current.load(source);
      if (mounted && !current.cancelled) await _verifyProposal(source);
      if (!mounted || current.cancelled || !routingMayConnect(engine.current)) {
        return null;
      }
      if (feed != null &&
          result.name?.toLowerCase() != feed.name.toLowerCase()) {
        throw RoutingImportIssue.outdated;
      }
      return result;
    } on RoutingImportIssue catch (issue) {
      if (current.cancelled && issue != RoutingImportIssue.storage) return null;
      if (issue != RoutingImportIssue.storage) rethrow;
      if (mounted) setState(() => error = l.routingSourceFailed);
      return null;
    } on Object {
      if (mounted && !current.cancelled) {
        setState(() => error = l.routingSourceFailed);
      }
      return null;
    } finally {
      unawaited(changes.cancel());
      if (mounted) setState(() => request = null);
    }
  }

  Future<void> background(RoutingBinding feed) async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    final feeds = ref.read(routingFeedsProvider);
    setState(() {
      busy = true;
      error = null;
    });
    try {
      RoutingSource? approved;
      if (!feed.background) {
        approved = await feeds.source(feed);
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        final confirmed = await _confirm(
          context,
          l.routingBackground,
          [
            l.routingBackgroundConsent(
              approved.uri.host,
              l.intervalHours(feed.hours),
            ),
            l.routingBackgroundHelp,
          ].join('\n\n'),
          l.fallbackAllow,
        );
        if (!confirmed ||
            !mounted ||
            ModalRoute.of(context)?.isCurrent != true) {
          return;
        }
      }
      await feeds.background(
        feed,
        approved: approved,
        schedule: RoutingJobs.schedule,
      );
    } on RoutingImportIssue catch (issue) {
      if (mounted) {
        setState(
          () => error = issue == RoutingImportIssue.outdated
              ? l.selOutdated
              : l.routingBackgroundFailed,
        );
      }
    } on Object {
      if (mounted) setState(() => error = l.storageFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> unlink(RoutingBinding feed) async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    final confirmed = await _confirm(
      context,
      l.routingSourceRemove,
      l.routingSourceKeep(feed.name),
      l.routingSourceRemove,
    );
    if (!confirmed || !mounted || busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref.read(routingFeedsProvider).remove(feed);
    } on Object {
      if (mounted) setState(() => error = l.storageFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> review(
    Future<String?> Function() getInput, {
    bool clipboard = false,
    RoutingBinding? feed,
  }) async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    setState(() {
      error = null;
      busy = true;
    });
    try {
      final source = await getInput();
      if (!mounted || source == null && !clipboard) return;
      if (source == null || source.isEmpty) {
        setState(
          () =>
              error = clipboard ? l.clipboardError : l.routingImportNoSelection,
        );
        return;
      }
      final address = RoutingSource.parse(source);
      final parsed = address == null
          ? await RoutingImport.parseAsync(source)
          : await download(address, feed);
      if (!mounted || parsed == null) return;
      final db = ref.read(appDatabaseProvider);
      final preview = await RoutingPlan.preview(
        db,
        parsed,
        defaultName: l.routingImportDefault,
        beforeName: l.routingImportPrevious,
        label: (action, i) => '$i. ${_actionLabel(l, action)}',
      );
      final previous = address == null
          ? null
          : (await RoutingBindings.all(db))[preview.update?.name];
      if (feed != null && previous?.id != feed.id) {
        throw RoutingImportIssue.outdated;
      }
      if (!mounted) return;
      FocusManager.instance.primaryFocus?.unfocus();
      input.clear();
      setState(() {
        plan = preview;
        useDns = false;
        remote = address;
        hours = feed?.hours;
        assigned = previous;
        replacing = feed != null || (preview.update?.unchanged ?? false);
      });
    } on RoutingImportIssue catch (issue) {
      if (mounted) setState(() => error = _routeError(l, issue));
    } on FormatException {
      if (mounted) setState(() => error = l.selOutdated);
    } on Object {
      if (mounted) {
        setState(() => error = clipboard ? l.clipboardError : l.selFileError);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save(RoutingPlan review, {required bool apply}) async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    final match = replacing ? review.update : null;
    final name = match?.name ?? review.name;
    final address = remote;
    final interval = name.toLowerCase() == review.source.name?.toLowerCase()
        ? hours
        : null;
    final android = ref.read(routingOnlineProvider);
    final applyDns = android && apply ? useDns : null;
    final preserve = match == null ? review.previousName : match.previousName;
    final confirmed = await _confirm(
      context,
      apply
          ? l.routingImportReplace(name)
          : match != null
          ? l.selOverwrite
          : l.routingImportSaveTitle,
      [
        if (address != null && interval != null)
          l.routingSourceConsent(address.uri.host, l.intervalHours(interval)),
        if (assigned != null && match != null && interval == null)
          l.routingSourceKeep(name),
        if (match != null && !match.unchanged) ...[
          l.routeUpdateNotice(name),
          if (match.affected > 0)
            l.providerOptionsProfileConfirm(match.affected),
        ],
        if (apply) ...[
          _routingConfirm(l, review.source.policy, review.revision),
          if (applyDns == true) ...[
            l.androidDnsConsent,
            _dnsReview(l, review.source.androidDns!),
          ] else if (android && review.hadImportedDns)
            l.androidDnsRevoke,
          if (preserve != null) l.routingImportPreserve(preserve),
        ] else if (match != null) ...[
          if (review.source.policy.direct) l.routingImportBypass,
          l.routeUpdateInactive,
        ] else
          l.routingImportStoreDetail(name),
      ].join('\n\n'),
      apply ? l.selApply : l.saveAction,
    );
    if (!confirmed || !mounted || busy) return;
    setState(() {
      error = null;
      busy = true;
    });
    try {
      Future<void> invalidate() async {
        if (Platform.isAndroid) {
          await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
        }
      }

      if (address != null) await _verifyProposal(address);
      if (!mounted) return;
      final db = ref.read(appDatabaseProvider);
      if (address != null && interval != null) {
        await ref
            .read(routingFeedsProvider)
            .save(
              review,
              address,
              hours: interval,
              expected: assigned,
              apply: apply,
              applyAndroidDns: applyDns,
              replace: match != null,
              invalidateProfile: invalidate,
              now: DateTime.now(),
            );
      } else {
        await db.transaction(() async {
          if (assigned != null && match != null) {
            if ((await RoutingBindings.all(db))[name]?.id != assigned?.id) {
              throw RoutingImportIssue.outdated;
            }
            await RoutingBindings.detach(db, name: name);
          }
          await review.save(
            db,
            apply: apply,
            applyAndroidDns: applyDns,
            replace: match != null,
            invalidateProfile: invalidate,
          );
        });
      }
      if (mounted) Navigator.pop(context, apply);
    } on RoutingImportIssue catch (issue) {
      if (mounted) setState(() => error = _routeError(l, issue));
    } on Object {
      if (mounted) setState(() => error = l.storageFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final review = plan;
    final online = ref.watch(routingOnlineProvider);
    final hint = online
        ? '${l.routingImportHint}\n${l.routingSourceHint}'
        : l.routingImportHint;
    final match = replacing ? review?.update : null;
    final preserve = match == null ? review?.previousName : match.previousName;
    final canSave = match?.canStore ?? review?.canStore ?? false;
    final canApply = match?.canApply ?? review?.canApply ?? false;
    final skipped = [
      for (final key in review?.source.ignored ?? const <String>[])
        if (!online ||
            !useDns ||
            !AndroidDnsImport.fields.contains(key.toLowerCase()))
          key,
    ];
    final issue = error == null
        ? null
        : Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          );
    return PopScope<bool>(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            review == null ? l.routingImportTitle : l.routingImportReview,
          ),
        ),
        body: _ProfileList(
          children: [
            if (busy && ModalRoute.of(context)?.isCurrent == true)
              const LinearProgressIndicator(),
            if (request case final active?)
              TextButton(
                key: const Key('routing-source-cancel'),
                onPressed: active.cancel,
                child: Text(
                  MaterialLocalizations.of(context).cancelButtonLabel,
                ),
              ),
            if (review == null) ...[
              Text(hint),
              const SizedBox(height: 12),
              _RuleSurface(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OptionHelp(
                        title: l.routingImportInput,
                        message: hint,
                        child: TextField(
                          key: const Key('routing-input'),
                          controller: input,
                          enabled: !busy,
                          minLines: 3,
                          maxLines: 7,
                          autocorrect: false,
                          enableIMEPersonalizedLearning: false,
                          enableSuggestions: false,
                          keyboardType: TextInputType.multiline,
                          smartDashesType: SmartDashesType.disabled,
                          smartQuotesType: SmartQuotesType.disabled,
                          decoration: InputDecoration(
                            labelText: l.routingImportInput,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          TextButton.icon(
                            key: const Key('routing-paste'),
                            onPressed: busy
                                ? null
                                : () => this.review(
                                    () async => (await Clipboard.getData(
                                      Clipboard.kTextPlain,
                                    ))?.text,
                                    clipboard: true,
                                  ),
                            icon: const Icon(Icons.content_paste),
                            label: Text(l.pasteAction),
                          ),
                          TextButton.icon(
                            key: const Key('routing-file'),
                            onPressed: busy
                                ? null
                                : () => this.review(widget.files.pick),
                            icon: const Icon(Icons.folder_open_outlined),
                            label: Text(l.prefsImport),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              ?issue,
              const SizedBox(height: 10),
              FilledButton(
                key: const Key('routing-preview'),
                onPressed: busy
                    ? null
                    : () => this.review(() async => input.text),
                child: Text(l.previewAction),
              ),
              if (online)
                _RoutingSources(
                  busy: busy,
                  onBackground: background,
                  onRemove: unlink,
                  onRefresh: (feed) => this.review(
                    () async =>
                        (await ref.read(routingFeedsProvider).source(feed)).uri
                            .toString(),
                    feed: feed,
                  ),
                ),
            ] else ...[
              if (review.update case final found?)
                _RuleSurface(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OptionHelpLabel(
                          title: l.routeUpdateChoice(found.name),
                          message: l.tipRouteUpdate,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final option in [false, true])
                              ChoiceChip(
                                key: ValueKey('route-update-$option'),
                                label: Text(
                                  !option
                                      ? l.routeUpdateCopy
                                      : found.unchanged
                                      ? l.routeUpdateReuse
                                      : l.routeUpdateReplace,
                                  maxLines: 5,
                                ),
                                selected: option == replacing,
                                onSelected: busy
                                    ? null
                                    : (_) => setState(() {
                                        replacing = option;
                                        error = null;
                                      }),
                              ),
                          ],
                        ),
                        if (found.unchanged)
                          Text(l.routeUpdateSame)
                        else if (replacing) ...[
                          Text(l.routeUpdateNotice(found.name)),
                          if (found.affected > 0)
                            Text(
                              l.providerOptionsProfileConfirm(found.affected),
                            ),
                          if (found.policyChanged) ...[
                            Text(l.routeUpdatePolicy),
                            Text(l.routeUpdateBefore),
                            Text(
                              _policyText(
                                l,
                                found.previousPolicy,
                                _preset(review.revision),
                              ),
                            ),
                            Text(l.routeUpdateAfter),
                            Text(
                              _policyText(
                                l,
                                review.source.policy,
                                _preset(review.revision),
                              ),
                            ),
                          ],
                          if (found.changed.isNotEmpty)
                            ExpansionTile(
                              title: Text(
                                l.routeUpdateDetails(found.changed.length),
                              ),
                              children: [
                                for (final index in found.changed)
                                  for (final (label, rules) in [
                                    (l.routeUpdateBefore, found.previous),
                                    (l.routeUpdateAfter, found.replacement),
                                  ])
                                    if (index < rules.length)
                                      ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          '$label · ${l.routingImportOldGroup(index + 1, rules[index].name, rules[index].enabled ? l.previewOn : l.previewOff)}', // i18n-ignore separator
                                        ),
                                        subtitle: Text(
                                          [
                                            _actionLabel(
                                              l,
                                              rules[index].action,
                                            ),
                                            rules[index].entries,
                                          ].join('\n'),
                                        ),
                                      ),
                              ],
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              if (remote case final address?)
                _RoutingSourceControls(
                  source: address,
                  busy: busy,
                  named:
                      (match?.name ?? review.name).toLowerCase() ==
                      review.source.name?.toLowerCase(),
                  hours: hours,
                  changed: (value) => setState(() => hours = value),
                ),
              if (match == null)
                Text(
                  l.routingImportReviewName(review.name),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              if (review.source.activateRequested)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(l.routingImportOnAdd),
                ),
              _PolicyReview(
                previous: review.previous,
                revision: review.revision,
                policy: review.source.policy,
              ),
              if (preserve != null) Text(l.routingImportPreserve(preserve)),
              if (online && review.source.androidDns != null)
                _RuleSurface(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OptionHelp(
                          title: l.androidDnsApprove,
                          message: l.androidDnsOnlyApply,
                          child: GlassSwitch(
                            key: const Key('routing-import-dns'),
                            title: Text(l.androidDnsApprove),
                            value: useDns,
                            onChanged: busy || !canApply
                                ? null
                                : (value) => setState(() => useDns = value),
                          ),
                        ),
                        Text(l.androidDnsOnlyApply),
                        if (useDns) ...[
                          const SizedBox(height: 8),
                          Text(l.androidDnsLocalHint),
                          Text(_dnsReview(l, review.source.androidDns!)),
                        ],
                      ],
                    ),
                  ),
                ),
              if (skipped.isNotEmpty)
                _RuleSurface(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(l.routingImportIgnored(skipped.join(', '))),
                  ),
                ),
              if (review.source.hasGeo) Text(l.routingImportGeo),
              const SizedBox(height: 14),
              Text(
                l.routingImportOrder(review.groups.length),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(l.selOrder),
              Text(l.routingImportNames),
              for (final (i, rule) in review.groups.indexed)
                _RuleSurface(
                  child: ExpansionTile(
                    key: PageStorageKey('routing-group-$i'),
                    title: Text(
                      l.routingImportGroup(
                        i + 1,
                        _actionLabel(l, rule.action),
                        rule.domains.length + rule.ips.length,
                      ),
                    ),
                    subtitle: rule.action == SelectorAction.direct
                        ? Text(l.selDirectHint)
                        : Text(
                            rule.entries.split('\n').first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                    expandedAlignment: Alignment.centerLeft,
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    children: [Text(rule.entries)],
                  ),
                ),
              const SizedBox(height: 12),
              if (!canApply) Text(l.selSetLimit),
              ?issue,
              if (match?.unchanged != true)
                OutlinedButton(
                  key: const Key('routing-store'),
                  onPressed: busy || !canSave || useDns
                      ? null
                      : () => save(review, apply: false),
                  child: Text(
                    match == null ? l.routingImportStore : l.routeUpdateStore,
                  ),
                ),
              const SizedBox(height: 8),
              FilledButton(
                key: const Key('routing-apply'),
                onPressed: busy || !canApply
                    ? null
                    : () => save(review, apply: true),
                child: Text(
                  match == null
                      ? l.routingImportApply
                      : match.unchanged
                      ? l.selApply
                      : l.routeUpdateApply,
                ),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        plan = null;
                        error = null;
                      }),
                child: Text(l.routingImportAnother),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PolicyReview extends StatelessWidget {
  const _PolicyReview({
    required this.revision,
    required this.policy,
    required this.previous,
  });
  final SelectorRevision revision;
  final SelectorPolicy policy;
  final List<SiteSelector> previous;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final preset = _preset(revision);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RuleSurface(
          highlight: true,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.routingImportCurrent, style: theme.textTheme.titleSmall),
                if (!revision.enabled) Text(l.routingPaused),
                Text(
                  _policyText(l, (
                    direct: revision.enabled && revision.active.direct,
                    strategy: revision.active.strategy,
                  ), preset),
                ),
                const Divider(height: 22),
                Text(l.routingImportNext, style: theme.textTheme.titleSmall),
                Text(_policyText(l, policy, preset)),
                if (policy.direct) ...[
                  const SizedBox(height: 10),
                  Text(
                    l.routingImportBypass,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Text(l.routingImportChanges(previous.length)),
                const SizedBox(height: 10),
                Text(
                  l.routingImportFilters(
                    revision.ads ? l.previewOn : l.previewOff,
                    switch (preset) {
                      RoutingPreset.global => l.routingImportNoPreset,
                      RoutingPreset.bypassLan => l.lanRoute,
                      RoutingPreset.bypassLanRu => l.bypassRoute,
                    },
                  ),
                ),
                Text(
                  revision.preferProvider
                      ? l.routingImportPriority
                      : l.routingImportManual,
                ),
              ],
            ),
          ),
        ),
        if (previous.isNotEmpty)
          _RuleSurface(
            child: ExpansionTile(
              title: Text(l.routingImportOldList(previous.length)),
              children: [
                for (final (i, old) in previous.indexed)
                  ListTile(
                    title: Text(
                      l.routingImportOldGroup(
                        i + 1,
                        old.name,
                        old.enabled ? l.previewOn : l.previewOff,
                      ),
                    ),
                    subtitle: Text(
                      [_actionLabel(l, old.action), old.entries].join('\n'),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
