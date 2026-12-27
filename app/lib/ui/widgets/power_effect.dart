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
import 'package:pvpnass/ui/widgets/ambient_clock.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/power_sticker.dart';

part 'android_power_face.dart';
part 'power_dial.dart';

final _program = FutureProvider<ui.FragmentProgram>(
  (ref) => ui.FragmentProgram.fromAsset('shaders/liquid.frag'),
);

class PowerEffect extends ConsumerStatefulWidget {
  const PowerEffect({
    required this.phase,
    required this.label,
    required this.onPressed,
    this.preview,
    this.thumbnail = false,
    super.key,
  });
  final VpnPhase phase;
  final Map<String, String>? preview;
  final bool thumbnail;
  final String label;
  final VoidCallback? onPressed;
  @override
  ConsumerState<PowerEffect> createState() => _PowerEffectState();
}

class _PowerEffectState extends ConsumerState<PowerEffect> {
  final _pulse = AmbientClock(
    const Duration(seconds: 3),
    const Duration(milliseconds: 33),
  );
  Animation<double> get _clock => _pulse.animation;
  ui.FragmentProgram? _loaded;
  ui.FragmentShader? _shader;
  @override
  void dispose() {
    _pulse.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style =
        widget.preview ?? ref.watch<Map<String, String>>(studioProvider);
    final quality = ref.watch(glassQualityProvider);
    final kind =
        style['power'] == 'glass' &&
            (!usesGlass(style) ||
                ref.watch(reduceTransparencyProvider) ||
                quality == GlassQuality.low)
        ? 'solid'
        : style['power'];
    final success = studioColor(style, 'onColor', PvColors.signal);
    final haptics = ref.watch(optionProvider('ui.haptics')).value != 'off';
    final connected = widget.phase == VpnPhase.connected;
    final busy =
        widget.phase == VpnPhase.connecting ||
        widget.phase == VpnPhase.disconnecting;
    final image =
        style[busy
            ? 'busy'
            : connected
            ? 'on'
            : 'off'];
    final frame = image == null || widget.phase == VpnPhase.error
        ? 'theme'
        : style['buttonFrame'] ?? 'theme';
    final sticker =
        frame == 'free' || frame == 'theme' && stickerStyles.contains(kind);
    final tile = frame == 'tile';
    final shape = tile ? BoxShape.rectangle : BoxShape.circle;
    final corners = tile ? BorderRadius.circular(33) : null;
    final androidFace =
        kind == 'aura' &&
        image == null &&
        Theme.of(context).platform == TargetPlatform.android;
    final dial =
        androidFace ||
        _dials.contains(kind) &&
            image == null &&
            widget.phase != VpnPhase.error;
    final program =
        quality == GlassQuality.high &&
            !dial &&
            !sticker &&
            image == null &&
            !const {'aura', 'glass', 'minimal', 'solid'}.contains(kind)
        ? ref.watch(_program).value
        : null;
    if (_loaded != program) {
      _shader?.dispose();
      _loaded = program;
      _shader = program?.fragmentShader();
    }
    final motion =
        !widget.thumbnail &&
        quality != GlassQuality.low &&
        !MediaQuery.disableAnimationsOf(context) &&
        ref.watch(motionAllowedProvider);
    _pulse.update(
      context,
      keepProgress: busy && widget.preview == null,
      active:
          motion &&
          (busy ||
              connected &&
                  !androidFace &&
                  kind != 'minimal' &&
                  (image == null || style['buttonMotion'] != 'off')),
    );
    // У стикеров в режиме сцены цвет появляется при подключении.
    Widget sceneColor(Widget child) =>
        sticker && style['dynamic'] == 'on' && !connected && !busy
        ? ColorFiltered(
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
        : child;
    if (dial) {
      final colors = Theme.of(context).colorScheme;
      final accent = studioColor(style, 'onColor', accentOf(style));
      final enabled = widget.onPressed != null;
      final active = connected || busy;
      final reduced = quality == GlassQuality.low;
      return RepaintBoundary(
        child: Semantics(
          label: widget.label,
          button: true,
          enabled: enabled,
          onTap: widget.onPressed,
          excludeSemantics: true,
          child: TweenAnimationBuilder<double>(
            // Состояние ожидания рисуем отдельно. Полный свет означает
            // событие работающего движка, даже при повторном нажатии.
            tween: Tween(
              end: busy && !androidFace
                  ? .38
                  : connected
                  ? 1
                  : 0,
            ),
            duration: motion
                ? const Duration(milliseconds: 310)
                : Duration.zero,
            curve: Curves.easeOutCubic,
            builder: (context, amount, tap) => androidFace
                ? _AndroidPowerFace(
                    amount: amount,
                    accent: accentOf(style),
                    light: colors.brightness == Brightness.dark
                        ? success
                        : studioColor(style, 'onColor', PvLightColors.signal),
                    enabled: enabled,
                    busy: busy,
                    clock: motion ? _clock : null,
                    failed: widget.phase == VpnPhase.error,
                    child: tap!,
                  )
                : sceneColor(
                    CustomPaint(
                      painter: _PowerDial(
                        kind!,
                        accent,
                        amount,
                        _clock,
                        enabled: enabled || busy,
                        busy: busy,
                        dark: colors.brightness == Brightness.dark,
                        glow: !reduced,
                        animate: motion && active,
                      ),
                      child: tap,
                    ),
                  ),
            child: SizedBox.square(
              dimension: 116,
              child: Material(
                type: MaterialType.transparency,
                child: InkResponse(
                  key: const Key('power-action'),
                  containedInkWell: true,
                  customBorder: const CircleBorder(),
                  splashFactory: androidFace ? NoSplash.splashFactory : null,
                  highlightColor: androidFace
                      ? colors.onSurface.withValues(alpha: .04)
                      : null,
                  onTap: enabled ? () => _press(haptics) : null,
                ),
              ),
            ),
          ),
        ),
      );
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
      animate:
          motion &&
          (busy && widget.preview == null ||
              DecorationActivity.activeOf(context)),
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
                      (connected || busy) &&
                              (image == null || style['buttonMotion'] != 'off')
                          ? math.sin(t * math.pi * 2) * 4
                          : 0,
                    ),
                    child: sceneColor(child!),
                  ),
                  if (busy) progress(),
                ],
              ),
            );
          }
          if (const {'aura', 'glass', 'minimal', 'solid'}.contains(kind) ||
              image != null) {
            return AnimatedContainer(
              key: ValueKey(shape),
              duration: motion
                  ? const Duration(milliseconds: 340)
                  : Duration.zero,
              curve: Curves.easeOutCubic,
              width: 116,
              height: 116,
              decoration: BoxDecoration(
                shape: shape,
                borderRadius: corners,
                gradient: kind == 'aura' && colors.brightness == Brightness.dark
                    ? const RadialGradient(
                        center: Alignment(0, -.26),
                        radius: .68,
                        colors: [Color(0xff171822), Color(0xff0c0d12)],
                      )
                    : kind == 'glass'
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
                color:
                    kind == 'glass' ||
                        kind == 'aura' && colors.brightness == Brightness.dark
                    ? null
                    : kind == 'solid'
                    ? colors.surface
                    : kind == 'minimal'
                    ? Colors.black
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
                  if (motion &&
                      connected &&
                      kind != 'minimal' &&
                      (image == null || style['buttonMotion'] != 'off'))
                    IgnorePointer(
                      child: Transform.scale(
                        scale: 1 + .26 * t,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: shape,
                            borderRadius: corners,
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
            shape: tile ? RoundedRectangleBorder(borderRadius: corners!) : null,
            padding: image == null ? null : EdgeInsets.zero,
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
          iconSize: kind == 'aura' ? 52 : 44,
          onPressed: widget.onPressed == null ? null : () => _press(haptics),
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
              key: ValueKey((widget.phase, kind, image)),
              child: symbol,
            ),
          ),
        ),
      ),
    );
  }

  void _press(bool haptics) {
    if (haptics && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(HapticFeedback.selectionClick());
    }
    widget.onPressed?.call();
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
  'aura' => Icons.power_settings_new_rounded,
  _ => Icons.power_settings_new,
};

Widget powerIcon(
  Map<String, String> style,
  String state,
  Color? color, {
  String? label,
  bool animate = true,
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
        animate: animate,
      ),
    );
  }
  if (id == null || failed) return normal;
  return Semantics(
    label: label,
    child: SizedBox.square(
      dimension:
          (color == null ? 72 : 52) *
          (int.tryParse(style['buttonArtSize'] ?? '') ?? 65).clamp(30, 100) /
          65,
      child: StudioPicture(
        id,
        fallback: normal,
        animate: animate && style['buttonMotion'] != 'off',
      ),
    ),
  );
}
