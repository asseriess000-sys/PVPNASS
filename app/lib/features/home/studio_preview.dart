import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_actions.dart';
import 'package:pvpnass/features/home/latency_indicator.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/seasonal/season_preferences.dart';
import 'package:pvpnass/ui/seasonal/seasonal_sky.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';

/// Независимый пример. Здесь нет идентификаторов узлов или действий VPN.
/// Изменить можно только состояние кнопки в черновике.
class StudioHomePreview extends ConsumerStatefulWidget {
  const StudioHomePreview({
    required this.style,
    required this.phase,
    required this.change,
    required this.animated,
    super.key,
  });
  final Map<String, String> style;
  final String phase;
  final ValueChanged<String> change;
  final bool animated;
  @override
  ConsumerState<StudioHomePreview> createState() => _StudioHomePreviewState();
}

class _StudioHomePreviewState extends ConsumerState<StudioHomePreview> {
  late String phase = widget.phase;
  void _advance() {
    setState(
      () => phase = switch (phase) {
        'off' => 'busy',
        'busy' => 'on',
        _ => 'off',
      },
    );
    widget.change(phase);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final style = widget.style;
    final colors = theme.colorScheme;
    final look = ref.watch(seasonalLookProvider);
    final panels = style['layout'] == 'panels';
    final stage = switch (phase) {
      'on' => VpnPhase.connected,
      'busy' => VpnPhase.connecting,
      _ => VpnPhase.disconnected,
    };
    final on = phase == 'on';
    final message = switch (phase) {
      'on' => l.statusOn,
      'busy' => l.statusBusy,
      _ => l.statusOff,
    };
    final compact = ref.watch(optionProvider('ui.compactPower')).value == 'on';
    final rates =
        on && ref.watch(optionProvider('ui.showSpeed')).value != 'off';
    final statusColor = on
        ? studioColor(
            style,
            'statusColor',
            studioColor(style, 'onColor', colors.secondary),
          )
        : colors.onSurfaceVariant;
    final timer = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        on ? '00:12:34' : '00:00:00',
        style: clockStyle(
          style,
          theme.textTheme.headlineMedium!,
          compact ? 22 : 32,
        ),
      ),
    );
    final status = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!panels && !compact) ...[
          Icon(
            on ? Icons.check_circle : Icons.info,
            size: 16,
            color: on ? statusColor : const Color(0xfffedd55),
          ),
          const SizedBox(width: 7),
        ],
        Flexible(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: panels
                ? theme.textTheme.titleMedium
                : theme.textTheme.bodySmall?.copyWith(color: statusColor),
          ),
        ),
      ],
    );
    final button = SeasonPower(
      style: style,
      phase: stage,
      child: SizedBox.square(
        dimension: (compact ? 76 : 158) * buttonSize(style),
        child: FittedBox(
          child: PowerEffect(
            key: const Key('studio-demo-power'),
            phase: stage,
            preview: style,
            label: l.studioPhase,
            onPressed: _advance,
          ),
        ),
      ),
    );
    final power = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (compact && !panels)
          Frost(
            previewStyle: style,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                button,
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (style['status'] != 'off') status,
                      if (style['timer'] != 'off') timer,
                      if (style['timer'] == 'off' && style['status'] == 'off')
                        Text(
                          l.studioDemoMode,
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else ...[
          if (panels || style['timer'] != 'off') timer,
          if (!panels && style['status'] != 'off') ...[
            if (style['timer'] != 'off') const SizedBox(height: 10),
            status,
          ],
          const SizedBox(height: 16),
          button,
          if (panels) ...[const SizedBox(height: 14), status],
        ],
        if (rates) ...[
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 18,
            children: [
              for (final down in [true, false])
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      down ? Icons.south_rounded : Icons.north_rounded,
                      size: 17,
                      color: down ? const Color(0xff31d687) : colors.secondary,
                      semanticLabel: down ? l.rateDown : l.rateUp,
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        [if (down) '48' else '12', l.mbps].join(' '),
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ] else if (!panels && style['hint'] != 'off' && phase != 'busy') ...[
          const SizedBox(height: 10),
          Text(
            on ? l.tapStop : l.tapConnect,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
    final body = Column(
      children: [
        if (panels || style['logo'] != 'off') ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/images/logo.png',
                excludeFromSemantics: true,
                width: 31,
                height: 31,
                cacheWidth: 96,
              ),
              const SizedBox(width: 9),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l.appTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.75,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
        if (panels)
          Frost(
            previewStyle: style,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            child: SizedBox(width: double.infinity, child: power),
          )
        else
          power,
        const SizedBox(height: 18),
        if (!panels && style['shortcuts'] == 'on') ...[
          ActionShelf(
            style: style,
            commands: const {},
            preview: true,
            fullSize: true,
          ),
          const SizedBox(height: 14),
        ],
        if (!panels && style['folders'] == 'on') ...[
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 9,
            runSpacing: 6,
            children: [
              for (final (icon, label) in [
                (Icons.dns_outlined, l.allGroups),
                (Icons.star_border_rounded, l.favoritesTab),
              ])
                Frost(
                  radius: 20,
                  previewStyle: style,
                  highlight: label == l.allGroups,
                  padding: const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 14,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 17, color: colors.secondary),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(label, style: theme.textTheme.labelMedium),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (panels || style['subscription'] != 'off') ...[
          const SizedBox(height: 12),
          Frost(
            previewStyle: style,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.layers_outlined,
                      size: 20,
                      color: colors.secondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l.studioDemoPlan,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
                if (panels || style['traffic'] != 'off') ...[
                  const SizedBox(height: 15),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 12,
                    children: [
                      Text(l.trafficCaption, style: theme.textTheme.bodySmall),
                      Text(
                        l.studioDemoTraffic,
                        style: theme.textTheme.labelMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: .248,
                    color: colors.secondary,
                    backgroundColor: colors.secondary.withValues(alpha: .17),
                    borderRadius: BorderRadius.circular(9),
                    minHeight: 6,
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        StudioServerPreview(style: style),
        const SizedBox(height: 19),
        Text(
          l.studioDemoTip,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
    return Dialog.fullscreen(
      child: Stack(
        fit: StackFit.expand,
        children: [
          StudioBackground(style: style, animated: widget.animated),
          if (look.scene case final scene?)
            SeasonalSky(
              scene: scene,
              level: look.level,
              animated: look.animated && widget.animated,
            ),
          BackdropGroup(
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(17, 7, 10, 5),
                    child: Row(
                      children: [
                        Icon(
                          Icons.visibility_outlined,
                          size: 18,
                          color: colors.secondary,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            l.studioDemoMode,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        const CloseButton(key: Key('studio-demo-close')),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 26),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 432),
                          child: body,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StudioServerPreview extends StatelessWidget {
  const StudioServerPreview({
    required this.style,
    this.small = false,
    super.key,
  });
  final Map<String, String> style;
  final bool small;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);
    final colors = theme.colorScheme;
    final iconColor = colors.secondary;
    final label = small
        ? theme.textTheme.labelSmall
        : theme.textTheme.titleSmall;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: small ? 228 : double.infinity),
      child: Frost(
        previewStyle: style,
        flat: small,
        highlight: true,
        radius: small ? 16 : 24,
        padding: EdgeInsets.symmetric(
          vertical: small ? 4 : 15,
          horizontal: small ? 11 : 16,
        ),
        child: Row(
          children: [
            Icon(Icons.public_rounded, size: small ? 16 : 22, color: iconColor),
            SizedBox(width: small ? 6 : 11),
            Expanded(
              child: Text(
                l.sampleName,
                style: label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: LatencyIndicator(32, style: label, preview: 'both'),
              ),
            ),
            if (!small) ...[
              const SizedBox(width: 8),
              Icon(Icons.expand_more_rounded, color: colors.onSurfaceVariant),
            ],
          ],
        ),
      ),
    );
  }
}
