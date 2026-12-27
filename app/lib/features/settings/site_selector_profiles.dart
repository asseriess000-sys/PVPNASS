part of 'selectors.dart';

enum _ProfileAction { export, compatible, delete }

enum _ExportChoice { file, happ, incy }

class SelectorProfilesPage extends ConsumerStatefulWidget {
  const SelectorProfilesPage({
    required this.current,
    required this.servers,
    required this.providerRules,
    this.files = const SelectorFiles(),
    this.compatible = const RoutingImportFiles(),
    super.key,
  });

  final String? current;
  final Map<int, ServerNodeRow> servers;
  final bool providerRules;
  final SelectorFiles files;
  final RoutingImportFiles compatible;

  @override
  ConsumerState<SelectorProfilesPage> createState() => _ProfilesState();
}

class _ProfilesState extends ConsumerState<SelectorProfilesPage> {
  bool busy = false;
  late final List<SiteSelector> current = SiteSelector.decode(widget.current);

  Future<void> invalidateProfile() async {
    if (Platform.isAndroid) {
      await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
    }
  }

  Future<Map<int, String>?> confirmDetach(
    String? name, {
    bool replace = false,
  }) async {
    final l = AppLocalizations.of(context);
    final assigned = await ProviderRoutes.bound(
      ref.read(appDatabaseProvider),
      name: name,
    );
    if (!mounted) return null;
    final detail = [
      name ?? l.selSavedSets,
      if (assigned.isNotEmpty) l.providerOptionsProfileConfirm(assigned.length),
    ].join('\n\n');
    final confirmed = replace
        ? await _confirm(context, l.selOverwrite, detail, l.saveAction)
        : await confirmRemoval(context, detail);
    return confirmed ? assigned : null;
  }

  Future<void> export(List<SiteSelector> rules) async {
    final l = AppLocalizations.of(context);
    if (await widget.files.export(rules) && mounted) {
      notice(context, l.fileSaved, kind: NoticeKind.success);
    }
  }

  Future<SelectorRevision> snapshot({MapEntry<String, String>? saved}) async {
    final revision = await SelectorProfiles.revision(
      ref.read(appDatabaseProvider),
    );
    if (revision.groups != widget.current ||
        (saved != null &&
            SelectorProfiles.read(revision.saved)[saved.key] != saved.value)) {
      throw RoutingImportIssue.outdated;
    }
    return revision;
  }

  Future<void> share({MapEntry<String, String>? saved}) async {
    final l = AppLocalizations.of(context);
    final revision = await snapshot(saved: saved);
    final policy = saved == null
        ? revision.active
        : SelectorPolicies.decode(revision.policies)[saved.key] ??
              SelectorPolicies.fallback;
    final rules = saved == null ? current : SiteSelector.decode(saved.value);
    final profile = RoutingExport.create(rules, policy, _preset(revision));
    if (!mounted) return;
    final choice = await showDialog<_ExportChoice>(
      context: context,
      builder: (context) => SurfaceAlert(
        title: Text(l.routingExportTitle),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.routingExportWhat),
            const SizedBox(height: 8),
            Text(l.routingExportWithout),
            const Divider(height: 20),
            Text(_policyText(l, policy, _preset(revision))),
            if (policy.direct)
              Text(
                l.routingImportBypass,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            for (final (i, group) in rules.indexed)
              ExpansionTile(
                title: Text(
                  l.routingImportGroup(
                    i + 1,
                    _actionLabel(l, group.action),
                    group.domains.length + group.ips.length,
                  ),
                ),
                expandedAlignment: Alignment.centerLeft,
                children: [Text(group.entries)],
              ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('routing-export-json'),
              onPressed: () => Navigator.pop(context, _ExportChoice.file),
              child: Text(l.routingExportFile),
            ),
            const SizedBox(height: 8),
            if (profile.canCopy) ...[
              Text(l.routingExportWarning),
              for (final client in RoutingClient.values)
                TextButton(
                  key: ValueKey('routing-copy-${client.name}'),
                  onPressed: () => Navigator.pop(
                    context,
                    _ExportChoice.values.byName(client.name),
                  ),
                  child: Text(l.routingExportLink(client.title)),
                ),
            ] else
              Text(l.routingExportLinkLimit),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == _ExportChoice.file) {
      if (await widget.compatible.export(profile) && mounted) {
        notice(context, l.fileSaved, kind: NoticeKind.success);
      }
    } else {
      final client = RoutingClient.values.byName(choice.name);
      await Clipboard.setData(ClipboardData(text: profile.link(client)));
      if (mounted) notice(context, l.copiedNotice, kind: NoticeKind.success);
    }
  }

  Future<void> run(Future<void> Function() task, {bool file = false}) async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    setState(() => busy = true);
    try {
      await task();
    } on RoutingImportIssue catch (issue) {
      if (mounted) {
        notice(context, _routeError(l, issue), kind: NoticeKind.error);
      }
    } on FormatException {
      if (mounted) notice(context, l.selFileInvalid, kind: NoticeKind.error);
    } on Object {
      if (mounted) {
        notice(
          context,
          file ? l.selFileError : l.storageFailed,
          kind: NoticeKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save(Map<String, String> saved) async {
    final l = AppLocalizations.of(context);
    final revision = await snapshot();
    if (!mounted) return;
    final name = await editText(
      context,
      l.selSetName,
      '',
      valid: SelectorProfiles.validName,
    );
    if (name == null || !mounted) return;
    final existing = saved.keys
        .where((v) => v.toLowerCase() == name.toLowerCase())
        .firstOrNull;
    final assigned = existing == null
        ? const <int, String>{}
        : await confirmDetach(existing, replace: true);
    if (assigned == null || !mounted) return;
    try {
      await SelectorProfiles.put(
        ref.read(appDatabaseProvider),
        existing ?? name,
        current,
        previous: saved[existing],
        expected: revision,
        confirmed: assigned,
        invalidateProfile: invalidateProfile,
      );
      if (mounted) notice(context, l.selSetSaved, kind: NoticeKind.success);
    } on FormatException {
      if (mounted) notice(context, l.selSetLimit, kind: NoticeKind.error);
    }
  }

  Future<void> review(
    String title,
    List<SelectorDraft> drafts, {
    MapEntry<String, String>? saved,
  }) async {
    if (!mounted || drafts.isEmpty) throw const FormatException();
    final l = AppLocalizations.of(context);
    final revision = await snapshot(saved: saved);
    final policy = saved == null
        ? null
        : SelectorPolicies.decode(revision.policies)[saved.key];
    if (!mounted) return;
    final rules = await Navigator.push<List<SiteSelector>>(
      context,
      MaterialPageRoute(
        builder: (_) => _Review(
          title: title,
          drafts: drafts,
          servers: widget.servers,
          providerRules: widget.providerRules,
          revision: revision,
          policy: policy,
        ),
      ),
    );
    if (!mounted || rules == null) return;
    final db = ref.read(appDatabaseProvider);
    try {
      // Плитка Android не должна запустить прежнюю копию после замены.
      if (Platform.isAndroid) {
        await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
      }
      await SelectorProfiles.apply(
        db,
        rules,
        widget.current,
        widget.servers,
        expected: revision,
        policy: policy ?? SelectorPolicies.fallback,
      );
      if (mounted) Navigator.pop(context, true);
    } on FormatException {
      if (mounted) notice(context, l.selOutdated, kind: NoticeKind.error);
    } on Object {
      if (mounted) notice(context, l.storageFailed, kind: NoticeKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final raw = ref.watch(optionProvider(SelectorProfiles.key));
    final policyData = ref.watch(optionProvider(SelectorPolicies.key));
    Map<String, String> saved;
    Map<String, SelectorPolicy> policies;
    try {
      saved = SelectorProfiles.read(raw.value);
      policies = SelectorPolicies.decode(policyData.value);
    } on FormatException {
      return Scaffold(
        appBar: AppBar(title: Text(l.selProfiles)),
        body: Center(
          child: FilledButton(
            onPressed: busy
                ? null
                : () => run(() async {
                    final assigned = await confirmDetach(null);
                    if (assigned != null && mounted) {
                      final db = ref.read(appDatabaseProvider);
                      await db.transaction(() async {
                        if (await db.settingsDao.get(SelectorProfiles.key) !=
                                raw.value ||
                            await db.settingsDao.get(SelectorPolicies.key) !=
                                policyData.value) {
                          throw const FormatException();
                        }
                        await ProviderRoutes.detachConfirmed(
                          db,
                          assigned,
                          invalidateProfile: invalidateProfile,
                        );
                        await db.settingsDao.remove(SelectorProfiles.key);
                        await db.settingsDao.remove(SelectorPolicies.key);
                      });
                    }
                  }),
            child: Text(l.resetValue),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l.selProfiles)),
      body: _ProfileList(
        children: [
          // Пока пользователь вводит имя или подтверждает замену, фоновый
          // экран не должен бесконечно рисовать индикатор загрузки.
          if ((busy || raw.isLoading) &&
              ModalRoute.isCurrentOf(context) == true)
            const LinearProgressIndicator(),
          if (current.isNotEmpty)
            FilledButton.icon(
              icon: const Icon(Icons.bookmark_add_outlined),
              label: Text(l.selSaveSet),
              onPressed: busy || !raw.hasValue
                  ? null
                  : () => run(() => save(saved)),
            ),
          if (saved.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              l.selSavedSets,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final item in saved.entries)
              _RuleSurface(
                child: ListTile(
                  title: Text(item.key),
                  subtitle: Text(
                    (policies[item.key]?.direct ?? false)
                        ? l.routingDefaultDirect
                        : l.selPrimary,
                  ),
                  leading: const Icon(Icons.route_outlined),
                  onTap: busy
                      ? null
                      : () => run(
                          () => review(
                            item.key,
                            SiteSelector.decode(item.value)
                                .map(SelectorDraft.local)
                                .toList(),
                            saved: item,
                          ),
                        ),
                  trailing: SurfaceMenuButton<_ProfileAction>(
                    enabled: !busy,
                    tooltip: MaterialLocalizations.of(context)
                        .moreButtonTooltip,
                    icon: const Icon(Icons.more_vert),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: _ProfileAction.export,
                        child: Text(l.prefsExport),
                      ),
                      PopupMenuItem(
                        value: _ProfileAction.compatible,
                        child: Text(l.routingExportFormat),
                      ),
                      PopupMenuItem(
                        value: _ProfileAction.delete,
                        child: Text(l.deleteAction),
                      ),
                    ],
                    onSelected: (action) => run(() async {
                      if (action == _ProfileAction.export) {
                        await export(SiteSelector.decode(item.value));
                      } else if (action == _ProfileAction.compatible) {
                        await share(saved: item);
                      } else {
                        final assigned = await confirmDetach(item.key);
                        if (assigned == null || !mounted) return;
                        await SelectorProfiles.put(
                          ref.read(appDatabaseProvider),
                          item.key,
                          null,
                          previous: item.value,
                          confirmed: assigned,
                          invalidateProfile: invalidateProfile,
                        );
                      }
                    }, file: action != _ProfileAction.delete),
                  ),
                ),
              ),
          ],
          const Divider(height: 32),
          Text(l.selFileScope),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.file_download_outlined),
                label: Text(l.prefsImport),
                onPressed: busy
                    ? null
                    : () => run(() async {
                        final rules = await widget.files.pick();
                        if (mounted && rules != null) {
                          await review(l.selFileReview, rules);
                        }
                      }, file: true),
              ),
              if (current.isNotEmpty)
                OutlinedButton.icon(
                  icon: const Icon(Icons.file_upload_outlined),
                  label: Text(l.prefsExport),
                  onPressed: busy
                      ? null
                      : () => run(() => export(current), file: true),
                ),
            ],
          ),
          const Divider(height: 32),
          _RuleSurface(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.routingImportProfiles,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    key: const Key('routing-profiles-import'),
                    onPressed: busy
                        ? null
                        : () => run(() async {
                            final applied = await _launchRoutingImport(context);
                            if (!mounted || applied == null) return;
                            if (applied) {
                              Navigator.pop(this.context, true);
                            } else {
                              notice(
                                this.context,
                                l.selSetSaved,
                                kind: NoticeKind.success,
                              );
                            }
                          }),
                    child: Text(l.routingImportTitle),
                  ),
                  if (current.isNotEmpty)
                    OutlinedButton(
                      key: const Key('routing-profiles-export'),
                      onPressed: busy ? null : () => run(share, file: true),
                      child: Text(l.routingExportTitle),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> _confirm(
  BuildContext context,
  String title,
  String detail,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => SurfaceAlert(
        title: Text(title),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

class _Review extends StatefulWidget {
  const _Review({
    required this.title,
    required this.drafts,
    required this.servers,
    required this.providerRules,
    required this.policy,
    required this.revision,
  });
  final String title;
  final List<SelectorDraft> drafts;
  final Map<int, ServerNodeRow> servers;
  final bool providerRules;
  final SelectorPolicy? policy;
  final SelectorRevision revision;
  @override
  State<_Review> createState() => _ReviewState();
}

class _ReviewState extends State<_Review> {
  late final targets = <int, int?>{
    for (final (i, rule) in widget.drafts.indexed)
      if (rule.action == SelectorAction.server)
        i: widget.servers.containsKey(rule.target) ? rule.target : null,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String name(int i) => widget.drafts[i].name ?? l.selGroupNumber(i + 1);
    final pending = targets.containsValue(null);
    final missing = widget.drafts.any(
      (rule) => rule.enabled && SiteSelector.unknownCategory(rule.entries),
    );
    final policy = widget.policy ?? SelectorPolicies.fallback;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _ProfileList(
        children: [
          Text(l.selOrder),
          if (widget.providerRules) Text(l.selDormant),
          if (widget.policy == null) Text(l.routingImportMissingPolicy),
          Text(_policyText(l, policy, _preset(widget.revision))),
          if (!widget.revision.enabled) Text(l.routingImportEnable),
          if (policy.direct)
            Text(
              l.routingImportBypass,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (pending)
            Text(widget.servers.isEmpty ? l.selUnavailable : l.selBind),
          if (missing)
            Text(
              l.geoDataUnknownRule,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          for (final (i, rule) in widget.drafts.indexed)
            _RuleSurface(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      name(i),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      [
                        _actionLabel(l, rule.action),
                        if (rule.enabled) l.previewOn else l.previewOff,
                      ].join(' · '),
                    ),
                    if (rule.action == SelectorAction.direct)
                      Text(l.selDirectHint),
                    if (targets.containsKey(i) && widget.servers.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: OptionHelp(
                          title: l.selDest,
                          message: l.tipSelectorTarget,
                          child: SurfaceDropdown<int>(
                            key: ValueKey('binding-$i'),
                            label: l.selDest,
                            value: targets[i],
                            items: {
                              for (final e in widget.servers.entries)
                                e.key: ServerName(e.value.name, maxLines: 1),
                            },
                            onChanged: (id) => setState(() => targets[i] = id),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(rule.entries),
                  ],
                ),
              ),
            ),
          FilledButton(
            key: const Key('apply-selector-profile'),
            onPressed: pending || missing
                ? null
                : () async {
                    if (!await _confirm(
                          context,
                          l.selReplace,
                          _routingConfirm(l, policy, widget.revision),
                          l.selApply,
                        ) ||
                        !context.mounted) {
                      return;
                    }
                    Navigator.pop(context, [
                      for (final (i, rule) in widget.drafts.indexed)
                        rule.bind(name(i), targets[i]),
                    ]);
                  },
            child: Text(l.selApply),
          ),
        ],
      ),
    );
  }
}

class _ProfileList extends StatelessWidget {
  const _ProfileList({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => GlowBackground(
    child: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 40),
            children: children,
          ),
        ),
      ),
    ),
  );
}
