import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

enum TunStatus { missing, update, ready, unavailable, stopped }

abstract interface class Broker {
  Future<Object?> call(String method, [Map<String, Object?>? params]);
  Future<void> close();
}

class BrokerError implements Exception {
  const BrokerError(this.code);
  final int code;
}

class WindowsBroker implements Broker {
  WindowsBroker.attach(this._process) {
    unawaited(
      _process.stdin.done.then<void>((_) {}, onError: (Object _) => _lost()),
    );
    _process.stderr.listen((_) {});
    _process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(
          _receive,
          onDone: _lost,
          onError: (Object _) => _lost(),
          cancelOnError: true,
        );
  }
  static const protocol = 4;
  static bool compatible(
    Object? version,
    String coreHash, {
    bool profileOptions = false,
  }) =>
      version is Map<Object?, Object?> &&
      version['protocol'] == protocol &&
      (!profileOptions || version['profileOptions'] == 1) &&
      coreHash.isNotEmpty &&
      version['core'] == coreHash;

  static Future<TunStatus> tunStatus({
    Future<Broker> Function(bool) openBroker = open,
    String hash = const String.fromEnvironment('PVPNASS_XRAY_SHA256'),
    Future<int> Function()? availability,
  }) async {
    try {
      final code = availability == null
          ? (await Process.run(executable, ['available'])).exitCode
          : await availability();
      if (code == 2) return TunStatus.missing;
      if (code == 3) return TunStatus.stopped;
      if (code != 0) return TunStatus.unavailable;
      final broker = await openBroker(true);
      try {
        final version = await broker
            .call('version')
            .timeout(const Duration(seconds: 6));
        return compatible(version, hash, profileOptions: true)
            ? TunStatus.ready
            : TunStatus.update;
      } finally {
        await broker.close();
      }
    } on Object {
      return TunStatus.unavailable;
    }
  }

  static String get directory => p.dirname(Platform.resolvedExecutable);
  static String get executable => p.join(directory, 'pvpnass-helper.exe');
  static Future<Broker> open(bool tun) async => WindowsBroker.attach(
    await Process.start(executable, [if (tun) 'client' else 'user']),
  );
  static Future<void> recover() async {
    final result = await Process.run(executable, [
      'recover',
    ]).timeout(const Duration(seconds: 20));
    if (result.exitCode != 0) throw const BrokerError(-1);
  }

  final Process _process;
  final _pending = <int, Completer<Object?>>{};
  int _id = 0;
  bool _ended = false;
  void _lost() {
    _ended = true;
    for (final completion in _pending.values) {
      completion.completeError(const BrokerError(-1));
    }
    _pending.clear();
  }

  void _receive(String line) {
    try {
      final msg = jsonDecode(line) as Map<String, dynamic>;
      if (msg['jsonrpc'] != '2.0' ||
          msg['id'] is! int ||
          msg.containsKey('error') == msg.containsKey('result')) {
        _lost();
        return;
      }
      final completion = _pending[msg['id']];
      if (completion == null) return;
      if (msg['error'] case final Map<dynamic, dynamic> error) {
        completion.completeError(BrokerError(error['code'] as int? ?? -1));
      } else if (msg.containsKey('result')) {
        completion.complete(msg['result']);
      } else {
        _lost();
        return;
      }
      _pending.remove(msg['id']);
    } on Object {
      _lost();
    }
  }

  @override
  Future<Object?> call(String method, [Map<String, Object?>? params]) async {
    if (_ended) throw const BrokerError(-1);
    final id = ++_id;
    final completion = Completer<Object?>();
    _pending[id] = completion;
    try {
      _process.stdin.writeln(
        jsonEncode({
          'jsonrpc': '2.0',
          'id': id,
          'method': method,
          'params': ?params,
        }),
      );
      return await completion.future.timeout(const Duration(seconds: 35));
    } finally {
      _pending.remove(id);
    }
  }

  @override
  Future<void> close() async {
    _lost();
    try {
      await _process.stdin.close().timeout(const Duration(seconds: 3));
    } on Object {
      /* The child may already have exited. */
    }
    try {
      await _process.exitCode.timeout(const Duration(seconds: 15));
    } on TimeoutException {
      _process.kill();
      await _process.exitCode.timeout(const Duration(seconds: 5));
    }
  }
}
