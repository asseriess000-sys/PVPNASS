import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/choose_server.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/latency_indicator.dart';
import 'package:pvpnass/features/home/node_details.dart';
import 'package:pvpnass/features/home/server_folders.dart';
import 'package:pvpnass/features/home/server_group_snapshot.dart';
import 'package:pvpnass/features/home/server_groups.dart';
import 'package:pvpnass/features/home/server_name.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

part 'inline_server.dart';

class ServerTile extends ConsumerWidget {
  const ServerTile({
    required this.row,
    required this.group,
    required this.selected,
    required this.active,
    required this.delay,
    required this.measure,
    this.testing = false,
    this.homeList = false,
    this.endOfSource = false,
    this.pickFavorites = false,
    this.onSelected,
    this.snapshot,
    super.key,
  });

  final ServerNodeRow row;
  final ServerGroup group;
  final ServerGroupSnapshot? snapshot;
  final bool selected;
  final bool active;
  final int? delay;
  final Future<int?> Function(ServerNodeRow)? measure;
  final bool testing;
  final bool homeList;
  final bool endOfSource;
  final bool pickFavorites;
  final VoidCallback? onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final db = ref.read(appDatabaseProvider);
    final paired = group.balancer != null;
    final balanced = group.balancedOnly || group.balancer?.id == row.id;
    Future<void> write(Future<void> Function() action) async {
      try {
        await action();
      } on Object {
        if (context.mounted) {
          notice(context, l.storageFailed, kind: NoticeKind.error);
        }
      }
    }

    Future<void> select(int id) => write(() async {
      if (pickFavorites) {
        await db.serverNodesDao.setFavorite(row.id, favorite: !row.isFavorite);
        return;
      }
      final shown = id == row.id
          ? row
          : group.variants.firstWhere((variant) => variant.id == id);
      await chooseServer(context, ref, shown, onSelected, snapshot: snapshot);
    });
    final signal = theme.brightness == Brightness.dark
        ? PvColors.signal
        : PvLightColors.signal;
    final compact =
        MediaQuery.sizeOf(context).width < 500 ||
        MediaQuery.textScalerOf(context).scale(14) > 18;
    final mobile = MediaQuery.sizeOf(context).width < 900;
    final liquid = ref.watch(auraProvider);
    final matte =
        !usesGlass(ref.watch(studioProvider)) ||
        ref.watch(glassQualityProvider) == GlassQuality.low;
    final aura = liquid && mobile;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
    final locked = active && selected;
    final phase = ref.watch(vpnEngineProvider).current.phase;
    final live = locked && phase == VpnPhase.connected;
    final (switching, queued) = ref.watch(
      switchTargetProvider.select((event) {
        final id = event.value;
        return (
          id != null && (locked || paired),
          id != null && (id == group.first.id || id == group.balancer?.id),
        );
      }),
    );
    final status = switch (phase) {
      VpnPhase.connecting when locked && switching => l.statusBusy,
      VpnPhase.disconnecting when locked && switching => l.statusStopping,
      _ when queued && !live => l.swapQueued,
      _ => null,
    };
    final badge =
        live &&
        MediaQuery.textScalerOf(context).scale(14) <= 18 &&
        MediaQuery.sizeOf(context).width >= 360;
    final style =
        homeOption(ref, ProbeSettings.display, row.subscriptionId) ?? 'time';
    final now = DateTime.now();
    final state = LatencySample(
      delay,
      row.lastDelayAt,
      testing: testing,
    ).status(now);
    final hasResult = !testing && state != LatencyStatus.empty;
    final reachable = state == LatencyStatus.reachable;
    final captionDelay =
        !badge && hasResult && compact && (!aura || largeText || pickFavorites);
    final secondary = group.balancer;
    final secondaryResult =
        secondary != null &&
        !balanced &&
        !testing &&
        (secondary.lastDelayMs != null || secondary.lastDelayAt != null);
    final caption = [
      ?status,
      if (balanced) l.balancedShort,
      if (testing)
        l.pingRunning
      else if (state == LatencyStatus.failed && style != 'check')
        l.probeFailed,
    ].join('  ·  ');
    Widget indicator({String? label, TextStyle? textStyle}) => LatencyIndicator(
      delay,
      lastDelayAt: row.lastDelayAt,
      estimated: isEstimatedSample(ref, row),
      subscriptionId: row.subscriptionId,
      preview: style,
      label: label,
      style: textStyle ?? theme.textTheme.bodySmall,
    );
    final tint = live ? signal : colors.secondary;
    Future<void> act(NodeAction action) async {
      if (action != NodeAction.ping) {
        await runNodeAction(context, ref, row, action);
        return;
      }
      if (measure == null || testing) return;
      await measure!(row);
    }

    Future<void> menu({bool overview = false}) => showNodeActions(
      context,
      row,
      active: locked,
      testing: testing,
      estimated: isEstimatedSample(ref, row),
      canPing: measure != null && !testing,
      overview: overview,
      onAction: act,
    );
    Widget swipe(bool ping) {
      final color = ping ? signal : colors.secondary;
      return Container(
        alignment: ping ? Alignment.centerLeft : Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          gradient: LinearGradient(
            begin: ping ? Alignment.centerLeft : Alignment.centerRight,
            end: ping ? Alignment.centerRight : Alignment.centerLeft,
            colors: [
              color.withValues(alpha: .32),
              color.withValues(alpha: .05),
            ],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              ping ? Icons.bolt_outlined : Icons.delete_outline,
              color: color,
            ),
            Text(
              ping ? l.quickPing : l.deleteAction,
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ],
        ),
      );
    }

    final density = ref.watch(optionProvider('ui.listDensity')).value;
    final variants = paired && !pickFavorites
        ? SurfaceMenuButton<int>(
            enabled: !active || phase == VpnPhase.connected || switching,
            onSelected: select,
            icon: !balanced
                ? const _JsonVariantIcon()
                : Icon(Icons.expand_more, semanticLabel: l.variantMenu),
            itemBuilder: (_) => [
              for (final option in group.variants)
                CheckedPopupMenuItem(
                  value: option.id,
                  checked: selected && option.id == row.id,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          [
                            if (option.id == group.first.id)
                              l.profileLink
                            else
                              l.balancedProfile,
                            if (option.lastDelayAt == null &&
                                option.lastDelayMs != null)
                              l.delayValue(option.lastDelayMs!),
                          ].join(' · '),
                        ),
                        if (option.lastDelayAt != null)
                          Builder(
                            builder: (context) {
                              final sample = LatencySample(
                                option.lastDelayMs,
                                option.lastDelayAt,
                                estimated: isEstimatedSample(ref, option),
                              );
                              return Text(
                                sample.describe(
                                  context,
                                  sample.status(DateTime.now()),
                                ),
                                style: theme.textTheme.bodySmall,
                              );
                            },
                          ),
                        Text(
                          profileFields(option)
                              .where((field) => field != 'JSON')
                              .join(' | '),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              if (group.sharesLink(
                ref.read(serverListProvider).value ?? const [],
              ))
                PopupMenuItem<int>(
                  enabled: false,
                  child: Text(
                    l.sharedProfileLink,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
          )
        : null;
    final padding = switch (density) {
      'compact' => 4.0,
      'medium' => 8.0,
      'large' => 23.0,
      _ => 11.0,
    };
    final radius = BorderRadius.circular(
      aura
          ? 23
          : mobile
          ? 13
          : 0,
    );
    Widget shell(Widget child) => liquid
        ? Frost(
            row: true,
            flat: true,
            highlight: selected,
            radius: aura ? 28 : 24,
            child: child,
          )
        : child;
    return Padding(
      padding: EdgeInsets.only(
        bottom: homeList
            ? 0
            : density == 'compact'
            ? 1
            : liquid
            ? (mobile ? 5 : 6)
            : mobile
            ? 8
            : 0,
      ),
      child: Dismissible(
        key: ValueKey(row.id),
        direction: pickFavorites
            ? DismissDirection.none
            : locked
            ? (measure == null
                  ? DismissDirection.none
                  : DismissDirection.startToEnd)
            : measure == null
            ? DismissDirection.endToStart
            : DismissDirection.horizontal,
        dismissThresholds: const {
          DismissDirection.startToEnd: .23,
          DismissDirection.endToStart: .27,
        },
        background: swipe(true),
        secondaryBackground: swipe(false),
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            unawaited(act(NodeAction.ping));
          } else {
            await act(NodeAction.remove);
          }
          return false;
        },
        child: homeList
            ? _HomeServer(
                row: row,
                end: endOfSource,
                density: density,
                selected: selected,
                live: live,
                tint: tint,
                status: status,
                balanced: balanced,
                onTap: () => select(row.id),
                onMenu: pickFavorites ? null : menu,
                trailing:
                    variants ??
                    IconButton(
                      key: ValueKey('profile-details-${row.id}'),
                      tooltip: pickFavorites
                          ? l.favoriteAction
                          : l.detailsAction,
                      onPressed: pickFavorites
                          ? () => select(row.id)
                          : () => menu(overview: true),
                      icon: Icon(
                        pickFavorites
                            ? (row.isFavorite
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded)
                            : Icons.more_vert_rounded,
                        size: 20,
                      ),
                    ),
                ping: TextButton(
                  key: ValueKey('ping-node-${row.id}'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size.square(48),
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    foregroundColor: colors.onSurfaceVariant,
                  ),
                  onPressed: testing || measure == null || pickFavorites
                      ? null
                      : () => act(NodeAction.ping),
                  child: testing
                      ? SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            semanticsLabel: l.pingRunning,
                          ),
                        )
                      : !hasResult
                      ? Icon(
                          Icons.bolt_outlined,
                          size: 18,
                          semanticLabel: l.pingNode(row.name),
                        )
                      : indicator(
                          label: l.pingNode(row.name),
                          textStyle: theme.textTheme.labelMedium?.copyWith(
                            letterSpacing: 0,
                            fontWeight: FontWeight.w600,
                            color: reachable && delay! < 150
                                ? signal
                                : reachable
                                ? colors.onSurface
                                : colors.onSurfaceVariant,
                          ),
                        ),
                ),
              )
            : shell(
                Material(
                  color: Colors.transparent,
                  child: Semantics(
                    selected: selected,
                    child: Ink(
                      decoration: liquid
                          ? BoxDecoration(borderRadius: radius)
                          : BoxDecoration(
                              borderRadius: radius,
                              color: matte
                                  ? Color.lerp(
                                      colors.surface,
                                      tint,
                                      selected ? .14 : .02,
                                    )
                                  : selected
                                  ? tint.withValues(alpha: .13)
                                  : mobile
                                  ? colors.onSurface.withValues(alpha: .055)
                                  : colors.surface.withValues(alpha: .38),
                              border: mobile
                                  ? Border.all(
                                      color: selected
                                          ? tint.withValues(alpha: .65)
                                          : colors.onSurface.withValues(
                                              alpha: .15,
                                            ),
                                    )
                                  : Border(
                                      top: BorderSide(
                                        color: colors.onSurface.withValues(
                                          alpha: .09,
                                        ),
                                      ),
                                    ),
                            ),
                      child: InkWell(
                        borderRadius: radius,
                        onLongPress: pickFavorites ? null : menu,
                        onSecondaryTap: pickFavorites ? null : menu,
                        onTap: () => select(row.id),
                        child: Container(
                          constraints: BoxConstraints(
                            minHeight: aura
                                ? switch (density) {
                                    'compact' => 48,
                                    'medium' => 56,
                                    'large' => 78,
                                    _ => 68,
                                  }
                                : 0,
                          ),
                          padding: EdgeInsetsDirectional.only(
                            start: aura && !pickFavorites ? 6 : 14,
                            end: 4,
                          ),
                          child: Row(
                            children: [
                              if (aura && !pickFavorites) ...[
                                IconButton(
                                  key: ValueKey('profile-details-${row.id}'),
                                  tooltip: l.detailsAction,
                                  onPressed: () => menu(overview: true),
                                  icon: _ProfileIcon(
                                    code: ServerName.singleFlag(row.name),
                                    compact: density == 'compact',
                                  ),
                                ),
                                const SizedBox(width: 4),
                              ] else if (ServerName.singleFlag(row.name)
                                  case final code?) ...[
                                if (liquid)
                                  ClipOval(
                                    child: SizedBox.square(
                                      dimension: density == 'large'
                                          ? 36
                                          : density == 'compact'
                                          ? 24
                                          : aura
                                          ? 32
                                          : 30,
                                      child: FittedBox(
                                        fit: BoxFit.cover,
                                        child: ServerFlag(code),
                                      ),
                                    ),
                                  )
                                else
                                  ServerFlag(code),
                                const SizedBox(width: 12),
                              ],
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: padding,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      DefaultTextStyle(
                                        style: theme.textTheme.titleMedium!
                                            .copyWith(
                                              fontWeight: FontWeight.w500,
                                              fontSize: density == 'large'
                                                  ? 17
                                                  : density == 'compact'
                                                  ? 13
                                                  : aura
                                                  ? 14
                                                  : 15,
                                              height: 1.35,
                                              letterSpacing: aura ? .62 : .15,
                                            ),
                                        child: ServerName(
                                          row.name,
                                          maxLines: largeText ? 3 : 2,
                                          separateFlag: true,
                                        ),
                                      ),
                                      if (NodeRows.description(
                                            row,
                                            metadata:
                                                theme.platform ==
                                                TargetPlatform.android,
                                          )
                                          case final description?)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 2,
                                          ),
                                          child: Text(
                                            description,
                                            maxLines: largeText ? 3 : 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color: theme
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                        ),
                                      const SizedBox(height: 2),
                                      ProfileLabels(row),
                                      if (caption.isNotEmpty ||
                                          captionDelay) ...[
                                        const SizedBox(height: 3),
                                        Wrap(
                                          spacing: 4,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            if (captionDelay &&
                                                style == 'time' &&
                                                reachable)
                                              Icon(
                                                Icons.signal_cellular_alt,
                                                size: 15,
                                                color: delay! < 150
                                                    ? signal
                                                    : colors.error,
                                              ),
                                            if (captionDelay) indicator(),
                                            if (caption.isNotEmpty)
                                              Text(
                                                caption,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      fontSize: mobile
                                                          ? 11
                                                          : 12,
                                                    ),
                                              ),
                                          ],
                                        ),
                                      ],
                                      if (secondaryResult) ...[
                                        const SizedBox(height: 3),
                                        Wrap(
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          spacing: 4,
                                          children: [
                                            Text(
                                              l.balancedProfile,
                                              style: theme.textTheme.bodySmall,
                                            ),
                                            LatencyIndicator(
                                              secondary.lastDelayMs,
                                              lastDelayAt:
                                                  secondary.lastDelayAt,
                                              estimated: isEstimatedSample(
                                                ref,
                                                secondary,
                                              ),
                                              subscriptionId:
                                                  secondary.subscriptionId,
                                              preview: style,
                                              style: theme.textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              if (aura &&
                                  !pickFavorites &&
                                  !testing &&
                                  (!badge || !hasResult))
                                SizedBox(
                                  width: largeText || delay == null ? 48 : 56,
                                  child: TextButton(
                                    key: ValueKey('ping-node-${row.id}'),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                      ),
                                      minimumSize: const Size.square(48),
                                      foregroundColor: colors.onSurfaceVariant,
                                    ),
                                    onPressed: measure == null
                                        ? null
                                        : () => act(NodeAction.ping),
                                    child: !hasResult || largeText
                                        ? Icon(
                                            Icons.replay_rounded,
                                            size: 17,
                                            semanticLabel: l.pingNode(row.name),
                                          )
                                        : indicator(
                                            label: l.pingNode(row.name),
                                            textStyle: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color:
                                                      reachable && delay! < 150
                                                      ? signal
                                                      : colors.error,
                                                ),
                                          ),
                                  ),
                                ),
                              if (badge && !testing && (!mobile || hasResult))
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: signal.withValues(alpha: .1),
                                    border: Border.all(
                                      color: signal.withValues(alpha: .35),
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (!hasResult ||
                                          style == 'time' && reachable) ...[
                                        Icon(
                                          Icons.graphic_eq_rounded,
                                          size: 16,
                                          color: signal,
                                        ),
                                        const SizedBox(width: 4),
                                      ],
                                      if (!mobile)
                                        Text(
                                          !hasResult
                                              ? l.statusOn
                                              : '${l.statusOn} · ', // i18n-ignore separator
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(color: signal),
                                        ),
                                      if (hasResult)
                                        indicator(
                                          textStyle: theme.textTheme.bodySmall
                                              ?.copyWith(color: signal),
                                        ),
                                    ],
                                  ),
                                )
                              else if (!aura && !compact && hasResult) ...[
                                if (style == 'time' && reachable) ...[
                                  Icon(
                                    Icons.signal_cellular_alt,
                                    size: 16,
                                    color: delay! < 150 ? signal : colors.error,
                                  ),
                                  const SizedBox(width: 5),
                                ],
                                indicator(),
                              ],
                              if (!aura &&
                                  !pickFavorites &&
                                  !paired &&
                                  !live &&
                                  !testing &&
                                  (!mobile ||
                                      MediaQuery.sizeOf(context).width >= 360))
                                IconButton(
                                  constraints: const BoxConstraints(
                                    minWidth: 40,
                                    minHeight: 44,
                                  ),
                                  icon: Icon(
                                    Icons.bolt_outlined,
                                    size: 19,
                                    semanticLabel: l.quickPing,
                                  ),
                                  onPressed: measure == null
                                      ? null
                                      : () => act(NodeAction.ping),
                                ),
                              ?variants,
                              if (!live || pickFavorites || aura)
                                IconButton(
                                  isSelected: row.isFavorite,
                                  icon: Icon(
                                    row.isFavorite
                                        ? (aura || pickFavorites
                                              ? Icons.favorite_rounded
                                              : Icons.star_rounded)
                                        : (aura || pickFavorites
                                              ? Icons.favorite_rounded
                                              : Icons.star_border_rounded),
                                    semanticLabel: l.favoriteAction,
                                    size: aura ? 19 : 22,
                                    color: row.isFavorite
                                        ? colors.secondary
                                        : aura
                                        ? colors.onSurfaceVariant.withValues(
                                            alpha: .30,
                                          )
                                        : colors.onSurfaceVariant,
                                  ),
                                  onPressed: pickFavorites
                                      ? () => select(row.id)
                                      : () => toggleFavorite(context, ref, row),
                                ),
                              if (!aura && !pickFavorites)
                                IconButton(
                                  key: ValueKey('profile-details-${row.id}'),
                                  icon: Icon(
                                    Icons.info_outline,
                                    size: 19,
                                    semanticLabel: l.detailsAction,
                                  ),
                                  onPressed: () => menu(overview: true),
                                ),
                              if (live &&
                                  !pickFavorites &&
                                  (!badge || mobile && !hasResult))
                                Padding(
                                  padding: const EdgeInsets.only(right: 12),
                                  child: Icon(
                                    Icons.circle,
                                    color: signal,
                                    size: 13,
                                    semanticLabel: l.statusOn,
                                  ),
                                )
                              else if (!compact && !liquid)
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 10,
                                  ),
                                  child: Icon(
                                    selected
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_off,
                                    color: selected
                                        ? colors.secondary
                                        : colors.onSurfaceVariant,
                                    size: 18,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

Color _jsonInk(bool dark) =>
    dark ? const Color(0xffffd653) : const Color(0xff825600);

// Подпись относится к варианту в меню, а не к выбранной ссылке.
class _ProfileIcon extends StatelessWidget {
  const _ProfileIcon({required this.code, required this.compact});
  final String? code;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final flag = code;
    final colors = Theme.of(context).colorScheme;
    if (flag == null) {
      return Icon(Icons.info_outline_rounded, color: colors.onSurfaceVariant);
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipOval(
          child: SizedBox.square(
            dimension: compact ? 24 : 32,
            child: FittedBox(fit: BoxFit.cover, child: ServerFlag(flag)),
          ),
        ),
        PositionedDirectional(
          bottom: -2,
          end: -2,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.info_rounded, color: colors.onSurface, size: 14),
          ),
        ),
      ],
    );
  }
}

class _JsonVariantIcon extends StatelessWidget {
  const _JsonVariantIcon();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);
    final color = _jsonInk(theme.brightness == Brightness.dark);
    return Semantics(
      label: '${l.variantMenu}, ${l.balancedProfile}', // i18n-ignore: обе подписи уже из ARB
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 32,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  l.balancedProfile.split('|').last.trim(),
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ),
            Icon(Icons.expand_more, size: 15, color: color),
          ],
        ),
      ),
    );
  }
}

class ProfileLabels extends StatelessWidget {
  const ProfileLabels(this.row, {super.key});
  final ServerNodeRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? const Color(0xff83afff) : const Color(0xff154aab);
    final muted = dark ? const Color(0xffa4a4b0) : const Color(0xff505164);
    Color ink(String label, int index) => switch (label) {
      'Hysteria2' => dark ? const Color(0xffed71ec) : const Color(0xff922092),
      'TLS' => dark ? const Color(0xff55df9b) : const Color(0xff006641),
      'JSON' => _jsonInk(dark),
      'REALITY' => blue,
      _ => index == 0 ? blue : muted,
    };
    final labels = profileFields(row);
    final style = theme.textTheme.bodySmall!.copyWith(
      fontSize: MediaQuery.sizeOf(context).width < 900 ? 11 : 12,
      height: 1.32,
      letterSpacing: 0,
      fontWeight: FontWeight.w500,
    );
    TextSpan line(int split) => TextSpan(
      style: style,
      children: [
        for (final (index, label) in labels.indexed) ...[
          if (index == split)
            const TextSpan(text: '\n')
          else if (index != 0)
            TextSpan(
              text: '\u202f|\u202f',
              style: TextStyle(color: muted),
            ),
          TextSpan(
            text: label,
            style: TextStyle(color: ink(label, index)),
          ),
        ],
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final full = line(-1);
        var split = false;
        if (labels.length > 2) {
          final measure = TextPainter(
            text: full,
            textDirection: TextDirection.ltr,
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          split = measure.width > constraints.maxWidth;
          measure.dispose();
        }
        return Text.rich(
          split ? line(2) : full,
          semanticsLabel: labels.join(' | '),
          style: style,
        );
      },
    );
  }
}

class ServerTabs extends ConsumerWidget {
  const ServerTabs({
    required this.index,
    required this.onChanged,
    required this.folders,
    required this.available,
    required this.onAdd,
    this.onEdit,
    super.key,
  });
  final int index;
  final List<String> folders;
  final Set<int> available;
  final ValueChanged<int> onChanged;
  final VoidCallback onAdd;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final l = AppLocalizations.of(context);
    final labels = [...folderLabels(l, ref.watch(auraProvider)), ...folders];
    final hidden = hiddenTabs(ref.watch(optionProvider('ui.hiddenTabs')).value);
    final tabs =
        orderedTabs(
              ref.watch(optionProvider('ui.tabOrder')).value,
              labels.length,
            )
            .where(
              (i) =>
                  (available.contains(i) || i >= customTabStart) &&
                  !hidden.contains(i),
            )
            .toList();
    final swipe =
        MediaQuery.sizeOf(context).width < 680 &&
        ref.watch(optionProvider('ui.swipeFolders')).value != 'off';
    return Row(
      children: [
        Expanded(
          child: Frost(
            row: true,
            radius: 20,
            padding: const EdgeInsets.fromLTRB(3, 0, 0, 0),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onHorizontalDragEnd: !swipe
                        ? null
                        : (event) {
                            final speed = event.primaryVelocity ?? 0;
                            if (speed.abs() < 60 || tabs.length < 2) return;
                            final at = tabs.indexOf(index);
                            onChanged(
                              tabs[(at + (speed < 0 ? 1 : -1)) % tabs.length],
                            );
                          },
                    child: TabEdge(
                      child: SingleChildScrollView(
                        padding: const EdgeInsetsDirectional.only(end: 19),
                        physics: swipe
                            ? const NeverScrollableScrollPhysics()
                            : null,
                        primary: false,
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final i in tabs)
                              _FolderTab(
                                key: ValueKey(i),
                                label: labels[i],
                                selected: i == index,
                                onTap: () => onChanged(i),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (tabs.length > 1)
                  SurfaceMenuButton<int>(
                    key: const Key('folder-menu'),
                    tooltip: l.folderMenu,
                    initialValue: index,
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Icons.chevron_right_rounded,
                      size: 19,
                      color: colors.onSurfaceVariant,
                    ),
                    onSelected: onChanged,
                    itemBuilder: (_) => [
                      for (final i in tabs)
                        CheckedPopupMenuItem(
                          value: i,
                          checked: i == index,
                          child: Text(labels[i]),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        if (onEdit != null)
          IconButton(
            onPressed: onEdit,
            icon: Icon(Icons.edit_outlined, semanticLabel: l.editFolder),
          ),
        const SizedBox(width: 8),
        IconButton.outlined(
          key: const Key('new-folder'),
          onPressed: onAdd,
          icon: Icon(Icons.add, semanticLabel: l.newFolder),
        ),
      ],
    );
  }
}

/// Показываем выбранную вкладку, не меняя порядок соседних папок.
class _FolderTab extends StatefulWidget {
  const _FolderTab({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  State<_FolderTab> createState() => _FolderTabState();
}

class _FolderTabState extends State<_FolderTab> {
  void reveal() {
    if (!widget.selected) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.selected) return;
      final render = context.findRenderObject();
      final scroll = Scrollable.maybeOf(context, axis: Axis.horizontal);
      if (render == null ||
          !render.attached ||
          scroll == null ||
          !scroll.position.hasContentDimensions) {
        return;
      }
      scroll.position.ensureVisible(
        render,
        alignment: .32,
        curve: Curves.easeOutCubic,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 225),
      );
    });
  }

  @override
  void initState() {
    super.initState();
    reveal();
  }

  @override
  void didUpdateWidget(_FolderTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.selected || oldWidget.label != widget.label) reveal();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selected = widget.selected;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 4),
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 190),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(
              minHeight: 42,
              minWidth: 62,
              maxWidth: 188,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(
              color: selected
                  ? colors.secondary.withValues(alpha: .115)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: selected
                    ? colors.secondary.withValues(alpha: .86)
                    : Colors.transparent,
              ),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  letterSpacing: .69,
                  fontWeight: FontWeight.w500,
                  color: selected ? colors.onSurface : colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
