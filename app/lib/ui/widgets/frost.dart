import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

/// У карточек одного уровня общий проход размытия. У выдвижного меню
/// свой слой, иначе через него проступают резкие края нижних карточек.
class Frost extends ConsumerWidget {
  const Frost({
    required this.child,
    this.radius = PvRadii.panel,
    this.menu = false,
    this.card = false,
    this.row = false,
    this.flat = false,
    this.highlight = false,
    this.previewStyle,
    this.quality,
    this.tint,
    this.padding = EdgeInsets.zero,
    super.key,
  });
  final Widget child;
  final double radius;
  final bool menu;
  final bool card;
  final bool row;
  final bool flat;
  final bool highlight;
  final GlassQuality? quality;
  final Color? tint;

  /// Карточки предпросмотра отражают черновик до сохранения темы.
  final Map<String, String>? previewStyle;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style =
        previewStyle ?? ref.watch<Map<String, String>>(studioProvider);
    final quality = this.quality ?? ref.watch(glassQualityProvider);
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final tint = colors.secondary;
    final blur =
        usesGlass(style) &&
        quality != GlassQuality.low &&
        !ref.watch(reduceTransparencyProvider);
    final opaque = !blur;
    final corner = studioRadius(style, radius);
    final r = BorderRadius.circular(corner);
    final transparency = (double.tryParse(style['transparency'] ?? '') ?? 78)
        .clamp(0, 100);
    // У меню нет гарантированного фона. Сохраняем видимый контекст
    // под панелью, а под текстом оставляем плотную подложку.
    final transmission = menu
        ? (dark ? .20 : .15)
        : flat || row
        ? (dark ? .47 : .39)
        : (dark ? .62 : .51);
    final opacity = opaque ? 1.0 : 1 - transparency * transmission / 100;
    final base = this.tint == null || opaque
        ? colors.surface
        : Color.alphaBlend(this.tint!, colors.surface);
    final tone = Color.lerp(base, tint, highlight ? .13 : .018)!;
    final matte = style['card'] == 'classic'
        ? colors.surfaceContainerHighest
        : tone;
    final top = Color.alphaBlend(
      Colors.white.withValues(alpha: dark ? (menu ? .047 : .033) : .42),
      tone.withValues(alpha: opacity),
    );
    final bottom = Color.alphaBlend(
      tint.withValues(alpha: highlight ? .092 : .028),
      tone.withValues(alpha: opacity * .91),
    );
    final fill = opaque
        ? null
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const [0, .23, .7, 1],
            colors: [
              top,
              tone.withValues(alpha: opacity),
              bottom,
              tone.withValues(alpha: (opacity + .04).clamp(0, 1)),
            ],
          );
    final content = Material(
      type: MaterialType.transparency,
      child: Padding(padding: padding, child: child),
    );
    final sigma = menu
        ? (quality == GlassQuality.high ? PvBlur.dialog : PvBlur.dialogBalanced)
        : (quality == GlassQuality.high ? PvBlur.card : PvBlur.cardBalanced);
    final filter = !blur || flat || row
        ? null
        : ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
    final rim = _Lip(
      corner,
      tint,
      dark: dark,
      highlight: highlight,
      row: row,
      opaque: opaque,
      outline: style['card'] == 'outline',
    );
    if (card &&
        !menu &&
        filter != null &&
        fill != null &&
        Theme.of(context).platform == TargetPlatform.android) {
      final cache = ref.watch(_cardSkinCache);
      final ratio = MediaQuery.devicePixelRatioOf(context);
      return ClipRRect(
        borderRadius: r,
        child: BackdropFilter.grouped(
          filter: filter,
          child: CustomPaint(
            painter: _CardSkin(cache, ratio, fill, rim, foreground: false),
            foregroundPainter: _CardSkin(
              cache,
              ratio,
              fill,
              rim,
              foreground: true,
            ),
            child: content,
          ),
        ),
      );
    }
    final panel = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        color: opaque ? (highlight ? tone : matte) : null,
        gradient: fill,
      ),
      child: content,
    );
    return CustomPaint(
      foregroundPainter: rim,
      child: ClipRRect(
        borderRadius: r,
        child: filter == null
            ? panel
            : menu
            ? BackdropFilter(filter: filter, child: panel)
            : BackdropFilter.grouped(filter: filter, child: panel),
      ),
    );
  }
}

final Provider<_CardSkinCache> _cardSkinCache =
    Provider.autoDispose<_CardSkinCache>((ref) {
      final cache = _CardSkinCache();
      WidgetsBinding.instance.addObserver(cache);
      ref.onDispose(() {
        WidgetsBinding.instance.removeObserver(cache);
        cache.clear();
      });
      return cache;
    });

/// Храним только рисунок стекла без текста, значков и фона под карточкой.
/// Две половины текстуры сохраняют порядок рисования заливки и кромок.
class _CardSkinCache with WidgetsBindingObserver {
  ui.Image? image;
  Size? _size;
  double? _ratio;
  LinearGradient? _gradient;
  _Lip? _lip;

  @override
  void didHaveMemoryPressure() => clear();

  void clear() {
    image?.dispose();
    image = null;
    _size = null;
    _ratio = null;
    _gradient = null;
    _lip = null;
  }

  ui.Image? resolve(
    Size size,
    double ratio,
    LinearGradient gradient,
    _Lip lip,
  ) {
    if (size == _size &&
        _ratio == ratio &&
        _gradient == gradient &&
        _lip != null &&
        !lip.shouldRepaint(_lip!)) {
      return image;
    }
    final w = (size.width * ratio).ceil();
    final h = (size.height * ratio).ceil();
    // По одному рисунку на экран, не более 3 МиБ при RGBA8.
    if (w == 0 || h == 0 || w > 4096 || h > 2048 || w * h > 393216) {
      clear();
      return null;
    }
    final recorder = ui.PictureRecorder();
    final surface = Canvas(recorder)
      ..save()
      ..scale(ratio);
    final rect = Offset.zero & size;
    surface
      ..drawRect(rect, Paint()..shader = gradient.createShader(rect))
      ..restore()
      ..translate(0, h.toDouble())
      ..scale(ratio);
    lip.paint(surface, size);
    final picture = recorder.endRecording();
    try {
      final result = picture.toImageSync(w, h * 2);
      image?.dispose();
      image = result;
      _ratio = ratio;
      _size = size;
      _gradient = gradient;
      _lip = lip;
      return result;
    } finally {
      picture.dispose();
    }
  }
}

class _CardSkin extends CustomPainter {
  const _CardSkin(
    this.cache,
    this.ratio,
    this.gradient,
    this.rim, {
    required this.foreground,
  });
  final _CardSkinCache cache;
  final double ratio;
  final LinearGradient gradient;
  final _Lip rim;
  final bool foreground;

  @override
  void paint(Canvas canvas, Size size) {
    final image = cache.resolve(size, ratio, gradient, rim);
    final rect = Offset.zero & size;
    if (image == null) {
      if (foreground) {
        rim.paint(canvas, size);
      } else {
        canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
      }
      return;
    }
    final source = Rect.fromLTWH(
      0,
      foreground ? image.height / 2 : 0,
      size.width * ratio,
      size.height * ratio,
    );
    canvas.drawImageRect(
      image,
      source,
      rect,
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(_CardSkin old) =>
      cache != old.cache ||
      ratio != old.ratio ||
      gradient != old.gradient ||
      foreground != old.foreground ||
      rim.shouldRepaint(old.rim);
}

class _Lip extends CustomPainter {
  const _Lip(
    this.r,
    this.tint, {
    required this.dark,
    required this.highlight,
    required this.row,
    required this.opaque,
    required this.outline,
  });
  final double r;
  final bool dark;
  final bool highlight;
  final bool row;
  final bool opaque;
  final bool outline;
  final Color tint;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final box = Offset.zero & size;
    final rect = RRect.fromRectAndRadius(box, Radius.circular(r));
    final edge = highlight
        ? tint
        : dark
        ? Colors.white
        : const Color(0xff403458);
    final opacity = highlight
        ? .96
        : opaque
        ? .14
        : row
        ? .19
        : .32;
    if (opaque) {
      canvas.drawRRect(
        rect.deflate(.65),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = highlight || outline ? 1.35 : 1
          ..color = edge.withValues(
            alpha: outline && !highlight ? .36 : opacity,
          ),
      );
      return;
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = highlight ? 1.55 : 1.04
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0, .24, .52, .78, 1],
        colors: [
          for (final v
              in highlight
                  ? [1.0, .89, .78, .87, .98]
                  : [1.0, .55, .28, .4, .65])
            edge.withValues(alpha: v * opacity),
        ],
      ).createShader(box);
    canvas.drawRRect(rect.deflate(.6), paint);
    if (!row) {
      paint
        ..strokeWidth = .92
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: dark ? .115 : .6),
            Colors.transparent,
            tint.withValues(alpha: .09),
          ],
        ).createShader(box);
      canvas.drawRRect(rect.deflate(1.7), paint);
    }
  }

  @override
  bool shouldRepaint(_Lip old) =>
      old.r != r ||
      old.dark != dark ||
      old.tint != tint ||
      old.highlight != highlight ||
      old.row != row ||
      old.outline != outline ||
      old.opaque != opaque;
}

/// При нулевой длительности AnimatedSize может запросить повторную
/// разметку во время самой разметки. Показываем новый размер сразу.
class MotionSize extends StatelessWidget {
  const MotionSize({required this.duration, required this.child, super.key});

  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? child
      : AnimatedSize(
          duration: duration,
          alignment: Alignment.topCenter,
          curve: Curves.easeOutCubic,
          child: child,
        );
}

/// Короткое появление содержимого поверх непрерывного движения фона.
class Reveal extends ConsumerWidget {
  const Reveal({required this.child, this.back = false, super.key});
  final Widget child;
  final bool back;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final animate =
        ref.watch(motionAllowedProvider) &&
        !MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: animate ? 0.0 : 1.0, end: 1),
      duration: animate ? PvDurations.fast : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (_, v, item) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset((1 - v) * (back ? -8 : 12), (1 - v) * 4),
          child: Transform.scale(scale: .988 + .012 * v, child: item),
        ),
      ),
      child: child,
    );
  }
}

/// Последняя вкладка может выходить за область просмотра. Сглаживаем
/// край и оставляем место за последней надписью в конце прокрутки.
class TabEdge extends StatelessWidget {
  const TabEdge({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (box) =>
        const LinearGradient(colors: [Colors.white, Colors.transparent])
            .createShader(Rect.fromLTWH(box.right - 28, 0, 28, box.height)),
    child: child,
  );
}

class PressFeedback extends ConsumerStatefulWidget {
  const PressFeedback({required this.child, this.recessed = false, super.key});
  final Widget child;
  final bool recessed;

  static double depthOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PressDepth>()?.depth ?? 0;

  @override
  ConsumerState<PressFeedback> createState() => _PressFeedbackState();
}

class _PressDepth extends InheritedWidget {
  const _PressDepth({required this.depth, required super.child});
  final double depth;

  @override
  bool updateShouldNotify(_PressDepth oldWidget) => oldWidget.depth != depth;
}

class _PressFeedbackState extends ConsumerState<PressFeedback> {
  bool pressing = false;
  void change(bool v) {
    if (pressing != v) setState(() => pressing = v);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(motionAllowedProvider) ||
        MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    final duration = pressing ? PvDurations.press : PvDurations.fast;
    final curve = pressing ? Curves.easeOutQuad : Curves.easeOutCubic;
    return Listener(
      onPointerDown: (_) => change(true),
      onPointerCancel: (_) => change(false),
      onPointerUp: (_) => change(false),
      // На объёмной кнопке движется только клавиша. Её обод и область
      // попадания остаются неподвижными, даже при отмене жеста.
      child: widget.recessed
          ? TweenAnimationBuilder<double>(
              tween: Tween(end: pressing ? 1 : 0),
              duration: duration,
              curve: curve,
              child: widget.child,
              builder: (context, depth, child) =>
                  _PressDepth(depth: depth, child: child!),
            )
          : AnimatedScale(
              scale: pressing ? .96 : 1,
              duration: duration,
              curve: curve,
              child: widget.child,
            ),
    );
  }
}

/// Свет на кромке и цвет выбранной темы повторяются в меню и настройках.
class GlassGlyph extends ConsumerWidget {
  const GlassGlyph(this.icon, {super.key});
  final IconData icon;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glass =
        usesGlass(ref.watch(studioProvider)) &&
        ref.watch(glassQualityProvider) != GlassQuality.low;
    final colors = Theme.of(context).colorScheme;
    final accent = colors.secondary;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: glass ? null : Color.lerp(colors.surface, accent, .12),
        gradient: !glass
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.onSurface.withValues(alpha: .17),
                  accent.withValues(alpha: .28),
                  accent.withValues(alpha: .09),
                ],
              ),
        border: Border.all(
          width: .8,
          color: colors.onSurface.withValues(alpha: .2),
        ),
      ),
      child: Icon(icon, size: 20, color: colors.onSurface),
    );
  }
}

class GlassHeader extends StatelessWidget {
  const GlassHeader(this.title, {required this.onBack, this.action, super.key});
  final String title;
  final VoidCallback onBack;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      PressFeedback(
        child: Frost(radius: 24, child: BackButton(onPressed: onBack)),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -.24),
          ),
        ),
      ),
      action ?? const SizedBox(width: 48),
    ],
  );
}
