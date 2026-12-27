part of 'subscription_summary.dart';

/// Одно ненавязчивое сообщение на версию текста. До явного нажатия
/// карточка читает только метку обновления и не открывает SecureStore.
class ProviderBannerTile extends ConsumerStatefulWidget {
  const ProviderBannerTile(this.row, {this.open = openProviderLink, super.key});
  final SubscriptionRow row;
  final Future<void> Function(BuildContext, Uri) open;

  @override
  ConsumerState<ProviderBannerTile> createState() => _ProviderBannerTileState();
}

class _ProviderBannerTileState extends ConsumerState<ProviderBannerTile> {
  bool busy = false;

  bool get active =>
      mounted &&
      ModalRoute.of(context)?.isCurrent == true &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  void changed() {
    if (!active) return;
    notice(
      context,
      AppLocalizations.of(context).providerDetailsChanged,
      kind: NoticeKind.error,
    );
  }

  Future<void> show(NoticeRef expected) async {
    if (!active || busy) return;
    final source = widget.row;
    final repository = ref.read(subscriptionRepositoryProvider);
    final l = AppLocalizations.of(context);
    setState(() => busy = true);
    var interrupted = false;
    final lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state != AppLifecycleState.resumed) interrupted = true;
      },
    );
    Future<ProviderNotice?> load() async {
      final extra = await repository.providerExtras(source);
      final item = expected.expiry ? extra?.expiryBanner : extra?.notice;
      return item?.digest == expected.digest ? item : null;
    }

    try {
      final item = await load();
      if (!mounted || !active || interrupted) return;
      if (item == null) return changed();
      final url = item.url;
      final expiry = source.expiresAt?.toLocal();
      final date = expiry == null
          ? null
          : MaterialLocalizations.of(context).formatCompactDate(expiry);
      final external = await showDialog<bool>(
        context: context,
        builder: (ctx) => SurfaceAlert(
          title: Text(
            expected.expiry ? l.providerBannerExpiry : l.announcementTitle,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (expected.expiry && date != null && expiry != null)
                Text(
                  expiry.isAfter(DateTime.now())
                      ? l.expiryDate(date)
                      : l.expiredOn(date),
                  style: Theme.of(ctx).textTheme.titleSmall,
                ),
              if (item.text case final message?)
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  padding: const EdgeInsetsDirectional.only(start: 10),
                  decoration: BoxDecoration(
                    border: BorderDirectional(
                      start: BorderSide(
                        color: item.accent == null
                            ? Theme.of(ctx).colorScheme.secondary
                            : Color(0xff000000 | item.accent!),
                        width: 3,
                      ),
                    ),
                  ),
                  child: Text(
                    message,
                    key: const Key('provider-banner-message'),
                  ),
                ),
              if (url != null) ...[
                const Divider(),
                if (item.button case final label?) Text(label),
                Text(url.toString(), textDirection: TextDirection.ltr),
                const SizedBox(height: 8),
                Text(
                  l.providerBannerWarning,
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              key: const Key('provider-banner-close'),
              autofocus: true,
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(MaterialLocalizations.of(ctx).closeButtonLabel),
            ),
            if (url != null)
              FilledButton(
                key: const Key('provider-banner-open'),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l.providerBannerAction),
              ),
          ],
        ),
      );
      if (!active || interrupted || widget.row.id != source.id) return;
      if (!await repository.readNotice(source, expected)) return changed();
      if (external != true || url == null || !active || interrupted) return;
      final fresh = await load();
      if (!mounted || !active || interrupted || widget.row.id != source.id) {
        return;
      }
      if (fresh?.url != url) return changed();
      await widget.open(context, url);
    } on Object {
      changed();
    } finally {
      lifecycle.dispose();
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    if (!ProviderExtras.actions(row.routingHint).banner) {
      return const SizedBox.shrink();
    }
    final value = ref.watch(optionProvider(ProviderInbox.key(row.id))).value;
    final message = ProviderInbox.visible(
      value,
      nearExpiry:
          !row.neverExpires &&
          SubscriptionHeaders.showExpiry(row.expiresAt, DateTime.now()),
    );
    if (message == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: const Key('provider-banner'),
        onPressed: busy ? null : () => show(message),
        icon: Icon(
          message.unread
              ? Icons.mark_email_unread_outlined
              : Icons.drafts_outlined,
          size: 18,
        ),
        label: Text(
          message.unread
              ? l.providerBannerNew
              : message.expiry
              ? l.providerBannerExpiry
              : l.providerBannerOpen,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
