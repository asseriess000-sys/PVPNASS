import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

class FloatingNavigation extends ConsumerWidget {
  const FloatingNavigation({
    required this.destinations,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<(IconData, String)> destinations;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final quality = ref.watch(glassQualityProvider);
    final blur =
        usesGlass(ref.watch(studioProvider)) && quality != GlassQuality.low;
    final sigma = quality == GlassQuality.high ? PvBlur.panel : PvBlur.balanced;
    final duration =
        ref.watch(optionProvider('ui.motion')).value == 'off' ||
            MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : PvDurations.fast;
    final width = MediaQuery.sizeOf(context).width;
    const shape = StadiumBorder();
    final surface = Material(
      color: (dark ? colors.surfaceContainerHighest : colors.surface)
          .withValues(alpha: blur ? .70 : 1.0),
      shape: StadiumBorder(
        side: BorderSide(color: colors.onSurface.withValues(alpha: .13)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedAlign(
                duration: duration,
                curve: Curves.easeOutCubic,
                alignment: AlignmentDirectional(
                  2 * selected / (destinations.length - 1) - 1,
                  0,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / destinations.length,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: colors.secondary.withValues(
                        alpha: dark ? .16 : .10,
                      ),
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: colors.secondary.withValues(alpha: .26),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final (i, (icon, label)) in destinations.indexed)
                  Expanded(
                    child: Semantics(
                      selected: i == selected,
                      button: true,
                      child: InkWell(
                        customBorder: shape,
                        onTap: () => onSelected(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 7,
                            horizontal: 5,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                icon,
                                size: 25,
                                color: i == selected
                                    ? colors.secondary
                                    : colors.onSurfaceVariant,
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.25,
                                    fontWeight: FontWeight.w600,
                                    color: i == selected
                                        ? colors.onSurface
                                        : colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          (width * .075).clamp(16, 32),
          8,
          (width * .075).clamp(16, 32),
          12,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: shape,
                shadows: dark ? PvShadows.soft : null,
              ),
              child: ClipPath(
                clipper: const ShapeBorderClipper(shape: shape),
                child: blur
                    ? BackdropFilter(
                        filter: ui.ImageFilter.blur(
                          sigmaX: sigma,
                          sigmaY: sigma,
                        ),
                        child: surface,
                      )
                    : surface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
