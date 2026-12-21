import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/ambient_clock.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/landscape.dart';
import 'package:pvpnass/ui/widgets/scene_painter.dart';

class GlowBackground extends ConsumerStatefulWidget {
  const GlowBackground({required this.child, super.key});
  final Widget child;
  @override
  ConsumerState<GlowBackground> createState() => _GlowBackgroundState();
}

class _GlowBackgroundState extends ConsumerState<GlowBackground> {
  final ValueNotifier<Offset> _pointer = ValueNotifier(Offset.zero);
  @override
  void dispose() {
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
    final style = ref.watch(studioProvider);
    final motion = ref.watch(optionProvider('ui.motion'));
    final animated =
        ref.watch(glassQualityProvider) != GlassQuality.low &&
        motion.hasValue &&
        motion.value != 'off' &&
        !MediaQuery.disableAnimationsOf(context);
    final depth =
        animated &&
        style['depth'] != 'off' &&
        landscapeAssets.containsKey(style['background']);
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
            pointer: depth ? _pointer : null,
          ),
          BackdropGroup(child: widget.child),
        ],
      ),
    );
  }
}

class StudioBackground extends StatefulWidget {
  const StudioBackground({
    required this.style,
    this.animated = false,
    this.thumbnail = false,
    this.pointer,
    super.key,
  });
  final Map<String, String> style;
  final bool animated;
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
    final scene = lines || type == 'flat' || type == 'photo'
        ? null
        : sceneCatalog(AppLocalizations.of(context))[type];
    _clock.update(
      context,
      active: widget.animated && (lines || scene != null && type != 'gradient'),
    );
    return RepaintBoundary(
      child: ColoredBox(
        color: theme.scaffoldBackgroundColor,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (type != 'flat')
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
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
                      theme.colorScheme.primary.withValues(
                        alpha: dark ? .105 : .06,
                      ),
                      color.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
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
            if (lines)
              CustomPaint(
                painter: _Contours(
                  color,
                  _animation,
                  amethyst: widget.style['accent'] == auraStyle['accent'],
                  dark: dark,
                  orbit: type == 'orbit',
                ),
              ),
            if (widget.style['wallpaper'] case final String id
                when type == 'photo') ...[
              StudioPicture(
                id,
                fit: BoxFit.cover,
                fallback: const SizedBox.shrink(),
              ),
              ColoredBox(
                color: theme.scaffoldBackgroundColor.withValues(
                  alpha: dark ? .64 : .78,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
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
    final amplitude = math.min(w * .16, h * .082);
    final bright = dark ? 1.0 : .54;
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
                shades[i].withValues(alpha: .086 * bright),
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
          h * ([.332, .435, .566, .738][i] + math.sin(phase + i * 1.6) * .024);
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
                tint.withValues(alpha: (i == 3 ? .052 : .16) * bright),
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
        (13.0, .026),
        (7.5, .082),
        (4.4, .17),
        (2.6, .23),
        (1.2, .34),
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
