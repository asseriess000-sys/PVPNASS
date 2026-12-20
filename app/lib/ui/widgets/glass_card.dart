import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

class GlassCard extends ConsumerWidget {
  const GlassCard({
    required this.child,
    this.quality,
    this.corner = PvRadii.md,
    this.tint,
    this.padding = const EdgeInsets.all(20),
    super.key,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final GlassQuality? quality;
  final double corner;
  final Color? tint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = quality ?? ref.watch(glassQualityProvider);
    final sigma = level == GlassQuality.high ? PvBlur.panel : PvBlur.balanced;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final style = ref.watch(studioProvider);
    final blur = usesGlass(style) && level != GlassQuality.low;
    final radius = BorderRadius.circular(studioRadius(style, corner));
    final content = DecoratedBox(
      decoration: BoxDecoration(
        color: !blur
            ? Theme.of(context).colorScheme.surface
            : tint ??
                  (style.containsKey('card') ||
                          style.containsKey('transparency')
                      ? panelColor(
                          style,
                          Theme.of(context).colorScheme.surface,
                          .53,
                        )
                      : (dark ? PvColors.glassFill : PvLightColors.glassFill)),
        borderRadius: radius,
        border: Border.all(
          color: dark && blur
              ? PvColors.glassEdgeTop
              : Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );
    return ClipRRect(
      borderRadius: radius,
      child: !blur
          ? content
          : BackdropFilter.grouped(
              filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: content,
            ),
    );
  }
}
