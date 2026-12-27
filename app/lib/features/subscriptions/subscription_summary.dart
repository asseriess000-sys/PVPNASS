import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart'
    show appDatabaseProvider, subscriptionRepositoryProvider;
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/subscription/update_schedule.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';
import 'package:url_launcher/url_launcher.dart';

part 'provider_banner.dart';

Uri? providerLink(String? raw) {
  final uri = Uri.tryParse(raw ?? '');
  return uri != null &&
          {'https', 'http'}.contains(uri.scheme) &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty
      ? uri
      : null;
}

Future<void> openProviderLink(BuildContext context, Uri uri) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } on Object {
    // Ошибка браузера не должна выглядеть как сбой сохранения подписки.
  }
  if (context.mounted) {
    notice(
      context,
      AppLocalizations.of(context).linkFailed,
      kind: NoticeKind.error,
    );
  }
}

/// Контакт приходит из подписки и может измениться при фоновом обновлении.
/// В подтверждении видны протокол, домен и порт, без параметров кабинета.
Future<void> confirmProviderLink(
  BuildContext context,
  SubscriptionRow source,
  Uri uri, {
  bool account = false,
  Future<void> Function(BuildContext, Uri) open = openProviderLink,
}) async {
  if (Theme.of(context).platform != TargetPlatform.android) {
    await open(context, uri);
    return;
  }
  final l = AppLocalizations.of(context);
  final database = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(appDatabaseProvider);
  bool active() =>
      context.mounted &&
      ModalRoute.of(context)?.isCurrent == true &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  final original = account ? source.webPageUrl : source.supportUrl;
  if (providerLink(original) != uri || !active()) return;
  var interrupted = false;
  final lifecycle = AppLifecycleListener(
    onStateChange: (state) {
      if (state != AppLifecycleState.resumed) interrupted = true;
    },
  );
  try {
    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => SurfaceAlert(
        title: Text(account ? l.accountLink : l.supportAction),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(uri.origin, textDirection: TextDirection.ltr),
            const SizedBox(height: 12),
            Text(l.providerBannerWarning),
            if (uri.scheme == 'http') ...[
              const SizedBox(height: 8),
              Text(
                l.providerHttpWarning,
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            key: const Key('provider-link-cancel'),
            autofocus: true,
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('provider-link-open'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.providerBannerAction),
          ),
        ],
      ),
    );
    if (approved != true || !active() || interrupted) return;
    SubscriptionRow? current;
    try {
      current = await database.subscriptionsDao.byId(source.id);
    } on Object {
      // При недоступной базе нельзя проверить, что контакт ещё актуален.
    }
    if (!context.mounted || !active() || interrupted) return;
    if (current != source) {
      notice(context, l.providerDetailsChanged, kind: NoticeKind.error);
      return;
    }
    await open(context, uri);
  } finally {
    lifecycle.dispose();
  }
}

class SubscriptionSummary extends ConsumerWidget {
  const SubscriptionSummary(
    this.row, {
    this.home = false,
    this.count,
    this.actions,
    super.key,
  });
  final SubscriptionRow row;
  final bool home;
  final int? count;
  final Widget? actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);
    final mat = MaterialLocalizations.of(context);
    final style = theme.textTheme.bodySmall;
    final interval = homeOption(ref, 'subs.interval', row.id);
    final detached =
        ref.watch(optionProvider(ProviderOptions.detachedKey(row.id))).value ==
        'on';
    final expanded = home && homeOption(ref, 'ui.keepExpanded', row.id) == 'on';
    final period = UpdateSchedule.intervalFor(
      row,
      userOverride: ProviderOptions.interval(interval),
    );
    final updated = row.lastUpdatedAt?.toLocal();
    final expiry = row.expiresAt?.toLocal();
    final now = DateTime.now();
    final expired = expiry?.isBefore(now) ?? false;
    final message = row.announce?.trim() ?? '';
    final announce =
        message.isEmpty &&
            !ProviderExtras.actions(row.routingHint).banner &&
            !row.neverExpires &&
            SubscriptionHeaders.showExpiry(expiry, now)
        ? ref
                  .watch(optionProvider(SubscriptionHeaders.expiryKey(row.id)))
                  .value ??
              ''
        : message;
    final usage = TrafficUsage.of(context, row);
    final support = providerLink(row.supportUrl);
    final schedule = interval == 'off'
        ? l.refreshOff
        : period.inMinutes == 30
        ? l.providerOptionsHalfSchedule
        : l.autoInterval(period.inHours);
    if (!home) {
      final route = ref.watch(
        subscriptionChoicesProvider(row.id)
            .select((map) => map[ProviderOptions.profile]),
      );
      final paused = homeOption(ref, 'vpn.customRouting', row.id) == 'off';
      final c = theme.colorScheme;
      final accent = c.secondary;
      final tint = usage.full ? c.error : accent;
      final ratio = usage.ratio;
      final stroke = c.onSurface.withValues(alpha: .11);
      final updatedLabel = updated == null
          ? null
          : [
              mat.formatCompactDate(updated),
              mat.formatTimeOfDay(
                TimeOfDay.fromDateTime(updated),
                alwaysUse24HourFormat: true,
              ),
            ].join('  ');
      Widget detail(IconData icon, String text, {bool warning = false}) {
        final tone = warning ? c.error : c.onSurfaceVariant;
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            children: [
              Icon(icon, color: warning ? c.error : accent, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tone,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: accent.withValues(alpha: .24)),
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.withValues(alpha: .14),
                  accent.withValues(alpha: .04),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Icons.link_rounded, size: 24, color: accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                              letterSpacing: -.3,
                            ),
                          ),
                          if (count case final n?)
                            Text(
                              l.rowCount(n),
                              style: style?.copyWith(color: c.onSurfaceVariant),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (usage.label case final label?) ...[
                  Divider(height: 25, color: stroke),
                  InkWell(
                    onTap: () => usage.show(context),
                    borderRadius: BorderRadius.circular(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(l.trafficCaption, style: style),
                            ),
                            if (ratio != null)
                              Text(
                                usage.percentage(context)!,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: tint,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            const SizedBox(width: 7),
                            Icon(
                              Icons.info_outline_rounded,
                              semanticLabel: l.usageDetails,
                              size: 17,
                              color: c.onSurfaceVariant,
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          label,
                          semanticsLabel: usage.spokenLabel,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                            fontWeight: FontWeight.w600,
                            fontSize: 17,
                          ),
                        ),
                        if (ratio != null) ...[
                          const SizedBox(height: 10),
                          LinearProgressIndicator(
                            key: const Key('subscription-usage'),
                            value: ratio,
                            color: tint,
                            backgroundColor: c.onSurface.withValues(alpha: .10),
                            borderRadius: BorderRadius.circular(6),
                            minHeight: 6,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (usage.full)
                  detail(
                    Icons.warning_amber_rounded,
                    l.trafficExhausted,
                    warning: true,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          if (row.neverExpires)
            detail(Icons.event_available_outlined, l.neverExpires)
          else if (expiry != null)
            detail(
              Icons.event_outlined,
              expired
                  ? l.expiredOn(mat.formatCompactDate(expiry))
                  : l.expiryDate(mat.formatCompactDate(expiry)),
              warning: expired,
            ),
          if (row.refillAt case final refill?)
            detail(
              Icons.data_usage_outlined,
              l.trafficReset(mat.formatCompactDate(refill.toLocal())),
            ),
          if (updatedLabel != null)
            detail(Icons.history_rounded, l.updatedDate(updatedLabel)),
          Semantics(
            hint: l.refreshHint,
            child: detail(Icons.autorenew_rounded, schedule),
          ),
          if (detached)
            detail(
              Icons.warning_amber_rounded,
              l.providerOptionsProfileDetached,
              warning: true,
            )
          else if (route != null)
            detail(
              Icons.alt_route_rounded,
              paused
                  ? l.providerOptionsProfilePaused(route)
                  : l.providerOptionsProfileBound(route),
            ),
          ProviderBannerTile(row),
          if (announce.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    width: 2,
                    color: accent.withValues(alpha: .62),
                  ),
                ),
              ),
              padding: const EdgeInsets.only(left: 12, top: 2, bottom: 2),
              child: SelectableText(
                announce,
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
              ),
            ),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          row.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 10,
                    runSpacing: 3,
                    children: [
                      if (updated != null)
                        Text(
                          [
                            mat.formatCompactDate(updated),
                            mat.formatTimeOfDay(
                              TimeOfDay.fromDateTime(updated),
                              alwaysUse24HourFormat: true,
                            ),
                          ].join('  '),
                          style: style,
                        ),
                      if (updated == null)
                        Semantics(
                          hint: l.refreshHint,
                          child: Text(schedule, style: style),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            ?actions,
          ],
        ),
        if (detached)
          Text(
            l.providerOptionsProfileDetached,
            style: style?.copyWith(color: theme.colorScheme.error),
          ),
        if (row.lastError != null)
          Text(
            l.refreshWarning,
            style: style?.copyWith(color: theme.colorScheme.error),
          ),

        if (usage.label != null || support != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                if (usage.label != null) ...[
                  IconButton(
                    onPressed: () => usage.show(context),
                    icon: Icon(
                      Icons.info_outline_rounded,
                      semanticLabel: l.usageDetails,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  Expanded(child: _TrafficMeter(usage)),
                ] else
                  const Spacer(),
                if (support != null)
                  IconButton(
                    onPressed: () => confirmProviderLink(context, row, support),
                    icon: Icon(
                      {'t.me', 'telegram.me'}.contains(support.host)
                          ? Icons.send_rounded
                          : Icons.support_agent_rounded,
                      semanticLabel: l.supportAction,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
              ],
            ),
          ),
        if (usage.full)
          Text(
            l.trafficExhausted,
            style: style?.copyWith(color: theme.colorScheme.error),
          ),

        if (row.neverExpires || expiry != null || row.refillAt != null) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              if (row.neverExpires)
                Text(l.neverExpires, style: style)
              else if (expiry != null)
                Text(
                  expired
                      ? l.expiredOn(mat.formatCompactDate(expiry))
                      : l.expiryDate(mat.formatCompactDate(expiry)),
                  style: expired
                      ? style?.copyWith(color: theme.colorScheme.error)
                      : style,
                ),
              if (row.refillAt case final refill?)
                Text(
                  l.trafficReset(mat.formatCompactDate(refill.toLocal())),
                  style: style,
                ),
            ],
          ),
        ],
        ProviderBannerTile(row),
        if (announce.isNotEmpty) ...[
          const Divider(height: 16),
          Center(
            child: expanded
                ? Text(announce, textAlign: TextAlign.center)
                : _Announcement(key: ValueKey(row.id), text: announce),
          ),
        ],
      ],
    );
  }
}

class _Announcement extends StatefulWidget {
  const _Announcement({required this.text, super.key});
  final String text;
  @override
  State<_Announcement> createState() => _AnnouncementState();
}

class _AnnouncementState extends State<_Announcement> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) {
    final text = widget.text;
    final style = Theme.of(context).textTheme.bodySmall;
    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 2,
        )..layout(maxWidth: box.maxWidth);
        final clipped = painter.didExceedMaxLines;
        painter.dispose();
        if (!clipped) {
          return Text(text, style: style, textAlign: TextAlign.center);
        }
        return Semantics(
          button: true,
          expanded: expanded,
          label: AppLocalizations.of(context).announcementTitle,
          child: InkWell(
            onTap: () => setState(() => expanded = !expanded),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text,
                    style: style,
                    maxLines: expanded ? null : 2,
                    overflow: expanded ? null : TextOverflow.ellipsis,
                  ),
                ),
                Icon(expanded ? Icons.expand_less : Icons.expand_more),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Одна и та же последняя сводка провайдера для окна и трея.
/// Отсутствие счётчика не означает нулевой расход.
class TrafficUsage {
  const TrafficUsage(
    this.label,
    this.ratio,
    this.download,
    this.upload,
    this.remaining,
    this.spokenLabel,
  );
  factory TrafficUsage.of(BuildContext context, SubscriptionRow row) {
    final l = AppLocalizations.of(context);
    final units = l.trafficUnits.split(' ');
    final format = NumberFormat(
      '0.##',
      Localizations.localeOf(context).toLanguageTag(),
    );
    String size(int bytes) {
      var n = bytes.toDouble();
      var i = 0;
      while (n >= 1024 && i < units.length - 1) {
        n /= 1024;
        i++;
      }
      return '${format.format(n)} ${units[i]}';
    }

    final known = row.downloadBytes != null || row.uploadBytes != null;
    final used = (row.downloadBytes ?? 0) + (row.uploadBytes ?? 0);
    final total = row.totalBytes;
    final limited = total != null && total > 0;
    final ratio = limited && known ? (used / total).clamp(0.0, 1.0) : null;
    final label = known
        ? (total == null
              ? l.trafficSpent(size(used))
              : [size(used), if (limited) size(total) else '∞'].join(' / '))
        : limited
        ? l.trafficLimit(size(total))
        : total == 0
        ? l.unlimitedData
        : null;
    return TrafficUsage(
      label,
      ratio,
      row.downloadBytes == null ? null : size(row.downloadBytes!),
      row.uploadBytes == null ? null : size(row.uploadBytes!),
      limited && known ? size(used >= total ? 0 : total - used) : null,
      known && total != null
          ? l.trafficMeter(size(used), limited ? size(total) : l.unlimitedData)
          : null,
    );
  }
  final String? label;
  final String? download;
  final String? upload;
  final String? remaining;
  final String? spokenLabel;
  final double? ratio;
  bool get full => ratio == 1;
  String? percentage(BuildContext context) {
    final value = ratio;
    if (value == null) return null;
    // Округление вниз не должно превращать 29/100 в 28 процентов.
    return NumberFormat.percentPattern(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(full ? 1 : (value * 100 + 1e-10).floor().clamp(0, 99) / 100);
  }

  Future<void> show(BuildContext context) => showDialog<void>(
    context: context,
    builder: (ctx) {
      final l = AppLocalizations.of(ctx);
      return SurfaceAlert(
        title: Text(l.usageDetails),
        content: SizedBox(
          width: 340,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.trafficSource),
              const SizedBox(height: 12),
              for (final (icon, title, value) in [
                (Icons.data_usage_rounded, l.usageDetails, label),
                (Icons.south_rounded, l.downloadLabel, download),
                (Icons.north_rounded, l.uploadLabel, upload),
                (Icons.hourglass_bottom_rounded, l.remainingLabel, remaining),
              ])
                if (value != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(icon),
                    title: Text(title),
                    subtitle: Text(value),
                  ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(ctx).closeButtonLabel),
          ),
        ],
      );
    },
  );
}

class _TrafficMeter extends StatelessWidget {
  const _TrafficMeter(this.usage);
  final TrafficUsage usage;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tint = usage.full ? colors.error : colors.secondary;
    final ratio = usage.ratio;
    final percentage = usage.percentage(context);
    final radius = BorderRadius.circular(PvRadii.md);

    return Semantics(
      hint: AppLocalizations.of(context).trafficSource,
      child: Container(
        key: const Key('traffic-meter'),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: radius,
          border: Border.all(color: usage.full ? tint : colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (ratio != null)
              Positioned.fill(
                child: FractionallySizedBox(
                  widthFactor: ratio,
                  alignment: AlignmentDirectional.centerStart,
                  child: ColoredBox(color: tint.withValues(alpha: .14)),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    usage.label!,
                    semanticsLabel: usage.spokenLabel,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (percentage != null)
                    Text(
                      percentage,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: tint,
                      ),
                    ),
                ],
              ),
            ),
            if (ratio != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 4,
                child: FractionallySizedBox(
                  key: const Key('traffic-fill'),
                  widthFactor: ratio,
                  alignment: AlignmentDirectional.centerStart,
                  child: ColoredBox(color: tint),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
