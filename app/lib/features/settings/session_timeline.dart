import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';

/// Используем существующий поток службы. Открытие графика не запускает
/// дополнительный опрос, таймер или проверку адреса.
final sessionTimelineProvider = Provider<SessionTimeline>((ref) {
  final timeline = SessionTimeline()
    ..record(ref.watch(vpnEngineProvider).current);
  ref.listen(sessionProvider, (_, next) {
    if (next.value case final session?) timeline.record(session);
  }, fireImmediately: true);
  return timeline;
});

typedef RateSample = ({int second, int down, int up, bool gap});

class SessionTimeline {
  SessionTimeline({this.clock = DateTime.now});
  final DateTime Function() clock;
  final _points = ListQueue<RateSample>();
  static const int capacitySeconds = 15 * 60;
  int? _server;
  int _last = 0;
  bool _gap = false;
  DateTime? startedAt;

  void record(VpnSession session) {
    // При смене сети Android временно сообщает connecting с длительностью
    // того же сеанса. Перезапуск ядра оставляет разрыв, но сохраняет график.
    final recovering =
        session.phase == VpnPhase.connecting &&
        startedAt != null &&
        session.nodeId == _server &&
        session.seconds > 0 &&
        session.seconds >= _last;
    final active = session.phase == VpnPhase.connected || recovering;
    if (!active || session.nodeId != _server || session.seconds < _last) {
      _points.clear();
      startedAt = null;
      _server = null;
      _last = 0;
      _gap = false;
    }
    if (!active || session.seconds < 0) return;
    _server = session.nodeId;
    _last = session.seconds;
    startedAt ??= clock().subtract(Duration(seconds: _last));
    while (_points.isNotEmpty &&
        _last - _points.first.second > capacitySeconds) {
      _points.removeFirst();
    }
    // Уведомления о состоянии и восстановление окна могут повторять
    // секунду или временно не содержать показаний счётчиков.
    if (recovering || !session.hasRateSample) {
      if (_points.isNotEmpty && (recovering || _last > _points.last.second)) {
        _gap = true;
      }
      return;
    }
    if (_points.isNotEmpty && _points.last.second == _last) {
      _gap = _points.removeLast().gap;
    }
    _points.add((
      second: _last,
      down: session.downloadKiB,
      up: session.uploadKiB,
      gap: _gap,
    ));
    _gap = false;
  }

  List<RateSample> window(int seconds) => _points
      .where((point) => point.second >= _last - seconds)
      .toList(growable: false);
}
