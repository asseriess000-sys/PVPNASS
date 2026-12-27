part of 'provider_options_screen.dart';

/// Окно открывается по явной команде. Никаких внешних переходов,
/// чтения буфера или отметки нового сообщения прочитанным.
class _HistoryDialog extends ConsumerStatefulWidget {
  const _HistoryDialog(this.source);
  final SubscriptionRow source;

  @override
  ConsumerState<_HistoryDialog> createState() => _HistoryState();
}

class _HistoryState extends ConsumerState<_HistoryDialog>
    with WidgetsBindingObserver {
  ProviderHistory? history;
  bool busy = true;
  bool removing = false;
  bool hidden = false;
  bool failed = false;
  int index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    history = null;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed || hidden || !mounted) return;
    setState(() {
      hidden = true;
      history = null;
    });
    if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
  }

  Future<void> load({bool? enable}) async {
    if (hidden) return;
    if (enable != null) {
      if (busy ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      setState(() => busy = true);
    }
    try {
      final result = await ref
          .read(subscriptionRepositoryProvider)
          .providerHistory(widget.source, expected: history, enable: enable);
      if (!mounted || hidden) return;
      setState(() {
        history = result;
        removing = false;
        index = 0;
      });
    } on Object {
      if (mounted && !hidden) setState(() => failed = true);
    } finally {
      if (mounted && !hidden) setState(() => busy = false);
    }
  }

  void move(int delta) {
    final count = history?.items.length ?? 0;
    final next = index + delta;
    if (busy || next < 0 || next >= count) return;
    setState(() => index = next);
  }

  @override
  Widget build(BuildContext context) {
    if (hidden) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final labels = MaterialLocalizations.of(context);
    final current = ref.watch(subscriptionsProvider);
    final value = history;
    final items = value?.items ?? const <ProviderMessage>[];
    final enabled = value?.enabled == true;
    final available =
        !busy &&
        !failed &&
        value != null &&
        !current.hasError &&
        current.value?.contains(widget.source) == true;
    return SurfaceAlert(
      title: Text(l.providerHistoryTitle),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy)
            const LinearProgressIndicator()
          else if (failed || current.hasError)
            Text(l.storageFailed)
          else if (!available)
            Text(l.providerHistoryChanged)
          else if (removing)
            Text(l.providerHistoryRemove)
          else if (!enabled)
            Text(l.providerHistoryHint)
          else if (items.isEmpty)
            Text(l.providerHistoryEmpty)
          else ...[
            GestureDetector(
              key: const Key('provider-history-message'),
              behavior: HitTestBehavior.opaque,
              onHorizontalDragEnd: (details) {
                final speed = details.primaryVelocity ?? 0;
                if (speed.abs() > 60) move(speed < 0 ? 1 : -1);
              },
              child: Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      labels.formatMediumDate(
                        DateTime.fromMillisecondsSinceEpoch(items[index].time),
                      ),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(items[index].text),
                  ],
                ),
              ),
            ),
            if (items.length > 1)
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    key: const Key('provider-history-prev'),
                    tooltip: labels.previousPageTooltip,
                    onPressed: index > 0 ? () => move(-1) : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Text([index + 1, items.length].join(' / ')),
                  IconButton(
                    key: const Key('provider-history-next'),
                    tooltip: labels.nextPageTooltip,
                    onPressed: index + 1 < items.length ? () => move(1) : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            removing ? labels.cancelButtonLabel : labels.closeButtonLabel,
          ),
        ),
        if (available)
          if (enabled && !removing)
            TextButton(
              key: const Key('provider-history-off'),
              onPressed: () => setState(() => removing = true),
              child: Text(l.providerHistoryOff),
            )
          else
            FilledButton(
              key: const Key('provider-history-confirm'),
              onPressed: () => load(enable: !enabled),
              child: Text(
                removing ? labels.deleteButtonTooltip : l.providerHistoryEnable,
              ),
            ),
      ],
    );
  }
}
