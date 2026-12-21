part of 'selectors.dart';

enum _ProfileAction { export, delete }

class SelectorProfilesPage extends ConsumerStatefulWidget {
  const SelectorProfilesPage({
    required this.current,
    required this.servers,
    required this.providerRules,
    this.files = const SelectorFiles(),
    super.key,
  });

  final String? current;
  final Map<int, ServerNodeRow> servers;
  final bool providerRules;
  final SelectorFiles files;

  @override
  ConsumerState<SelectorProfilesPage> createState() => _ProfilesState();
}

class _ProfilesState extends ConsumerState<SelectorProfilesPage> {
  bool busy = false;
  late final List<SiteSelector> current = SiteSelector.decode(widget.current);

  Future<void> export(List<SiteSelector> rules) async {
    final l = AppLocalizations.of(context);
    if (await widget.files.export(rules) && mounted) {
      notice(context, l.fileSaved, kind: NoticeKind.success);
    }
  }

  Future<void> run(Future<void> Function() task, {bool file = false}) async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    setState(() => busy = true);
    try {
      await task();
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
    if (existing != null &&
        !await _confirm(context, l.selOverwrite, existing, l.saveAction)) {
      return;
    }
    if (!mounted) return;
    try {
      await SelectorProfiles.put(
        ref.read(appDatabaseProvider),
        existing ?? name,
        current,
        previous: saved[existing],
      );
      if (mounted) notice(context, l.selSetSaved, kind: NoticeKind.success);
    } on FormatException {
      if (mounted) notice(context, l.selSetLimit, kind: NoticeKind.error);
    }
  }

  Future<void> review(String title, List<SelectorDraft> drafts) async {
    if (!mounted || drafts.isEmpty) throw const FormatException();
    final l = AppLocalizations.of(context);
    final rules = await Navigator.push<List<SiteSelector>>(
      context,
      MaterialPageRoute(
        builder: (_) => _Review(
          title: title,
          drafts: drafts,
          servers: widget.servers,
          providerRules: widget.providerRules,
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
      await SelectorProfiles.apply(db, rules, widget.current, widget.servers);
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
    Map<String, String> saved;
    try {
      saved = SelectorProfiles.read(raw.value);
    } on FormatException {
      return Scaffold(
        appBar: AppBar(title: Text(l.selProfiles)),
        body: Center(
          child: FilledButton(
            onPressed: busy
                ? null
                : () => run(() async {
                    if (await confirmRemoval(context, l.selSavedSets) &&
                        mounted) {
                      await ref
                          .read(appDatabaseProvider)
                          .settingsDao
                          .remove(SelectorProfiles.key);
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
              ListTile(
                title: Text(item.key),
                leading: const Icon(Icons.route_outlined),
                onTap: busy
                    ? null
                    : () => run(
                        () => review(
                          item.key,
                          SiteSelector.decode(item.value)
                              .map(SelectorDraft.local)
                              .toList(),
                        ),
                      ),
                trailing: SurfaceMenuButton<_ProfileAction>(
                  enabled: !busy,
                  tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
                  icon: const Icon(Icons.more_vert),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: _ProfileAction.export,
                      child: Text(l.prefsExport),
                    ),
                    PopupMenuItem(
                      value: _ProfileAction.delete,
                      child: Text(l.deleteAction),
                    ),
                  ],
                  onSelected: (action) => run(() async {
                    if (action == _ProfileAction.export) {
                      await export(SiteSelector.decode(item.value));
                    } else if (await confirmRemoval(context, item.key) &&
                        mounted) {
                      await SelectorProfiles.put(
                        ref.read(appDatabaseProvider),
                        item.key,
                        null,
                        previous: item.value,
                      );
                    }
                  }, file: action == _ProfileAction.export),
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
  });
  final String title;
  final List<SelectorDraft> drafts;
  final Map<int, ServerNodeRow> servers;
  final bool providerRules;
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
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _ProfileList(
        children: [
          Text(l.selOrder),
          if (widget.providerRules) Text(l.selDormant),
          if (pending)
            Text(widget.servers.isEmpty ? l.selUnavailable : l.selBind),
          for (final (i, rule) in widget.drafts.indexed)
            Card(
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
                    const SizedBox(height: 8),
                    Text(rule.entries),
                  ],
                ),
              ),
            ),
          FilledButton(
            key: const Key('apply-selector-profile'),
            onPressed: pending
                ? null
                : () async {
                    if (!await _confirm(
                          context,
                          l.selReplace,
                          l.selReplaceHint,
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
