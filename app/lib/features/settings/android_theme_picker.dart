import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';

/// Четыре взаимоисключающих режима. В узком окне название получает всю
/// оставшуюся ширину строки, порядок обхода клавиатурой не меняется.
class AndroidThemePicker extends StatelessWidget {
  const AndroidThemePicker({
    required this.options,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final Map<ThemePreference, String> options;
  final ThemePreference selected;
  final ValueChanged<ThemePreference> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final scale = MediaQuery.textScalerOf(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : PvDurations.selection;
    return LayoutBuilder(
      builder: (context, bounds) {
        final stacked = bounds.maxWidth < scale.scale(13) * 22;
        Widget tile(ThemePreference mode, String label) {
          final active = selected == mode;
          final shape = BorderRadius.circular(PvRadii.md);
          final preview = _ModeSample(
            mode: mode,
            selected: active,
            duration: duration,
            compact: stacked,
          );
          final name = Text(
            label,
            style: theme.textTheme.titleSmall?.copyWith(
              fontSize: stacked ? 15 : 13,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? colors.secondary : colors.onSurface,
            ),
            textAlign: stacked ? TextAlign.start : TextAlign.center,
          );
          return Semantics(
            button: true,
            selected: active,
            inMutuallyExclusiveGroup: true,
            child: InkWell(
              key: ValueKey('appearance-${mode.name}'),
              borderRadius: shape,
              onTap: () => onChanged(mode),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: PvSpace.sm),
                child: stacked
                    ? Row(
                        children: [
                          preview,
                          const SizedBox(width: 12),
                          Expanded(child: name),
                        ],
                      )
                    : Column(
                        children: [
                          preview,
                          const SizedBox(height: PvSpace.sm),
                          name,
                        ],
                      ),
              ),
            ),
          );
        }

        final choices = [
          for (final option in options.entries) tile(option.key, option.value),
        ];
        if (stacked) return Column(children: choices);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (final choice in choices) Expanded(child: choice)],
        );
      },
    );
  }
}

/// Цвет фона, знак режима и отметка выбора различимы независимо друг от друга.
/// Телефон показывает текущий акцент, а не сохранённую картинку темы.
class _ModeSample extends StatelessWidget {
  const _ModeSample({
    required this.mode,
    required this.selected,
    required this.duration,
    required this.compact,
  });

  final ThemePreference mode;
  final bool selected;
  final Duration duration;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = switch (mode) {
      ThemePreference.dark => true,
      ThemePreference.light => false,
      ThemePreference.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
      ThemePreference.scheduled =>
        !selected || colors.brightness == Brightness.dark,
    };
    final surface = dark ? PvColors.background : PvLightColors.surface;
    final foreground = dark ? PvColors.textPrimary : PvLightColors.textPrimary;
    final symbol = switch (mode) {
      ThemePreference.dark => Icons.dark_mode_rounded,
      ThemePreference.light => Icons.light_mode_rounded,
      ThemePreference.system => Icons.brightness_auto_rounded,
      ThemePreference.scheduled => Icons.schedule_rounded,
    };
    final tint = Color.lerp(surface, colors.primary, dark ? .40 : .17)!;
    final edge = selected
        ? colors.secondary
        : colors.onSurface.withValues(alpha: .26);
    final radius = BorderRadius.circular(PvRadii.md);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          height: compact ? 48 : 68,
          width: compact ? 36 : 48,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: edge, width: selected ? 2 : 1),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(PvRadii.sm),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [surface, tint],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(symbol, color: foreground, size: compact ? 19 : 23),
                if (!compact) ...[
                  const SizedBox(height: PvSpace.sm),
                  for (final width in [24.0, 16.0])
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 1.5),
                      width: width,
                      height: 3,
                      decoration: BoxDecoration(
                        color: foreground.withValues(alpha: .36),
                        borderRadius: BorderRadius.circular(PvRadii.sm),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        PositionedDirectional(
          end: -5,
          bottom: -3,
          child: AnimatedScale(
            duration: duration,
            scale: selected ? 1 : 0,
            curve: Curves.easeOutCubic,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.secondary,
                border: Border.all(color: colors.surface, width: 1.5),
              ),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: colors.onSecondary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
