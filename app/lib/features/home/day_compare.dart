import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';

/// При движении меняются только границы отсечения. Два статичных примера
/// остаются в собственных слоях, без двойного воспроизведения видео.
class DayCompare extends StatefulWidget {
  const DayCompare({required this.day, required this.night, super.key});
  final Map<String, String> day;
  final Map<String, String> night;
  @override
  State<DayCompare> createState() => _DayCompareState();
}

class _DayCompareState extends State<DayCompare> {
  final position = ValueNotifier<double>(.5);
  bool focus = false;
  void _set(double next) => position.value = next.clamp(.04, .96);
  @override
  void dispose() {
    position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final color = Theme.of(context).colorScheme.secondary;
    final day = _Example(style: widget.day, theme: AppTheme.light(widget.day));
    final night = _Example(
      style: widget.night,
      theme: AppTheme.dark(widget.night),
    );
    return Focus(
      onFocusChange: (v) {
        if (mounted) setState(() => focus = v);
      },
      onKeyEvent: (_, e) {
        if (e is KeyUpEvent) return KeyEventResult.ignored;
        if (e.logicalKey == LogicalKeyboardKey.arrowLeft) {
          _set(position.value - .05);
        } else if (e.logicalKey == LogicalKeyboardKey.arrowRight) {
          _set(position.value + .05);
        } else {
          return KeyEventResult.ignored;
        }
        return KeyEventResult.handled;
      },
      child: SizedBox(
        height: 202,
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            return GestureDetector(
              key: const Key('studio-day-compare'),
              behavior: HitTestBehavior.opaque,
              onTapUp: (event) => _set(event.localPosition.dx / w),
              onHorizontalDragStart: (event) =>
                  _set(event.localPosition.dx / w),
              onHorizontalDragUpdate: (event) =>
                  _set(event.localPosition.dx / w),
              child: ValueListenableBuilder<double>(
                valueListenable: position,
                builder: (context, f, _) => Semantics(
                  slider: true,
                  label: l.studioCompareSlide,
                  value: '${(f * 100).round()}% ${l.studioDay}',
                  increasedValue:
                      '${(f * 100 + 5).round().clamp(4, 96)}% ${l.studioDay}',
                  decreasedValue:
                      '${(f * 100 - 5).round().clamp(4, 96)}% ${l.studioDay}',
                  hint: l.studioCompareHelp,
                  onIncrease: () => _set(f + .05),
                  onDecrease: () => _set(f - .05),
                  child: ExcludeSemantics(
                    child: DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          width: focus ? 2 : 1,
                          color: focus
                              ? color
                              : Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            night,
                            ClipRect(clipper: _DayClip(f), child: day),
                            Positioned(
                              left: w * f - 1,
                              top: 0,
                              bottom: 0,
                              width: 2,
                              child: const ColoredBox(color: Colors.white),
                            ),
                            Positioned(
                              left: 12,
                              top: 12,
                              child: _Badge(
                                l.studioDay,
                                Icons.light_mode_outlined,
                              ),
                            ),
                            Positioned(
                              right: 12,
                              top: 12,
                              child: _Badge(
                                l.studioNight,
                                Icons.dark_mode_outlined,
                              ),
                            ),
                            Positioned(
                              left: (w * f - 19).clamp(0, w > 38 ? w - 38 : 0),
                              bottom: 12,
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 6,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: SizedBox.square(
                                  dimension: 38,
                                  child: Icon(
                                    Icons.swap_horiz_rounded,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DayClip extends CustomClipper<Rect> {
  const _DayClip(this.fraction);
  final double fraction;
  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * fraction, size.height);
  @override
  bool shouldReclip(_DayClip oldClipper) => fraction != oldClipper.fraction;
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, this.icon);
  final String label;
  final IconData icon;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.black54,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

class _Example extends StatelessWidget {
  const _Example({required this.style, required this.theme});
  final Map<String, String> style;
  final ThemeData theme;
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Theme(
      data: theme,
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            StudioBackground(style: style, thumbnail: true),
            Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SizedBox.square(
                  dimension: 100 * buttonSize(style),
                  child: FittedBox(
                    child: PowerEffect(
                      phase: VpnPhase.connected,
                      preview: style,
                      thumbnail: true,
                      label: '',
                      onPressed: () {},
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
