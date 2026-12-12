import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

final _program = FutureProvider<ui.FragmentProgram>(
  (ref) => ui.FragmentProgram.fromAsset('shaders/liquid.frag'),
);

class PowerEffect extends ConsumerStatefulWidget {
  const PowerEffect({
    required this.phase,
    required this.label,
    required this.onPressed,
    super.key,
  });
  final VpnPhase phase;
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
        quality != GlassQuality.low &&
        !MediaQuery.disableAnimationsOf(context) &&
        ref.watch(optionProvider('ui.motion')).value != 'off';
    if (motion && (connected || busy)) {
      if (!_clock.isAnimating) _clock.repeat();
    } else {
      _clock.stop();
    }
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _clock,
        builder: (context, child) {
          final t = motion ? _clock.value : 0.0;
          final colors = Theme.of(context).colorScheme;
          final enabled = widget.onPressed != null || busy;
          final ring = enabled ? PvColors.ring : colors.outline;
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
                        color: PvColors.accentGlow.withValues(
                          alpha: connected ? .28 : .13,
                        ),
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
                color: connected ? PvColors.ring : colors.surface,
                border: Border.all(
                  color: connected ? PvColors.ring : colors.outlineVariant,
                  width: 2,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  child!,
                  if (busy)
                    IgnorePointer(
                      child: SizedBox.square(
                        dimension: 96,
                        child: CircularProgressIndicator(
                          value: motion ? (0.15 + 0.7 * t) : 0.5,
                        ),
                      ),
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
                ? Colors.white
                : Theme.of(context).colorScheme.secondary,
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
          ),
          iconSize: 44,
          onPressed: widget.onPressed == null
              ? null
              : () {
                  if (defaultTargetPlatform == TargetPlatform.android) {
                    unawaited(HapticFeedback.selectionClick());
                  }
                  widget.onPressed!();
                },
          icon: Icon(switch (widget.phase) {
            VpnPhase.error => Icons.refresh,
            VpnPhase.connected => Icons.check,
            VpnPhase.connecting ||
            VpnPhase.disconnecting => Icons.hourglass_top,
            VpnPhase.disconnected => Icons.power_settings_new,
          }, semanticLabel: widget.label),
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
