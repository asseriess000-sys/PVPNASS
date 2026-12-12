import 'dart:async';

import 'package:pvpnass/domain/vpn/vpn_engine.dart';

enum DemoScenario { success, slow, failure, interruption }

/// Все события локальны. Один таймер принадлежит одному переходу или сеансу.
class FakeVpnEngine implements VpnEngine {
  FakeVpnEngine({this.scenario = DemoScenario.success});

  final DemoScenario scenario;
  final _events = StreamController<VpnSession>.broadcast();
  Timer? _timer;

  @override
  VpnSession current = const VpnSession(VpnPhase.disconnected);

  @override
  Stream<VpnSession> get changes => _events.stream;

  @override
  void connect(int nodeId) {
    if (_events.isClosed ||
        (current.phase != VpnPhase.disconnected &&
            current.phase != VpnPhase.error)) {
      return;
    }
    _emit(VpnSession(VpnPhase.connecting, nodeId: nodeId));
    _timer = Timer(
      Duration(seconds: scenario == DemoScenario.slow ? 6 : 1),
      () {
        if (scenario == DemoScenario.failure) {
          _emit(
            VpnSession(
              VpnPhase.error,
              nodeId: nodeId,
              error: VpnError.connectionFailed,
            ),
          );
          return;
        }
        _emit(VpnSession(VpnPhase.connected, nodeId: nodeId));
        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          final tick = timer.tick;
          if (scenario == DemoScenario.interruption && tick == 4) {
            timer.cancel();
            _emit(
              VpnSession(
                VpnPhase.error,
                nodeId: nodeId,
                error: VpnError.connectionLost,
              ),
            );
            return;
          }
          _emit(
            VpnSession(
              VpnPhase.connected,
              nodeId: nodeId,
              seconds: tick,
              downloadKiB: 96 + tick * 17 % 160,
              uploadKiB: 18 + tick * 7 % 48,
            ),
          );
        });
      },
    );
  }

  @override
  void disconnect() {
    if (_events.isClosed ||
        current.phase == VpnPhase.disconnected ||
        current.phase == VpnPhase.disconnecting) {
      return;
    }
    _timer?.cancel();
    _emit(VpnSession(VpnPhase.disconnecting, nodeId: current.nodeId));
    _timer = Timer(
      const Duration(milliseconds: 350),
      () => _emit(const VpnSession(VpnPhase.disconnected)),
    );
  }

  void _emit(VpnSession session) {
    current = session;
    _events.add(session);
  }

  void dispose() {
    _timer?.cancel();
    unawaited(_events.close());
  }
}
