import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

class GlassCard extends ConsumerWidget {
  const GlassCard({
    required this.child,
    this.quality,
    this.padding = const EdgeInsets.all(20),
    super.key,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final GlassQuality? quality;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = quality ?? ref.watch(glassQualityProvider);
    final sigma = level == GlassQuality.high ? PvBlur.panel : PvBlur.balanced;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(PvRadii.md);
    final content = DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? PvColors.glassFill : PvLightColors.glassFill,
        borderRadius: radius,
        border: Border.all(
          color: dark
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
      child: level == GlassQuality.low
          ? content
          : BackdropFilter.grouped(
              filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: content,
            ),
    );
  }
}
