part of 'power_effect.dart';

/// У круга один обработчик нажатия и одна метка TalkBack, как у других
/// вариантов кнопки. Дуга ожидания не заставляет заново рисовать диск.
class _AndroidPowerFace extends StatelessWidget {
  const _AndroidPowerFace({
    required this.accent,
    required this.light,
    required this.amount,
    required this.enabled,
    required this.busy,
    required this.clock,
    required this.failed,
    required this.child,
  });

  final Color accent;
  final Color light;
  final double amount;
  final bool enabled;
  final bool busy;
  final Animation<double>? clock;
  final bool failed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final depth = enabled ? PressFeedback.depthOf(context) : 0.0;
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            // При начале и окончании операции меняется отражение цвета
            // темы. Только подтверждённое подключение зажигает весь обод.
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: busy ? 1 : 0),
              duration: clock == null
                  ? Duration.zero
                  : const Duration(milliseconds: 310),
              curve: Curves.easeOutCubic,
              builder: (_, reflection, _) => CustomPaint(
                key: const Key('power-surface'),
                painter: _PowerSurface(
                  dark: colors.brightness == Brightness.dark,
                  accent: failed ? colors.error : accent,
                  light: light,
                  depth: depth,
                  level: failed ? 0 : amount,
                  reflection: failed ? 0 : reflection,
                  enabled: enabled || busy,
                  failed: failed,
                ),
              ),
            ),
          ),
        ),
        if (busy)
          Positioned.fill(
            child: CustomPaint(painter: _WaitingArc(colors.secondary, clock)),
          ),
        child,
      ],
    );
  }
}

class _WaitingArc extends CustomPainter {
  _WaitingArc(this.color, this.clock) : super(repaint: clock);

  final Color color;
  final Animation<double>? clock;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.shortestSide / 116;
    canvas.drawArc(
      Rect.fromCircle(center: size.center(Offset.zero), radius: 51 * unit),
      math.pi * (6 * (clock?.value ?? 0) - .88),
      math.pi * .78,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.2 * unit,
    );
  }

  @override
  bool shouldRepaint(_WaitingArc old) =>
      color != old.color || clock != old.clock;
}

/// Свет падает сверху слева. Кромка углубления освещена снизу, а кромка
/// выступающей клавиши сверху. Для обеих достаточно векторных градиентов,
/// без чтения фона, промежуточного размытия или собственного таймера.
class _PowerSurface extends CustomPainter {
  const _PowerSurface({
    required this.dark,
    required this.accent,
    required this.light,
    required this.level,
    required this.reflection,
    required this.depth,
    required this.enabled,
    required this.failed,
  });

  final bool dark;
  final Color accent;
  final Color light;
  final double level;
  final double reflection;
  final double depth;
  final bool enabled;
  final bool failed;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.shortestSide / 116);
    const center = Offset.zero;
    const white = Colors.white;
    const black = Colors.black;
    Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
    final tint = enabled ? mix(accent, light, level) : Colors.grey;
    final base = dark ? const Color(0xff171721) : const Color(0xffeeeef5);
    final rim = mix(base, tint, .28 + level * .26 + reflection * .32);
    final plate = mix(
      base,
      tint,
      .11 + level * .035 + depth * .14 + reflection * .08,
    );
    final paint = Paint();

    void disk(double radius, Gradient gradient, [Offset at = center]) {
      paint.shader = gradient.createShader(
        Rect.fromCircle(center: at, radius: radius),
      );
      canvas.drawCircle(at, radius, paint);
    }

    // Короткая тень снизу отличает кнопку от рисунка на обоях.
    disk(
      56,
      RadialGradient(
        colors: [
          black.withValues(alpha: dark ? .65 : .17),
          black.withValues(alpha: 0),
        ],
        stops: const [.89, 1],
      ),
      const Offset(0, 2),
    );
    disk(
      54,
      LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          mix(rim, white, dark ? .38 : .95),
          mix(rim, base, .5),
          mix(rim, white, dark ? .15 : .38),
        ],
      ),
    );
    disk(
      53.3,
      RadialGradient(
        center: const Alignment(.12, .5),
        radius: .78,
        colors: [
          mix(rim, white, dark ? .20 : .82),
          mix(rim, base, .26),
          mix(rim, black, dark ? .80 : .26),
        ],
        stops: const [.22, .67, 1],
      ),
    );

    // В ожидании здесь только дуга. Замкнутая полоса света и её
    // отражение на клавише появляются с событием connected.
    if (level > 0) {
      canvas.drawCircle(
        center,
        51,
        Paint()
          ..color = light.withValues(alpha: level)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }
    final key = Offset(0, -1.2 + 1.6 * depth);
    canvas.scale(1 - .025 * depth);
    disk(
      48.9,
      LinearGradient(
        begin: const Alignment(-.2, -1),
        end: const Alignment(.35, 1),
        colors: [
          mix(plate, white, dark ? .25 : 1),
          mix(plate, black, dark ? .32 : .10),
          mix(plate, black, dark ? .78 : .24),
        ],
      ),
    );
    disk(
      48.15,
      SweepGradient(
        colors: [
          mix(rim, white, dark ? .08 : .58),
          mix(rim, white, dark ? .55 : .95),
          mix(rim, black, dark ? .28 : .12),
          mix(rim, white, dark ? .4 : .82),
          mix(rim, white, dark ? .9 : 1),
          mix(rim, white, dark ? .17 : .84),
          mix(rim, white, dark ? .08 : .58),
        ],
        stops: const [0, .13, .32, .53, .64, .82, 1],
      ),
      key,
    );
    disk(
      47.25,
      RadialGradient(
        center: Alignment(-.42 + depth * .26, -.91 - depth * .18),
        radius: 1.05,
        colors: [
          mix(mix(plate, tint, .15), white, dark ? .3 : .99),
          mix(plate, white, dark ? .075 : .72),
          mix(plate, black, dark ? .19 : .015),
          mix(plate, tint, dark ? .48 : .23),
        ],
        stops: const [0, .44, .80, 1],
      ),
      key,
    );

    final mark = Path()
      ..addArc(
        Rect.fromCircle(center: key + const Offset(0, 1.3), radius: 16.4),
        -math.pi * .33,
        math.pi * 1.66,
      )
      ..moveTo(0, key.dy - 20.2)
      ..lineTo(0, key.dy - 2);
    final ink = failed
        ? accent
        : dark
        ? const Color(0xfff6f5ff)
        : const Color(0xff302e3d);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4.35;
    canvas
      ..drawPath(
        mark.shift(const Offset(0, .9)),
        pen..color = (dark ? black : white).withValues(alpha: .64),
      )
      ..drawPath(
        mark,
        pen
          ..color = enabled
              ? mix(ink, light, level * .42)
              : mix(ink, plate, .58),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_PowerSurface old) =>
      dark != old.dark ||
      accent != old.accent ||
      light != old.light ||
      level != old.level ||
      reflection != old.reflection ||
      depth != old.depth ||
      enabled != old.enabled ||
      failed != old.failed;
}
