import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/frost.dart';

/// У дополнительных карточек те же правила материала, что у основных.
class GlassCard extends StatelessWidget {
  const GlassCard({
    required this.child,
    this.quality,
    this.corner = PvRadii.lg,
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
  Widget build(BuildContext context) => Frost(
    card: true,
    quality: quality,
    tint: tint,
    radius: corner,
    padding: padding,
    child: child,
  );
}
