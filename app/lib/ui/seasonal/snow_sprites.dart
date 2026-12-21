part of 'seasonal_sky.dart';

/// Рисуем маленькие детали в текстуру один раз. В кадре передаём движку
/// сразу весь снег, включая координаты, повороты и прозрачность каждой частицы.
/// На превью и при отключённой анимации текстур не создаём.
class _SnowSprites {
  _SnowSprites() {
    _sheet = _record((_tile * 3).toInt(), _tile.toInt(), (canvas) {
      final paint = Paint()..color = Colors.white;
      canvas.drawCircle(const Offset(_center, _center), _radius, paint);
      _Weather.flake(
        canvas,
        const Offset(_tile + _center, _center),
        _radius,
        Colors.white,
        0,
      );
      const center = Offset(_tile * 2 + _center, _center);
      paint.shader = const RadialGradient(
        colors: [Colors.white, Color(0x00ffffff)],
      ).createShader(Rect.fromCircle(center: center, radius: _radius));
      canvas.drawCircle(center, _radius, paint);
    });
  }

  static const _tile = 48.0;
  static const double _center = _tile / 2;
  static const _radius = 18.0;
  // Максимум 86 × 1.65 частиц и по одному ореолу на каждую.
  static const _capacity = 300;
  final _transforms = Float32List(_capacity * 4);
  final _rects = Float32List(_capacity * 4);
  final _colors = Int32List(_capacity);
  final _ink = Paint()..filterQuality = FilterQuality.low;
  late final ui.Image _sheet;
  ui.Image? _string;
  Object? _cacheKey;
  int _count = 0;
  final _lights = <Offset>[];

  static ui.Image _record(int width, int height, void Function(Canvas) draw) {
    final recorder = ui.PictureRecorder();
    draw(Canvas(recorder));
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync(width, height);
    } finally {
      picture.dispose();
    }
  }

  void dispose() {
    _sheet.dispose();
    _string?.dispose();
  }

  void add(
    int tile,
    Offset center,
    double radius,
    Color tint, [
    double angle = 0,
  ]) {
    assert(_count < _capacity, 'Too many particles in a single batch');
    final i = _count * 4;
    final left = tile * _tile;
    final scale = radius / _radius;
    final a = angle == 0 ? scale : scale * math.cos(angle);
    final b = angle == 0 ? 0.0 : scale * math.sin(angle);
    _transforms[i] = a;
    _transforms[i + 1] = b;
    _transforms[i + 2] = center.dx - _center * (a - b);
    _transforms[i + 3] = center.dy - _center * (a + b);
    _rects[i] = left;
    _rects[i + 1] = 0;
    _rects[i + 2] = left + _tile;
    _rects[i + 3] = _tile;
    _colors[_count++] = tint.toARGB32();
  }

  void flush(Canvas canvas) {
    if (_count == 0) return;
    canvas.drawRawAtlas(
      _sheet,
      Float32List.sublistView(_transforms, 0, _count * 4),
      Float32List.sublistView(_rects, 0, _count * 4),
      Int32List.sublistView(_colors, 0, _count),
      BlendMode.modulate,
      null,
      _ink,
    );
    _count = 0;
  }

  void garland(Canvas canvas, _Weather weather, Size size, List<Color> colors) {
    final top = math.max(weather.top - 2, 1);
    final height = math.min(size.height, top + 24);
    final scale = math.min(
      weather.scale.clamp(1.0, 3.0),
      math.min(4096 / size.width, 384 / height),
    );
    final width = (size.width * scale).ceil();
    final h = (height * scale).ceil();
    final level = weather.level;
    final key = (
      size.width,
      scale,
      weather.top,
      level,
      weather.dark,
      weather.accent,
      h,
    );
    if (_cacheKey != key) {
      final texture = _record(width, h, (c) {
        c.scale(scale);
        weather.garland(c, size, colors, snapshot: true);
      });
      _string?.dispose();
      _string = texture;
      _cacheKey = key;
      final loops = (size.width / 194).round().clamp(1, 12);
      final count =
          loops *
          switch (level) {
            DecorLevel.rich => 10,
            DecorLevel.normal => 8,
            DecorLevel.quiet => 6,
          };
      _lights.clear();
      for (var i = 0; i < count; i++) {
        final x = (i + .52) * size.width / count;
        final y =
            top +
            3.6 * (1 - math.cos(_Weather.tau * (x / size.width * loops + .19)));
        _lights.add(Offset(x, y + 5.2));
      }
    }
    if (level != DecorLevel.quiet) {
      final radius = (level == DecorLevel.rich ? 3.05 : 2.55) * 4.9;
      final t = weather.phase.value * _Weather.tau * 5;
      for (var i = 0; i < _lights.length; i++) {
        final pulse = .77 + .23 * math.sin(t + 1.26 * i);
        final color = colors[i % colors.length];
        add(
          2,
          _lights[i],
          radius,
          color.withValues(alpha: pulse * (weather.dark ? .55 : .28)),
        );
      }
      flush(canvas);
    }
    canvas.drawImageRect(
      _string!,
      Rect.fromLTWH(0, 0, width.toDouble(), h.toDouble()),
      Rect.fromLTWH(0, 0, width / scale, h / scale),
      _ink,
    );
  }
}
