part of 'selectors.dart';

class _RoutingSourceControls extends StatelessWidget {
  const _RoutingSourceControls({
    required this.source,
    required this.busy,
    required this.named,
    required this.hours,
    required this.changed,
  });

  final RoutingSource source;
  final bool busy;
  final bool named;
  final int? hours;
  final ValueChanged<int?> changed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _RuleSurface(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OptionHelpLabel(
              title: l.routingSourceWatch,
              message: l.routingSourceHelp,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(source.uri.host),
            if (!named)
              Text(l.routingSourceName)
            else ...[
              if (source.auto && hours == null) Text(l.routingSourceAuto),
              Wrap(
                spacing: 8,
                children: [
                  for (final option in <int?>[
                    null,
                    ...RoutingBindings.intervals,
                  ])
                    ChoiceChip(
                      key: ValueKey('routing-interval-$option'),
                      selected: hours == option,
                      onSelected: busy ? null : (_) => changed(option),
                      label: Text(
                        option == null ? l.previewOff : l.intervalHours(option),
                      ),
                    ),
                ],
              ),
              if (hours != null) Text(l.routingSourceHelp),
            ],
          ],
        ),
      ),
    );
  }
}

class _RoutingSources extends ConsumerWidget {
  const _RoutingSources({
    required this.busy,
    required this.onRefresh,
    required this.onRemove,
    required this.onBackground,
  });

  final bool busy;
  final ValueChanged<RoutingBinding> onRefresh;
  final ValueChanged<RoutingBinding> onRemove;
  final ValueChanged<RoutingBinding> onBackground;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final raw = ref.watch(optionProvider(RoutingBindings.key)).value;
    if (raw == null) return const SizedBox.shrink();
    final List<RoutingBinding> feeds;
    try {
      feeds = RoutingBindings.decode(raw).values.toList();
    } on Object {
      return Text(l.storageFailed);
    }
    final material = MaterialLocalizations.of(context);
    String checked(RoutingBinding item) {
      final time = DateTime.fromMillisecondsSinceEpoch(item.checked);
      final date = material.formatMediumDate(time);
      final hour = material.formatTimeOfDay(TimeOfDay.fromDateTime(time));
      return l.routingSourceChecked('$date $hour');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OptionHelpLabel(
          title: l.routingSourceWatch,
          message: l.routingSourceHelp,
        ),
        for (final feed in feeds)
          _RuleSurface(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    feed.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(l.intervalHours(feed.hours)),
                  Text(checked(feed)),
                  Text(switch (feed.state) {
                    RoutingCheck.current => l.routingSourceSame,
                    RoutingCheck.changed => l.routingSourceChanged,
                    RoutingCheck.failed => l.routingSourceFailed,
                  }),
                  OptionHelp(
                    title: l.routingBackground,
                    message: l.routingBackgroundHelp,
                    child: GlassSwitch(
                      key: ValueKey('routing-background-${feed.name}'),
                      title: Text(l.routingBackground),
                      value: feed.background,
                      onChanged: busy ? null : (_) => onBackground(feed),
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        key: ValueKey('routing-check-${feed.name}'),
                        onPressed: busy ? null : () => onRefresh(feed),
                        icon: const Icon(Icons.refresh),
                        label: Text(l.refreshAction),
                      ),
                      TextButton.icon(
                        key: ValueKey('routing-unlink-${feed.name}'),
                        onPressed: busy ? null : () => onRemove(feed),
                        icon: const Icon(Icons.link_off),
                        label: Text(l.routingSourceRemove),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
