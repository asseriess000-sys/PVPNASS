import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/power_sticker.dart';

final _program = FutureProvider<ui.FragmentProgram>(
  (ref) => ui.FragmentProgram.fromAsset('shaders/liquid.frag'),
);

class PowerEffect extends ConsumerStatefulWidget {
  const PowerEffect({
    required this.phase,
    required this.label,
    required this.onPressed,
    this.preview,
    super.key,
  });
  final VpnPhase phase;
  final Map<String, String>? preview;
  final String label;
  final VoidCallback? onPressed;
  @override
  ConsumerState<PowerEffect> createState() => _PowerEffectState();
}

class _PowerEffectState extends ConsumerState<PowerEffect>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  ui.FragmentProgram? _loaded;
  ui.FragmentShader? _shader;
  @override
  void dispose() {
    _clock.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style =
        widget.preview ?? ref.watch<Map<String, String>>(studioProvider);
    final kind = style['power'];
    final sticker = stickerStyles.contains(kind);
    final success = studioColor(style, 'onColor', PvColors.signal);
    final haptics = ref.watch(optionProvider('ui.haptics')).value != 'off';
    final quality = ref.watch(glassQualityProvider);
    final program = quality == GlassQuality.high
        ? ref.watch(_program).value
        : null;
    if (_loaded != program) {
      _shader?.dispose();
      _loaded = program;
      _shader = program?.fragmentShader();
    }
    final connected = widget.phase == VpnPhase.connected;
    final busy =
        widget.phase == VpnPhase.connecting ||
        widget.phase == VpnPhase.disconnecting;
    final motion =
        ref.watch(optionProvider('ui.glass')).value != 'low' &&
        !MediaQuery.disableAnimationsOf(context) &&
        ref.watch(optionProvider('ui.motion')).value != 'off';
    if (motion && (connected || busy)) {
      if (!_clock.isAnimating) _clock.repeat();
    } else {
      _clock.stop();
    }
    final symbol = powerIcon(
      style,
      busy
          ? 'busy'
          : connected
          ? 'on'
          : 'off',
      null,
      label: widget.label,
      failed: widget.phase == VpnPhase.error,
    );
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _clock,
        builder: (context, child) {
          final t = motion ? _clock.value : 0.0;
          final colors = Theme.of(context).colorScheme;
          final enabled = widget.onPressed != null || busy;
          final ring = !enabled
              ? colors.outline
              : connected
              ? success
              : colors.secondary;
          Widget progress() => IgnorePointer(
            child: Transform.rotate(
              angle: 6 * math.pi * t,
              child: CircularProgressIndicator(
                value: motion ? .32 + .14 * math.sin(4 * math.pi * t) : .5,
                strokeWidth: 2.4,
                strokeCap: StrokeCap.round,
                color: ring,
              ),
            ),
          );
          if (sticker && widget.phase != VpnPhase.error) {
            return SizedBox.square(
              dimension: 116,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Transform.translate(
                    offset: Offset(
                      0,
                      connected || busy ? math.sin(t * math.pi * 2) * 4 : 0,
                    ),
                    child: style['dynamic'] == 'on' && !connected && !busy
                        ? ColorFiltered(
                            // Оставляем исходную прозрачность за пределами рисунка.
                            colorFilter: const ColorFilter.matrix([
                              .2126,
                              .7152,
                              .0722,
                              0,
                              0,
                              .2126,
                              .7152,
                              .0722,
                              0,
                              0,
                              .2126,
                              .7152,
                              .0722,
                              0,
                              0,
                              0,
                              0,
                              0,
                              1,
                              0,
                            ]),
                            child: child,
                          )
                        : child,
                  ),
                  if (busy) progress(),
                ],
              ),
            );
          }
          if (const {'aura', 'glass', 'minimal', 'solid'}.contains(kind) ||
              style[busy
                      ? 'busy'
                      : connected
                      ? 'on'
                      : 'off'] !=
                  null) {
            return AnimatedContainer(
              duration: motion
                  ? const Duration(milliseconds: 340)
                  : Duration.zero,
              curve: Curves.easeOutCubic,
              width: 116,
              height: 116,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: kind == 'glass'
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          ring.withValues(alpha: .36),
                          colors.surface.withValues(alpha: .4),
                          ring.withValues(alpha: .08),
                        ],
                      )
                    : null,
                color: kind == 'glass'
                    ? null
                    : kind == 'solid'
                    ? colors.surface
                    : kind == 'minimal'
                    ? Colors.black
                    : colors.brightness == Brightness.dark
                    ? const Color(0xff11111b)
                    : colors.surface,
                border: Border.all(
                  width: 1.6,
                  color: kind == 'solid' || kind == 'minimal'
                      ? Colors.transparent
                      : ring.withValues(alpha: connected ? .95 : .36),
                ),
                boxShadow: [
                  if (kind != 'minimal')
                    BoxShadow(
                      color: ring.withValues(alpha: connected ? .25 : .085),
                      blurRadius: connected ? 28 : 10,
                    ),
                ],
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  child!,
                  if (busy) progress(),
                  if (motion && connected && kind != 'minimal')
                    IgnorePointer(
                      child: Transform.scale(
                        scale: 1 + .26 * t,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: success.withValues(
                                alpha: .32 * math.sin(math.pi * t),
                              ),
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }
          return Container(
            width: 116,
            height: 116,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ring, width: 2),
              color: ring.withValues(alpha: enabled ? .095 : .03),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: ring.withValues(alpha: .28),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                      BoxShadow(
                        color: ring.withValues(alpha: connected ? .32 : .21),
                        blurRadius:
                            28 +
                            (connected ? 6 * math.sin(t * 2 * math.pi) : 0),
                      ),
                    ]
                  : null,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    colors.surface,
                    Color.alphaBlend(
                      colors.primary.withValues(alpha: .22),
                      colors.surface,
                    ),
                    Color.alphaBlend(
                      colors.secondary.withValues(alpha: .55),
                      colors.surface,
                    ),
                  ],
                  stops: const [0, .8, 1],
                ),
                border: Border.all(
                  color: enabled ? colors.secondary : colors.outlineVariant,
                  width: 2,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  child!,
                  if (busy)
                    IgnorePointer(
                      child: SizedBox.square(dimension: 96, child: progress()),
                    ),
                  if (_shader case final shader? when enabled)
                    IgnorePointer(
                      child: CustomPaint(
                        size: const Size.square(96),
                        painter: _Liquid(shader, t, connected),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
        child: IconButton.filled(
          style: IconButton.styleFrom(
            minimumSize: const Size.square(96),
            foregroundColor: connected
                ? success
                : kind == 'minimal'
                ? Colors.white
                : style['power'] == 'aura'
                ? Theme.of(context).colorScheme.onSurface.withValues(alpha: .85)
                : Theme.of(context).colorScheme.secondary,
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
          ),
          iconSize: kind == 'aura' ? 54 : 44,
          onPressed: widget.onPressed == null
              ? null
              : () {
                  if (haptics &&
                      defaultTargetPlatform == TargetPlatform.android) {
                    unawaited(HapticFeedback.selectionClick());
                  }
                  widget.onPressed!();
                },
          icon: AnimatedSwitcher(
            duration: motion
                ? const Duration(milliseconds: 290)
                : Duration.zero,
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (icon, v) => FadeTransition(
              opacity: v,
              child: ScaleTransition(
                scale: Tween<double>(begin: .78, end: 1).animate(v),
                child: icon,
              ),
            ),
            child: KeyedSubtree(
              key: ValueKey((widget.phase, kind)),
              child: symbol,
            ),
          ),
        ),
      ),
    );
  }
}

class _Liquid extends CustomPainter {
  const _Liquid(this.shader, this.time, this.connected);
  final ui.FragmentShader shader;
  final double time;
  final bool connected;
  @override
  void paint(Canvas canvas, Size size) {
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, time * math.pi * 2)
      ..setFloat(3, connected ? 1 : 0.5);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_Liquid old) =>
      old.shader != shader || old.time != time || old.connected != connected;
}

IconData powerSymbol(Map<String, String> style) => switch (style['power']) {
  'bolt' => Icons.bolt_rounded,
  'shield' => Icons.shield_outlined,
  _ => Icons.power_settings_new,
};

Widget powerIcon(
  Map<String, String> style,
  String state,
  Color? color, {
  String? label,
  bool failed = false,
}) {
  final normal = Icon(
    failed
        ? Icons.refresh
        : state == 'busy'
        ? Icons.hourglass_top
        : powerSymbol(style),
    color: color,
    semanticLabel: label,
  );
  final id = style[state];
  if (!failed && id == null && stickerStyles.contains(style['power'])) {
    return Semantics(
      label: label,
      child: PowerSticker(
        style['power']!,
        state,
        size: color == null ? 90 : 44,
      ),
    );
  }
  if (id == null || failed) return normal;
  return Semantics(
    label: label,
    child: SizedBox.square(
      dimension: color == null ? 72 : 52,
      child: StudioPicture(id, fallback: normal),
    ),
  );
}
