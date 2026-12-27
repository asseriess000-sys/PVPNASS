import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/vpn/server_switch.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

class _Engine implements VpnEngine {
  final events = StreamController<VpnSession>.broadcast();
  final actions = <int>[];
  bool failStop = false;
  bool hanging = false;
  bool holdStart = false;
  VpnError? failStart;
  bool cancel = false;
  @override
  VpnSession current = const VpnSession(VpnPhase.connected, nodeId: 1);
  @override
  Stream<VpnSession> get changes => events.stream;
  void emit(VpnSession session) {
    current = session;
    events.add(session);
  }

  @override
  void disconnect() {
    actions.add(0);
    emit(const VpnSession(VpnPhase.disconnecting, nodeId: 1));
    if (!hanging) {
      scheduleMicrotask(
        () => emit(
          failStop
              ? const VpnSession(VpnPhase.error, error: VpnError.cleanupFailed)
              : const VpnSession(VpnPhase.disconnected),
        ),
      );
    }
  }

  @override
  void connect(int nodeId) {
    expect(current.phase, anyOf(VpnPhase.disconnected, VpnPhase.error));
    actions.add(nodeId);
    emit(VpnSession(VpnPhase.connecting, nodeId: nodeId));
    if (holdStart) return;
    scheduleMicrotask(
      () => emit(
        cancel
            ? const VpnSession(VpnPhase.disconnected)
            : nodeId == 2 && failStart != null
            ? VpnSession(VpnPhase.error, nodeId: nodeId, error: failStart)
            : VpnSession(VpnPhase.connected, nodeId: nodeId),
      ),
    );
  }
}

class _Managed extends _Engine implements ManagedSwitchEngine {
  @override
  int stopEpoch = 5;
  VpnError? invalid;
  final validated = <int>[];
  @override
  Future<VpnError?> validateSwitch(int nodeId) async {
    validated.add(nodeId);
    return invalid;
  }

  @override
  void disconnectForSwitch() => super.disconnect();

  @override
  void connectForSwitch(int nodeId, int stopEpoch) {
    expect(stopEpoch, this.stopEpoch);
    super.connect(nodeId);
  }
}

class _Live extends _Managed implements LiveSwitchEngine {
  final changesRequested = <(int, bool)>[];
  final started = Completer<void>();
  Completer<void>? wait;
  final refused = <int>{};
  bool manualStop = false;
  bool mismatched = false;
  @override
  Future<VpnError?> switchWhileConnected(
    int id,
    int epoch, {
    required bool restore,
  }) async {
    expect(epoch, stopEpoch);
    final old = current.nodeId!;
    changesRequested.add((id, restore));
    if (!started.isCompleted) started.complete();
    await wait?.future;
    if (manualStop) {
      stopEpoch++;
      emit(const VpnSession(VpnPhase.disconnected));
      return VpnError.connectionFailed;
    }
    if (refused.contains(id)) {
      emit(
        restore
            ? VpnSession(VpnPhase.connected, nodeId: old)
            : VpnSession(
                VpnPhase.error,
                nodeId: id,
                error: VpnError.connectionFailed,
              ),
      );
      return VpnError.connectionFailed;
    }
    emit(VpnSession(VpnPhase.connected, nodeId: mismatched ? old : id));
    return null;
  }
}

void main() {
  late _Engine engine;
  late ServerSwitch coordinator;
  final saved = <int>[];
  setUp(() {
    saved.clear();
    engine = _Engine();
    coordinator = ServerSwitch(
      engine,
      timeout: const Duration(milliseconds: 200),
    );
  });
  tearDown(() async {
    coordinator.dispose();
    expect(engine.events.hasListener, isFalse);
    await engine.events.close();
  });
  Future<SwitchResult> pick({
    int next = 2,
    bool allowed = true,
    bool valid = true,
    bool restore = true,
  }) => coordinator.choose(
    next,
    supported: (_) async => valid,
    confirm: () async => allowed,
    save: (id) async => saved.add(id),
    restore: () => restore,
  );
  test(
    'uncertain cleanup neither restarts nor records a new active node',
    () async {
      engine.current = const VpnSession(
        VpnPhase.error,
        nodeId: 1,
        error: VpnError.cleanupFailed,
      );
      expect(await pick(), SwitchResult.failed);
      expect(engine.actions, isEmpty);
      expect(saved, isEmpty);
    },
  );
  group('live TUN replacement', () {
    late _Live live;
    setUp(() async {
      coordinator.dispose();
      await engine.events.close();
      live = _Live();
      engine = live;
      coordinator = ServerSwitch(
        live,
        timeout: const Duration(milliseconds: 500),
      );
    });
    tearDown(() => expect(live.actions, isEmpty));
    test(
      'still checks selection and the restore setting before a live change',
      () async {
        expect(await pick(allowed: false), SwitchResult.cancelled);
        expect(live.changesRequested, isEmpty);
        expect(await pick(restore: false), SwitchResult.selected);
        expect(live.changesRequested, [(2, false)]);
        expect(saved, [2]);
      },
    );
    test(
      'an error with the old session intact never triggers a second startup',
      () async {
        live.refused.add(2);
        expect(await pick(), SwitchResult.restored);
        expect(live.changesRequested, [(2, true)]);
        expect(saved, [1]);
        expect(await pick(restore: false), SwitchResult.failed);
        expect(live.current.phase, VpnPhase.error);
        expect(saved, [1]);
      },
    );
    test(
      'the last tap wins and retains the actual server on rejection',
      () async {
        live.wait = Completer<void>();
        live.refused.add(4);
        final first = pick();
        await live.started.future.timeout(const Duration(seconds: 2));
        final skipped = pick(next: 3);
        final last = pick(next: 4);
        live.wait!.complete();
        expect(await first, SwitchResult.cancelled);
        expect(await skipped, SwitchResult.cancelled);
        expect(await last, SwitchResult.restored);
        expect(live.changesRequested, [(2, true), (4, true)]);
        expect(live.current.nodeId, 2);
        expect(saved.last, 2);
      },
    );
    test('a stop outside the queue cancels an outstanding choice', () async {
      live.manualStop = true;
      expect(await pick(), SwitchResult.cancelled);
      expect(saved, isEmpty);
      expect(live.current.phase, VpnPhase.disconnected);
    });
    test('success does not override a mismatched native node', () async {
      live.mismatched = true;
      expect(await pick(), SwitchResult.failed);
      expect(saved, isEmpty);
      expect(live.current.nodeId, 1);
    });
  });
  test(
    '100 taps leave only the latest target, one stop and one start',
    () async {
      final results = await Future.wait([
        for (var i = 2; i < 102; i++) pick(next: i),
      ]);
      expect(results.take(99), everyElement(SwitchResult.cancelled));
      expect(results.last, SwitchResult.selected);
      expect(engine.actions, [0, 101]);
      expect(saved, [101]);
      expect(await pick(next: 101), SwitchResult.selected);
      expect(engine.actions, [0, 101]);
    },
  );
  test(
    'a new target during stop reuses that stop and skips superseded starts',
    () async {
      engine.hanging = true;
      final first = pick();
      await Future<void>.delayed(Duration.zero);
      expect(engine.actions, [0]);
      final second = pick(next: 3);
      final third = pick(next: 4);
      expect(await first, SwitchResult.cancelled);
      expect(await second, SwitchResult.cancelled);
      expect(engine.actions, [0]);
      engine.emit(const VpnSession(VpnPhase.disconnected));
      expect(await third, SwitchResult.selected);
      expect(engine.actions, [0, 4]);
      expect(saved, [4]);
    },
  );
  test(
    'a new target during startup waits for cleanup of the launched one',
    () async {
      engine.holdStart = true;
      final first = pick();
      await Future<void>.delayed(Duration.zero);
      expect(engine.actions, [0, 2]);
      final replacement = pick(next: 3);
      expect(await first, SwitchResult.cancelled);
      expect(engine.actions, [0, 2]);
      engine
        ..holdStart = false
        ..emit(const VpnSession(VpnPhase.connected, nodeId: 2));
      expect(await replacement, SwitchResult.selected);
      expect(engine.actions, [0, 2, 0, 3]);
      expect(saved, [2, 3]);
    },
  );
  test('queued target supersedes a recoverable failure without bouncing through the old server', () async {
    engine.holdStart = true;
    final first = pick();
    await Future<void>.delayed(Duration.zero);
    final replacement = pick(next: 3);
    expect(await first, SwitchResult.cancelled);
    engine
      ..holdStart = false
      ..emit(
        const VpnSession(
          VpnPhase.error,
          nodeId: 2,
          error: VpnError.connectionFailed,
        ),
      );
    expect(await replacement, SwitchResult.selected);
    expect(engine.actions, [0, 2, 3]);
    expect(saved, [3]);
  });
  test(
    'a vanished target after stop restores the previous node when safe',
    () async {
      var checks = 0;
      VpnError? failure;
      final result = await coordinator.choose(
        2,
        supported: (id) async => id == 1 || ++checks == 1,
        save: (id) async => saved.add(id),
        confirm: () async => true,
        restore: () => true,
        onFailure: (error) => failure = error,
      );
      expect(result, SwitchResult.restored);
      expect(failure, VpnError.unsupportedProfile);
      expect(engine.actions, [0, 1]);
      expect(saved, [1]);
    },
  );
  test(
    'late failure for a previous start cannot end the current switch',
    () async {
      engine.holdStart = true;
      final chosen = pick();
      await Future<void>.delayed(Duration.zero);
      expect(engine.actions, [0, 2]);
      engine.events.add(
        const VpnSession(
          VpnPhase.error,
          nodeId: 1,
          error: VpnError.connectionLost,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      engine.emit(const VpnSession(VpnPhase.connected, nodeId: 2));
      expect(await chosen, SwitchResult.selected);
      expect(saved, [2]);
    },
  );
  test('new choice supersedes an obsolete failed rollback check', () async {
    engine.failStart = VpnError.connectionFailed;
    final check = Completer<bool>();
    final checking = Completer<void>();
    final first = coordinator.choose(
      2,
      supported: (target) async {
        if (target != 1) return true;
        checking.complete();
        return await check.future;
      },
      confirm: () async => true,
      restore: () => true,
      save: (id) async => saved.add(id),
    );
    await checking.future;
    final latest = pick(next: 3);
    check.complete(false);
    expect(await first, SwitchResult.cancelled);
    expect(await latest, SwitchResult.selected);
    expect(saved, [3]);
    expect(engine.actions, [0, 2, 3]);
  });
  test('manual stop during saving cannot confirm a stopped session', () async {
    final result = await coordinator.choose(
      2,
      supported: (_) async => true,
      confirm: () async => true,
      restore: () => true,
      save: (id) async => engine.emit(const VpnSession(VpnPhase.disconnected)),
    );
    expect(result, SwitchResult.cancelled);
    expect(engine.actions, [0, 2]);
  });
  test('outside transitions are not owned by the switch controller', () async {
    for (final phase in [VpnPhase.connecting, VpnPhase.disconnecting]) {
      engine.emit(VpnSession(phase, nodeId: 1));
      expect(await pick(), SwitchResult.busy);
    }
    expect(engine.actions, isEmpty);
    expect(saved, isEmpty);
  });
  test(
    'a closed screen cannot trigger delayed startup after disposal',
    () async {
      engine.hanging = true;
      final action = pick();
      await Future<void>.delayed(Duration.zero);
      coordinator.dispose();
      expect(await action, SwitchResult.cancelled);
      engine.emit(const VpnSession(VpnPhase.disconnected));
      await Future<void>.delayed(Duration.zero);
      expect(engine.actions, [0]);
      expect(saved, isEmpty);
    },
  );
  group('Android coordination', () {
    late _Managed managed;
    setUp(() async {
      coordinator.dispose();
      await engine.events.close();
      managed = _Managed();
      engine = managed;
      coordinator = ServerSwitch(engine);
    });
    test(
      'preflight leaves a valid tunnel untouched when apps are missing',
      () async {
        managed.invalid = VpnError.appMissing;
        expect(await pick(), SwitchResult.unavailable);
        expect(managed.validated, [2]);
        expect(engine.actions, isEmpty);
        expect(engine.current.nodeId, 1);
      },
    );
    test('a stop from the notification cancels queued restarts', () async {
      managed.hanging = true;
      final first = pick();
      await Future<void>.delayed(Duration.zero);
      final replacement = pick(next: 3);
      expect(await first, SwitchResult.cancelled);
      managed.stopEpoch++;
      managed.emit(const VpnSession(VpnPhase.disconnected));
      expect(await replacement, SwitchResult.failed);
      expect(engine.actions, [0]);
      expect(saved, isEmpty);
    });
    test('restart and fallback use the same manual stop generation', () async {
      managed.failStart = VpnError.unsupportedProfile;
      expect(await pick(), SwitchResult.restored);
      expect(engine.actions, [0, 2, 1]);
      expect(saved, [1]);
    });
  });
  test(
    'decline or unsupported selection leaves the active tunnel alone',
    () async {
      expect(await pick(allowed: false), SwitchResult.cancelled);
      expect(await pick(valid: false), SwitchResult.unavailable);
      expect(engine.actions, isEmpty);
      expect(saved, isEmpty);
    },
  );
  test('a stop error cannot create a second tunnel', () async {
    engine.failStop = true;
    expect(await pick(), SwitchResult.failed);
    expect(engine.actions, [0]);
    expect(saved, isEmpty);
  });
  test(
    'a stop timeout removes its listener without a delayed restart',
    () async {
      engine.hanging = true;
      expect(await pick(), SwitchResult.failed);
      engine.emit(const VpnSession(VpnPhase.disconnected));
      expect(engine.actions, [0]);
    },
  );
  test('a failed startup restores the previous node only once', () async {
    engine.failStart = VpnError.connectionFailed;
    expect(await pick(), SwitchResult.restored);
    expect(engine.actions, [0, 2, 1]);
    expect(saved, [1]);
  });
  test('disabled fallback leaves errors visible', () async {
    engine.failStart = VpnError.connectionFailed;
    expect(await pick(restore: false), SwitchResult.failed);
    expect(engine.actions, [0, 2]);
  });
  test('denial or an explicit stop cannot trigger fallback', () async {
    engine.failStart = VpnError.permissionDenied;
    expect(await pick(), SwitchResult.failed);
    expect(engine.actions, [0, 2]);
    engine
      ..emit(const VpnSession(VpnPhase.connected, nodeId: 1))
      ..cancel = true;
    expect(await pick(), SwitchResult.failed);
    expect(engine.actions, [0, 2, 0, 2]);
    expect(saved, isEmpty);
  });
}
