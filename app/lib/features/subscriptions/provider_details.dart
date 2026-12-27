import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/routing_source.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/settings/selectors.dart';
import 'package:pvpnass/features/subscriptions/subscription_summary.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

/// Никакого чтения секретов при построении карточки, а тем более запросов
/// с адресом провайдера. Данные требуются только выбранному действию.
class ProviderDetails extends StatelessWidget {
  const ProviderDetails({
    required this.source,
    required this.repository,
    required this.run,
    this.open = openProviderLink,
    super.key,
  });

  final SubscriptionRow source;
  final SubscriptionRepository repository;
  final Future<void> Function(Future<void> Function())? run;
  final Future<void> Function(BuildContext, Uri) open;

  void _outdated(BuildContext context) {
    if (context.mounted) {
      notice(
        context,
        AppLocalizations.of(context).providerDetailsChanged,
        kind: NoticeKind.error,
      );
    }
  }

  Future<void> _routing(BuildContext context) async {
    final extra = await repository.providerExtras(source);
    if (!context.mounted) return;
    if (extra == null || extra.routes.isEmpty) return _outdated(context);
    final l = AppLocalizations.of(context);
    final routes = extra.routes;
    var selected = routes.first;
    if (routes.length > 1) {
      final index = await showDialog<int>(
        context: context,
        builder: (ctx) => SurfaceAlert(
          title: Text(l.providerDetailsRoutes),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.providerDetailsReview),
              const SizedBox(height: 8),
              for (var i = 0; i < routes.length; i++)
                ListTile(
                  key: Key('provider-rules-$i'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.providerDetailsProfile(i + 1)),
                  subtitle: switch (RoutingSource.parse(routes[i])) {
                    final remote? => Text(
                      remote.uri.host,
                      textDirection: TextDirection.ltr,
                    ),
                    null => null,
                  },
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.pop(ctx, i),
                ),
            ],
          ),
          actions: [_close(ctx)],
        ),
      );
      if (!context.mounted || index == null) return;
      selected = routes[index];
      final current = await repository.providerExtras(source);
      if (!context.mounted) return;
      if (current == null || !current.routes.contains(selected)) {
        return _outdated(context);
      }
    }
    await openRoutingImport(
      context,
      initial: selected,
      stillCurrent: () async =>
          (await repository.providerExtras(source))?.routes
              .contains(selected) ??
          false,
    );
  }

  Future<void> _info(BuildContext context) async {
    final extra = await repository.providerExtras(source);
    if (!context.mounted) return;
    if (extra == null || !extra.hasInfo) return _outdated(context);
    final l = AppLocalizations.of(context);
    final action = await showDialog<_Action>(
      context: context,
      builder: (ctx) => SurfaceAlert(
        title: Text(l.providerDetailsInfo),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (extra.description case final value?)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(value),
              ),
            if (extra.announcement case final url?)
              ListTile(
                key: const Key('provider-announcement'),
                title: Text(l.providerDetailsAnnouncement),
                subtitle: Text(url.host, textDirection: TextDirection.ltr),
                contentPadding: EdgeInsets.zero,
                trailing: const Icon(Icons.open_in_new_rounded, size: 20),
                onTap: () => Navigator.pop(ctx, _Action.announcement),
              ),
            if (extra.email case final email?)
              ListTile(
                key: const Key('provider-email'),
                title: Text(l.providerDetailsEmail),
                subtitle: Text(email, textDirection: TextDirection.ltr),
                contentPadding: EdgeInsets.zero,
                trailing: const Icon(Icons.mail_outline_rounded, size: 20),
                onTap: () => Navigator.pop(ctx, _Action.email),
              ),
            if (extra.email != null)
              Text(
                l.providerDetailsEmailHint,
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
          ],
        ),
        actions: [_close(ctx)],
      ),
    );
    if (!context.mounted || action == null) return;
    final current = await repository.providerExtras(source);
    if (!context.mounted) return;
    if (current == null ||
        current.email != extra.email ||
        current.announcement != extra.announcement) {
      return _outdated(context);
    }
    final uri = switch (action) {
      _Action.announcement => extra.announcement!,
      _Action.email => Uri(scheme: 'mailto', path: extra.email),
    };
    await open(context, uri);
  }

  static Widget _close(BuildContext context) => TextButton(
    onPressed: () => Navigator.pop(context),
    child: Text(MaterialLocalizations.of(context).closeButtonLabel),
  );

  @override
  Widget build(BuildContext context) {
    final actions = ProviderExtras.actions(source.routingHint);
    final l = AppLocalizations.of(context);
    final color = Theme.of(context).colorScheme.secondary;
    final execute = run;
    return Column(
      children: [
        if (actions.routing || actions.skipped)
          ListTile(
            key: const Key('provider-rules'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            leading: Icon(
              actions.routing
                  ? Icons.alt_route_rounded
                  : Icons.info_outline_rounded,
              size: 21,
              color: color,
            ),
            title: Text(l.providerDetailsRoutes),
            subtitle: Text(
              [
                if (actions.routing) l.providerDetailsReview,
                if (actions.skipped) l.providerDetailsSkipped,
              ].join('\n'),
            ),
            onTap: execute == null || !actions.routing
                ? null
                : () => execute(() => _routing(context)),
          ),
        if (actions.info)
          ListTile(
            key: const Key('provider-details'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            leading: Icon(Icons.article_outlined, size: 21, color: color),
            title: Text(l.providerDetailsInfo),
            trailing: const Icon(Icons.chevron_right_rounded, size: 20),
            onTap: execute == null ? null : () => execute(() => _info(context)),
          ),
      ],
    );
  }
}

enum _Action { announcement, email }
