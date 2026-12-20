import 'dart:async';

import 'package:flutter/widgets.dart';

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

  void update(BuildContext context, {required bool active}) {
    final visible = TickerMode.valuesOf(context).enabled;
    final enabled = visible && active;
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
