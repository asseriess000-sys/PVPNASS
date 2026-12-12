import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/node_details.dart';
import 'package:pvpnass/features/home/server_groups.dart';
import 'package:pvpnass/features/home/server_name.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';

class ServerTile extends ConsumerWidget {
  const ServerTile({
    required this.row,
    required this.group,
    required this.selected,
    required this.active,
    required this.delay,
    required this.measure,
    this.testing = false,
    super.key,
  });

  final ServerNodeRow row;
  final ServerGroup group;
  final bool selected;
  final bool active;
  final int? delay;
  final Future<int?> Function(ServerNodeRow)? measure;
  final bool testing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final db = ref.read(appDatabaseProvider);
    final paired = group.balancer != null;
    final balanced = group.balancer?.id == row.id;
    Future<void> write(Future<void> Function() action) async {
      try {
        await action();
      } on Object {
        if (context.mounted) {
          notice(context, l.storageFailed, kind: NoticeKind.error);
        }
      }
    }

    Future<void> select(int id) => write(
      () => db.settingsDao.put(
        SubscriptionRepository.selectedNodeKey,
        id.toString(),
      ),
    );
    final signal = theme.brightness == Brightness.dark
        ? PvColors.signal
        : PvLightColors.signal;
    final compact =
        MediaQuery.sizeOf(context).width < 500 ||
        MediaQuery.textScalerOf(context).scale(14) > 18;
    final caption = [
      if (balanced)
        l.balancedProfile
      else ...[
        row.protocol.toUpperCase(),
        if (row.protocol != row.network) ?row.network,
        if (row.rawSource.trimLeft().startsWith('{')) 'JSON',
      ],
      if (testing)
        l.pingRunning
      else if (compact && delay != null)
        l.delayValue(delay!)
      else if (delay == null && row.lastDelayAt != null)
        l.probeFailed,
      if (!testing && !balanced && group.balancer?.lastDelayMs != null)
        '${l.balancedProfile} · ${l.delayValue(group.balancer!.lastDelayMs!)}',
    ].join('  ·  ');
    return Semantics(
      selected: selected,
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? colors.primary.withValues(alpha: .12) : null,
          border: Border(
            top: BorderSide(
              color: colors.outlineVariant.withValues(alpha: .62),
            ),
            left: BorderSide(
              width: 3,
              color: selected ? colors.primary : Colors.transparent,
            ),
          ),
        ),
        child: InkWell(
          onTap: active
              ? (selected ? null : () => notice(context, l.selectWhenIdle))
              : () => select(row.id),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 14, end: 4),
            child: Row(
              children: [
                if (ServerName.singleFlag(row.name) case final code?) ...[
                  ServerFlag(code),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DefaultTextStyle(
                          style: theme.textTheme.titleMedium!.copyWith(
                            fontWeight: FontWeight.w500,
                            fontSize: 15,
                            height: 1.35,
                            letterSpacing: 0,
                          ),
                          child: ServerName(
                            row.name,
                            maxLines: 2,
                            separateFlag: true,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            if (!testing && compact && delay != null) ...[
                              Icon(
                                Icons.signal_cellular_alt,
                                size: 15,
                                color: delay! < 150 ? signal : colors.error,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Flexible(
                              child: Text(
                                caption,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (!testing && !compact && delay != null) ...[
                  Icon(
                    Icons.signal_cellular_alt,
                    size: 16,
                    color: delay! < 150 ? signal : colors.error,
                  ),
                  const SizedBox(width: 5),
                  Text(l.delayValue(delay!), style: theme.textTheme.bodySmall),
                ],
                if (paired)
                  PopupMenuButton<int>(
                    enabled: !active,
                    onSelected: select,
                    icon: Icon(Icons.expand_more, semanticLabel: l.variantMenu),
                    itemBuilder: (_) => [
                      for (final option in group.variants)
                        CheckedPopupMenuItem(
                          value: option.id,
                          checked: selected && option.id == row.id,
                          child: Text(
                            [
                              if (option.id == group.first.id)
                                l.profileLink
                              else
                                l.balancedProfile,
                              if (option.lastDelayMs case final ms?)
                                l.delayValue(ms)
                              else if (option.lastDelayAt != null)
                                l.probeFailed,
                            ].join(' · '),
                          ),
                        ),
                    ],
                  ),
                IconButton(
                  icon: Icon(
                    row.isFavorite
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    semanticLabel: l.favoriteAction,
                    color: row.isFavorite
                        ? colors.secondary
                        : colors.onSurfaceVariant,
                  ),
                  onPressed: () => write(
                    () => db.serverNodesDao.setFavorite(
                      row.id,
                      favorite: !row.isFavorite,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.info_outline,
                    size: 19,
                    semanticLabel: l.detailsAction,
                  ),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => NodeDetails(
                      row,
                      active: active && selected,
                      onTest: measure == null ? null : () => measure!(row),
                    ),
                  ),
                ),
                if (!compact)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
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
    );
  }
}

class ServerTabs extends StatelessWidget {
  const ServerTabs({required this.index, required this.onChanged, super.key});
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final labels = [l.allGroups, l.favoritesTab, l.recommendedTab];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(PvRadii.sm),
        color: theme.scaffoldBackgroundColor.withValues(alpha: .45),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          for (final (i, label) in labels.indexed)
            Expanded(
              flex: [20, 34, 46][i],
              child: Semantics(
                selected: i == index,
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(5),
                  onTap: () => onChanged(i),
                  child: Container(
                    alignment: Alignment.center,
                    constraints: const BoxConstraints(minHeight: 32),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                      color: index == i
                          ? colors.secondary.withValues(alpha: .16)
                          : null,
                    ),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        fontWeight: index == i
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: index == i
                            ? colors.onSurface
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
