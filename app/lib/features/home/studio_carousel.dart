import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/frost.dart';

/// Сначала двигается только пример. Обновляем черновик и озвучиваем
/// название после завершённого жеста. Короткий сдвиг ничего не меняет.
class StudioCarousel extends StatefulWidget {
  const StudioCarousel({
    required this.name,
    required this.description,
    required this.onStep,
    required this.motion,
    required this.child,
    super.key,
  });

  final String name;
  final String description;
  final ValueChanged<int>? onStep;
  final bool motion;
  final Widget child;

  @override
  State<StudioCarousel> createState() => _StudioCarouselState();
}

class _StudioCarouselState extends State<StudioCarousel> {
  double _drag = 0;

  void _finish([double speed = 0]) {
    final distance = _drag;
    setState(() => _drag = 0);
    if (distance.abs() < 42 && speed.abs() < 330) return;
    if (distance.abs() < 12) return;
    final reverse = Directionality.of(context) == TextDirection.rtl;
    final towardNext = (speed.abs() >= 330 ? speed : distance) < 0;
    widget.onStep?.call(towardNext != reverse ? 1 : -1);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final type = Theme.of(context).textTheme;
    final step = widget.onStep;
    final motion = widget.motion && !MediaQuery.disableAnimationsOf(context);
    return CallbackShortcuts(
      bindings: {
        if (step != null) ...{
          const SingleActivator(LogicalKeyboardKey.arrowRight): () => step(1),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () => step(-1),
        },
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            key: const Key('studio-carousel'),
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            onHorizontalDragUpdate: step == null
                ? null
                : (v) => setState(() => _drag += v.delta.dx),
            onHorizontalDragEnd: step == null
                ? null
                : (v) => _finish(v.primaryVelocity ?? 0),
            onHorizontalDragCancel: () => setState(() => _drag = 0),
            child: AnimatedSlide(
              duration: motion && _drag == 0
                  ? PvDurations.selection
                  : Duration.zero,
              curve: Curves.easeOutCubic,
              offset: motion
                  ? Offset((_drag / 640).clamp(-.065, .065), 0)
                  : Offset.zero,
              child: widget.child,
            ),
          ),
          const SizedBox(height: PvSpace.sm),
          Frost(
            flat: true,
            radius: PvRadii.lg,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                IconButton(
                  key: const Key('studio-previous'),
                  tooltip: l.appearanceThemePrevious,
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: step == null ? null : () => step(-1),
                ),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    // При быстром возврате не оставляем второй слой текста
                    // и старую подпись в дереве доступности.
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey((widget.name, widget.description)),
                      tween: Tween(begin: motion ? 0.0 : 1.0, end: 1),
                      duration: motion ? PvDurations.selection : Duration.zero,
                      curve: Curves.easeOutCubic,
                      builder: (_, v, child) => Transform.translate(
                        offset: Offset(0, 3 * (1 - v)),
                        child: Opacity(opacity: .85 + v * .15, child: child),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.name,
                            textAlign: TextAlign.center,
                            style: type.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.description,
                            textAlign: TextAlign.center,
                            style: type.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('studio-next'),
                  tooltip: l.appearanceThemeNext,
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: step == null ? null : () => step(1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
