part of 'android_apps.dart';

class _AppImport extends ConsumerStatefulWidget {
  const _AppImport({
    required this.mode,
    required this.all,
    required this.chosen,
  });
  final String mode;
  final List<_App> all;
  final Set<String> chosen;

  @override
  ConsumerState<_AppImport> createState() => _AppImportState();
}

class _AppImportState extends ConsumerState<_AppImport>
    with WidgetsBindingObserver {
  final input = TextEditingController();
  final files = AndroidDocuments();
  late final Set<String> installed = widget.all.map((v) => v.id).toSet();
  bool busy = false;
  String? error;
  AndroidAppList? review;
  RoutingRequest? request;
  AppListAction action = AppListAction.add;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) request?.cancel();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    request?.cancel();
    files.cancel();
    input.dispose();
    super.dispose();
  }

  Future<String?> file() async {
    final bytes = await files.pick(LocalDocumentKind.routing);
    if (bytes == null) return null;
    if (bytes.length > RoutingSource.packageLimit) {
      throw const FormatException();
    }
    return utf8.decode(bytes);
  }

  Future<void> read(Future<String?> Function() getInput) async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final text = await getInput();
      if (!mounted || text == null) return;
      final data = AndroidAppList.parse(text, mode: widget.mode);
      input.clear();
      FocusManager.instance.primaryFocus?.unfocus();
      preview(data);
    } on Object {
      if (mounted) setState(() => error = l.androidListBad);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void preview(AndroidAppList data) {
    if (!installed.containsAll(data.ids) ||
        !installed.containsAll(widget.chosen)) {
      final l = AppLocalizations.of(context);
      setState(() {
        error = l.androidListMissing;
        review = null;
      });
      return;
    }
    setState(() {
      review = data;
      action = data.action;
    });
  }

  Future<void> download(AndroidAppList pending) async {
    if (busy ||
        pending.url == null ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final l = AppLocalizations.of(context);
    final engine = ref.read(vpnEngineProvider);
    if (!ref.read(routingOnlineProvider) ||
        !routingMayConnect(engine.current)) {
      setState(() => error = l.routingSourceBlocked);
      return;
    }
    final current = request = ref.read(routingRequestProvider)();
    setState(() {
      busy = true;
      error = null;
    });
    final changes = engine.changes.listen((session) {
      if (!routingMayConnect(session)) current.cancel();
    }, onError: (Object _) => current.cancel());
    try {
      final text = await current.loadPackages(pending.url!);
      if (!mounted || current.cancelled || !routingMayConnect(engine.current)) {
        return;
      }
      preview(pending.withDownload(text, mode: widget.mode));
    } on Object {
      if (mounted) setState(() => error = l.androidListBad);
    } finally {
      unawaited(changes.cancel());
      if (mounted) {
        setState(() {
          request = null;
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final data = review;
    final url = data?.url;
    final chosen = data == null || url != null
        ? null
        : data.selection(action, installed, widget.chosen);
    final system = widget.all
        .where((item) => item.system && (chosen?.contains(item.id) ?? false))
        .length;
    final added = chosen?.difference(widget.chosen) ?? <String>{};
    final removed = chosen == null
        ? <String>{}
        : widget.chosen.difference(chosen);
    final changed = added.isNotEmpty || removed.isNotEmpty;
    final valid =
        chosen != null &&
        changed &&
        (chosen.isNotEmpty || widget.mode == 'deny');
    return SurfaceAlert(
      title: Text(l.androidListImport),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (busy) const LinearProgressIndicator(),
          if (data == null) ...[
            Text(l.androidListHint),
            const SizedBox(height: 8),
            TextField(
              key: const Key('app-list-input'),
              controller: input,
              enabled: !busy,
              enableSuggestions: false,
              autocorrect: false,
              enableIMEPersonalizedLearning: false,
              smartDashesType: SmartDashesType.disabled,
              smartQuotesType: SmartQuotesType.disabled,
              minLines: 3,
              maxLines: 6,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(labelText: l.androidListImport),
            ),
            Wrap(
              children: [
                TextButton.icon(
                  key: const Key('app-list-paste'),
                  onPressed: busy
                      ? null
                      : () => read(() async {
                          final item = await Clipboard.getData(
                            Clipboard.kTextPlain,
                          );
                          if (item?.text == null) throw const FormatException();
                          return item!.text;
                        }),
                  icon: const Icon(Icons.content_paste),
                  label: Text(l.pasteAction),
                ),
                TextButton.icon(
                  key: const Key('app-list-file'),
                  onPressed: busy ? null : () => read(file),
                  icon: const Icon(Icons.folder_open_outlined),
                  label: Text(l.prefsImport),
                ),
              ],
            ),
          ] else if (url != null) ...[
            Text(
              l.androidListDownload(url.uri.host),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(l.routingSourceNotice),
          ] else if (chosen != null) ...[
            OptionHelpLabel(
              title: _labels(l)[widget.mode]!,
              message: l.androidListHelp,
            ),
            Text(
              widget.mode ==
                      'allow' // i18n-ignore mode identifier
                  ? l.androidListAllow
                  : l.androidListDeny,
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final item in AppListAction.values)
                  ChoiceChip(
                    key: ValueKey('app-list-${item.name}'),
                    label: Text(switch (item) {
                      AppListAction.add => l.addAction,
                      AppListAction.replace => l.androidListSet,
                      AppListAction.invert => l.androidListInvert,
                    }),
                    selected: action == item,
                    onSelected: busy
                        ? null
                        : (_) => setState(() => action = item),
                  ),
              ],
            ),
            Text(
              l.androidListTotal(chosen.length.toString(), system.toString()),
            ),
            if (chosen.isEmpty && widget.mode == 'allow') Text(l.androidEmpty),
            if (added.isNotEmpty) ...[
              Text(
                l.androidListAddCount(added.length.toString()),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text((added.toList()..sort()).join('\n')),
            ],
            if (removed.isNotEmpty) ...[
              Text(
                l.androidListRemoveCount(removed.length.toString()),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text((removed.toList()..sort()).join('\n')),
            ],
            Text(l.androidListDraft),
          ],
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('app-list-cancel'),
          onPressed: () {
            request?.cancel();
            Navigator.pop(context);
          },
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        if (data == null)
          FilledButton(
            key: const Key('app-list-preview'),
            onPressed: busy ? null : () => read(() async => input.text),
            child: Text(l.previewAction),
          )
        else if (url != null)
          FilledButton(
            key: const Key('app-list-download'),
            onPressed: busy ? null : () => download(data),
            child: Text(l.routingSourceDownload),
          )
        else
          FilledButton(
            key: const Key('app-list-confirm'),
            onPressed: valid && !busy
                ? () => Navigator.pop(context, chosen)
                : null,
            child: Text(l.androidListChange),
          ),
      ],
    );
  }
}
