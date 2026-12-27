import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/subscriptions/subscription_summary.dart';
import 'package:pvpnass/features/subscriptions/subscriptions_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';

/// Постоянная часть заголовка закрывает строки, уходящие под неё.
/// Объявление живёт отдельно. Даже длинный текст не перекрывает список.
class InlineSource extends StatelessWidget {
  const InlineSource({
    required this.id,
    required this.source,
    required this.count,
    required this.expanded,
    required this.toggle,
    required this.refresh,
    required this.ping,
    required this.targets,
    required this.measuring,
    required this.refreshing,
    super.key,
  });

  final int id;
  final SubscriptionRow? source;
  final int count;
  final bool expanded;
  final VoidCallback? toggle;
  final VoidCallback? refresh;
  final VoidCallback? ping;
  final int targets;
  final bool measuring;
  final bool refreshing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final sub = source;
    final radius = BorderRadius.vertical(
      top: const Radius.circular(20),
      bottom: Radius.circular(expanded ? 0 : 20),
    );
    final local = sub == null;
    final name = sub?.name ?? l.manualGroup;
    final large = MediaQuery.textScalerOf(context).scale(14) > 18;
    Future<void> details() async {
      if (sub != null) {
        await showSubscriptionAction(
          context,
          [sub],
          removing: false,
          selected: sub.id,
        );
      }
    }

    return Material(
      color: Color.alphaBlend(c.secondary.withValues(alpha: .095), c.surface),
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              button: toggle != null,
              expanded: toggle == null ? null : expanded,
              child: InkWell(
                key: ValueKey('inline-source-$id'),
                onTap: toggle,
                onLongPress: local ? null : details,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 50),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(10, 5, 0, 5),
                    child: Row(
                      children: [
                        if (toggle != null) ...[
                          Icon(
                            expanded
                                ? Icons.expand_more_rounded
                                : Icons.chevron_right_rounded,
                            size: 21,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            name,
                            maxLines: large ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                        if (!large &&
                            MediaQuery.sizeOf(context).width >= 350) ...[
                          const SizedBox(width: 8),
                          DecoratedBox(
                            decoration: ShapeDecoration(
                              color: c.onSurface.withValues(alpha: .09),
                              shape: const StadiumBorder(),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              child: Text(
                                MaterialLocalizations.of(context)
                                    .formatDecimal(count),
                                semanticsLabel: l.rowCount(count),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (sub != null)
            IconButton(
              key: ValueKey('inline-refresh-$id'),
              onPressed: refresh,
              tooltip: l.refreshNamed(name),
              icon: refreshing
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded, size: 21),
            ),
          IconButton(
            key: ValueKey('inline-ping-$id'),
            onPressed: ping,
            tooltip: measuring ? l.pingStop : l.pingScope(targets),
            icon: Icon(
              measuring ? Icons.stop_circle_outlined : Icons.bolt_rounded,
              size: 22,
            ),
          ),
          if (sub != null)
            IconButton(
              key: ValueKey('inline-details-$id'),
              tooltip: l.subDetails,
              onPressed: details,
              icon: const Icon(Icons.more_horiz_rounded, size: 21),
            ),
        ],
      ),
    );
  }
}

class InlineSourceInfo extends ConsumerStatefulWidget {
  const InlineSourceInfo(this.sub, {super.key});
  final SubscriptionRow sub;
  @override
  ConsumerState<InlineSourceInfo> createState() => _InlineSourceInfoState();
}

class _InlineSourceInfoState extends ConsumerState<InlineSourceInfo> {
  bool _full = false;
  @override
  Widget build(BuildContext context) {
    final sub = widget.sub;
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final studio = ref.watch(studioProvider);
    if (studio['subscription'] == 'off') return const SizedBox.shrink();
    final keep = homeOption(ref, 'ui.keepExpanded', sub.id) == 'on';
    final traffic = studio['traffic'] != 'off';
    final usage = TrafficUsage.of(context, sub);
    final date = sub.expiresAt?.toLocal();
    final expired = date?.isBefore(DateTime.now()) ?? false;
    final message = sub.announce?.trim() ?? '';
    final mat = MaterialLocalizations.of(context);
    final style = theme.textTheme.bodySmall!.copyWith(
      letterSpacing: 0,
      height: 1.3,
      color: c.onSurfaceVariant,
    );
    final showUsage = traffic && usage.label != null;
    final showDate = sub.neverExpires || date != null;
    final warning = style.copyWith(color: c.error, fontWeight: FontWeight.w600);
    return Material(
      color: Color.alphaBlend(c.secondary.withValues(alpha: .055), c.surface),
      child: DefaultTextStyle(
        style: style,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showUsage || showDate)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 10,
                    runSpacing: 5,
                    children: [
                      if (showUsage)
                        InkWell(
                          onTap: () => usage.show(context),
                          child: Text(
                            usage.label!,
                            semanticsLabel: usage.spokenLabel,
                            style: usage.full ? warning : style,
                          ),
                        ),
                      if (showDate)
                        Text(
                          sub.neverExpires
                              ? l.neverExpires
                              : expired
                              ? l.expiredOn(mat.formatCompactDate(date!))
                              : l.expiryDate(mat.formatCompactDate(date!)),
                          style: expired ? warning : style,
                        ),
                    ],
                  ),
                ),
              if (traffic && sub.refillAt != null)
                Text(
                  l.trafficReset(
                    mat.formatCompactDate(sub.refillAt!.toLocal()),
                  ),
                ),
              if (usage.full) Text(l.trafficExhausted, style: warning),
              if (sub.lastError != null) Text(l.refreshWarning, style: warning),
              ProviderBannerTile(sub),
              if (message.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3, bottom: 8),
                  child: LayoutBuilder(
                    builder: (ctx, box) {
                      if (keep) return Text(message);
                      final probe = TextPainter(
                        text: TextSpan(text: message, style: style),
                        textDirection: Directionality.of(ctx),
                        textScaler: MediaQuery.textScalerOf(ctx),
                        maxLines: 1,
                      )..layout(maxWidth: box.maxWidth);
                      final longer = probe.didExceedMaxLines;
                      probe.dispose();
                      if (!longer) return Text(message);
                      return Semantics(
                        button: true,
                        expanded: _full,
                        label: _full ? l.foldAnnouncement : l.showAnnouncement,
                        child: InkWell(
                          onTap: () => setState(() => _full = !_full),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  message,
                                  maxLines: _full ? null : 1,
                                  overflow: _full
                                      ? null
                                      : TextOverflow.ellipsis,
                                ),
                              ),
                              Icon(
                                _full
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              if (showUsage && usage.ratio != null)
                LinearProgressIndicator(
                  value: usage.ratio,
                  minHeight: 2,
                  borderRadius: BorderRadius.circular(4),
                  color: usage.full ? c.error : c.secondary,
                  backgroundColor: c.onSurface.withValues(alpha: .08),
                  semanticsLabel: l.trafficCaption,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
