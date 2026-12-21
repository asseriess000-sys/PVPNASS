import 'dart:async';
import 'dart:io';

import 'package:pvpnass/core/logging/app_logger.dart';
import 'package:pvpnass/data/vpn/windows/xray_process.dart';
import 'package:pvpnass/data/xray/xray_config_builder.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

/// running означает, что запущен процесс. Доступность VPN проверяет движок.
enum SidecarPhase { stopped, starting, running, restarting, failed }

class SidecarPorts {
  const SidecarPorts(this.inbound, this.stats);
  final LocalProxyInbound inbound;
  final int stats;

  static Future<SidecarPorts> allocate({
    required bool systemProxy,
    int socksPort = 0,
    int httpPort = 0,
    LocalAuth? credentials,
  }) async {
    if (systemProxy && credentials != null ||
        socksPort != 0 && socksPort == httpPort ||
        socksPort < 0 ||
        socksPort > 65535 ||
        httpPort < 0 ||
        httpPort > 65535) {
      throw const FormatException();
    }
    final sockets = <ServerSocket>[];
    try {
      // ОС выбирает три свободных порта. Одновременное резервирование
      // исключает повтор одного номера внутри одного конфига.
      // Занимаем указанный вручную порт до выделения автоматических.
      final httpFirst = socksPort == 0 && httpPort != 0;
      final requests = httpFirst
          ? [httpPort, socksPort, 0]
          : [socksPort, httpPort, 0];
      for (final requested in requests) {
        sockets.add(
          await ServerSocket.bind(InternetAddress.loopbackIPv4, requested),
        );
      }
      return SidecarPorts(
        LocalProxyInbound(
          socksPort: sockets[httpFirst ? 1 : 0].port,
          httpPort: sockets[httpFirst ? 0 : 1].port,
          auth: systemProxy ? null : credentials ?? LocalAuth.random(),
        ),
        sockets[2].port,
      );
    } finally {
      await Future.wait(sockets.map((socket) => socket.close()));
    }
  }
}

/// Один экземпляр управляет одним пользовательским процессом Xray.
class WindowsXraySidecar {
  WindowsXraySidecar({
    required this._logger,
    XrayProcess? process,
    this.restartDelay = const Duration(milliseconds: 300),
  }) : _process = process ?? XrayProcess();

  final AppLogger _logger;
  final XrayProcess _process;
  final Duration restartDelay;
  final _events = StreamController<SidecarPhase>.broadcast();
  Future<void> _pending = Future.value();
  SidecarPhase _phase = SidecarPhase.stopped;
  Process? _child;
  Timer? _retry;
  String? _config;
  int _restarts = 0;
  bool _disposed = false;

  SidecarPhase get phase => _phase;
  Stream<SidecarPhase> get changes => _events.stream;

  // Команды UI, завершение процесса и таймер восстановления могут прийти
  // одновременно. Смена состояния и владельца процесса всегда последовательна.
  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<SidecarPorts> start(
    ServerNode node, {
    required bool systemProxy,
    RoutingPreset routing = RoutingPreset.bypassLan,
    DnsOptions dns = const DnsOptions(),
    bool blockAds = false,
    bool useSubscriptionRules = true,
    XrayLogLevel logLevel = XrayLogLevel.warning,
  }) => _enqueue(() async {
    if (_disposed || _config != null || _child != null) {
      throw StateError('Sidecar unavailable');
    }
    _setPhase(SidecarPhase.starting);
    try {
      final ports = await SidecarPorts.allocate(systemProxy: systemProxy);
      _config = XrayConfigBuilder.buildJson(
        node,
        XrayConfigOptions(
          inbound: ports.inbound,
          statsApiPort: ports.stats,
          routing: routing,
          dns: dns,
          blockAds: blockAds,
          useSubscriptionRules: useSubscriptionRules,
          logLevel: logLevel,
        ),
      );
      _restarts = 0;
      await _launch();
      return ports;
    } on Object {
      _fail();
      rethrow;
    }
  });

  Future<void> _launch() async {
    final child = await _process.launch(_config!);
    _child = child;
    _setPhase(SidecarPhase.running);
    unawaited(
      child.exitCode.then((code) => _enqueue(() => _onExit(child, code))),
    );
  }

  Future<void> _onExit(Process child, int code) async {
    if (!identical(child, _child)) return;
    _child = null;
    if (_config == null) {
      _setPhase(SidecarPhase.stopped);
      return;
    }
    _logger.warning('Core exited (code $code)', tag: 'Xray');
    if (_restarts >= 3) {
      _fail();
      return;
    }
    _setPhase(SidecarPhase.restarting);
    final delay = restartDelay * (1 << _restarts++);
    late final Timer timer;
    timer = Timer(delay, () => unawaited(_enqueue(() => _restart(timer))));
    _retry = timer;
  }

  Future<void> _restart(Timer timer) async {
    // stop() мог попасть в очередь, пока срабатывал таймер.
    if (!identical(timer, _retry)) return;
    _retry = null;
    try {
      await _launch();
    } on Object {
      _fail();
    }
  }

  void _fail() {
    _config = null;
    _setPhase(SidecarPhase.failed);
  }

  void _setPhase(SidecarPhase value) {
    _phase = value;
    _events.add(value);
    _logger.info('Core ${value.name}', tag: 'Xray');
  }

  Future<void> stop() => _enqueue(_stop);

  Future<void> _stop() async {
    if (_phase == SidecarPhase.stopped) return;
    _retry?.cancel();
    _retry = null;
    _config = null;
    final child = _child;
    if (child != null) {
      child.kill();
      await child.exitCode.timeout(const Duration(seconds: 5));
      _child = null;
    }
    _setPhase(SidecarPhase.stopped);
  }

  Future<void> dispose() => _enqueue(() async {
    await _stop();
    _disposed = true;
    await _events.close();
  });
}
