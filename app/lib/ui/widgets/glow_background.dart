import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/seasonal/season_preferences.dart';
import 'package:pvpnass/ui/seasonal/seasonal_sky.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/ambient_clock.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/landscape.dart';
import 'package:pvpnass/ui/widgets/scene_painter.dart';

class GlowBackground extends ConsumerStatefulWidget {
  const GlowBackground({
    required this.child,
    this.decorations = true,
    super.key,
  });
  final Widget child;
  final bool decorations;
  @override
  ConsumerState<GlowBackground> createState() => _GlowBackgroundState();
}

class _GlowBackgroundState extends ConsumerState<GlowBackground> {
  final ValueNotifier<Offset> _pointer = ValueNotifier(Offset.zero);
  final ValueNotifier<bool> _scrolling = ValueNotifier(false);
  Timer? _resume;
  bool _moved = false;
  bool _queued = false;
  void _resumeAfterScroll() {
    // Удалённый из дерева список может не прислать ScrollEnd.
    if (_moved) {
      _moved = false;
      _resume = Timer(const Duration(milliseconds: 100), _resumeAfterScroll);
    } else {
      _resume = null;
      if (mounted) _scrolling.value = false;
    }
  }

  bool _trackScroll(ScrollNotification update) {
    if (update.metrics.axis != Axis.vertical) return false;
    if (update is ScrollUpdateNotification &&
        (update.scrollDelta ?? 0).abs() > 1) {
      _moved = _resume != null;
      _resume ??= Timer(const Duration(milliseconds: 100), _resumeAfterScroll);
      if (!_scrolling.value && !_queued) {
        _queued = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _queued = false;
          if (mounted) _scrolling.value = true;
        });
      }
    }
    return false;
  }

  @override
  void dispose() {
    _resume?.cancel();
    _scrolling.dispose();
    _pointer.dispose();
    super.dispose();
  }

  void _track(PointerEvent e) {
    final size = context.size;
    if (size == null || size.isEmpty) return;
    final x = e.localPosition.dx / size.width;
    final y = e.localPosition.dy / size.height;
    _pointer.value = Offset((x * 2 - 1).clamp(-1, 1), (y * 2 - 1).clamp(-1, 1));
  }

  @override
  Widget build(BuildContext context) {
    final original = ref.watch(studioProvider);
    final black =
        ref.watch(appearanceValueProvider('ui.amoled')) == 'on' &&
        Theme.of(context).brightness == Brightness.dark;
    final style = black ? {...original, 'background': 'flat'} : original;
    final decor = ref.watch(seasonalLookProvider);
    final animated =
        ref.watch(glassQualityProvider) != GlassQuality.low &&
        ref.watch(motionAllowedProvider) &&
        !MediaQuery.disableAnimationsOf(context);
    final depth =
        animated &&
        style['depth'] != 'off' &&
        landscapeAssets.containsKey(style['background']);
    final weather =
        widget.decorations && decor.scene != null && animated && decor.animated;
    return Listener(
      onPointerMove: depth ? _track : null,
      onPointerHover: depth ? _track : null,
      onPointerUp: depth ? (_) => _pointer.value = Offset.zero : null,
      onPointerCancel: depth ? (_) => _pointer.value = Offset.zero : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          StudioBackground(
            style: style,
            animated: animated,
            cacheIdleWaves: true,
            pointer: depth ? _pointer : null,
          ),
          if (decor.scene case final scene? when widget.decorations)
            ValueListenableBuilder<bool>(
              valueListenable: _scrolling,
              builder: (_, busy, _) => SeasonalSky(
                scene: scene,
                level: decor.level,
                // Пока за стеклом прокручивается список, сохраняем последний
                // кадр украшений. После жеста продолжаем с того же места.
                animated: weather && !busy,
              ),
            ),
          NotificationListener<ScrollNotification>(
            onNotification: weather ? _trackScroll : null,
            child: BackdropGroup(child: widget.child),
          ),
        ],
      ),
    );
  }
}

class StudioBackground extends StatefulWidget {
  const StudioBackground({
    required this.style,
    this.animated = false,
    this.cacheIdleWaves = false,
    this.thumbnail = false,
    this.pointer,
    super.key,
  });
  final Map<String, String> style;
  final bool animated;

  /// Только полноэкранный фон страницы. В редакторе может быть сразу
  /// несколько образцов одной темы, им отдельные текстуры не нужны.
  final bool cacheIdleWaves;
  final bool thumbnail;
  final ValueNotifier<Offset>? pointer;
  @override
  State<StudioBackground> createState() => _StudioBackgroundState();
}

class _StudioBackgroundState extends State<StudioBackground> {
  final _clock = AmbientClock(
    const Duration(seconds: 16),
    const Duration(milliseconds: 50),
  );
  Animation<double> get _animation => _clock.animation;
  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final color = theme.colorScheme.secondary;
    final type = widget.style['background'] ?? 'waves';
    final lines = type == 'waves' || type == 'orbit';
    final scene = lines || type == 'flat' || type == 'photo' || type == 'blend'
        ? null
        : sceneCatalog(AppLocalizations.of(context))[type];
    _clock.update(
      context,
      active: widget.animated && (lines || scene != null && type != 'gradient'),
    );
    final wash = RadialGradient(
      center: const Alignment(0, -.2),
      radius: .96,
      colors: [
        Color.lerp(
          theme.colorScheme.primary,
          widget.style['accent'] == auraStyle['accent']
              ? const Color(0xff820e86)
              : color,
          .55,
        )!.withValues(alpha: dark ? .40 : .11),
        theme.colorScheme.primary.withValues(alpha: dark ? .105 : .06),
        color.withValues(alpha: 0),
      ],
    );
    final waves = lines
        ? _Contours(
            color,
            _animation,
            amethyst: widget.style['accent'] == auraStyle['accent'],
            dark: dark,
            orbit: type == 'orbit',
          )
        : null;
    final vector = ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (type == 'blend')
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: studioGradient(widget.style, theme),
              ),
            )
          else if (type != 'flat')
            DecoratedBox(decoration: BoxDecoration(gradient: wash)),
          if (landscapeAssets.containsKey(type))
            Landscape(
              key: ValueKey(type),
              id: type,
              time: _animation,
              dark: dark,
              motion: widget.animated,
              small: widget.thumbnail,
              pointer: widget.pointer,
            )
          else if (scene != null)
            CustomPaint(
              painter: ScenePainter(type, scene, _animation, dark, color),
            ),
          if (waves != null) CustomPaint(painter: waves),
          if (widget.style['wallpaper'] case final String id
              when type == 'photo') ...[
            ClipRect(
              child: Transform.scale(
                scale: 1 + studioPercent(widget.style, 'photoZoom', 0) / 100,
                alignment: photoFocus(widget.style),
                child: StudioPicture(
                  id,
                  animate:
                      widget.animated &&
                      !widget.thumbnail &&
                      widget.style['photoMotion'] != 'off',
                  fit: BoxFit.cover,
                  alignment: photoFocus(widget.style),
                  fallback: const SizedBox.shrink(),
                ),
              ),
            ),
            ColoredBox(
              color: theme.scaffoldBackgroundColor.withValues(
                alpha:
                    (int.tryParse(widget.style['dimming'] ?? '')
                            ?.clamp(0, 100) ??
                        (dark ? 64 : 78)) /
                    100,
              ),
            ),
          ],
        ],
      ),
    );
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final frozen =
        waves != null &&
        widget.cacheIdleWaves &&
        widget.animated &&
        !widget.thumbnail &&
        theme.platform == TargetPlatform.android &&
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.isCurrentOf(context) != false &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
        !DecorationActivity.activeOf(context);
    return RepaintBoundary(
      child: frozen
          ? _RestingWaves(
              color: theme.scaffoldBackgroundColor,
              wash: wash,
              waves: waves,
              fallback: vector,
            )
          : vector,
    );
  }
}

/// После остановки декора часы и индикатор продолжают обновляться.
/// Повторно используем один неподвижный фон без текста, фото и элементов
/// управления. Первое же касание возвращает исходное векторное рисование.
class _RestingWaves extends StatefulWidget {
  const _RestingWaves({
    required this.color,
    required this.wash,
    required this.waves,
    required this.fallback,
  });
  final Color color;
  final RadialGradient wash;
  final _Contours waves;
  final Widget fallback;

  @override
  State<_RestingWaves> createState() => _RestingWavesState();
}

class _RestingWavesState extends State<_RestingWaves>
    with WidgetsBindingObserver {
  ui.Image? _frame;
  Record? _key;
  bool _limited = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _clear() {
    _frame?.dispose();
    _frame = null;
    _key = null;
  }

  @override
  void didHaveMemoryPressure() {
    _clear();
    if (mounted) setState(() => _limited = true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) didHaveMemoryPressure();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    if (_limited) return widget.fallback;
    return LayoutBuilder(
      builder: (context, box) {
        if (!box.hasBoundedWidth || !box.hasBoundedHeight) {
          _clear();
          return widget.fallback;
        }
        final size = box.biggest;
        final width = (size.width * ratio).ceil();
        final height = (size.height * ratio).ceil();
        // Не более 12 МиБ при RGBA8. Для планшетов оставляем вектор.
        if (width < 1 ||
            height < 1 ||
            width > 4096 ||
            height > 4096 ||
            width * height > 3145728) {
          _clear();
          return widget.fallback;
        }
        final waves = widget.waves;
        final key = (
          size,
          ratio,
          widget.color,
          widget.wash,
          waves.color,
          waves.dark,
          waves.orbit,
          waves.amethyst,
          waves.animation.value,
        );
        if (key != _key) {
          _clear();
          final rect = Offset.zero & size;
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder)
            ..scale(width / size.width, height / size.height)
            ..drawRect(rect, Paint()..color = widget.color)
            ..drawRect(rect, Paint()..shader = widget.wash.createShader(rect));
          waves.paint(canvas, size);
          final picture = recorder.endRecording();
          try {
            _frame = picture.toImageSync(width, height);
            _key = key;
          } finally {
            picture.dispose();
          }
        }
        return RawImage(image: _frame, fit: BoxFit.fill);
      },
    );
  }
}

/// Угол градиента считается по той же шкале в миниатюре и на главной.
/// В светлом режиме смешиваем цвет с фоном, чтобы текст оставался читаемым.
LinearGradient studioGradient(Map<String, String> style, ThemeData theme) {
  final strength = studioPercent(style, 'gradientStrength', 78) / 100;
  final angle = studioPercent(style, 'gradientAngle', 14) * math.pi / 50;
  final direction = Alignment(math.cos(angle), math.sin(angle));
  Color stop(Color c) {
    final dark = theme.brightness == Brightness.dark;
    final a = dark
        ? .78 - .45 * c.computeLuminance()
        : .28 + .24 * c.computeLuminance();
    return Color.alphaBlend(
      c.withValues(alpha: strength * a),
      theme.scaffoldBackgroundColor,
    );
  }

  return LinearGradient(
    begin: -direction,
    end: direction,
    colors: [stop(gradientStart(style)), stop(gradientEnd(style))],
  );
}

class _Contours extends CustomPainter {
  _Contours(
    this.color,
    this.animation, {
    required this.dark,
    required this.orbit,
    required this.amethyst,
  }) : super(repaint: animation);
  final Color color;
  final bool dark;
  final bool orbit;
  final bool amethyst;
  final Animation<double> animation;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final phase = animation.value * 2 * math.pi;
    final rect = Offset.zero & size;
    canvas
      ..save()
      ..clipRect(rect);
    final amplitude = math.min(w * .16, h * .075);
    final bright = dark ? .88 : .43;
    final shades = amethyst
        ? const [
            Color(0xff9348ff),
            Color(0xffdb37e8),
            Color(0xff6153fc),
            Color(0xff963aec),
          ]
        : [
            Color.lerp(color, Colors.white, .21)!,
            color,
            Color.lerp(color, const Color(0xff6253f4), .28)!,
            color,
          ];
    if (!orbit) {
      for (final i in [0, 1]) {
        final x = w * (.5 + .25 * math.cos(phase + i * math.pi));
        final y = h * (.34 + .1 * i + .036 * math.sin(phase * 2 + i));
        final radius = math.min(w * .78, h * .49);
        final bounds = Rect.fromCircle(center: Offset(x, y), radius: radius);
        canvas.drawOval(
          bounds,
          Paint()
            ..shader = RadialGradient(
              colors: [
                shades[i].withValues(alpha: .135 * bright),
                shades[i].withValues(alpha: 0),
              ],
            ).createShader(bounds),
        );
      }
    }
    for (var i = 0; i < (orbit ? 3 : 4); i++) {
      final path = Path();
      final tint = shades[i];
      final t = i * .13;
      final center =
          h * ([.354, .425, .523, .655][i] + math.sin(phase + i * 1.6) * .024);
      if (orbit) {
        path.addOval(
          Rect.fromCenter(
            center: Offset(w * (.46 + .085 * math.sin(phase + i)), h * .345),
            width: w * (.68 + t * 2.7),
            height: h * (.26 + t * 1.6),
          ),
        );
      } else {
        // Гребни движутся в разных направлениях. Две гармоники дают
        // непараллельные линии, непрерывные при повторе цикла.
        final flow = phase * (i.isEven ? 1 : -1) + i * 1.93;
        final height = amplitude * (.76 + .21 * math.sin(phase * 2 + i));
        final freq = math.pi * (2.03 + .23 * i + .16 * math.cos(phase + i));
        final reflection = Path();
        for (var j = -1; j <= 101; j++) {
          final x = j / 100;
          final y =
              center +
              height *
                  (math.sin(x * freq + flow + .35) +
                      .25 * math.sin(x * freq * 1.62 + phase * 2 + i * 2.3) +
                      .09 * math.cos(x * 13 + phase * 3));
          final light =
              y +
              2.6 * math.sin(phase * 3 + x * 11 + i * 2.7) +
              .9 * math.sin(phase * 4 - x * 17);
          if (j < 0) {
            reflection.moveTo(w * x, light);
            path.moveTo(w * x, y);
          } else {
            reflection.lineTo(w * x, light);
            path.lineTo(w * x, y);
          }
        }
        canvas.drawPath(
          reflection,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.35
            ..color = tint.withValues(alpha: (i == 3 ? .068 : .185) * bright),
        );
        final fill = Path.from(path)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        final ridge = Rect.fromLTRB(
          0,
          center - amplitude,
          w,
          center + amplitude * 1.75,
        );
        canvas.drawPath(
          fill,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                tint.withValues(alpha: (i == 3 ? .032 : .105) * bright),
                tint.withValues(alpha: 0),
              ],
            ).createShader(ridge),
        );
      }
      final opacity = (i == 3 ? .35 : 1 - i * .13) * bright;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round;
      final point = .49 + .29 * math.sin(phase * 2 + i);
      for (final (width, strength) in [
        (26.0, .032),
        (12.0, .072),
        (5.0, .14),
        (1.8, .33),
      ]) {
        final alpha = strength * opacity;
        paint
          ..strokeWidth = width
          ..shader = LinearGradient(
            stops: [0, point * .71, point, point + (1 - point) * .54, 1],
            colors: [
              tint.withValues(alpha: alpha * .5),
              tint.withValues(alpha: alpha * .85),
              Color.lerp(
                tint,
                Colors.white,
                width < 2 ? .19 : .025,
              )!.withValues(alpha: alpha),
              tint.withValues(alpha: alpha * .52),
              tint.withValues(alpha: alpha * .92),
            ],
          ).createShader(rect);
        canvas.drawPath(path, paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Contours old) =>
      old.color != color ||
      old.dark != dark ||
      old.orbit != orbit ||
      old.amethyst != amethyst;
}
