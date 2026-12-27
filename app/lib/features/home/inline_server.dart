part of 'server_tile.dart';

/// Флаг и название составляют одну цель. Меню и замер получают свои
/// области касания. Выбор варианта и сам запуск остаются в ServerTile.
class _HomeServer extends ConsumerWidget {
  const _HomeServer({
    required this.row,
    required this.end,
    required this.density,
    required this.selected,
    required this.live,
    required this.tint,
    required this.status,
    required this.balanced,
    required this.onTap,
    required this.onMenu,
    required this.trailing,
    required this.ping,
  });

  final ServerNodeRow row;
  final bool end;
  final String? density;
  final bool selected;
  final bool live;
  final Color tint;
  final String? status;
  final bool balanced;
  final VoidCallback onTap;
  final VoidCallback? onMenu;
  final Widget trailing;
  final Widget ping;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final compact = density == 'compact';
    final large = density == 'large';
    final scale = MediaQuery.textScalerOf(context).scale(14);
    final matte =
        !usesGlass(ref.watch(studioProvider)) ||
        ref.watch(glassQualityProvider) == GlassQuality.low ||
        ref.watch(reduceTransparencyProvider);
    final base = Color.alphaBlend(
      c.onSurface.withValues(alpha: .025),
      c.surface,
    ).withValues(alpha: matte ? 1 : .86);
    final flag = ServerName.singleFlag(row.name);
    final description = NodeRows.description(row, metadata: true);
    final fields = profileFields(row);
    final json = fields.contains('JSON');
    final labels = [
      if (balanced) l.balancedShort,
      ...fields.where((s) => s != 'JSON'),
    ];
    final subStyle = theme.textTheme.bodySmall!.copyWith(
      letterSpacing: 0,
      height: 1.25,
      fontSize: compact ? 10.5 : 11.5,
      color: c.onSurfaceVariant,
    );
    final selectedColor = live ? tint : c.secondary;
    final radius = BorderRadius.vertical(bottom: Radius.circular(end ? 20 : 0));
    return Semantics(
      selected: selected,
      child: Material(
        color: selected
            ? Color.alphaBlend(selectedColor.withValues(alpha: .17), base)
            : base,
        borderRadius: radius,
        clipBehavior: end ? Clip.antiAlias : Clip.none,
        child: InkWell(
          onTap: onTap,
          onLongPress: onMenu,
          onSecondaryTap: onMenu,
          child: Container(
            constraints: BoxConstraints(
              minHeight: switch (density) {
                'compact' => 48,
                'large' => 76,
                'medium' => 54,
                _ => 58,
              },
            ),
            decoration: end
                ? null
                : BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: c.onSurface.withValues(alpha: .085),
                        width: .7,
                      ),
                    ),
                  ),
            padding: const EdgeInsetsDirectional.only(start: 12, end: 1),
            child: Row(
              children: [
                SizedBox(
                  width: 30,
                  height: 32,
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      if (flag != null)
                        ServerFlag(flag)
                      else
                        Icon(
                          Icons.public_rounded,
                          size: 22,
                          color: c.onSurfaceVariant,
                        ),
                      if (selected)
                        PositionedDirectional(
                          bottom: 0,
                          end: -4,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: c.surface,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.check_circle_rounded,
                              key: ValueKey('inline-selected-${row.id}'),
                              size: 17,
                              color: selectedColor,
                              semanticLabel: live ? l.statusOn : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: compact ? 4 : 7),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: DefaultTextStyle(
                                style: theme.textTheme.titleSmall!.copyWith(
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  fontSize: compact
                                      ? 13
                                      : large
                                      ? 17
                                      : 15,
                                  letterSpacing: 0,
                                  height: 1.25,
                                ),
                                child: ServerName(
                                  row.name,
                                  maxLines: scale > 18 ? 3 : 2,
                                  separateFlag: flag != null,
                                ),
                              ),
                            ),
                            if (row.isFavorite) ...[
                              const SizedBox(width: 5),
                              Icon(
                                Icons.favorite_rounded,
                                size: 13,
                                color: c.secondary,
                                semanticLabel: l.favoriteAction,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text.rich(
                          TextSpan(
                            children: [
                              if (json)
                                TextSpan(
                                  text: 'JSON',
                                  style: TextStyle(
                                    color: _jsonInk(
                                      theme.brightness == Brightness.dark,
                                    ),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              if (json && labels.isNotEmpty)
                                const TextSpan(text: '  ·  '),
                              TextSpan(text: labels.join(' · ')),
                            ],
                          ),
                          style: subStyle,
                          maxLines: scale > 18 || large ? 3 : 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (description != null)
                          Text(
                            description,
                            style: subStyle,
                            maxLines: large || scale > 18 ? 3 : 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (status != null)
                          Text(
                            status!,
                            style: subStyle.copyWith(color: c.secondary),
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  width: MediaQuery.sizeOf(context).width < 350 ? 49 : 62,
                  child: ping,
                ),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
