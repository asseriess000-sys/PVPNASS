import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const stickerStyles = {
  'grin',
  'bud',
  'sprite',
  'bot',
  'astronaut',
  'fox',
  'owl',
  'dog',
  'eyes',
  'dolphin',
  'duck',
  'panda',
  'cat',
  'ghost',
  'lever',
  'torch',
  'heart',
};

/// Свои векторные стикеры без системного шрифта и загрузки из сети.
class PowerSticker extends StatelessWidget {
  const PowerSticker(
    this.kind,
    this.phase, {
    required this.size,
    this.animate = true,
    super.key,
  });
  final bool animate;
  final String kind;
  final String phase;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      child: TweenAnimationBuilder<double>(
        duration: !animate || MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 330),
        curve: Curves.easeOutBack,
        tween: Tween(
          end: phase == 'on'
              ? 1
              : phase == 'busy'
              ? .5
              : 0,
        ),
        builder: (_, p, child) =>
            CustomPaint(size: Size.square(size), painter: _Mascot(kind, p)),
      ),
    );
  }
}

class _Mascot extends CustomPainter {
  _Mascot(this.kind, this.p);
  final String kind;
  final double p;
  @override
  bool shouldRepaint(_Mascot old) => old.kind != kind || old.p != p;
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 100)
      ..translate(0, -p * 3);
    const ink = Color(0xff211c33);
    const snow = Color(0xfffffbf4);
    const pink = Color(0xffff7097);
    const gold = Color(0xffffc847);
    void oval(double x, double y, double w, double h, Color c) =>
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: w, height: h),
          Paint()..color = c,
        );
    void stroke(double x, double y, double a, double b, double s, Color c) =>
        canvas.drawLine(
          Offset(x, y),
          Offset(a, b),
          Paint()
            ..color = c
            ..strokeWidth = s
            ..strokeCap = StrokeCap.round,
        );
    void heart(double x, double y, double d, Color c) {
      canvas
        ..save()
        ..translate(x, y)
        ..scale(d / 100);
      final path = Path()
        ..moveTo(0, 43)
        ..cubicTo(-98, -17, -22, -69, 0, -29)
        ..cubicTo(22, -69, 98, -17, 0, 43)
        ..close();
      canvas
        ..drawPath(path, Paint()..color = c)
        ..restore();
    }

    final f = p.clamp(0.0, 1.0);
    void smile(double x, double y, double radius) {
      for (final sign in [-1, 1]) {
        final at = x + sign * radius;
        oval(at, y, 7, 3 + f * 10, ink);
        if (f > .4) oval(at - 1, y - 2, 2.4, 2.4, snow);
      }
      canvas.drawArc(
        Rect.fromCenter(center: Offset(x, y + 6), width: 15, height: 5 + f * 8),
        .18,
        math.pi - .36,
        false,
        Paint()
          ..color = ink
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }

    if (kind == 'grin') {
      const disk = Rect.fromLTWH(8, 10, 84, 84);
      canvas.drawOval(
        disk,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.3, -.55),
            radius: .79,
            colors: [Color(0xfffff5ae), Color(0xffffcb31), Color(0xfff18817)],
          ).createShader(disk),
      );
      for (final x in [34.0, 66.0]) {
        oval(x, 38, 24, 9 + 22 * f, snow);
        oval(x, 39, 13, 6 + 14 * f, const Color(0xff1974a9));
        oval(x, 39, 7, 5 + 8 * f, ink);
        oval(x - 2, 36, 3.8, 3.8, snow);
      }
      final mouth = Path()
        ..moveTo(18, 55)
        ..quadraticBezierTo(50, 65 - f * 5, 82, 55)
        ..cubicTo(78, 75 + f * 15, 22, 75 + f * 15, 18, 55)
        ..close();
      canvas
        ..save()
        ..clipPath(mouth)
        ..drawColor(snow, BlendMode.srcOver);
      for (final x in [30.0, 40.0, 50.0, 60.0, 70.0]) {
        stroke(x, 55, x, 86, 1.2, const Color(0xffddbe9f));
      }
      stroke(20, 66 + f * 3, 80, 66 + f * 3, 1.3, const Color(0xffddbe9f));
      canvas
        ..restore()
        ..drawPath(
          mouth,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0xffb86616),
        );
    } else if (kind == 'bud') {
      const green = Color(0xff41cf91);
      for (final s in [-1, 1]) {
        stroke(50, 58, 50 + s * 31, 53, 14, green);
        stroke(50 + s * 31, 53, 50 + s * 31, 40 - s * f * 6, 14, green);
      }
      stroke(50, 52, 50, 37, 44, const Color(0xff27ae82));
      stroke(48, 52, 48, 35, 34, green);
      stroke(43, 74, 57, 74, 27, const Color(0xffe68458));
      stroke(27, 65, 73, 65, 9, const Color(0xffffc088));
      smile(50, 40, 9);
      for (var i = 0; i < 5; i++) {
        final a = i * math.pi * .4 + f;
        oval(
          63 + 7 * math.sin(a),
          20 + 7 * math.cos(a),
          8 + 4 * f,
          8 + 4 * f,
          pink,
        );
      }
      oval(63, 20, 8, 8, gold);
    } else if (kind == 'sprite') {
      final color = Color.lerp(
        const Color(0xff8b72d1),
        const Color(0xff78ffd7),
        f,
      )!;
      const rows = [
        '00100000100',
        '00010001000',
        '00111111100',
        '01101110110',
        '11111111111',
        '10111111101',
        '10100000101',
        '00011011000',
      ];
      for (final (y, row) in rows.indexed) {
        for (var x = 0; x < row.length; x++) {
          if (row[x] == '0') continue;
          final lift = (x == 0 || x == 10) && y > 4 ? f * 30 : 0.0;
          canvas.drawRect(
            Rect.fromLTWH(6 + x * 8, 20 + y * 8 - lift, 8.2, 8.2),
            Paint()..color = color,
          );
        }
      }
    } else if (kind == 'astronaut' || kind == 'bot') {
      final space = kind == 'astronaut';
      final shell = space ? snow : const Color(0xffffb14a);
      if (!space) {
        stroke(50, 11, 50, 28, 5, snow);
        oval(50, 12, 12, 12, pink);
      }
      for (final x in [13.0, 87.0]) {
        oval(x, 53, 16, 30, const Color(0xff8598c3));
      }
      final body = Rect.fromCenter(
        center: const Offset(50, 52),
        width: 77,
        height: space ? 78 : 60,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(body, Radius.circular(space ? 38 : 18)),
        Paint()..color = shell,
      );
      final glass = body.deflate(8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(glass, Radius.circular(space ? 30 : 13)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff545786), Color(0xff141630), Color(0xff292051)],
          ).createShader(glass),
      );
      for (final x in [37.0, 63.0]) {
        oval(
          x,
          51,
          9,
          3 + f * 14,
          Color.lerp(snow, const Color(0xff6dffe6), f)!,
        );
      }
      if (space) {
        stroke(34, 35, 44, 30, 4, snow);
        oval(74, 76, 15, 15, pink);
      }
      if (f > .01) heart(50, 72, 26 * f, pink);
    } else if (kind == 'fox') {
      const orange = Color(0xfffc8e40);
      for (final side in [-1, 1]) {
        final x = 50.0 + side * 30;
        canvas.drawPath(
          Path()
            ..moveTo(x + side * 10, 10 + 6 * (1 - f))
            ..lineTo(x + side * 7, 53)
            ..lineTo(50, 35)
            ..close(),
          Paint()..color = orange,
        );
        stroke(x, 23, x - side * 4, 35, 6, ink);
      }
      oval(50, 54, 78, 62, orange);
      oval(50, 66, 56, 40, snow);
      smile(50, 48, 15);
      oval(50, 59, 11, 8, ink);
    } else if (kind == 'lever') {
      oval(50, 74, 85, 32, ink);
      oval(50, 70, 80, 30, Color.lerp(const Color(0xff808295), gold, p)!);
      final x = 20 + 60 * p;
      final y = 25 - 13 * math.sin(math.pi * p);
      stroke(50, 69, x, y, 12, snow);
      oval(x, y, 28, 28, Color.lerp(pink, const Color(0xff24d49c), p)!);
      oval(x - 4, y - 5, 9, 7, snow);
    } else if (kind == 'torch') {
      stroke(50, 85, 50, 43, 20, const Color(0xff895031));
      stroke(46, 85, 46, 43, 5, gold);
      stroke(36, 48, 64, 48, 12, snow);
      if (p > .05) {
        final flame = Path()
          ..moveTo(49, 44)
          ..quadraticBezierTo(18, 44, 50, 44 - 40 * p)
          ..quadraticBezierTo(83, 49, 49, 44);
        canvas.drawPath(flame, Paint()..color = const Color(0xffff633d));
        oval(50, 39, 14, 16 * p, gold);
      } else {
        oval(50, 29, 13, 13, const Color(0xff777785));
      }
    } else if (kind == 'heart') {
      heart(50, 51, 86 + p * 12, Color.lerp(const Color(0xff737596), pink, p)!);
      stroke(50, 34, 50, 50, 5, snow);
      canvas.drawArc(
        const Rect.fromLTWH(34, 35, 32, 32),
        -1,
        5.15,
        false,
        Paint()
          ..color = snow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
    } else if (kind == 'eyes') {
      for (final x in [24.0, 76.0]) {
        oval(x, 52, 40, 34, ink);
        oval(x, 52, 36, 6 + p * 24, const Color(0xffc7ea57));
        oval(x, 52, 9, 7 + p * 23, ink);
        oval(x + 5, 50 - p * 8, 6, 6, snow);
      }
    } else if (kind == 'dolphin') {
      canvas
        ..save()
        ..translate(0, -p * 6);
      final path = Path()
        ..moveTo(3, 55)
        ..quadraticBezierTo(10, 47, 19, 45)
        ..quadraticBezierTo(24, 26, 43, 30)
        ..lineTo(64, 18)
        ..lineTo(61, 33)
        ..quadraticBezierTo(79, 35, 83, 70)
        ..lineTo(97, 64)
        ..lineTo(85, 85)
        ..lineTo(64, 74)
        ..lineTo(78, 70)
        ..quadraticBezierTo(68, 53, 52, 58)
        ..lineTo(58, 72)
        ..lineTo(35, 58)
        ..quadraticBezierTo(13, 62, 3, 55);
      canvas.drawPath(
        path,
        Paint()
          ..color = Color.lerp(
            const Color(0xff84acde),
            const Color(0xff25e2ff),
            p,
          )!,
      );
      oval(31, 43, 7, 7, ink);
      oval(32, 42, 3, 3, snow);
      canvas.restore();
      if (p > .05) heart(26, 22, p * 22, pink);
    } else {
      final cat = kind == 'cat';
      final panda = kind == 'panda';
      final ghost = kind == 'ghost';
      final duck = kind == 'duck';
      final fur = kind == 'dog'
          ? const Color(0xffffca75)
          : kind == 'owl'
          ? const Color(0xffbe8255)
          : cat
          ? const Color(0xffffad59)
          : duck
          ? gold
          : ghost
          ? const Color(0xffc7b9ff)
          : snow;
      if (panda) {
        for (final x in [23.0, 77.0]) {
          oval(x, 23, 28, 28, ink);
          oval(x, 24, 15, 15, pink);
        }
      }
      if (cat) {
        for (final x in [22.0, 78.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(x - 14, 38)
              ..lineTo(x, 7)
              ..lineTo(x + 14, 34)
              ..close(),
            Paint()..color = fur,
          );
          oval(x, 25, 9, 14, pink);
        }
      }
      if (ghost) {
        for (final x in [24.0, 50.0, 76.0]) {
          oval(x, 68, 26, 34, fur);
        }
        canvas.drawRect(
          const Rect.fromLTWH(11, 49, 78, 20),
          Paint()..color = fur,
        );
      }
      oval(50, 52, 78, ghost ? 76 : 67, fur);
      if (kind == 'dog') {
        for (final x in [13.0, 87.0]) {
          oval(x, 43, 19, 46, const Color(0xff8a4c29));
        }
        oval(50, 61, 35, 23, snow);
      }
      if (kind == 'owl') {
        for (final x in [33.0, 67.0]) {
          oval(x, 47, 34, 39, snow);
          oval(x, 47, 25, 26, gold);
        }
      }
      if (duck) {
        stroke(50, 23, 42, 13, 7, fur);
        stroke(50, 23, 57, 11, 7, fur);
      }
      for (final x in [33.0, 67.0]) {
        if (panda) oval(x, 48, 23, 25, ink);
        final eye = panda ? snow : ink;
        if (p > .8) {
          stroke(x - 5, 49, x, 44, 3, eye);
          stroke(x, 44, x + 5, 49, 3, eye);
        } else {
          oval(x, 47, 9, 12, eye);
          oval(x + 1.6, 44, 3, 3, panda ? ink : snow);
        }
        oval(x + (x < 50 ? -8 : 8), 59, 11, 6, pink.withValues(alpha: .68));
      }
      if (duck) {
        oval(50, 58, 27, 13, const Color(0xffff7126));
      } else {
        oval(50, 56, 8, 5, ink);
        canvas.drawArc(
          const Rect.fromLTWH(44, 55, 12, 9),
          0,
          math.pi,
          false,
          Paint()
            ..color = ink
            ..strokeWidth = 2.4
            ..style = PaintingStyle.stroke,
        );
      }
      if (p > .04) heart(76, 22, p * 32, pink);
    }
    canvas.restore();
  }
}
