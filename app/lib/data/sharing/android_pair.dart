import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart' show MethodChannel;
import 'package:pvpnass/data/sharing/pair_invite.dart';
import 'package:pvpnass/data/sharing/pair_transfer.dart';

/// Сеть выбирает ОС. Приложение не перечисляет устройства и не меняет
/// маршруты. Вне Android соединения и приём здесь недоступны.
abstract final class AndroidPair {
  static const _channel = MethodChannel('pvpnass/preferences');

  static Future<PairNetwork> network([String? peer]) async {
    if (!Platform.isAndroid) throw PairProblem.network;
    try {
      final result = await _channel
          .invokeMethod<Object?>(
            'pairNetwork',
            peer == null ? null : {'peer': peer},
          )
          .timeout(const Duration(seconds: 3));
      final network = PairNetwork.parse(result);
      if (peer != null && !network.accepts(peer)) throw PairProblem.network;
      return network;
    } on Object {
      throw PairProblem.network;
    }
  }

  static Future<void> check(PairNetwork original, [String? peer]) async {
    try {
      final current = await network(peer);
      if (!original.sameAs(current)) throw PairProblem.changed;
    } on Object {
      throw PairProblem.changed;
    }
  }
}

PairTransfer _transfer(
  Socket socket,
  PairInvite invite,
  Future<void> Function() verify,
) => PairTransfer(
  socket,
  (frame) async {
    socket.add(frame);
    await socket.flush();
  },
  invite: invite,
  verify: verify,
);

abstract interface class PairSender {
  Future<void> send(String link);
  void close();
}

final class AndroidPairSender implements PairSender {
  AndroidPairSender(this.target, this.network);
  final PairInvite target;
  final PairNetwork network;
  ConnectionTask<Socket>? _task;
  Socket? _socket;
  PairTransfer? _transferSession;
  bool _closed = false;
  bool _started = false;

  Future<void> _ensure() async {
    if (_closed) throw PairProblem.cancelled;
    await AndroidPair.check(network, target.address);
    if (_closed) throw PairProblem.cancelled;
    if (!target.validAt(DateTime.now())) throw PairProblem.expired;
  }

  @override
  Future<void> send(String link) async {
    if (_started || _closed) throw PairProblem.cancelled;
    _started = true;
    try {
      if (!PairTransfer.supported(link, kind: target.kind)) {
        throw PairProblem.rejected;
      }
      await _ensure();
      final task = await Socket.startConnect(
        InternetAddress(target.address),
        target.port,
        sourceAddress: InternetAddress(network.address),
      );
      _task = task;
      if (_closed) {
        task.socket.ignore();
        task.cancel();
        throw PairProblem.cancelled;
      }
      final socket = await task.socket.timeout(PairTransfer.timeout);
      _task = null;
      if (_closed) {
        socket.destroy();
        throw PairProblem.cancelled;
      }
      _socket = socket;
      await _ensure();
      final exchange = _transfer(socket, target, _ensure);
      _transferSession = exchange;
      await exchange.send(link);
    } on PairProblem {
      rethrow;
    } on Object {
      throw _closed ? PairProblem.cancelled : PairProblem.failed;
    } finally {
      close();
    }
  }

  @override
  void close() {
    if (_closed) return;
    _closed = true;
    _task?.cancel();
    _socket?.destroy();
    unawaited(_transferSession?.close().catchError((Object _) {}));
    target.dispose();
  }
}

abstract interface class PairReceiver {
  PairInvite get invite;
  Future<String?> get result;
  PairProblem? get issue;
  void close();
}

final class AndroidPairReceiver implements PairReceiver {
  AndroidPairReceiver._(this._network, this._listener, this.invite);
  static Future<PairReceiver> start(
    bool Function() cancelled, {
    PairKind kind = PairKind.subscription,
  }) async {
    final network = await AndroidPair.network();
    if (cancelled()) throw PairProblem.cancelled;
    ServerSocket? listener;
    try {
      listener = await ServerSocket.bind(
        InternetAddress(network.address),
        0,
        backlog: 1,
      );
      if (cancelled()) throw PairProblem.cancelled;
      await AndroidPair.check(network);
      if (cancelled()) throw PairProblem.cancelled;
      final invite = PairInvite.create(
        network,
        listener.port,
        now: DateTime.now(),
        kind: kind,
      );
      return AndroidPairReceiver._(network, listener, invite).._listen();
    } on Object {
      await listener?.close();
      throw PairProblem.network;
    }
  }

  final PairNetwork _network;
  final ServerSocket _listener;
  final _result = Completer<String?>();
  @override
  final PairInvite invite;
  @override
  Future<String?> get result => _result.future;
  @override
  PairProblem? issue;
  Socket? _peer;
  PairTransfer? _session;
  Timer? _timer;
  bool _validating = false;
  int _rejected = 0;

  void _listen() {
    _timer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(_maintain()),
    );
    _listener.listen(
      (socket) => unawaited(_accept(socket)),
      onDone: () => _stop(PairProblem.failed),
      onError: (Object _) => _stop(PairProblem.failed),
      cancelOnError: true,
    );
  }

  Future<void> _maintain() async {
    if (_validating || _result.isCompleted) return;
    if (!invite.validAt(DateTime.now())) {
      _stop(PairProblem.expired);
      return;
    }
    _validating = true;
    try {
      await AndroidPair.check(_network);
    } on Object {
      _stop(PairProblem.changed);
    } finally {
      _validating = false;
    }
  }

  Future<void> _accept(Socket socket) async {
    if (_result.isCompleted || _peer != null) {
      socket.destroy();
      return;
    }
    _peer = socket;
    PairTransfer? session;
    try {
      final peer = socket.remoteAddress.address;
      if (!_network.accepts(peer)) throw PairProblem.invalid;
      Future<void> verify() async {
        if (_result.isCompleted) throw PairProblem.cancelled;
        await AndroidPair.check(_network, peer);
        if (_result.isCompleted) throw PairProblem.cancelled;
      }

      session = _transfer(socket, invite, verify);
      _session = session;
      final link = await session.receive();
      if (!_result.isCompleted) _stop(null, link);
    } on Object {
      if (++_rejected >= 5) _stop(PairProblem.rejected);
    } finally {
      _peer = null;
      _session = null;
      socket.destroy();
      await session?.close().catchError((Object _) {});
    }
  }

  void _stop(PairProblem? reason, [String? link]) {
    if (_result.isCompleted) return;
    _timer?.cancel();
    issue = reason;
    _result.complete(link);
    _listener.close().ignore();
    _peer?.destroy();
    unawaited(_session?.close().catchError((Object _) {}));
    invite.dispose();
  }

  @override
  void close() => _stop(PairProblem.cancelled);
}
