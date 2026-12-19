import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

// Четыре фона одного семейства используют одну декодированную текстуру.
// Отдельные иллюстрации комнаты и Фудзи занимают весь исходный холст.
const landscapeAssets = <String, (String, int)>{
  'lofi': ('lofi', -1),
  'fuji': ('fuji', -1),
  'tokyo': ('cities', 0),
  'paris': ('cities', 1),
  'city': ('cities', 2),
  'dubai': ('cities', 3),
  'forest': ('alpine', 0),
  'river': ('alpine', 1),
  'woods': ('alpine', 2),
  'winter': ('alpine', 3),
  'dolphins': ('wild', 0),
  'polar': ('wild', 1),
  'tawny': ('wild', 2),
  'kitten': ('wild', 3),
};

class Landscape extends StatelessWidget {
  const Landscape({
    required this.id,
    required this.time,
    required this.dark,
    required this.motion,
    required this.small,
    this.pointer,
    super.key,
  });
  final String id;
  final Animation<double> time;
  final bool dark;
  final bool motion;
  final bool small;
  final ValueListenable<Offset>? pointer;

  @override
  Widget build(BuildContext context) {
    final (asset, index) = landscapeAssets[id]!;
    final single = index < 0;
    final side = single ? 1.0 : 2.0;
    final align = single
        ? Alignment.center
        : Alignment(index.isEven ? -1 : 1, index < 2 ? -1 : 1);
    final image = RepaintBoundary(
      child: FittedBox(
        clipBehavior: Clip.hardEdge,
        fit: BoxFit.cover,
        alignment: Alignment(0, switch (id) {
          'dubai' || 'paris' => -.36,
          'lofi' => .38,
          'kitten' || 'winter' => .32,
          _ => 0,
        }),
        child: SizedBox(
          width: single ? 432 : 512,
          height: 768,
          child: ClipRect(
            child: Transform.scale(
              scale: 1.014,
              child: OverflowBox(
                minWidth: single ? 432 : 1024,
                maxWidth: single ? 432 : 1024,
                minHeight: 768 * side,
                maxHeight: 768 * side,
                alignment: align,
                child: Image.asset(
                  'assets/images/scene_$asset.png',
                  fit: BoxFit.cover,
                  cacheWidth: small ? (single ? 260 : 512) : null,
                  filterQuality: FilterQuality.low,
                  excludeFromSemantics: true,
                  frameBuilder: (context, child, frame, sync) => sync || !motion
                      ? child
                      : AnimatedOpacity(
                          opacity: frame == null ? 0 : 1,
                          duration: const Duration(milliseconds: 260),
                          child: child,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final weather = RepaintBoundary(
      child: CustomPaint(
        painter: _Weather(id, time, dark: dark, small: small),
      ),
    );
    final shade = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [
                  Color(0xa5070713),
                  Color(0x63080814),
                  Color(0x44050512),
                  Color(0xb5060713),
                ]
              : const [
                  Color(0xe4fafaff),
                  Color(0xbafffaff),
                  Color(0x98f8f6ff),
                  Color(0xdff4f4ff),
                ],
          stops: const [0, .28, .53, 1],
        ),
      ),
    );
    final shift = pointer;
    if (!motion || small || shift == null) {
      return Stack(fit: StackFit.expand, children: [image, shade, weather]);
    }
    return ClipRect(
      child: ValueListenableBuilder<Offset>(
        valueListenable: shift,
        builder: (context, offset, _) => Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSlide(
              offset: offset * -.012,
              curve: Curves.easeOutCubic,
              duration: const Duration(milliseconds: 380),
              child: Transform.scale(scale: 1.035, child: image),
            ),
            shade,
            AnimatedSlide(
              offset: offset * .023,
              curve: Curves.easeOutCubic,
              duration: const Duration(milliseconds: 240),
              child: Transform.scale(scale: 1.06, child: weather),
            ),
          ],
        ),
      ),
    );
  }
}

class _Weather extends CustomPainter {
  _Weather(this.id, this.time, {required this.dark, required this.small})
    : super(repaint: time);
  final String id;
  final Animation<double> time;
  final bool dark;
  final bool small;
  static final List<(double, double, double)> _points = List.generate(72, (i) {
    final r = math.Random(230 + i * 174);
    return (r.nextDouble(), r.nextDouble(), r.nextDouble());
  });
  @override
  bool shouldRepaint(_Weather old) =>
      id != old.id ||
      time != old.time ||
      dark != old.dark ||
      small != old.small;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final w = size.width;
    final h = size.height;
    final d = size.shortestSide;
    final t = time.value;
    final a = t * 2 * math.pi;
    final light = dark ? 1.0 : .52;
    final paint = Paint()..strokeCap = StrokeCap.round;
    final rain = id == 'lofi' || id == 'tokyo';
    final snow = id == 'winter' || id == 'polar' || id == 'river';
    final water = const {
      'dolphins',
      'woods',
      'paris',
      'dubai',
      'fuji',
    }.contains(id);
    final pollen = const {'forest', 'tawny', 'kitten'}.contains(id);
    final color = rain
        ? const Color(0xffbbdafa)
        : snow
        ? Colors.white
        : pollen || id == 'paris' || id == 'city' || id == 'dubai'
        ? const Color(0xffffd681)
        : const Color(0xff6ceaff);
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    for (var i = 0; i < (small ? 14 : _points.length); i++) {
      final (x, y, z) = _points[i];
      final pulse = .5 + .5 * math.sin(2 * a + i);
      if (rain) {
        final dy = ((y + t * (4 + i % 4)) % 1) * 1.13 - .08;
        if (id == 'lofi' && dy > .68) continue;
        final p = Offset(
          w * (x + (id == 'tokyo' ? .032 : 0) * (1 - dy)),
          dy * h,
        );
        paint
          ..color = color.withValues(alpha: (.08 + z * .31) * light)
          ..strokeWidth = .45 + z * .75;
        canvas.drawLine(
          p,
          p + Offset(id == 'tokyo' ? -d * .003 : 0, d * (.012 + z * .043)),
          paint,
        );
      } else if (water) {
        final shoreline = switch (id) {
          'dubai' => .79,
          'paris' => .73,
          'woods' => .56,
          'dolphins' => .32,
          _ => .63,
        };
        final dy = shoreline + y * (1 - shoreline);
        final dx = x + .013 * math.sin(3 * a + i);
        paint
          ..color = color.withValues(alpha: pulse * light * .49)
          ..strokeWidth = .6 + z * 1.1;
        canvas.drawLine(
          Offset(w * dx, dy * h),
          Offset(w * (dx + .007 + z * .032), dy * h),
          paint,
        );
      } else {
        final p = Offset(
          w * (x + .035 * math.sin(a + i)),
          h *
              (snow
                  ? ((y + t * (1 + i % 2)) % 1)
                  : y + .021 * math.cos(2 * a + i)),
        );
        final r = d * (.001 + z * .0033);
        if (i % 4 == 0) {
          paint.color = color.withValues(alpha: light * (.036 + pulse * .11));
          canvas.drawCircle(p, r * 4.4, paint);
        }
        paint.color = color.withValues(alpha: light * (.12 + pulse * .48));
        canvas.drawCircle(p, r, paint);
      }
    }
    if (id == 'lofi' || id == 'winter' || pollen) {
      final center = Offset(
        w * (id == 'lofi' ? .16 : .54) + d * .04 * math.sin(a),
        h * (id == 'lofi' ? .56 : .69),
      );
      final glow = Rect.fromCircle(center: center, radius: d * .39);
      canvas.drawOval(
        glow,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xffffaa52)
                  .withValues(alpha: .115 + .046 * math.sin(3 * a)),
              const Color(0x00ff9227),
            ],
          ).createShader(glow),
      );
    }
    canvas.restore();
  }
}
