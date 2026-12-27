part of 'power_effect.dart';

const _dials = {
  'beams',
  'gem',
  'classic',
  'minimal',
  'solid',
  'glass',
  'aura',
  'heart',
  'bolt',
  'ghost',
};

/// Геометрия знака задана относительно диаметра. Она одна для каталога,
/// примерки и главной, не зависит от версии установленного шрифта иконок.
class _PowerDial extends CustomPainter {
  _PowerDial(
    this.kind,
    this.accent,
    this.amount,
    this.clock, {
    required this.enabled,
    required this.busy,
    required this.dark,
    required this.glow,
    required this.animate,
  }) : super(repaint: animate ? clock : null);

  final String kind;
  final Color accent;
  final double amount;
  final Animation<double> clock;
  final bool enabled;
  final bool busy;
  final bool dark;
  final bool glow;
  final bool animate;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animate ? clock.value : 0.0;
    final angle = 2 * math.pi * t;
    final pulse = (1 - math.cos(angle)) / 2;
    final idle = dark ? const Color(0xffd0d0d1) : const Color(0xff353540);
    final darkFace = dark ? const Color(0xff111218) : const Color(0xffeeeef5);
    const center = Offset.zero;
    Color blend(Color a, Color b) => Color.lerp(a, b, amount)!;
    final active = enabled ? accent : Colors.grey;
    final icon = blend(enabled ? idle : Colors.grey, active);
    final light = Color.lerp(accent, const Color(0xff8adfff), .64)!;
    final pink = Color.lerp(accent, const Color(0xffff86e8), .77)!;
    final aura = kind == 'aura';
    final glass = kind == 'glass';
    final compact = kind == 'minimal';
    final solid = kind == 'solid';
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.shortestSide / 116);

    Paint line(Color c, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = c;
    void halo(double r, double sigma, double alpha) {
      if (!glow || !enabled || amount == 0) return;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma)
          ..color = active.withValues(alpha: alpha * amount),
      );
    }

    void mark(Color arc, Color bar) {
      const ring = Rect.fromLTWH(-16.72, -16.76, 33.44, 33.44);
      const start = -59 * math.pi / 180;
      const sweep = math.pi - 2 * start;
      if (glow && amount > 0) {
        canvas.drawArc(
          ring,
          start,
          sweep,
          false,
          line(active.withValues(alpha: .44 * amount), 6)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
      canvas
        ..drawArc(ring, start, sweep, false, line(arc, 5))
        ..drawLine(
          const Offset(0, -21.42),
          const Offset(0, -2.64),
          line(bar, 5),
        );
    }

    if (kind == 'beams') {
      const rect = Rect.fromLTWH(-58, -30, 116, 60);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(30)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff3c4148), Color(0xff08090e), Color(0xff1a1b20)],
          ).createShader(rect),
      );
      for (final x in [-27.0, 27.0]) {
        canvas
          ..save()
          ..translate(x, 0);
        final lit = blend(
          const Color(0xff98979a),
          Color.lerp(accent, Colors.white, .66)!,
        );
        halo(24, 7, .82);
        canvas
          ..drawCircle(center, 23.5, Paint()..color = const Color(0xff06070b))
          ..drawCircle(center, 20.5, line(lit, 2.4 + amount))
          ..drawCircle(
            center,
            16,
            line(blend(const Color(0xff34383e), accent), 1.1),
          )
          ..drawCircle(
            center,
            12,
            Paint()
              ..shader = RadialGradient(
                center: const Alignment(-.28, -.45),
                colors: [
                  blend(const Color(0xff494954), Colors.white),
                  blend(const Color(0xff11131a), active),
                ],
              ).createShader(const Rect.fromLTWH(-12, -12, 24, 24)),
          )
          ..drawArc(
            const Rect.fromLTWH(-20.5, -20.5, 41, 41),
            busy ? angle * 3 : -2.4 + .22 * pulse,
            1.35,
            false,
            line(Colors.white, 2.8),
          )
          ..restore();
      }
      canvas.restore();
      return;
    }
    if (kind == 'gem') {
      halo(42, 14, .56);
      final corners = List.generate(6, (i) {
        final a = math.pi * i / 3 - math.pi / 2;
        return Offset(48 * math.cos(a), 53 * math.sin(a));
      });
      for (var i = 0; i < 6; i++) {
        final one = corners[i];
        final two = corners[(i + 1) % 6];
        final tone = Color.lerp(accent, light, .5 + .48 * math.sin(i + angle))!;
        final shape = Path()
          ..moveTo(one.dx, one.dy)
          ..lineTo(two.dx, two.dy)
          ..lineTo(0, 0)
          ..close();
        canvas.drawPath(
          shape,
          Paint()
            ..color = blend(
              Color.lerp(darkFace, idle, .09 + i * .07)!,
              Color.lerp(tone, Colors.black, .11 * i)!,
            ),
        );
      }
      canvas.drawPath(
        Path()..addPolygon(corners, true),
        line(blend(idle, light), 1.5),
      );
      mark(Colors.white, busy ? light : Colors.white);
      if (busy) {
        canvas.drawArc(
          const Rect.fromLTWH(-55, -55, 110, 110),
          angle * 3,
          2.2,
          false,
          line(active, 2.8),
        );
      }
      canvas.restore();
      return;
    }
    if (kind == 'bolt' || kind == 'heart' || kind == 'ghost') {
      halo(34, 15, .41);
      if (busy) {
        canvas.drawArc(
          const Rect.fromLTWH(-56, -56, 112, 112),
          angle * 3,
          math.pi * .78,
          false,
          line(active, 2.4),
        );
      }
      if (animate) canvas.translate(0, 2 * math.sin(angle));
      if (kind == 'ghost') {
        _ghost(canvas, amount, busy);
      } else {
        final heart = kind == 'heart';
        final shape = heart
            ? (Path()
                ..moveTo(0, 44)
                ..cubicTo(-78, 4, -39, -61, -8, -34)
                ..quadraticBezierTo(-3, -30, 0, -22)
                ..quadraticBezierTo(3, -30, 8, -34)
                ..cubicTo(39, -61, 78, 4, 0, 44)
                ..close())
            : (Path()
                ..moveTo(9, -54)
                ..lineTo(-33, 5)
                ..lineTo(-3, 5)
                ..lineTo(-12, 54)
                ..lineTo(33, -7)
                ..lineTo(4, -7)
                ..close());
        final unlit = dark && !heart
            ? const Color(0xffb5b7c8)
            : const Color(0xff242731);
        final fill = blend(unlit, active);
        final outline = dark ? Colors.white : const Color(0xff1a1b22);
        canvas
          ..drawPath(
            shape,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(fill, Colors.white, .09 * amount)!,
                  fill,
                  Color.lerp(fill, Colors.black, .16)!,
                ],
              ).createShader(shape.getBounds()),
          )
          ..drawPath(
            shape,
            line(outline.withValues(alpha: .65 + .22 * amount), 1.6)
              ..strokeJoin = StrokeJoin.round,
          );
        if (heart) {
          canvas
            ..drawOval(
              const Rect.fromLTWH(-30, -21, 19, 9),
              Paint()
                ..color = Colors.white.withValues(alpha: .18 + .16 * amount),
            )
            ..scale(.57);
          mark(
            blend(const Color(0xffd1d2d7), Colors.white),
            busy ? active : Colors.white,
          );
        }
      }
      canvas.restore();
      return;
    }
    if (!compact) halo(57, 14, .28 + .11 * pulse);
    if (kind == 'classic') {
      canvas.drawCircle(
        center,
        58,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              darkFace,
              Color.lerp(darkFace, Colors.grey, .16)!,
              darkFace,
            ],
          ).createShader(const Rect.fromLTWH(-58, -58, 116, 116)),
      );
    }
    final r = kind == 'classic'
        ? 52.0
        : aura
        ? 55.8
        : 57.3;
    final disc = Rect.fromCircle(center: center, radius: r);
    final fill = Paint();
    if (compact) {
      fill.color = dark ? const Color(0xff09090c) : Colors.white;
    } else if (solid) {
      final face = blend(darkFace, active);
      fill.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [face, Color.lerp(face, Colors.black, .14)!],
      ).createShader(disc);
    } else if (glass) {
      fill.shader = RadialGradient(
        center: const Alignment(0, .45),
        radius: .72,
        colors: [
          Color.lerp(
            darkFace,
            active,
            .13 + .47 * amount,
          )!.withValues(alpha: .93),
          darkFace.withValues(alpha: .74),
        ],
      ).createShader(disc);
    } else if (aura) {
      final base = dark ? const Color(0xff14131e) : const Color(0xffefedf6);
      final lit = Color.lerp(base, active, .055 + .18 * amount)!;
      fill.shader = RadialGradient(
        center: const Alignment(-.28, -.66),
        radius: .91,
        colors: [
          Color.lerp(lit, Colors.white, dark ? .12 : .93)!,
          lit,
          Color.lerp(base, dark ? Colors.black : Colors.white, .45)!,
        ],
        stops: const [0, .45, 1],
      ).createShader(disc);
    } else {
      fill.shader = RadialGradient(
        center: const Alignment(0, -.17),
        radius: .57,
        colors: [
          Color.lerp(
            dark ? const Color(0xff16181f) : Colors.white,
            active,
            .12 * amount,
          )!,
          if (dark) const Color(0xff0b0c12) else darkFace,
        ],
      ).createShader(disc);
    }
    canvas.drawCircle(center, r, fill);
    if (aura) {
      const day = Color(0xffc7bedc);
      Color edge(int shade, Color lit) => blend(dark ? Color(shade) : day, lit);
      final rim = line(active, 1.7 + amount * 1.25)
        ..shader = SweepGradient(
          transform: GradientRotation(angle),
          colors: [
            edge(0xff402951, pink),
            edge(0xff4c345a, Color.lerp(pink, active, .5)!),
            edge(0xff4d2c57, active),
            edge(0xff462459, Color.lerp(active, light, .5)!),
            edge(0xff52386a, light),
            edge(0xff5d4d70, Color.lerp(light, Colors.white, .2)!),
            edge(0xff503e61, Color.lerp(active, Colors.white, .44)!),
            edge(0xff352341, Color.lerp(active, pink, .5)!),
            edge(0xff402951, pink),
          ],
        ).createShader(disc);
      // Тонкая линия отделяет кнопку от меняющегося фона без размытия
      // каждой строки и без анимированной тени в состоянии покоя.
      canvas
        ..drawCircle(center, 57.15, rim)
        ..drawCircle(
          center,
          54.4,
          line(Colors.white, .75)
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: dark ? .34 : .95),
                Colors.transparent,
                active.withValues(alpha: .16),
              ],
            ).createShader(disc),
        );
    } else if (!solid) {
      canvas.drawCircle(
        center,
        r,
        line(
          blend(
            (dark ? Colors.white : Colors.black).withValues(
              alpha: glass ? .23 : .12,
            ),
            glass ? Colors.white60 : active.withValues(alpha: .76),
          ),
          1.05,
        ),
      );
    }
    if (animate && !busy && (aura || glass)) {
      canvas.drawCircle(
        center,
        58 + 11 * t,
        line(active.withValues(alpha: math.sin(math.pi * t) * .38), 1.3),
      );
    }
    if (busy) {
      canvas.drawArc(
        aura ? disc.deflate(5) : disc,
        angle * 3,
        math.pi * .78,
        false,
        line(active, 2.8),
      );
    }
    final glyph = glass || solid ? blend(idle, Colors.white) : icon;
    mark(busy ? idle : glyph, busy ? active : glyph);
    canvas.restore();
  }

  static void _ghost(Canvas c, double p, bool busy) {
    final face = Path()
      ..moveTo(-34, 33)
      ..cubicTo(-31, -8, -34, -45, 0, -45)
      ..cubicTo(34, -45, 31, -8, 34, 33)
      ..quadraticBezierTo(26, 46, 13, 35)
      ..quadraticBezierTo(0, 45, -13, 35)
      ..quadraticBezierTo(-26, 46, -34, 33)
      ..close();
    final body = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xfff9f9ff).withValues(alpha: .55 + p * .45),
          const Color(0xffcecefa).withValues(alpha: .35 + p * .65),
        ],
      ).createShader(face.getBounds());
    final ink = Paint()..color = const Color(0xff161727);
    final smile = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.3
      ..color = ink.color;
    for (final side in [-1, 1]) {
      c.drawOval(
        Rect.fromCenter(
          center: Offset(side * 35.0, 5 - p * 3),
          width: 17,
          height: 15,
        ),
        body,
      );
    }
    c
      ..drawPath(face, body)
      ..drawPath(
        face,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xffccc4ff).withValues(alpha: .52),
      );
    for (final x in [-11.0, 11.0]) {
      if (p < .5 || busy) {
        c.drawArc(Rect.fromLTWH(x - 5, -12, 10, 8), .25, 2.64, false, smile);
      } else {
        c
          ..drawOval(Rect.fromLTWH(x - 5, -15, 10, 12), ink)
          ..drawCircle(Offset(x - 2, -11), 2, Paint()..color = Colors.white)
          ..drawCircle(
            Offset(x * 1.68, 2),
            4.5,
            Paint()..color = const Color(0xfff6b6d2),
          );
      }
    }
    if (p > .5) {
      c.drawArc(const Rect.fromLTWH(-7, -4, 14, 11), .32, 2.5, false, smile);
    }
  }

  @override
  bool shouldRepaint(_PowerDial old) =>
      old.kind != kind ||
      old.accent != accent ||
      old.amount != amount ||
      old.busy != busy ||
      old.enabled != enabled ||
      old.dark != dark ||
      old.animate != animate ||
      old.glow != glow ||
      old.clock != clock;
}
