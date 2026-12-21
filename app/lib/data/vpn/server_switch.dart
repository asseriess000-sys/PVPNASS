import 'dart:async';

import 'package:pvpnass/domain/vpn/vpn_engine.dart';

enum SwitchResult { selected, busy, failed, restored, unavailable, cancelled }

typedef _Choice = ({
  int id,
  Future<bool> Function(int) supported,
  Future<void> Function(int) save,
  Future<bool> Function() confirm,
  bool Function() restore,
  void Function(VpnError)? onFailure,
  Completer<SwitchResult> done,
});

/// Только один исполнитель обращается к движку. Новое касание заменяет цель,
/// не прерывая ожидание подтверждения уже отправленной команды.
class ServerSwitch {
  ServerSwitch(this.engine, {this.timeout = const Duration(seconds: 25)});
  final VpnEngine engine;
  final Duration timeout;
  final _targets = StreamController<int?>.broadcast();
  Stream<int?> get targets => _targets.stream;
  _Choice? _latest;
  Completer<VpnSession>? _waiting;
  bool _disposed = false;

  void dispose() {
    _disposed = true;
    final waiting = _waiting;
    if (waiting != null && !waiting.isCompleted) {
      waiting.complete(engine.current);
    }
    _finish(SwitchResult.cancelled);
    unawaited(_targets.close());
  }

  void _finish(SwitchResult result, [VpnError? reason]) {
    final choice = _latest;
    if (choice == null) return;
    _latest = null;
    _targets.add(null);
    if (reason != null) choice.onFailure?.call(reason);
    choice.done.complete(result);
  }

  Future<VpnSession> _until(
    bool Function(VpnSession) terminal,
    void Function() action,
  ) async {
    final done = _waiting = Completer<VpnSession>();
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
      _waiting = null;
      // Отмена слушателя не останавливает сам VPN.
      sub.cancel().ignore();
    }
  }

  Future<SwitchResult> choose(
    int id, {
    required Future<bool> Function(int) supported,
    required Future<void> Function(int) save,
    required Future<bool> Function() confirm,
    required bool Function() restore,
    void Function(VpnError)? onFailure,
  }) {
    final previous = _latest;
    // Если подключение запустила плитка или его останавливает владелец, мы
    // не можем считать этот переход частью своей очереди.
    if (_disposed ||
        (previous == null &&
            (engine.current.phase == VpnPhase.connecting ||
                engine.current.phase == VpnPhase.disconnecting))) {
      return Future.value(SwitchResult.busy);
    }
    final done = Completer<SwitchResult>();
    _latest = (
      id: id,
      supported: supported,
      save: save,
      confirm: confirm,
      restore: restore,
      onFailure: onFailure,
      done: done,
    );
    _targets.add(id);
    if (previous == null) {
      unawaited(_run());
    } else {
      previous.done.complete(SwitchResult.cancelled);
    }
    return done.future;
  }

  Future<void> _run() async {
    final managed = engine is ManagedSwitchEngine
        ? engine as ManagedSwitchEngine
        : null;
    final epoch = managed?.stopEpoch;
    var expected = engine.current;
    bool unchanged() =>
        !_disposed &&
        managed?.stopEpoch == epoch &&
        expected.phase == engine.current.phase &&
        expected.nodeId == engine.current.nodeId &&
        expected.error == engine.current.error;

    Future<VpnSession> start(int id) => _until(
      (s) =>
          s.phase == VpnPhase.connected ||
          s.phase == VpnPhase.error ||
          s.phase == VpnPhase.disconnected,
      () => managed == null
          ? engine.connect(id)
          : managed.connectForSwitch(id, epoch!),
    );

    // Пока исходный сервер остановлен, следующий выбор продолжает смену,
    // даже если движок сейчас сообщает «отключено» или ошибку запуска.
    int? stoppedNode;
    var allowRestore = false;
    try {
      while (unchanged()) {
        final choice = _latest!;
        final id = choice.id;
        if (stoppedNode == null && expected.phase != VpnPhase.connected) {
          await choice.save(id);
          if (choice != _latest) continue;
          return _finish(SwitchResult.selected);
        }
        final old = stoppedNode ?? expected.nodeId;
        if (old == null) return _finish(SwitchResult.unavailable);
        if (stoppedNode == null && old == id) {
          return _finish(SwitchResult.selected);
        }

        VpnError? failure;
        if (managed != null) {
          failure = await managed.validateSwitch(id).timeout(timeout);
        } else if (!await choice.supported(id)) {
          failure = VpnError.unsupportedProfile;
        }
        if (!unchanged()) break;
        if (choice != _latest) continue;
        if (failure != null && stoppedNode == null) {
          return _finish(SwitchResult.unavailable, failure);
        }
        if (failure != null &&
            failure != VpnError.connectionFailed &&
            failure != VpnError.unsupportedProfile) {
          return _finish(SwitchResult.failed, failure);
        }
        if (failure == null) {
          if (stoppedNode == null) {
            // Подтверждаем именно перерыв в работе VPN. Повторный диалог
            // после остановки оставил бы пользователя ждать без защиты.
            final accepted = await choice.confirm();
            if (!unchanged()) break;
            if (choice != _latest) continue;
            if (!accepted) return _finish(SwitchResult.cancelled);
            allowRestore = choice.restore();
            expected = await _until(
              (s) =>
                  s.phase == VpnPhase.disconnected || s.phase == VpnPhase.error,
              managed?.disconnectForSwitch ?? engine.disconnect,
            );
            if (!unchanged() || expected.phase != VpnPhase.disconnected) {
              return _finish(SwitchResult.failed, expected.error);
            }
            stoppedNode = old;
            if (choice != _latest) continue;
          }

          // Обновление подписки могло удалить цель, пока закрывался туннель.
          final exists = await choice.supported(id);
          if (!unchanged()) break;
          if (choice != _latest) continue;
          if (!exists) {
            failure = VpnError.unsupportedProfile;
          } else {
            expected = await start(id);
            if (!unchanged() || expected.nodeId != id) {
              return _finish(SwitchResult.failed, expected.error);
            }
            if (expected.phase == VpnPhase.connected) {
              stoppedNode = null;
              await choice.save(id);
              if (choice != _latest) continue;
              return _finish(SwitchResult.selected);
            }
            failure = expected.error;
            if (expected.phase != VpnPhase.error ||
                (failure != VpnError.connectionFailed &&
                    failure != VpnError.unsupportedProfile)) {
              return _finish(SwitchResult.failed, failure);
            }
            if (choice != _latest) continue;
          }
        }

        // Отмена, отказ доступа и сбой очистки никогда сюда не попадают.
        if (!allowRestore || !await choice.supported(old)) {
          return _finish(SwitchResult.failed, failure);
        }
        if (!unchanged()) break;
        if (choice != _latest) continue;
        expected = await start(old);
        if (!unchanged() ||
            expected.phase != VpnPhase.connected ||
            expected.nodeId != old) {
          return _finish(SwitchResult.failed, expected.error ?? failure);
        }
        stoppedNode = null;
        await choice.save(old);
        if (choice != _latest) continue;
        return _finish(SwitchResult.restored, failure);
      }
      _finish(SwitchResult.cancelled);
    } on TimeoutException {
      _finish(SwitchResult.failed);
    } on Object catch (error, stack) {
      final choice = _latest;
      if (choice == null) return;
      _latest = null;
      _targets.add(null);
      choice.done.completeError(error, stack);
    }
  }
}
