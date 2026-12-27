import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// На телефоне паузой управляет жизненный цикл приложения. Там, где
/// используется таймер покоя, его сбрасывает только действие пользователя.
class DecorationActivity extends StatefulWidget {
  const DecorationActivity({
    required this.child,
    this.pauseWhenIdle = true,
    super.key,
  });

  static const idleDelay = Duration(seconds: 5);
  final bool pauseWhenIdle;
  final Widget child;

  static bool activeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Activity>()?.active ?? true;

  @override
  State<DecorationActivity> createState() => _DecorationActivityState();
}

class _DecorationActivityState extends State<DecorationActivity>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _active = true;
  bool _disabled = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.pauseWhenIdle) HardwareKeyboard.instance.addHandler(_keyboard);
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _active = _foreground;
  }

  @override
  void didUpdateWidget(DecorationActivity oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pauseWhenIdle == oldWidget.pauseWhenIdle) return;
    if (widget.pauseWhenIdle) {
      HardwareKeyboard.instance.addHandler(_keyboard);
    } else {
      HardwareKeyboard.instance.removeHandler(_keyboard);
    }
    _active = !_disabled && _foreground;
    _schedule();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.disableAnimationsOf(context);
    if (_disabled == disabled && _timer != null) return;
    _disabled = disabled;
    _active = !_disabled && _foreground;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = !_active || !widget.pauseWhenIdle
        ? null
        : Timer(DecorationActivity.idleDelay, () {
            if (mounted) setState(() => _active = false);
          });
  }

  bool _keyboard(KeyEvent event) {
    if (event is KeyDownEvent) _wake();
    return false;
  }

  void _wake([PointerEvent? event]) {
    if (_disabled || !_foreground) return;
    if (!_active) setState(() => _active = true);
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) {
      _wake();
    } else {
      _timer?.cancel();
      if (_active) setState(() => _active = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (widget.pauseWhenIdle) {
      HardwareKeyboard.instance.removeHandler(_keyboard);
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = _Activity(active: _active, child: widget.child);
    if (!widget.pauseWhenIdle) return scene;
    return Listener(
      onPointerDown: _wake,
      onPointerUp: _wake,
      onPointerSignal: _wake,
      onPointerPanZoomStart: _wake,
      onPointerPanZoomEnd: _wake,
      onPointerHover: _active ? null : _wake,
      child: scene,
    );
  }
}

class _Activity extends InheritedWidget {
  const _Activity({required this.active, required super.child});
  final bool active;

  @override
  bool updateShouldNotify(_Activity oldWidget) => active != oldWidget.active;
}

/// Медленным декоративным эффектам не нужны все 120 кадров экрана.
/// Время считаем по секундомеру, чтобы пропуск кадра не замедлял эффект.
class AmbientClock with WidgetsBindingObserver {
  AmbientClock(this.period, this.interval);

  final Duration period;
  final Duration interval;
  final _time = Stopwatch();
  final _phase = ValueNotifier<double>(0);
  late final animation = Animation<double>.fromValueListenable(_phase);
  Timer? _timer;
  bool _enabled = false;

  void update(
    BuildContext context, {
    required bool active,
    bool keepProgress = false,
  }) {
    final visible = TickerMode.valuesOf(context).enabled;
    final enabled =
        visible &&
        active &&
        MediaQuery.maybeDisableAnimationsOf(context) != true &&
        (keepProgress || DecorationActivity.activeOf(context));
    if (enabled == _enabled) return;
    _enabled = enabled;
    if (enabled) {
      WidgetsBinding.instance.addObserver(this);
    } else {
      WidgetsBinding.instance.removeObserver(this);
    }
    _sync(WidgetsBinding.instance.lifecycleState);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _sync(state);

  void _sync(AppLifecycleState? state) {
    if (!_enabled || state != null && state != AppLifecycleState.resumed) {
      _timer?.cancel();
      _timer = null;
      _time.stop();
      return;
    }
    _time.start();
    _timer ??= Timer.periodic(interval, (_) {
      _phase.value =
          (_time.elapsedMicroseconds % period.inMicroseconds) /
          period.inMicroseconds;
    });
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _phase.dispose();
  }
}
