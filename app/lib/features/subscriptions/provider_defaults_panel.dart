part of 'provider_options_screen.dart';

/// Панель получает только известный порядок и целые часы. Нажатие
/// закрепляет ровно одно значение. Общие настройки не перезаписываются.
class _DefaultChoices extends ConsumerWidget {
  const _DefaultChoices(
    this.source,
    this.global,
    this.own, {
    required this.blocked,
  });
  final SubscriptionRow source;
  final Map<String, String> global;
  final Map<String, String> own;
  final bool blocked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stored = ref.watch(optionProvider(ProviderDefaults.key(source.id)));
    final advice = ProviderDefaults.decode(stored.value);
    if (advice == null || stored.hasError || stored.isLoading) {
      return const SizedBox.shrink();
    }
    final local = ref.watch(
      optionProvider(ServerSort.forSubscription(source.id)),
    );
    final general = ref.watch(optionProvider(ServerSort.key));
    if (local.hasError ||
        local.isLoading ||
        general.hasError ||
        general.isLoading) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    final interval = own['subs.interval'] ?? global['subs.interval'] ?? 'auto';
    final order = local.value ?? general.value;
    String label(ServerSort? value) => switch (value) {
      ServerSort.alphabet => l.sortName,
      ServerSort.latency => l.sortPing,
      ServerSort.provider => l.sortOrder,
      null => l.sortRecommended,
    };
    final period = switch (interval) {
      'auto' => l.providerDefault,
      'off' => l.refreshOff,
      '30m' => l.providerOptionsHalf,
      _ => l.intervalHours(int.tryParse(interval) ?? 12),
    };

    Widget offer(bool schedule, String current, String proposed) {
      final title = schedule
          ? l.providerProposalInterval
          : l.providerProposalOrder;
      final manual = schedule && interval == 'off';
      final help = schedule
          ? l.providerProposalIntervalHelp
          : l.providerProposalOrderHelp;
      final key = schedule
          ? 'provider-suggest-period'
          : 'provider-suggest-order';
      Future<void> pin() async {
        final approved = await showDialog<bool>(
          context: context,
          builder: (ctx) => SurfaceAlert(
            title: Text(title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.providerProposalReview(current, proposed)),
                const SizedBox(height: 12),
                Text(help),
              ],
            ),
            actions: [
              TextButton(
                key: const Key('provider-suggest-cancel'),
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
              ),
              FilledButton(
                key: const Key('provider-suggest-confirm'),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l.providerProposalPin),
              ),
            ],
          ),
        );
        if (!context.mounted ||
            approved != true ||
            WidgetsBinding.instance.lifecycleState !=
                AppLifecycleState.resumed) {
          return;
        }
        try {
          await advice.pin(
            ref.read(appDatabaseProvider),
            source,
            interval: schedule,
            settings: global,
            personalOrder: local.value,
            globalOrder: general.value,
          );
          if (context.mounted) {
            notice(context, l.providerProposalSaved, kind: NoticeKind.success);
          }
        } on FormatException {
          if (context.mounted) {
            notice(context, l.providerOptionsConflict, kind: NoticeKind.error);
          }
        } on Object {
          if (context.mounted) {
            notice(context, l.storageFailed, kind: NoticeKind.error);
          }
        }
      }

      return OptionHelp(
        title: title,
        message: help,
        child: ListTile(
          key: Key(key),
          title: Text(title),
          subtitle: Text(
            [proposed, if (manual) l.providerProposalManual].join('\n'),
          ),
          onTap: blocked || manual ? null : pin,
        ),
      );
    }

    return Column(
      children: [
        if (advice.sort != null &&
            advice.sort?.value != local.value &&
            (order == null || ServerSort.parse(order) != null))
          offer(false, label(ServerSort.parse(order)), label(advice.sort)),
        if (advice.hours != null &&
            own['subs.interval'] != advice.hours.toString() &&
            ProviderOptions.valid('subs.interval', interval))
          offer(true, period, l.intervalHours(advice.hours!)),
      ],
    );
  }
}
