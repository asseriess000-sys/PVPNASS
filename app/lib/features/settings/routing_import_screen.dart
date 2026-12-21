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
    this.files = const RoutingImportFiles(),
    super.key,
  });
  final String? initial;
  final RoutingImportFiles files;

  @override
  ConsumerState<RoutingImportScreen> createState() => _RoutingImportState();
}

class _RoutingImportState extends ConsumerState<RoutingImportScreen> {
  final input = TextEditingController();
  RoutingPlan? plan;
  bool replacing = false;
  String? error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (mounted) await review(() async => initial);
      });
    }
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> review(
    Future<String?> Function() getInput, {
    bool clipboard = false,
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
      final parsed = await RoutingImport.parseAsync(source);
      if (!mounted) return;
      final preview = await RoutingPlan.preview(
        ref.read(appDatabaseProvider),
        parsed,
        defaultName: l.routingImportDefault,
        beforeName: l.routingImportPrevious,
        label: (action, i) => '$i. ${_actionLabel(l, action)}',
      );
      if (!mounted) return;
      FocusManager.instance.primaryFocus?.unfocus();
      input.clear();
      setState(() {
        plan = preview;
        replacing = preview.update?.unchanged ?? false;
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
    final preserve = match == null ? review.previousName : match.previousName;
    final confirmed = await _confirm(
      context,
      apply
          ? l.routingImportReplace(name)
          : match != null
          ? l.selOverwrite
          : l.routingImportSaveTitle,
      [
        if (match != null && !match.unchanged) ...[
          l.routeUpdateNotice(name),
          if (match.affected > 0)
            l.providerOptionsProfileConfirm(match.affected),
        ],
        if (apply) ...[
          _routingConfirm(l, review.source.policy, review.revision),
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
      await review.save(
        ref.read(appDatabaseProvider),
        apply: apply,
        replace: match != null,
        invalidateProfile: () async {
          if (Platform.isAndroid) {
            await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
          }
        },
      );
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
    final match = replacing ? review?.update : null;
    final preserve = match == null ? review?.previousName : match.previousName;
    final canSave = match?.canStore ?? review?.canStore ?? false;
    final canApply = match?.canApply ?? review?.canApply ?? false;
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
            if (busy) const LinearProgressIndicator(),
            if (review == null) ...[
              Text(l.routingImportHint),
              const SizedBox(height: 12),
              _RuleSurface(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        key: const Key('routing-input'),
                        controller: input,
                        enabled: !busy,
                        minLines: 3,
                        maxLines: 7,
                        autocorrect: false,
                        enableSuggestions: false,
                        keyboardType: TextInputType.multiline,
                        smartDashesType: SmartDashesType.disabled,
                        smartQuotesType: SmartQuotesType.disabled,
                        decoration: InputDecoration(
                          labelText: l.routingImportInput,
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
            ] else ...[
              if (review.update case final found?)
                _RuleSurface(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l.routeUpdateChoice(found.name),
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
              if (review.source.ignored.isNotEmpty)
                _RuleSurface(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      l.routingImportIgnored(review.source.ignored.join(', ')),
                    ),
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
                  onPressed: busy || !canSave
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
