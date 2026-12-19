import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const stickerStyles = {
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
  const PowerSticker(this.kind, this.phase, {required this.size, super.key});
  final String kind;
  final String phase;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      child: TweenAnimationBuilder<double>(
        duration: MediaQuery.disableAnimationsOf(context)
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

    if (kind == 'lever') {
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
