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
    this.radius = 26,
    this.menu = false,
    this.row = false,
    this.flat = false,
    this.highlight = false,
    this.padding = EdgeInsets.zero,
    super.key,
  });
  final Widget child;
  final double radius;
  final bool menu;
  final bool row;
  final bool flat;
  final bool highlight;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = ref.watch(studioProvider);
    final quality = ref.watch(glassQualityProvider);
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final tint = colors.secondary;
    final opaque = style['card'] == 'minimal';
    final outline = style['card'] == 'outline';
    final classic = style['card'] == 'classic';
    final blur =
        !opaque &&
        !outline &&
        !classic &&
        (quality != GlassQuality.low ||
            (menu && ref.watch(optionProvider('ui.glass')).value != 'low')) &&
        style['blur'] != 'off';
    final corner = studioRadius(style, radius);
    final r = BorderRadius.circular(corner);
    final transparency = (double.tryParse(style['transparency'] ?? '') ?? 78)
        .clamp(0, 100);
    final opacity = opaque
        ? .92
        : classic
        ? .61
        : outline
        ? .10
        : !blur
        ? (menu ? .91 : .52)
        : menu
        ? .33
        : ((flat ? .17 : .07) + (100 - transparency) * .006);
    final base = (dark ? const Color(0xff110f20) : Colors.white);
    final tone = Color.lerp(base, tint, highlight ? .16 : .035)!;
    final top = Color.alphaBlend(
      Colors.white.withValues(alpha: dark ? (menu ? .068 : .043) : .48),
      tone.withValues(alpha: opacity),
    );
    final bottom = Color.alphaBlend(
      tint.withValues(alpha: highlight ? .092 : .028),
      tone.withValues(alpha: opacity * .91),
    );
    final panel = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, .23, .7, 1],
          colors: [
            top,
            tone.withValues(alpha: opacity),
            bottom,
            tone.withValues(alpha: opacity + .04),
          ],
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );
    final sigma = menu
        ? 7.0
        : row
        ? 3.5
        : quality == GlassQuality.high
        ? 9.0
        : 5.0;
    final filter = !blur || flat
        ? null
        : ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
    return CustomPaint(
      foregroundPainter: _Lip(
        corner,
        tint,
        dark: dark,
        highlight: highlight,
        row: row,
        opaque: opaque,
      ),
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

class _Lip extends CustomPainter {
  const _Lip(
    this.r,
    this.tint, {
    required this.dark,
    required this.highlight,
    required this.row,
    required this.opaque,
  });
  final double r;
  final bool dark;
  final bool highlight;
  final bool row;
  final bool opaque;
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
        ? .26
        : .42;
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
    if (!opaque && !row) {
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
      old.opaque != opaque;
}

/// Короткое появление содержимого поверх непрерывного движения фона.
class Reveal extends ConsumerWidget {
  const Reveal({required this.child, this.back = false, super.key});
  final Widget child;
  final bool back;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final motion = ref.watch(optionProvider('ui.motion'));
    final animate =
        motion.hasValue &&
        motion.value != 'off' &&
        !MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: animate ? 0.0 : 1.0, end: 1),
      duration: animate ? const Duration(milliseconds: 330) : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (_, v, item) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset((1 - v) * (back ? -14 : 22), (1 - v) * 6),
          child: Transform.scale(scale: .976 + .024 * v, child: item),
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
  const PressFeedback({required this.child, super.key});
  final Widget child;
  @override
  ConsumerState<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends ConsumerState<PressFeedback> {
  bool pressing = false;
  void change(bool v) {
    if (pressing != v) setState(() => pressing = v);
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(optionProvider('ui.motion')).value == 'off' ||
        MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return Listener(
      onPointerDown: (_) => change(true),
      onPointerCancel: (_) => change(false),
      onPointerUp: (_) => change(false),
      child: AnimatedScale(
        scale: pressing ? .934 : 1,
        duration: Duration(milliseconds: pressing ? 96 : 318),
        curve: pressing ? Curves.easeOutQuad : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Свет на кромке и цвет выбранной темы повторяются в меню и настройках.
class GlassGlyph extends StatelessWidget {
  const GlassGlyph(this.icon, {super.key});
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = colors.secondary;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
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
                ?.copyWith(fontWeight: FontWeight.w600, letterSpacing: .84),
          ),
        ),
      ),
      action ?? const SizedBox(width: 48),
    ],
  );
}
