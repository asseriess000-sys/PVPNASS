import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/domain/settings/season_calendar.dart';

/// Небольшие векторные иллюстрации для каталога и кольца подключения.
/// Система координат от -50 до 50. При смене палитры меняется подсветка,
/// а материалы сохраняют свои оттенки на тёмном и светлом фоне.
class SeasonEmblemPainter extends CustomPainter {
  const SeasonEmblemPainter(
    this.scene,
    this.accent, {
    required this.dark,
    this.badge = false,
  });
  final DecorScene scene;
  final Color accent;
  final bool dark;
  final bool badge;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final scale = size.shortestSide / 100;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(scale);
    _Ink(canvas, accent, dark).paint(scene, badge: badge);
    canvas.restore();
  }

  @override
  bool shouldRepaint(SeasonEmblemPainter old) =>
      old.scene != scene ||
      old.accent != accent ||
      old.dark != dark ||
      old.badge != badge;
}

const _snow = Color(0xfff1fbff);
const _gold = Color(0xffffb54d);
const _ivory = Color(0xffffedba);
const _rose = Color(0xffff6488);
const _berry = Color(0xffdf2349);
const _mint = Color(0xff76dfac);
const _pine = Color(0xff147963);
const _aqua = Color(0xff6edcff);

class _Ink {
  _Ink(this.c, this.accent, this.dark);
  final Canvas c;
  final Color accent;
  final bool dark;
  Color blend(Color a, Color b, double t) => Color.lerp(a, b, t)!;
  Paint fill(Color color) => Paint()..color = color;
  Paint stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..strokeWidth = width;
  Paint silk(Rect area, Color light, Color shade) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [light, shade],
    ).createShader(area);
  Paint pearl(Rect area, Color light, Color shade) =>
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.36, -.56),
          radius: .94,
          colors: [blend(light, _snow, .58), light, shade],
          stops: const [0, .28, 1],
        ).createShader(area);
  void dot(double x, double y, double r, Color color) =>
      c.drawCircle(Offset(x, y), r, fill(color));
  void line(
    double x,
    double y,
    double u,
    double v,
    Color color,
    double width,
  ) => c.drawLine(Offset(x, y), Offset(u, v), stroke(color, width));
  void pose(
    double x,
    double y,
    double angle,
    double zoom,
    void Function() draw,
  ) {
    c
      ..save()
      ..translate(x, y)
      ..rotate(angle)
      ..scale(zoom);
    draw();
    c.restore();
  }

  void gem(Path p, Color light, Color shade, {bool sphere = false}) {
    final frame = p.getBounds();
    c
      ..drawPath(
        p,
        sphere ? pearl(frame, light, shade) : silk(frame, light, shade),
      )
      ..drawPath(p, stroke((dark ? _snow : shade).withValues(alpha: .56), 1));
  }

  Path points(int count, double r, double inner, {double turn = -math.pi / 2}) {
    final p = Path();
    for (var i = 0; i < 2 * count; i++) {
      final a = turn + math.pi * i / count;
      final rad = i.isEven ? r : inner;
      final x = rad * math.cos(a);
      final y = rad * math.sin(a);
      if (i == 0) {
        p.moveTo(x, y);
      } else {
        p.lineTo(x, y);
      }
    }
    return p..close();
  }

  void glint(double x, double y, double r, {Color tint = _snow}) =>
      pose(x, y, 0, 1, () {
        c.drawPath(points(4, r, r * .18), fill(tint));
      });
  void leaf(Color top, Color bottom) {
    final p = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(-19, -18, 0, -38)
      ..quadraticBezierTo(19, -23, 0, 0)
      ..close();
    gem(p, top, bottom);
    line(0, 0, 0, -27, _ivory.withValues(alpha: .56), 1.2);
  }

  void petals(int count, Color tip, Color base, {bool pointed = false}) {
    for (var i = 0; i < count; i++) {
      pose(0, 0, math.pi * 2 * i / count, 1, () {
        if (pointed) {
          leaf(tip, base);
        } else {
          final p = Path()
            ..moveTo(0, 1)
            ..cubicTo(-16, -11, -18, -37, -5, -38)
            ..quadraticBezierTo(-2, -39, 0, -34)
            ..quadraticBezierTo(2, -39, 7, -38)
            ..cubicTo(19, -36, 15, -9, 0, 1)
            ..close();
          gem(p, tip, base);
          line(0, -5, 0, -23, _snow.withValues(alpha: .34), 1);
        }
      });
    }
    final center = Rect.fromCircle(center: Offset.zero, radius: 9);
    c.drawOval(center, pearl(center, _ivory, _gold));
    for (var i = 0; i < 7; i++) {
      final a = math.pi * 2 * i / 7;
      dot(5 * math.cos(a), 5 * math.sin(a), 1, const Color(0xffc67429));
    }
  }

  void evergreen(double x, double y, double turn, double scale) {
    pose(x, y, turn, scale, () {
      line(0, 0, 0, -39, _pine, 3.8);
      for (var i = 0; i < 6; i++) {
        final y = -i * 5.0;
        for (final sign in [-1, 1]) {
          line(0, y, sign * (15 - i * 1.35), y - 13, _pine, 3.5);
          line(
            0,
            y - 3,
            sign * (13 - i * 1.4),
            y - 17,
            i.isEven ? _mint : const Color(0xff3bb391),
            2.2,
          );
        }
      }
      line(0, -31, 0, -46, _mint, 2.1);
    });
  }

  void snowflake() {
    for (var i = 0; i < 6; i++) {
      pose(0, 0, math.pi / 3 * i, 1, () {
        line(0, 0, 0, -41, dark ? _aqua : const Color(0xff2183db), 5.5);
        for (final side in [-1, 1]) {
          line(0, -22, side * 10, -32, dark ? _snow : _aqua, 4.8);
          line(0, -12, side * 9, -17, _aqua, 3.5);
        }
        dot(0, -40, 3.2, dark ? _snow : accent);
      });
    }
    gem(points(6, 15, 9), _snow, accent, sphere: true);
  }

  void globe() {
    const ball = Rect.fromLTWH(-35, -43, 70, 70);
    c
      ..drawOval(
        ball,
        pearl(ball, blend(_aqua, accent, .34), const Color(0xff17246a)),
      )
      ..save()
      ..clipPath(Path()..addOval(ball));
    for (var i = 0; i < 24; i++) {
      dot(
        (i * 31 % 63) - 31.0,
        (i * 17 % 63) - 39.0,
        i % 3 == 0 ? 1.5 : .85,
        _snow.withValues(alpha: .74),
      );
    }
    c.drawOval(
      const Rect.fromLTWH(-48, 7, 96, 28),
      silk(ball, _snow, const Color(0xffc3e3ff)),
    );
    line(0, 1, 0, 15, const Color(0xff9a3927), 5);
    for (final i in [2, 1, 0]) {
      final y = -30.0 + 10 * i;
      final w = 10.0 + 5 * i;
      final p = Path()
        ..moveTo(0, y)
        ..quadraticBezierTo(w * .44, y + 12, w, y + 20)
        ..quadraticBezierTo(0, y + 26, -w, y + 20)
        ..quadraticBezierTo(-w * .44, y + 12, 0, y)
        ..close();
      gem(p, _mint, const Color(0xff086453));
      c.drawPath(
        Path()
          ..moveTo(-w, y + 20)
          ..quadraticBezierTo(1, y + 25, w, y + 20),
        stroke(_snow, 1.9),
      );
      dot(-w * .45, y + 16, 2, i.isEven ? _berry : _gold);
      dot(w * .41, y + 14, 1.65, i.isEven ? _gold : _rose);
    }
    pose(0, -29, 0, 1, () => gem(points(5, 7, 3.6), _ivory, _gold));
    c
      ..restore()
      ..drawOval(ball, stroke(_snow.withValues(alpha: .9), 2))
      ..drawArc(
        ball.deflate(5),
        -2.95,
        .76,
        false,
        stroke(_snow.withValues(alpha: .74), 3.7),
      );
    final plinth = Path()
      ..moveTo(-22, 20)
      ..lineTo(22, 20)
      ..lineTo(30, 36)
      ..lineTo(-30, 36)
      ..close();
    gem(plinth, _rose, const Color(0xff8d1639));
    line(-28, 36, 28, 36, _gold, 4);
    line(-22, 21, 22, 21, _ivory, 3);
    for (final x in [-12.0, 0.0, 12.0]) {
      glint(x, 28, 3.4, tint: _ivory);
    }
  }

  void cap() {
    final hat = Path()
      ..moveTo(-33, 24)
      ..quadraticBezierTo(-34, -22, -5, -33)
      ..cubicTo(13, -40, 34, -23, 38, 5)
      ..lineTo(30, 8)
      ..quadraticBezierTo(13, -9, 14, -3)
      ..quadraticBezierTo(21, 9, 22, 23)
      ..close();
    gem(hat, const Color(0xffff7369), const Color(0xffad0933));
    c.drawPath(
      Path()
        ..moveTo(15, -2)
        ..quadraticBezierTo(6, -14, 2, -14)
        ..lineTo(18, 12)
        ..close(),
      fill(const Color(0xff900a2c).withValues(alpha: .65)),
    );
    for (final x in [-22.0, -11.0, 0.0, 11.0]) {
      glint(x, 4 + (x + 20) * .13, 3.2, tint: _ivory);
    }
    final trim = Path()
      ..moveTo(-35, 14)
      ..quadraticBezierTo(-10, 6, 23, 16)
      ..cubicTo(33, 18, 31, 37, 21, 34)
      ..quadraticBezierTo(-7, 25, -36, 34)
      ..cubicTo(-47, 34, -46, 17, -35, 14)
      ..close();
    gem(trim, _snow, const Color(0xffbfd8ec));
    const pom = Rect.fromLTWH(22, -6, 25, 25);
    c.drawOval(pom, pearl(pom, _snow, const Color(0xff90badd)));
  }

  void heart(Color light, Color shade) {
    final p = Path()
      ..moveTo(0, 35)
      ..cubicTo(-58, -3, -28, -51, 0, -23)
      ..cubicTo(28, -51, 58, -3, 0, 35)
      ..close();
    gem(p, light, shade, sphere: true);
    c.drawPath(
      Path()
        ..moveTo(-23, -10)
        ..quadraticBezierTo(-22, -21, -14, -21),
      stroke(_snow.withValues(alpha: .85), 3.5),
    );
  }

  void bell() {
    dot(0, 33, 7, _gold);
    final p = Path()
      ..moveTo(-31, 26)
      ..cubicTo(-12, 10, -32, -22, 0, -24)
      ..cubicTo(32, -22, 12, 10, 31, 26)
      ..close();
    gem(p, _ivory, const Color(0xffd97014), sphere: true);
    line(-32, 26, 32, 26, _gold, 7);
    line(-29, 24, 29, 24, _ivory, 2);
    for (final s in [-1.0, 1.0]) {
      final bow = Path()
        ..moveTo(0, -23)
        ..cubicTo(s * 35, -60, s * 41, 0, 0, -23)
        ..close();
      gem(bow, _rose, _berry);
    }
    dot(0, -24, 7, _berry);
    line(-13, -3, -14, 10, _ivory, 3);
  }

  void orbit() {
    final ring = Rect.fromCenter(center: Offset.zero, width: 96, height: 25);
    c.drawOval(ring, stroke(_gold, 6));
    const ball = Rect.fromLTWH(-29, -29, 58, 58);
    c
      ..drawOval(
        ball,
        pearl(ball, _aqua, blend(accent, const Color(0xff172971), .36)),
      )
      ..drawArc(ring, 0, math.pi, false, stroke(_ivory, 5))
      ..drawArc(ring.inflate(3), 0, math.pi, false, stroke(_gold, 1.3));
    glint(35, -21, 8, tint: _gold);
    glint(-35, -33, 4.5);
    dot(-22, 31, 3, _aqua);
  }

  void clock() {
    final circle = Rect.fromCircle(center: Offset.zero, radius: 32);
    c
      ..drawOval(circle, pearl(circle, accent, const Color(0xff071440)))
      ..drawOval(circle, stroke(_gold, 5));
    for (var i = 0; i < 12; i++) {
      pose(0, 0, math.pi * i / 6, 1, () => line(0, -27, 0, -23, _ivory, 2.2));
    }
    line(0, 0, -5, -21, _snow, 3.6);
    line(0, 0, 0, -14, _gold, 4);
    dot(0, 0, 3.6, _ivory);
    evergreen(-11, 33, -1.05, .82);
    evergreen(10, 33, 1.18, .74);
    dot(0, 31, 5, _berry);
    dot(8, 29, 3.6, _rose);
  }

  void ribbons(bool circle) {
    final colors = [_snow, const Color(0xff538dfd), const Color(0xfff25367)];
    for (final (i, color) in colors.indexed) {
      if (circle) {
        pose(0, 0, math.pi * 2 * i / 3, 1, () {
          c.drawPath(
            Path()
              ..moveTo(-32, 10)
              ..cubicTo(-41, -54, 41, -54, 22, -4),
            stroke(color, 9),
          );
          dot(0, -15, 6, color);
        });
      } else {
        final y = i * 13 - 13.0;
        final ribbon = Path()
          ..moveTo(-41, y)
          ..cubicTo(-5, y - 37, 0, y + 30, 41, y - 9)
          ..lineTo(41, y + 6)
          ..cubicTo(0, y + 45, -5, y - 22, -41, y + 15)
          ..close();
        gem(
          ribbon,
          blend(color, _snow, .24),
          blend(color, const Color(0xff232c5c), .22),
        );
      }
    }
  }

  void paint(DecorScene scene, {required bool badge}) {
    switch (scene) {
      case DecorScene.winter:
        snowflake();
      case DecorScene.spring:
        pose(3, 14, 1.3, 1, () => leaf(_mint, _pine));
        pose(
          -2,
          -3,
          -.25,
          .84,
          () => petals(5, const Color(0xffffdfe7), _rose),
        );
        pose(25, 18, .26, .4, () => petals(5, _snow, _rose));
      case DecorScene.summer:
        pose(0, 0, .24, 1.08, () => petals(13, _ivory, _gold, pointed: true));
        pose(
          0,
          0,
          0,
          .78,
          () => petals(13, _gold, const Color(0xffed7822), pointed: true),
        );
        final center = Rect.fromCircle(center: Offset.zero, radius: 14);
        c.drawOval(
          center,
          pearl(center, const Color(0xffba702f), const Color(0xff422141)),
        );
        for (var i = 1; i < 20; i++) {
          final t = i * 2.4;
          final r = 2.6 * math.sqrt(i);
          dot(r * math.sin(t), r * math.cos(t), 1, _gold);
        }
      case DecorScene.autumn:
        final path = Path()
          ..moveTo(0, -45)
          ..lineTo(9, -28)
          ..lineTo(18, -33)
          ..lineTo(14, -9)
          ..lineTo(27, -18)
          ..lineTo(28, -11)
          ..lineTo(43, -15)
          ..lineTo(37, 3)
          ..lineTo(42, 6)
          ..lineTo(21, 19)
          ..lineTo(24, 28)
          ..lineTo(0, 24)
          ..lineTo(-24, 28)
          ..lineTo(-21, 19)
          ..lineTo(-42, 6)
          ..lineTo(-37, 3)
          ..lineTo(-43, -15)
          ..lineTo(-28, -11)
          ..lineTo(-27, -18)
          ..lineTo(-14, -9)
          ..lineTo(-18, -33)
          ..lineTo(-9, -28)
          ..close();
        gem(path, const Color(0xffffce4d), const Color(0xffd13125));
        line(0, 40, 0, -31, _ivory, 2);
        for (final sign in [-1, 1]) {
          line(0, 17, 29.0 * sign, -5, _ivory, 1.6);
          line(0, 0, 9.0 * sign, -14, _ivory, 1.2);
        }
      case DecorScene.newYear:
        if (badge) {
          cap();
        } else {
          globe();
        }
      case DecorScene.christmas:
        pose(
          0,
          0,
          math.pi / 4,
          .7,
          () => gem(points(4, 49, 10), _ivory, _gold),
        );
        gem(points(4, 46, 15), _snow, _gold);
        gem(points(4, 28, 8), _ivory, const Color(0xffe89018));
        glint(0, 0, 17);
        glint(29, -21, 6, tint: _gold);
        glint(-31, 11, 4, tint: _gold);
      case DecorScene.oldNewYear:
        clock();
      case DecorScene.hearts:
        pose(-9, 0, -.27, 1, () => heart(_rose, _berry));
        pose(
          21,
          14,
          .2,
          .62,
          () => heart(const Color(0xffffb1d5), blend(accent, _berry, .4)),
        );
      case DecorScene.defender:
        evergreen(0, 38, -1.16, .83);
        evergreen(0, 38, 1.16, .83);
        pose(0, -6, 0, 1, () {
          gem(points(5, 37, 19), _ivory, const Color(0xffd98b22));
          gem(points(5, 27, 13), _gold, const Color(0xffe98532));
          glint(-5, -5, 9);
        });
      case DecorScene.maslenitsa:
        gem(points(15, 46, 29), _ivory, const Color(0xffff713b));
        const ball = Rect.fromLTWH(-26, -26, 52, 52);
        c
          ..drawOval(ball, pearl(ball, _ivory, _gold))
          ..drawOval(ball, stroke(_snow, 1.8));
        for (final side in [-1, 1]) {
          dot(9.0 * side, -4, 2.4, const Color(0xff994523));
          dot(15.0 * side, 3, 3.8, _rose.withValues(alpha: .58));
        }
        c.drawArc(
          const Rect.fromLTWH(-9, -5, 18, 16),
          .32,
          2.5,
          false,
          stroke(const Color(0xff994523), 2),
        );
      case DecorScene.tulips:
        line(0, 37, 0, -5, _pine, 4);
        pose(2, 37, -.81, 1.11, () => leaf(_mint, _pine));
        pose(0, 36, .57, 1.22, () => leaf(_mint, _pine));
        final bloom = Path()
          ..moveTo(0, 11)
          ..cubicTo(28, 6, 25, -20, 23, -34)
          ..lineTo(9, -22)
          ..lineTo(0, -43)
          ..lineTo(-8, -22)
          ..lineTo(-25, -33)
          ..cubicTo(-27, -15, -24, 8, 0, 11)
          ..close();
        gem(bloom, const Color(0xffffb5cb), _berry);
        c.drawPath(
          Path()
            ..moveTo(-22, -29)
            ..quadraticBezierTo(3, -21, 0, 8)
            ..quadraticBezierTo(2, -23, 22, -31),
          stroke(const Color(0xffffaec2), 1.6),
        );
      case DecorScene.space:
        pose(0, 0, -.43, 1, orbit);
      case DecorScene.easter:
        final p = Path()
          ..moveTo(0, -43)
          ..cubicTo(25, -43, 49, 38, 0, 38)
          ..cubicTo(-49, 38, -25, -43, 0, -43)
          ..close();
        gem(p, _rose, const Color(0xff9f265f), sphere: true);
        c
          ..save()
          ..clipPath(p);
        for (final y in [-12.0, 12.0]) {
          line(-30, y, 30, y, _gold, 4);
          line(-30, y + 1, 30, y + 1, _snow, 1);
        }
        for (final x in [-18.0, 0.0, 18.0]) {
          glint(x, 0, 8, tint: _ivory);
        }
        c.restore();
        pose(21, 27, .56, .45, () => petals(7, _snow, _ivory, pointed: true));
      case DecorScene.mayDay:
        pose(-15, 36, .38, 1, () {
          line(0, 0, 0, -60, _pine, 3);
          for (var i = 0; i < 3; i++) {
            pose(
              0,
              -9.0 - i * 14,
              i.isEven ? -1.1 : 1.04,
              .87,
              () => leaf(_mint, _pine),
            );
          }
        });
        pose(10, -21, .6, .54, () => petals(5, _snow, _rose));
      case DecorScene.victory:
        line(-16, 40, 6, -14, _pine, 4);
        pose(-10, 26, -.59, .78, () => leaf(_mint, _pine));
        pose(-12, 33, .93, .95, () => leaf(_mint, _pine));
        for (var i = 0; i < 3; i++) {
          pose(
            6,
            -15,
            i * .4,
            .79 - i * .19,
            () => gem(
              points(14, 39, 29),
              i == 0 ? _berry : _rose,
              const Color(0xff9c0a23),
              sphere: true,
            ),
          );
        }
      case DecorScene.childhood:
        for (final (x, y, color) in [
          (-22.0, -6.0, _rose),
          (21.0, -7.0, _gold),
          (0.0, -22.0, _aqua),
        ]) {
          final p = Path()
            ..moveTo(x, y + 21)
            ..quadraticBezierTo(x * .7, y + 28, 0, 34);
          final balloon = Rect.fromCenter(
            center: Offset(x, y),
            width: 34,
            height: 41,
          );
          c
            ..drawPath(p, stroke(dark ? _snow : accent, 1.4))
            ..drawOval(
              balloon,
              pearl(balloon, color, blend(accent, color, .58)),
            );
          dot(x - 8, y - 7, 3, _snow);
        }
        dot(0, 34, 4, _rose);
      case DecorScene.russia:
        ribbons(false);
      case DecorScene.student:
        final capBase = Path()
          ..moveTo(-28, -7)
          ..lineTo(-26, 18)
          ..quadraticBezierTo(0, 37, 26, 18)
          ..lineTo(28, -7)
          ..close();
        gem(capBase, const Color(0xff5066bf), const Color(0xff171b55));
        final top = Path()
          ..moveTo(-46, -12)
          ..lineTo(-1, -33)
          ..lineTo(46, -12)
          ..lineTo(0, 9)
          ..close();
        gem(top, const Color(0xff7c9aff), const Color(0xff232769));
        line(1, -12, 34, -3, _gold, 3);
        line(34, -3, 34, 19, _gold, 2.4);
        dot(0, -12, 4, _ivory);
        gem(
          Path()
            ..moveTo(34, 12)
            ..lineTo(40, 28)
            ..lineTo(29, 28)
            ..close(),
          _ivory,
          _gold,
        );
        dot(34, 15, 3.8, _gold);
        glint(-33, 23, 9, tint: _gold);
      case DecorScene.youth:
        // Бумажный самолёт с контрастным сгибом и тёплым следом.
        pose(2, -3, -.17, 1, () {
          final wing = Path()
            ..moveTo(-45, 0)
            ..lineTo(42, -30)
            ..lineTo(10, 36)
            ..lineTo(-10, 14)
            ..lineTo(-28, 25)
            ..lineTo(-23, 9)
            ..close();
          gem(wing, _snow, const Color(0xff408bee));
          gem(
            Path()
              ..moveTo(-23, 9)
              ..lineTo(42, -30)
              ..lineTo(-10, 14)
              ..lineTo(-28, 25)
              ..close(),
            const Color(0xff67e9fd),
            const Color(0xff1453bd),
          );
          line(41, -29, -10, 14, _snow, 1.8);
        });
        line(-26, 30, -38, 37, _gold, 3);
        glint(-20, -26, 9, tint: _gold);
        glint(29, 20, 7, tint: _rose);
      case DecorScene.family:
        pose(
          -13,
          6,
          -.3,
          .8,
          () => petals(10, _snow, blend(_aqua, _snow, .72), pointed: true),
        );
        pose(19, -13, .45, .65, () => petals(10, _snow, _ivory, pointed: true));
        pose(16, 21, .2, .52, () => leaf(_mint, _pine));
      case DecorScene.school:
        pose(0, 0, .3, 1, bell);
      case DecorScene.father:
        gem(
          Path()..addOval(const Rect.fromLTWH(-39, -39, 78, 78)),
          const Color(0xff6ba5fe),
          const Color(0xff283a88),
          sphere: true,
        );
        final shirt = Path()
          ..moveTo(-20, -23)
          ..lineTo(20, -23)
          ..lineTo(8, 28)
          ..lineTo(-8, 28)
          ..close();
        gem(shirt, _snow, const Color(0xffb5cced));
        for (final sign in [-1, 1]) {
          pose(0, -5, sign > 0 ? 0 : math.pi, 1, () {
            final wing = Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(27, -25, 27, -11)
              ..lineTo(27, 11)
              ..quadraticBezierTo(27, 25, 0, 0)
              ..close();
            gem(wing, _rose, const Color(0xffac163b), sphere: true);
            line(7, 0, 17, -2, const Color(0xffbb1d45), 2.3);
          });
        }
        dot(0, -5, 7, _berry);
        dot(0, 12, 2.6, const Color(0xff263773));
        dot(0, 22, 2.6, const Color(0xff263773));
        glint(30, -29, 11, tint: _gold);
      case DecorScene.unity:
        ribbons(true);
      case DecorScene.mother:
        heart(const Color(0xffffaac2), _berry);
        pose(20, 18, .4, .58, () => petals(6, _snow, _ivory));
    }
  }
}
