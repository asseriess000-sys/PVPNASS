import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/domain/settings/season_calendar.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/ui/seasonal/season_emblem.dart';
import 'package:pvpnass/ui/seasonal/season_preferences.dart';
import 'package:pvpnass/ui/widgets/ambient_clock.dart';

part 'snow_sprites.dart';

/// Никаких собственных жестов или подписей поверх главного действия.
class SeasonPower extends ConsumerWidget {
  const SeasonPower({
    required this.child,
    required this.style,
    required this.phase,
    super.key,
  });
  final Widget child;
  final Map<String, String> style;
  final VpnPhase phase;
  bool get visible => style['buttonBadge'] != 'off';
  double get badgeScale {
    final key = switch (phase) {
      VpnPhase.connected => 'on',
      VpnPhase.connecting || VpnPhase.disconnecting => 'busy',
      VpnPhase.disconnected => 'off',
      VpnPhase.error => null,
    };
    if (key == null || style[key] == null) return 1;
    // У картинки размер меньше области касания. Декор следует за верхним
    // краем стикера даже при смене состояния или уменьшении масштаба.
    final percent = (int.tryParse(style['buttonArtSize'] ?? '') ?? 65).clamp(
      30,
      100,
    );
    return (72 / 116 * percent / 65).clamp(.42, 1);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!visible) return child;
    final look = ref.watch(seasonalLookProvider);
    final scene = look.scene;
    final theme = Theme.of(context);
    if (scene == null || look.level == DecorLevel.quiet) return child;
    final hat = scene == DecorScene.newYear;
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Center(
                child: FractionallySizedBox(
                  widthFactor: badgeScale,
                  heightFactor: badgeScale,
                  child: Align(
                    alignment: hat
                        ? const Alignment(.93, -1.27)
                        : const Alignment(.91, -.92),
                    child: FractionallySizedBox(
                      widthFactor: hat ? 0.38 : .23,
                      heightFactor: hat ? 0.38 : .23,
                      child: Transform.rotate(
                        angle: hat ? 0.35 : 0,
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: SeasonEmblemPainter(
                              scene,
                              theme.colorScheme.secondary,
                              dark: theme.brightness == Brightness.dark,
                              badge: true,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class SeasonalSky extends StatefulWidget {
  const SeasonalSky({
    required this.scene,
    required this.level,
    required this.animated,
    this.preview = false,
    super.key,
  });
  final DecorScene scene;
  final DecorLevel level;
  final bool animated;
  final bool preview;
  @override
  State<SeasonalSky> createState() => _SeasonalSkyState();
}

class _SeasonalSkyState extends State<SeasonalSky> {
  _SnowSprites? _sprites;
  final clock = AmbientClock(
    const Duration(seconds: 24),
    const Duration(milliseconds: 58),
  );
  @override
  void dispose() {
    _sprites?.dispose();
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    clock.update(context, active: widget.animated);
    final top = widget.preview ? 0.0 : MediaQuery.paddingOf(context).top;
    if (widget.preview || !_Weather.isCold(widget.scene)) {
      _sprites?.dispose();
      _sprites = null;
    } else if (widget.animated) {
      _sprites ??= _SnowSprites();
    }
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          isComplex: true,
          willChange: widget.animated,
          painter: _Weather(
            scene: widget.scene,
            level: widget.level,
            dark: theme.brightness == Brightness.dark,
            accent: theme.colorScheme.secondary,
            phase: clock.animation,
            sprites: _sprites,
            scale: MediaQuery.devicePixelRatioOf(context),
            top: top,
            preview: widget.preview,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _Weather extends CustomPainter {
  _Weather({
    required this.scene,
    required this.level,
    required this.dark,
    required this.accent,
    required this.phase,
    required this.sprites,
    required this.scale,
    required this.top,
    required this.preview,
  }) : super(repaint: phase);
  final DecorScene scene;
  final DecorLevel level;
  final bool dark;
  final Color accent;
  final Animation<double> phase;
  final _SnowSprites? sprites;
  final double scale;
  final double top;
  final bool preview;
  static const double tau = math.pi * 2;
  static const gold = Color(0xffffb447);
  static const green = Color(0xff53ccac);
  static const pink = Color(0xffff7e9f);
  static const azure = Color(0xff71c6ff);
  static const white = Color(0xfff0f8ff);
  static const blue = Color(0xff629cff);
  static const red = Color(0xffec4651);
  static const lemon = Color(0xfff0d26c);
  bool get cold => isCold(scene);
  static bool isCold(DecorScene scene) => switch (scene) {
    DecorScene.winter ||
    DecorScene.student ||
    DecorScene.newYear ||
    DecorScene.christmas ||
    DecorScene.oldNewYear => true,
    _ => false,
  };
  bool get night => switch (scene) {
    DecorScene.space ||
    DecorScene.youth ||
    DecorScene.summer ||
    DecorScene.christmas ||
    DecorScene.oldNewYear ||
    DecorScene.victory ||
    DecorScene.defender => true,
    _ => false,
  };
  List<Color> get palette => switch (scene) {
    DecorScene.newYear => [pink, gold, green, accent, azure, gold],
    DecorScene.christmas ||
    DecorScene.oldNewYear => [gold, white, lemon, accent],
    DecorScene.winter || DecorScene.student => [azure, white, accent],
    DecorScene.father => [blue, azure, gold],
    DecorScene.youth => [pink, azure, green, gold],
    DecorScene.spring ||
    DecorScene.tulips ||
    DecorScene.mother ||
    DecorScene.hearts => [pink, const Color(0xffffb8c2), accent],
    DecorScene.autumn => [gold, const Color(0xfff76d35), red, lemon],
    DecorScene.summer ||
    DecorScene.maslenitsa ||
    DecorScene.family => [gold, lemon, green],
    DecorScene.space => [azure, accent, gold],
    DecorScene.defender || DecorScene.victory => [gold, red, lemon],
    DecorScene.unity || DecorScene.russia => [white, blue, red],
    DecorScene.mayDay => [green, lemon, white],
    _ => [pink, blue, gold, green, accent],
  };

  static double seed(int i, int slot) {
    final s = math.sin(i * 12.9898 + slot * 78.233 + 41) * 43758.5453;
    return s - s.floor();
  }

  void glow(Canvas canvas, Offset center, double radius, Color color) {
    final box = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
            .createShader(box),
    );
  }

  void garland(
    Canvas canvas,
    Size size,
    List<Color> colors, {
    bool snapshot = false,
  }) {
    final loops = (size.width / (preview ? 165 : 194)).round().clamp(1, 12);
    final count =
        loops *
        (level == DecorLevel.rich
            ? 10
            : level == DecorLevel.quiet
            ? 6
            : 8);
    final y0 = preview ? 4.0 : math.max(top - 2, 1);
    final wave = preview ? 6.0 : 3.6;
    double y(double x) =>
        y0 + wave * (1 - math.cos(tau * (x / size.width * loops + .19)));
    final cord = Path()..moveTo(0, y(0));
    for (double x = 2; x < size.width; x += 3) {
      cord.lineTo(x, y(x));
    }
    cord.lineTo(size.width, y(size.width));
    final cable = Color.lerp(
      dark ? const Color(0xff749389) : const Color(0xff264755),
      accent,
      .24,
    )!;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = cable.withValues(alpha: .77)
      ..strokeWidth = 1.15;
    canvas.drawPath(cord, line);
    for (var i = 0; i < count; i++) {
      final x = (i + .52) * size.width / count;
      final h = y(x);
      final center = Offset(x, h + (preview ? 6.7 : 5.2));
      final pulse = snapshot
          ? .83
          : .77 + .23 * math.sin(phase.value * tau * 5 + 1.26 * i);
      final color = colors[i % colors.length];
      final bright = Color.lerp(color, white, .28 * pulse)!;
      final vivid = level == DecorLevel.rich;
      final r = preview
          ? 3.2
          : vivid
          ? 3.05
          : 2.55;
      if (level != DecorLevel.quiet && !snapshot) {
        glow(
          canvas,
          center,
          r * 4.9,
          color.withValues(alpha: pulse * (dark ? 0.55 : .28)),
        );
      }
      final bulb = Rect.fromCenter(
        center: center,
        width: r * 2,
        height: r * 2.85,
      );
      canvas
        ..drawLine(Offset(x, h), center, line..strokeWidth = 1.5)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(x, h + 1.9),
              width: r * 1.41,
              height: 2.5,
            ),
            const Radius.circular(.65),
          ),
          Paint()..color = cable,
        )
        ..drawOval(
          bulb,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-.26, -.1),
              radius: .79,
              colors: [
                Color.lerp(white, bright, .42)!,
                color,
                Color.lerp(color, Colors.black, .3)!,
              ],
              stops: const [0, .62, 1],
            ).createShader(bulb),
        )
        ..drawCircle(
          center.translate(-r * .34, -.6),
          .82,
          Paint()..color = white.withValues(alpha: pulse),
        );
    }
  }

  static void flake(
    Canvas c,
    Offset pos,
    double radius,
    Color color,
    double angle,
  ) {
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * .21
      ..strokeCap = StrokeCap.round;
    c
      ..save()
      ..translate(pos.dx, pos.dy)
      ..rotate(angle);
    for (var k = 0; k < 6; k++) {
      c
        ..drawLine(Offset.zero, Offset(radius, 0), pen)
        ..drawLine(
          Offset(.53 * radius, 0),
          Offset(.76 * radius, -.25 * radius),
          pen,
        )
        ..drawLine(
          Offset(.53 * radius, 0),
          Offset(.76 * radius, .25 * radius),
          pen,
        )
        ..rotate(tau / 6);
    }
    c.restore();
  }

  void petal(Canvas c, Offset pos, double radius, Color color, double angle) {
    final maple = scene == DecorScene.autumn || scene == DecorScene.school;
    c
      ..save()
      ..translate(pos.dx, pos.dy)
      ..rotate(angle)
      ..scale(radius);
    final shape = maple
        ? (Path()
            ..moveTo(0, -1)
            ..lineTo(.3, -.4)
            ..lineTo(.8, -.52)
            ..lineTo(.61, .05)
            ..lineTo(.97, .14)
            ..lineTo(.37, .59)
            ..lineTo(0, .52)
            ..lineTo(-.37, .59)
            ..lineTo(-.97, .14)
            ..lineTo(-.61, .05)
            ..lineTo(-.8, -.52)
            ..lineTo(-.35, -.4)
            ..close())
        : (Path()
            ..moveTo(0, 1)
            ..cubicTo(-1.3, -.28, -.43, -1.47, 0, -.8)
            ..cubicTo(.59, -1.44, .95, -.2, 0, 1)
            ..close());
    c.drawPath(shape, Paint()..color = color);
    if (maple) {
      c.drawLine(
        const Offset(0, .97),
        const Offset(0, -.64),
        Paint()
          ..color = gold.withValues(alpha: color.a)
          ..strokeWidth = .12,
      );
    }
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final colors = palette;
    final t = phase.value;
    final count = preview
        ? 18
        : (size.width * size.height / 9500).round().clamp(22, 86);
    final intensity = switch (level) {
      DecorLevel.quiet => .42,
      DecorLevel.normal => 1.0,
      DecorLevel.rich => 1.65,
    };
    final dots = Paint();
    final travel = size.height + 28;
    final autumn = scene == DecorScene.autumn || scene == DecorScene.school;
    final strand =
        scene == DecorScene.newYear || scene == DecorScene.oldNewYear;
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    final batch = sprites;
    if (strand) {
      if (batch == null) {
        garland(canvas, size, colors);
      } else {
        batch.garland(canvas, this, size, colors);
      }
    }
    for (var i = 0; i < (count * intensity).round(); i++) {
      final depth = seed(i, 1);
      final horizontal = seed(i, 2);
      final sway = math.sin(t * tau * (1 + i % 3) + i * 2.7);
      final baseX = (i % 3 == 0 || preview)
          ? horizontal
          : (i.isEven ? horizontal * .26 : 1 - horizontal * .26);
      final x = baseX * size.width + sway * 10 * depth;
      final fraction = seed(i, 3);
      final y = night && !cold
          ? fraction * size.height + math.sin(t * tau + i) * 12
          : ((fraction + t * (1 + i % 2)) % 1) * travel - 14;
      final pos = Offset(x, y);
      final nearEdge = math.min(baseX, 1 - baseX) < .22;
      final strength =
          (.25 + depth * .55) * (.75 + .25 * math.sin(t * tau * 4 + i));
      final alpha =
          (strength *
                  (nearEdge || preview ? 0.87 : .42) *
                  (level == DecorLevel.quiet ? 0.68 : 1))
              .clamp(0, 1)
              .toDouble();
      var tone = colors[i % colors.length];
      if (cold) {
        if (!night) tone = dark ? white : const Color(0xff478bdc);
        if (nearEdge && i % 5 == 1 && depth > .25) {
          if (batch != null) {
            batch.add(
              1,
              pos,
              2.4 + 3.1 * depth,
              tone.withValues(alpha: alpha),
              t * tau + i,
            );
            continue;
          }
          flake(
            canvas,
            pos,
            2.4 + 3.1 * depth,
            tone.withValues(alpha: alpha),
            t * tau + i,
          );
        } else {
          final radius = .51 + depth * 1.41;
          if (batch != null) {
            if (depth > .83 && nearEdge) {
              batch.add(2, pos, 6, tone.withValues(alpha: alpha * .38));
            }
            batch.add(0, pos, radius, tone.withValues(alpha: alpha));
            continue;
          }
          if (depth > .83 && nearEdge) {
            glow(canvas, pos, 6, tone.withValues(alpha: alpha * .38));
          }
          canvas.drawCircle(
            pos,
            radius,
            dots..color = tone.withValues(alpha: alpha),
          );
        }
      } else if (night) {
        final radius = .7 + depth * 1.4;
        if (nearEdge && depth > .4) {
          glow(canvas, pos, 4.2 * radius, tone.withValues(alpha: alpha * .78));
        }
        if (i % 4 == 0) {
          final path = Path()
            ..moveTo(x, y - radius * 2.6)
            ..lineTo(x + radius * .51, y - radius * .46)
            ..lineTo(x + radius * 2.1, y)
            ..lineTo(x + radius * .51, y + radius * .46)
            ..lineTo(x, y + radius * 2.6)
            ..lineTo(x - radius * .51, y + radius * .46)
            ..lineTo(x - radius * 2.1, y)
            ..lineTo(x - radius * .51, y - radius * .46)
            ..close();
          canvas.drawPath(path, dots..color = tone.withValues(alpha: alpha));
        } else {
          canvas.drawCircle(
            pos,
            radius,
            dots..color = tone.withValues(alpha: alpha),
          );
        }
      } else {
        if (i % 3 == 0) {
          canvas.drawCircle(
            pos,
            .6 + depth,
            dots..color = tone.withValues(alpha: alpha),
          );
        } else {
          final r = 1.6 + depth * (autumn ? 5.1 : 4);
          petal(
            canvas,
            pos,
            r,
            tone.withValues(alpha: alpha),
            sway + .4 * i + tau * t,
          );
        }
      }
    }
    batch?.flush(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Weather old) =>
      old.scale != scale ||
      old.sprites != sprites ||
      phase != old.phase ||
      old.scene != scene ||
      old.dark != dark ||
      old.preview != preview ||
      old.top != top ||
      old.level != level ||
      old.accent != accent;
}
