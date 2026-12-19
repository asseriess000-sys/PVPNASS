import 'dart:async';

import 'package:pvpnass/domain/vpn/vpn_engine.dart';

enum SwitchResult { selected, busy, failed, restored, unavailable, cancelled }

/// Плитка, трей и окно используют один движок. Перед повторным стартом
/// обязательно ждём подтверждения остановки от нативной стороны.
class ServerSwitch {
  ServerSwitch(this.engine, {this.timeout = const Duration(seconds: 25)});
  final VpnEngine engine;
  final Duration timeout;
  bool _busy = false;
  bool _disposed = false;

  void dispose() {
    _disposed = true;
  }

  Future<VpnSession> _until(
    bool Function(VpnSession) terminal,
    void Function() action,
  ) async {
    final done = Completer<VpnSession>();
    void inspect(VpnSession s) {
      if (!done.isCompleted && terminal(s)) done.complete(s);
    }

    final sub = engine.changes.listen(
      inspect,
      onError: (Object error) {
        if (!done.isCompleted) done.completeError(error);
      },
    );
    try {
      action();
      inspect(engine.current);
      return await done.future.timeout(timeout);
    } finally {
      // Это подписка на общий поток статусов. cancel сразу убирает
      // слушателя, а остановку VPN подтверждает сам движок выше.
      sub.cancel().ignore();
    }
  }

  Future<VpnSession> _start(int id) => _until(
    (s) =>
        s.phase == VpnPhase.connected ||
        s.phase == VpnPhase.error ||
        s.phase == VpnPhase.disconnected,
    () => engine.connect(id),
  );

  Future<SwitchResult> choose(
    int id, {
    required Future<bool> Function(int) supported,
    required Future<void> Function(int) save,
    required Future<bool> Function() confirm,
    required bool restore,
  }) async {
    if (_busy || _disposed) return SwitchResult.busy;
    final initial = engine.current;
    if (initial.phase == VpnPhase.connecting ||
        initial.phase == VpnPhase.disconnecting) {
      return SwitchResult.busy;
    }
    _busy = true;
    try {
      final old = initial.nodeId;
      if (initial.phase != VpnPhase.connected) {
        await save(id);
        return SwitchResult.selected;
      }
      if (old == id) return SwitchResult.selected;
      if (old == null || !await supported(id)) return SwitchResult.unavailable;
      if (_disposed || !await confirm()) return SwitchResult.cancelled;
      if (_disposed ||
          engine.current.phase != VpnPhase.connected ||
          engine.current.nodeId != old) {
        return SwitchResult.cancelled;
      }
      final stopped = await _until(
        (s) => s.phase == VpnPhase.disconnected || s.phase == VpnPhase.error,
        engine.disconnect,
      );
      if (_disposed ||
          stopped.phase != VpnPhase.disconnected ||
          engine.current.phase != VpnPhase.disconnected) {
        return SwitchResult.failed;
      }
      if (!await supported(id)) return SwitchResult.failed;
      if (_disposed || engine.current.phase != VpnPhase.disconnected) {
        return SwitchResult.cancelled;
      }
      final result = await _start(id);
      if (_disposed) return SwitchResult.cancelled;
      if (result.phase == VpnPhase.connected && result.nodeId == id) {
        await save(id);
        return SwitchResult.selected;
      }
      // Отмена пользователем, отказ доступа и сбой очистки исключают
      // повторный запуск. Попытка восстановления может быть только одна.
      if (restore &&
          result.phase == VpnPhase.error &&
          result.nodeId == id &&
          (result.error == VpnError.connectionFailed ||
              result.error == VpnError.unsupportedProfile) &&
          await supported(old) &&
          !_disposed &&
          engine.current.phase == VpnPhase.error &&
          engine.current.nodeId == id) {
        final previous = await _start(old);
        if (previous.phase == VpnPhase.connected && previous.nodeId == old) {
          await save(old);
          return SwitchResult.restored;
        }
      }
      return SwitchResult.failed;
    } on TimeoutException {
      return SwitchResult.failed;
    } finally {
      _busy = false;
    }
  }
}
