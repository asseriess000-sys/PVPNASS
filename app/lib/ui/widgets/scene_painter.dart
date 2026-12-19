import 'dart:math' as m;

import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

/// Цвет неба и горизонта, композиция и собственная палитра каждого фона.
/// Никаких запросов к каталогу или чтения файлов при отрисовке.
typedef Scene = ({String name, int sky, int glow, String family});
Map<String, Scene> sceneCatalog(AppLocalizations l) => {
  'alps': (name: l.scAlps, sky: 0xff081733, glow: 0xff609cde, family: 'alps'),
  'holiday': (
    name: l.scHoliday,
    sky: 0xff001616,
    glow: 0xff078573,
    family: 'holiday',
  ),
  'terminal': (
    name: l.scTerminal,
    sky: 0xff000b10,
    glow: 0xff22ffca,
    family: 'terminal',
  ),
  'esports': (
    name: l.scEsports,
    sky: 0xff0a0319,
    glow: 0xff8627fa,
    family: 'esports',
  ),
  'carbon': (
    name: l.scCarbon,
    sky: 0xff090910,
    glow: 0xffff314c,
    family: 'carbon',
  ),
  'carbonGold': (
    name: l.scCarbonGold,
    sky: 0xff100c09,
    glow: 0xffffbc45,
    family: 'carbon',
  ),
  'aurora': (
    name: l.scAurora,
    sky: 0xff031427,
    glow: 0xff34f9c4,
    family: 'aurora',
  ),
  'kyoto': (
    name: l.scKyoto,
    sky: 0xfffff7ee,
    glow: 0xffe13645,
    family: 'kyoto',
  ),
  'pixels': (
    name: l.scPixel,
    sky: 0xff091132,
    glow: 0xff9975ff,
    family: 'pixels',
  ),
  'fireflies': (
    name: l.scFireflies,
    sky: 0xff040f17,
    glow: 0xffb3ee71,
    family: 'fireflies',
  ),
  'polar': (name: l.scPolar, sky: 0xff07132a, glow: 0xff9ad5ff, family: 'snow'),
  'tawny': (
    name: l.scTawny,
    sky: 0xff291b09,
    glow: 0xffffb95b,
    family: 'forest',
  ),
  'kitten': (
    name: l.scKitten,
    sky: 0xff211624,
    glow: 0xffffb866,
    family: 'stars',
  ),
  'dolphins': (
    name: l.scDolphin,
    sky: 0xff041421,
    glow: 0xff1ac5ec,
    family: 'tide',
  ),
  'gradient': (
    name: l.scGradient,
    sky: 0xff090917,
    glow: 0xff7650dc,
    family: 'gradient',
  ),
  'mesh': (name: l.scMesh, sky: 0xff120b29, glow: 0xffac3bda, family: 'mesh'),
  'cosmos': (
    name: l.scCosmos,
    sky: 0xff08051f,
    glow: 0xff725bea,
    family: 'cosmos',
  ),
  'sakura': (
    name: l.scSakura,
    sky: 0xff240817,
    glow: 0xfffb3a65,
    family: 'sakura',
  ),
  'tide': (name: l.scTide, sky: 0xff160809, glow: 0xfffa3529, family: 'tide'),
  'mountain': (
    name: l.scMountain,
    sky: 0xff190d39,
    glow: 0xffae68fd,
    family: 'ridge',
  ),
  'lake': (name: l.scLake, sky: 0xff05072a, glow: 0xff7784d4, family: 'lake'),
  'sunset': (
    name: l.scSunset,
    sky: 0xff1e0a37,
    glow: 0xffff8055,
    family: 'lake',
  ),
  'snow': (name: l.scSnow, sky: 0xff04141e, glow: 0xff29a293, family: 'snow'),
  'matrix': (
    name: l.scMatrix,
    sky: 0xff030607,
    glow: 0xff9961fb,
    family: 'matrix',
  ),
  'forest': (
    name: l.scForest,
    sky: 0xff06101c,
    glow: 0xff668c9b,
    family: 'forest',
  ),
  'river': (name: l.scRiver, sky: 0xff091536, glow: 0xff336eca, family: 'lake'),
  'pines': (
    name: l.scPines,
    sky: 0xff081221,
    glow: 0xff6392cb,
    family: 'forest',
  ),
  'winter': (
    name: l.scWinter,
    sky: 0xff040f21,
    glow: 0xff59759c,
    family: 'forest',
  ),
  'neon': (name: l.scNeon, sky: 0xff040528, glow: 0xff087acf, family: 'city'),
  'tokyo': (name: l.scTokyo, sky: 0xff1e0b2f, glow: 0xfff81f96, family: 'city'),
  'paris': (name: l.scParis, sky: 0xff081329, glow: 0xffda9656, family: 'city'),
  'city': (name: l.scCity, sky: 0xff070d26, glow: 0xffb88f7d, family: 'city'),
  'dubai': (name: l.scDubai, sky: 0xff0b0c1a, glow: 0xffbd813e, family: 'city'),
  'earth': (
    name: l.scOrbit,
    sky: 0xff030414,
    glow: 0xff307be7,
    family: 'earth',
  ),
  'lofi': (name: l.scLoFi, sky: 0xff221531, glow: 0xffe68c57, family: 'city'),
  'cyber': (name: l.scCyber, sky: 0xff111130, glow: 0xff00d3d6, family: 'city'),
  'night': (
    name: l.scNight,
    sky: 0xff070c12,
    glow: 0xff967041,
    family: 'forest',
  ),
  'stars': (
    name: l.scStars,
    sky: 0xff031325,
    glow: 0xff2d89bf,
    family: 'stars',
  ),
  'retro': (name: l.scRetro, sky: 0xff190e39, glow: 0xffeb3b96, family: 'grid'),
  'rain': (
    name: l.scCyberRain,
    sky: 0xff040c0a,
    glow: 0xff36fe80,
    family: 'matrix',
  ),
  'ocean': (name: l.scOcean, sky: 0xff00112c, glow: 0xff069bc5, family: 'tide'),
  'fuji': (name: l.scFuji, sky: 0xff11253a, glow: 0xffe87d72, family: 'lake'),
  'woods': (
    name: l.scForestLake,
    sky: 0xff061821,
    glow: 0xff388e8b,
    family: 'lake',
  ),
  'lava': (name: l.scLava, sky: 0xff26021b, glow: 0xfff74711, family: 'mesh'),
  'sky': (name: l.scSky, sky: 0xff051231, glow: 0xff7196de, family: 'ridge'),
  'cotton': (name: l.scPink, sky: 0xff2c1738, glow: 0xffff76ac, family: 'mesh'),
  'portal': (
    name: l.scPortal,
    sky: 0xff100420,
    glow: 0xff913af6,
    family: 'grid',
  ),
};

class ScenePainter extends CustomPainter {
  ScenePainter(this.id, this.scene, this.time, this.dark, this.accent)
    : super(repaint: time);
  final String id;
  final Scene scene;
  final Animation<double> time;
  final bool dark;
  final Color accent;
  @override
  bool shouldRepaint(ScenePainter old) =>
      id != old.id ||
      dark != old.dark ||
      accent != old.accent ||
      time != old.time;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final w = size.width;
    final h = size.height;
    final d = size.shortestSide;
    final rect = Offset.zero & size;
    final t = time.value;
    const tau = m.pi * 2;
    final a = t * tau;
    final family = scene.family;
    final fg = Color.lerp(Color(scene.glow), accent, .35)!;
    final sky = Color(scene.sky);
    final deep = Color.lerp(sky, Colors.black, .72)!;
    final light = Color.lerp(fg, Colors.white, .74)!;
    final rng = m.Random(302);
    double rand() => rng.nextDouble();
    Offset pt(double x, double y) => Offset(w * x, h * y);
    Paint ink(Color color, [double alpha = 1]) =>
        Paint()..color = color.withValues(alpha: alpha);
    void glow(Offset center, double r, Color color, double strength) {
      if (r <= 0) return;
      final b = Rect.fromCircle(center: center, radius: r);
      canvas.drawOval(
        b,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: strength),
              color.withValues(alpha: 0),
            ],
          ).createShader(b),
      );
    }

    void line(
      Offset p,
      Offset q,
      Color color,
      double opacity,
      double thickness,
    ) {
      canvas.drawLine(
        p,
        q,
        ink(color, opacity)
          ..strokeWidth = thickness
          ..strokeCap = StrokeCap.round,
      );
    }

    void curve(
      double Function(double) y,
      Color color,
      double opacity, {
      double? thickness,
    }) {
      final path = Path()..moveTo(0, h * y(0));
      for (var i = 1; i <= 92; i++) {
        path.lineTo(w * i / 92, h * y(i / 92));
      }
      final paint = ink(color, opacity);
      if (thickness == null) {
        path
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
      } else {
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness;
      }
      canvas.drawPath(path, paint);
    }

    void square(
      double x,
      double y,
      double width,
      double height,
      Color c, [
      double opacity = 1,
    ]) => canvas.drawRect(
      Rect.fromLTWH(x * w, y * h, width * w, height * h),
      ink(c, opacity),
    );
    canvas
      ..save()
      ..clipRect(rect)
      ..drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              sky,
              Color.lerp(sky, family == 'gradient' ? accent : fg, .45)!,
              deep,
            ],
            stops: const [0, .48, 1],
          ).createShader(rect),
      );
    if (family == 'carbon') {
      canvas.drawColor(const Color(0xff09090c), BlendMode.src);
      glow(pt(.86, .29), d * .68, fg, .46);
      glow(pt(.08, .75), d * .59, fg, .23);
      final step = m.max(4, d / 92);
      for (var x = -h; x <= w + h; x += step * 2) {
        line(Offset(x, 0), Offset(x + h, h), Colors.white, .043, step * .95);
        line(Offset(x, 0), Offset(x - h, h), Colors.black, .41, step * .94);
      }
      for (var i = 0; i < 8; i++) {
        final y = .28 + i * .047;
        curve(
          (x) => y - .061 * m.sin(x * 3.1 - a + i * .25) - x * .11,
          fg,
          .29,
          thickness: d * .003,
        );
        final x = (i * .163 + t * 2) % 1;
        glow(
          pt(x, y - .061 * m.sin(x * 3.1 - a + i * .25) - x * .11),
          d * .046,
          light,
          .7 * m.sin(x * m.pi),
        );
      }
    }
    if (family == 'kyoto') {
      final paper = dark ? const Color(0xff231517) : const Color(0xfffff8ef);
      canvas.drawColor(paper, BlendMode.src);
      for (var i = 1; i <= 5; i++) {
        canvas.drawCircle(
          pt(.31, .31),
          d * (.14 + i * .047),
          ink(fg, .14)
            ..style = PaintingStyle.stroke
            ..strokeWidth = d * .0025,
        );
      }
      canvas.drawCircle(pt(.31, .31), d * .14, ink(const Color(0xffe3343e)));
      for (var i = 0; i < 6; i++) {
        double wave(double x) =>
            .43 +
            i * .045 +
            .033 * m.sin(x * 7 + a + i * .7) +
            .018 * m.sin(x * 10 - a);
        curve(
          wave,
          Color.lerp(
            paper,
            dark ? Colors.black : const Color(0xff685953),
            i * .11 + .08,
          )!,
          1,
        );
        curve(wave, i == 1 ? fg : paper, .89, thickness: d * .006);
      }
    }
    if (family == 'aurora' || family == 'fireflies') {
      if (family == 'aurora') {
        glow(pt(.72, .19), .55 * d, const Color(0xff664de6), .6);
        for (var i = 0; i < 3; i++) {
          final hue = Color([0xff32ffd8, 0xff9297ff, 0xff40f5c2][i]);
          final band = Path()..moveTo(0, 0);
          for (var j = 0; j <= 60; j++) {
            final x = j / 60;
            final y =
                .39 +
                i * .06 +
                .072 * m.sin(6 * x + a + i * .45) +
                .03 * m.cos(10 * x - a * 2);
            final start = pt(x, y);
            final intensity = .09 + .08 * m.sin(j * 3.32 + i + a * 2);
            line(
              start,
              pt(x + .012, y - .12 - .05 * m.cos(x * 13 + a)),
              hue,
              intensity,
              w / 80,
            );
            band.lineTo(start.dx, start.dy);
          }
          band
            ..lineTo(w, 0)
            ..close();
          canvas.drawPath(
            band,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  hue.withValues(alpha: .16),
                  hue.withValues(alpha: .61),
                ],
                stops: const [0, .56, 1],
              ).createShader(band.getBounds()),
          );
        }
      }
      for (var i = 0; i < 3; i++) {
        curve(
          (x) =>
              .56 + .07 * i + .05 * m.sin(x * 7 + i) + .009 * m.cos(x * 39 + i),
          Color.lerp(sky, deep, .4 + i * .3)!,
          1,
        );
      }
      for (var i = 0; i < 28; i++) {
        final p = pt(
          rand() + .034 * m.sin(a + i),
          .34 + .5 * rand() + .04 * m.cos(a * 2 + i),
        );
        final f = .45 + .4 * m.sin(2 * a + i * 3);
        glow(p, d * .034, fg, f * .62);
        canvas.drawCircle(p, d * .003, ink(light, f));
      }
    }
    if (family == 'pixels') {
      const n = 48;
      final step = w / n;
      final pixel = ink(const Color(0xff352154));
      for (var i = 0; i < n; i++) {
        final base = (.57 * h / step + 3 * m.sin(i * .27) + rand() * 2).floor();
        for (var j = base; j < h / step; j++) {
          pixel.color = j == base ? fg : Color.lerp(sky, deep, rand())!;
          canvas.drawRect(
            Rect.fromLTWH(i * step, j * step, step + .1, step + .1),
            pixel,
          );
        }
      }
      final orb = pt(.72, .31);
      glow(orb, d * .23, fg, .6);
      for (var j = -4; j <= 4; j++) {
        final row = m.sqrt(21 - j * j).floor();
        canvas.drawRect(
          Rect.fromCenter(
            center: orb + Offset(0, j * step),
            width: step * (2 * row + 1),
            height: step + .2,
          ),
          ink(light),
        );
      }
      for (var i = 0; i < 6; i++) {
        final x = (t + rand()) % 1 * 1.35 - .32;
        square(x, .2 + i * .05, .25, .02, light, .1);
      }
    }
    if (family == 'mesh' || family == 'cosmos') {
      final palette = [
        fg,
        if (id == 'lava') const Color(0xfff9ae3a) else const Color(0xff464dff),
        accent,
      ];
      for (var i = 0; i < 3; i++) {
        glow(
          pt(.48 + m.sin(a + 2 * i) * .4, .42 + m.cos(a * 2 + 2 * i) * .26),
          d * .68,
          palette[i],
          .67,
        );
      }
    }
    if (family == 'terminal') {
      canvas.drawColor(sky, BlendMode.src);
      final step = d / 16;
      for (var x = .0; x <= w; x += step) {
        line(Offset(x, 0), Offset(x, h), fg, .12, .7);
      }
      for (var y = .0; y <= h; y += step) {
        line(Offset(0, y), Offset(w, y), fg, .12, .7);
      }
      final head = (2 * t + .74) % 1;
      double signal(double x) =>
          .48 +
          .11 * m.sin(13 * x - a) * m.cos(9 * x + a) +
          .06 * m.sin(43 * x + 3 * a);
      glow(pt(head, signal(head)), d * .19, fg, .55 * m.sin(head * m.pi));
      for (var i = 0; i < 140; i++) {
        final x = i / 140;
        final strength = 1 - (head - x) % 1;
        final p = pt(x, signal(x));
        if (i.isEven) line(p, pt(x, .48), fg, .08 + .21 * strength, d * .006);
        line(
          p,
          pt(x + 1 / 140, signal(x + 1 / 140)),
          fg,
          .22 + strength * .76,
          d * .005,
        );
      }
    }
    if (family == 'esports') {
      canvas.drawColor(sky, BlendMode.src);
      for (final side in [-1, 1]) {
        final neon = side == -1
            ? const Color(0xff00ccff)
            : const Color(0xffff337e);
        glow(pt(.5 + side * .43, .46), d * .68, neon, .33);
        for (var i = 0; i < 6; i++) {
          final x = .5 + side * (.18 + .065 * i);
          final middle = pt(x, .45);
          final pulse = .5 + .5 * m.sin(2 * a - i * .78);
          for (final sign in [-1, 1]) {
            final end = pt(x + side * .45, .45 + sign * .32);
            line(middle, end, fg, .08 + .11 * pulse, d * .05);
            line(middle, end, neon, .12 + .67 * pulse, d * .008);
            line(middle, end, light, .4 * pulse, d * .002);
          }
        }
      }
    }
    if (!const {
      'terminal',
      'esports',
      'gradient',
      'mesh',
      'matrix',
      'snow',
      'sakura',
      'tide',
      'kyoto',
      'carbon',
    }.contains(family)) {
      for (var i = 0; i < 80; i++) {
        final point = pt(rand(), rand() * .63);
        canvas.drawCircle(
          point,
          (.0006 + rand() * .002) * d,
          ink(light, .47 + .35 * m.sin(a + i)),
        );
      }
    }
    if (family == 'alps') {
      final sun = pt(.23, .32);
      glow(sun, d * .57, const Color(0xffffb0ac), .8);
      canvas.drawCircle(sun, d * .088, ink(const Color(0xffffe8d8)));
      // Три плана снежных вершин. Грань, обращённая к солнцу, теплее.
      for (var layer = 0; layer < 3; layer++) {
        final base = .58 + layer * .13;
        final stone = Color.lerp(
          const Color(0xff496da1),
          deep,
          .16 + layer * .36,
        )!;
        square(0, base, 1, 1, stone);
        for (var i = 0; i < 5; i++) {
          final x = i * .29 + rand() * .1 - .06;
          final y =
              base - .084 - rand() * .13 - (i == 2 && layer == 0 ? .12 : 0);
          final peak = pt(x, y);
          final ridge = pt(x - .235, base);
          final foot = pt(x + .22, base);
          canvas
            ..drawPath(
              Path()..addPolygon([ridge, peak, foot], true),
              ink(stone),
            )
            ..drawPath(
              Path()..addPolygon([
                ridge,
                peak,
                pt(x - .01, y + (base - y) * .34),
                pt(x + .025, y + (base - y) * .5),
                pt(x - .08, base),
              ], true),
              ink(light, .27 - layer * .095),
            );
          if (layer < 2) {
            canvas.drawPath(
              Path()..addPolygon([
                Offset.lerp(peak, ridge, .38)!,
                peak,
                Offset.lerp(peak, foot, .27)!,
                pt(x + .016, y + (base - y) * .17),
                pt(x - .018, y + (base - y) * .32),
                pt(x - .036, y + (base - y) * .22),
              ], true),
              ink(const Color(0xfffce4e1), layer == 0 ? .85 : .49),
            );
          }
        }
      }
      for (var i = 0; i < 22; i++) {
        final x = (rand() + t) % 1;
        final y = .4 + .25 * rand();
        line(
          pt(x - .1, y),
          pt(x + .1, y),
          light,
          .08 * m.sin(m.pi * x),
          d * .009,
        );
      }
    }
    if (family == 'holiday') {
      const gold = Color(0xffffb44c);
      for (var l = 0; l < 2; l++) {
        double wire(double x) =>
            .04 + .14 * l + .115 * m.sin(m.pi * x + l * 1.35);
        curve(wire, deep, .84, thickness: d * .006);
        for (var j = 0; j < 11; j++) {
          final x = .04 + j * .092;
          final top = pt(x, wire(x));
          final bulb = top + Offset(.004 * d * m.sin(a + j), .027 * d);
          final color = [gold, fg, const Color(0xffff5766)][(j + l) % 3];
          final value = .68 + .29 * m.cos(3 * a + j + l);
          line(top, bulb, deep, 1, d * .005);
          glow(bulb, d * .066, color, value * .83);
          canvas
            ..drawCircle(bulb, d * .013, ink(color, value))
            ..drawCircle(bulb, d * .006, ink(Colors.white, value));
        }
      }
      for (var layer = 0; layer < 2; layer++) {
        final pine = Color.lerp(sky, deep, .34 + layer * .66)!;
        final base = .79 + layer * .1;
        square(0, base, 1, 1, pine);
        for (var i = 0; i < 15; i++) {
          final x = i / 14;
          final height = .09 + rand() * .1 + .45 * (x - .5).abs();
          for (var j = 0; j < 4; j++) {
            final top = base - height * (1 - j * .17);
            final span = .021 + j * .017;
            canvas.drawPath(
              Path()..addPolygon([
                pt(x, top),
                pt(x - span, top + height * .5),
                pt(x + span, top + height * .5),
              ], true),
              ink(pine),
            );
          }
          if (layer == 1 && i % 4 == 1) {
            final star = pt(x, base - height);
            glow(star, .079 * d, gold, .5 + .28 * m.sin(2 * a + i));
            for (var j = 0; j < 4; j++) {
              final ray = Offset.fromDirection(
                j * m.pi / 4,
                d * (j.isEven ? .027 : .013),
              );
              line(star - ray, star + ray, gold, .93, d * .004);
            }
          }
        }
      }
    }
    if (family == 'earth') {
      final center = pt(.54, .54 + w * 1.04 / h);
      final radius = w * 1.14;
      for (final k in [1.035, 1.018, 1.008, 1.002, 1.0]) {
        canvas.drawCircle(
          center,
          radius * k,
          ink(
            k == 1
                ? sky
                : k < 1.005
                ? light
                : fg,
            k == 1
                ? 1
                : k < 1.005
                ? 0.9
                : .23,
          ),
        );
      }
      canvas
        ..save()
        ..clipPath(
          Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
        );
      for (var i = 0; i < 380; i++) {
        final x = rand();
        final y =
            .37 + .12 * m.sin(x * 11) + .04 * m.cos(x * 35) + .25 * rand();
        canvas.drawCircle(
          pt(x, y),
          d * .0025,
          ink(const Color(0xffffb843), rand() * .8),
        );
      }
      canvas.restore();
    }
    if (family == 'matrix') {
      canvas.drawColor(deep, BlendMode.src);
      final n = (w / 19).clamp(12, 60).floor();
      for (var i = 0; i < n; i++) {
        final x = (i + .3) / n;
        final y = ((t * (i % 3 + 1) + rand()) % 1) * 1.48 - .12;
        line(pt(x, y), pt(x, y - .19), fg, .24, d * .002);
        for (var j = 0; j < 13; j++) {
          final p = pt(x, y - j * .014);
          canvas.drawCircle(
            p,
            j == 0 ? d * .0045 : d * .0025,
            ink(j == 0 ? light : fg, (13 - j) / 14),
          );
          if ((i + j) % 3 == 0) {
            line(
              p - Offset(d * .006, 0),
              p + Offset(d * .006, 0),
              fg,
              .5,
              d * .002,
            );
          }
        }
        glow(pt(x, y), d * .02, fg, .48);
      }
    }

    if (const {
      'lake',
      'ridge',
      'forest',
      'sakura',
      'tide',
      'grid',
      'city',
    }.contains(family)) {
      final sun = pt(family == 'tide' ? 0.25 : .76, .33 + .012 * m.sin(a));
      final r =
          (family == 'sakura' || family == 'grid'
              ? 0.17
              : id == 'sunset'
              ? 0.13
              : .079) *
          d;
      glow(sun, r * 2.7, fg, .66);
      canvas.drawCircle(
        sun,
        r,
        ink(
          id == 'sunset'
              ? const Color(0xffffd66b)
              : family == 'sakura' || family == 'tide'
              ? fg
              : light,
          .83,
        ),
      );
      if (family == 'grid') {
        for (var i = 1; i <= 8; i++) {
          final dy = sun.dy + r * (i - 2) / 6;
          line(
            Offset(sun.dx - r, dy),
            Offset(sun.dx + r, dy),
            sky,
            .96,
            i * .002 * d,
          );
        }
        square(0, .55, 1, .45, deep);
        for (var i = -16; i <= 16; i++) {
          line(pt(.5 + i * .013, .55), pt(.5 + i * .15, 1), fg, .45, d * .002);
        }
        for (var i = 0; i < 14; i++) {
          final y = .55 + .45 * m.pow((i + t) / 14, 2);
          line(pt(0, y), pt(1, y), fg, .58, d * .002);
        }
        if (id == 'portal') {
          canvas.drawRect(
            Rect.fromCenter(
              center: pt(.5, .4),
              width: d * .36,
              height: d * .58,
            ),
            ink(fg)
              ..style = PaintingStyle.stroke
              ..strokeWidth = d * .018,
          );
          glow(pt(.5, .4), d * .39, accent, .54);
        }
      } else if (family == 'tide') {
        for (var i = 0; i < 8; i++) {
          curve(
            (x) =>
                .46 +
                .039 * i +
                .024 * m.sin(x * 9 + a + i * .7) +
                .018 * m.cos(x * 7 - a),
            i % 3 == 0 ? light : fg,
            .75,
            thickness: d * (i % 3 == 1 ? 0.013 : .003),
          );
        }
      } else if (family == 'city') {
        for (var layer = 0; layer < 3; layer++) {
          final lit = [fg, light, const Color(0xffffcb84)];
          final n = (w / 26).clamp(10, 32).toInt();
          for (var i = 0; i < n; i++) {
            final x = i / n;
            final y = .28 + layer * .09 + .22 * rand();
            square(x, y, 1 / n, 1, Color.lerp(sky, deep, layer * .47)!);
            for (var j = 0; j < 12; j++) {
              final c = lit[(i + j) % 3];
              if (rand() < .38) {
                square(x + .22 / n, y + .02 * j + .01, .46 / n, .004, c, .46);
              }
            }
            if ((id == 'tokyo' || id == 'cyber' || id == 'neon') &&
                i % 4 == 0) {
              square(x, y, .005, .14, lit[(i + layer) % 3], .83);
              glow(pt(x, y + .04), d * .09, fg, .48);
            }
          }
        }
        if (id == 'paris' || id == 'dubai') {
          for (final sign in [-1, 1]) {
            final p = Path()
              ..moveTo(.33 * w, .16 * h)
              ..quadraticBezierTo(
                .33 * w,
                h * .5,
                (.33 + sign * .16) * w,
                h * .64,
              );
            canvas.drawPath(
              p,
              ink(light, .88)
                ..style = PaintingStyle.stroke
                ..strokeWidth = d * .012,
            );
          }
          for (var i = 1; i <= 9; i++) {
            final shift = i * i * .0015;
            line(
              pt(.33 - shift, .23 + i * .042),
              pt(.33 + shift, .23 + i * .042),
              fg,
              .96,
              d * .008,
            );
          }
        }
        if (id == 'lofi') {
          for (var i = 0; i < 4; i++) {
            square(.13 + i * .25, 0, .014, 1, deep);
          }
          square(0, .44, 1, .012, deep);
          square(0, .65, 1, .35, deep);
          glow(pt(.16, .62), d * .32, fg, .82);
          line(pt(.16, .46), pt(.16, .65), light, .87, 3);
          canvas.drawArc(
            Rect.fromCenter(
              center: pt(.16, .47),
              width: d * .25,
              height: d * .21,
            ),
            m.pi,
            m.pi,
            true,
            ink(light),
          );
        }
      } else {
        for (var i = 0; i < 4; i++) {
          double ridge(double x) =>
              .4 +
              i * .06 +
              .048 * m.sin(x * 9 + i * 3 + m.sin(a) * .1) +
              .013 * m.sin(x * 31 + i) +
              .009 * m.cos(x * 53);
          curve(ridge, Color.lerp(fg, deep, .55 + i * .145)!, 1);
          if (family == 'forest') {
            for (var j = 0; j < 36; j++) {
              final x = j / 35;
              final y = ridge(x);
              final height = d * (.04 + rand() * .16 + i * .024);
              for (var k = 0; k < 3; k++) {
                final root = pt(x, y) - Offset(0, height * k * .21);
                final tree = Path()
                  ..moveTo(root.dx, root.dy - height * .61)
                  ..lineTo(root.dx + height * (.18 - .029 * k), root.dy + 1)
                  ..lineTo(root.dx - height * (.18 - .029 * k), root.dy + 1)
                  ..close();
                canvas.drawPath(tree, ink(Color.lerp(sky, deep, i * .32)!));
              }
            }
          }
        }
        if (family == 'lake' || family == 'sakura') {
          square(0, .55, 1, .45, sky);
          glow(pt(.76, .55), d * .43, fg, .7);
          for (var i = 0; i < 90; i++) {
            final y = .556 + rand() * .25;
            final x =
                .76 +
                (rand() - .5) * (.07 + (y - .55) * 1.5) +
                .018 * m.sin(a + i);
            line(
              pt(x, y),
              pt(x + rand() * .085, y),
              light,
              .5 * rand(),
              .004 * d,
            );
          }
        }
      }
    }
    if (const {'snow', 'cosmos', 'sakura', 'holiday'}.contains(family) ||
        id == 'winter' ||
        id == 'sunset') {
      for (var i = 0; i < 68; i++) {
        final p = pt(
          rand() + .04 * m.sin(a + i),
          (rand() + t * (i % 2 + 1)) % 1,
        );
        final radius = (.0015 + rand() * .007) * d;
        if (family == 'sakura' || id == 'sunset') {
          canvas
            ..save()
            ..translate(p.dx, p.dy)
            ..rotate(a * 2 + i)
            ..drawOval(
              Rect.fromCenter(
                center: Offset.zero,
                width: radius * 3,
                height: radius * 1.25,
              ),
              ink(i.isEven ? light : fg, .83),
            )
            ..restore();
        } else {
          canvas.drawCircle(p, radius, ink(light, .67));
          glow(p, radius * 6, light, .32);
        }
      }
    }
    if (id == 'fuji') {
      for (final x in [.24, .76]) {
        line(pt(x, .36), pt(x, .64), const Color(0xffa72424), 1, d * .03);
      }
      line(pt(.16, .42), pt(.84, .42), const Color(0xffba2929), 1, d * .024);
      line(pt(.12, .36), pt(.88, .36), const Color(0xffdf3838), 1, d * .049);
      line(pt(.09, .34), pt(.91, .34), deep, 1, d * .037);
    }
    canvas
      ..drawRect(
        rect,
        ink(
          dark ? Colors.black : Colors.white,
          dark
              ? 0.24
              : family == 'kyoto'
              ? .14
              : .74,
        ),
      )
      ..restore();
  }
}
