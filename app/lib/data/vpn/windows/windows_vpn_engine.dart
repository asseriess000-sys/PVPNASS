import 'dart:async';
import 'dart:collection';

import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/site_selectors.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/vpn/endpoint_probe.dart';
import 'package:pvpnass/data/vpn/proxy_account.dart';
import 'package:pvpnass/data/vpn/session_engine.dart';
import 'package:pvpnass/data/vpn/windows/windows_broker.dart';
import 'package:pvpnass/data/vpn/windows/windows_xray_sidecar.dart';
import 'package:pvpnass/data/xray/xray_config_builder.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

class WindowsVpnEngine implements SessionEngine {
  WindowsVpnEngine(
    this.db, {
    this.open = WindowsBroker.open,
    this.recover = WindowsBroker.recover,
    this.coreHash = const String.fromEnvironment('PVPNASS_XRAY_SHA256'),
    this.onTransition,
    this.secrets,
    this.showRates,
    this.watchPaths,
  });
  final AppDatabase db;
  final SecureStore? secrets;
  final bool Function()? showRates;
  final Stream<void> Function()? watchPaths;
  int _path = 0;
  Stream<int> get pathChanges =>
      watchPaths?.call().map((_) {
        // Сначала исключаем отложенные ответы, затем уведомляем интерфейс.
        // Соединение пользователя и выбор сервера не меняем.
        cancelMeasurements();
        _firstReply.reset();
        unawaited(db.serverNodesDao.clearDelays().catchError((Object _) {}));
        return ++_path;
      }) ??
      const Stream.empty();
  final String coreHash;
  final void Function(VpnSession)? onTransition;
  final Future<Broker> Function(bool tun) open;
  final Future<void> Function() recover;
  final _events = StreamController<VpnSession>.broadcast();
  final _clock = Stopwatch();
  static const probeLimit = 2;
  final _waiting = Queue<Completer<void>>();
  final _measuring = <(int, String, String?, int), Future<int?>>{};
  final _probes = <_ProbeSession>{};
  int _activeProbes = 0;
  @override
  VpnSession current = const VpnSession(VpnPhase.disconnected);
  @override
  Stream<VpnSession> get changes => _events.stream;
  Broker? _broker;
  LocalHttpProxy? _proxy;
  LocalProxyInbound? _loopback;
  LocalProxyInbound? get loopback =>
      current.phase == VpnPhase.connected && _sessionMode == 'ports'
      ? _loopback
      : null;
  LocalHttpProxy? get proxy =>
      current.phase == VpnPhase.connected ? _proxy : null;
  Future<void> _opening = Future.value();
  Timer? _timer;
  int _generation = 0;
  final _firstReply = FirstReplyWatch();
  int _lastUp = 0;
  int _lastDown = 0;
  int _previousUp = 0;
  int _previousDown = 0;
  int _lastMs = 0;
  bool _system = false;
  bool _startSent = false;
  bool? _profileRules;
  @override
  bool? get profileRules => _profileRules;
  String? _sessionMode;
  @override
  String? get sessionMode => _sessionMode;
  void _emit(VpnSession session) {
    if (session.phase != current.phase ||
        session.waitingForReply != current.waitingForReply ||
        session.error != current.error) {
      onTransition?.call(session);
    }
    current = session;
    _events.add(session);
  }

  @override
  void connect(int nodeId) {
    if (current.phase != VpnPhase.disconnected &&
        current.phase != VpnPhase.error) {
      return;
    }
    final generation = ++_generation;
    _emit(VpnSession(VpnPhase.connecting, nodeId: nodeId));
    _opening = _start(nodeId, generation);
  }

  Future<void> _start(int id, int generation) async {
    var failure = VpnError.connectionFailed;
    try {
      final row = await db.serverNodesDao.byId(id);
      final node = row == null ? null : NodeRows.toNode(row);
      if (node == null || !node.isSupported) throw StateError('node');
      if (node.summary.address == 'demo.invalid') {
        failure = VpnError.sampleNode;
        throw StateError('sample');
      }
      final settings = ProviderOptions.forNodeConnection(
        await db.settingsDao.all(),
        row!.subscriptionId,
        node,
      );
      final tun = settings['vpn.mode'] == 'tun';
      final localOnly = settings['vpn.mode'] == 'ports';
      _system = !tun && !localOnly;
      final port = tun ? 0 : int.tryParse(settings['vpn.port'] ?? '') ?? 0;
      final http = localOnly
          ? int.tryParse(settings['vpn.httpPort'] ?? '') ?? 0
          : 0;
      final account = localOnly && settings[ProxyAccount.enabled] == 'on'
          ? await ProxyAccount.read(secrets ?? PlatformSecureStore())
          : null;
      if (port != 0 || http != 0) failure = VpnError.portUnavailable;
      final ports = await SidecarPorts.allocate(
        systemProxy: _system,
        socksPort: port,
        httpPort: http,
        credentials: account,
      );
      failure = VpnError.unsupportedProfile;
      final useProfile =
          node is XrayJsonNode && settings['vpn.useProfileRules'] != 'off';
      final config = await buildWindowsProfile(db, node, settings, ports);
      if (generation != _generation) return;
      failure = tun ? VpnError.helperUnavailable : VpnError.coreUnavailable;
      final broker = _broker = await open(tun);
      if (generation != _generation) return;
      await _checkVersion(
        broker,
        profileOptions:
            tun &&
            (_requiresNewProfile(config) ||
                settings['vpn.routeOnly'] == 'off' ||
                ServerIpOrder.read(settings['vpn.ipType']) !=
                    ServerIpOrder.auto ||
                XrayConfigOptions.readIdle(settings['vpn.idleTimeout']) !=
                    null),
      );
      failure = VpnError.connectionFailed;
      if (generation != _generation) return;
      _startSent = true;
      final local = await _launch(broker, config, ports, system: _system);
      if (generation != _generation) return;
      _proxy = local;
      _loopback = localOnly ? ports.inbound : null;
      _profileRules = useProfile;
      _sessionMode = tun ? 'tun' : (_system ? 'proxy' : 'ports');
      _clock
        ..reset()
        ..start();
      _firstReply.reset();
      _lastUp = 0;
      _lastDown = 0;
      _previousUp = 0;
      _previousDown = 0;
      _lastMs = 0;
      _emit(VpnSession(VpnPhase.connected, nodeId: id));
      _schedule(id, generation);
    } on Object catch (e) {
      if (generation != _generation) return;
      if (e is BrokerError &&
          e.code == -2 &&
          failure == VpnError.helperUnavailable) {
        failure = VpnError.helperOutdated;
      }
      if (e is BrokerError && e.code == -32602) {
        failure = VpnError.unsupportedProfile;
      }
      if (!await _release()) failure = VpnError.cleanupFailed;
      if (generation == _generation) {
        _emit(VpnSession(VpnPhase.error, nodeId: id, error: failure));
      }
    }
  }

  // Служба 1.0.7 тоже использует протокол 4, но ещё не принимает
  // дополнительные поля. Проверяем итоговый конфиг, включая остальные
  // серверы в группе. Обычный Mux и WebSocket с одним Host ей знакомы.
  static bool _requiresNewProfile(Map<String, Object?> config) {
    final outbounds = config['outbounds'];
    if (outbounds is! List<Object?>) return false;
    for (final item in outbounds.whereType<Map<Object?, Object?>>()) {
      final settings = item['settings'];
      if (item['protocol'] == 'wireguard' &&
          settings is Map<Object?, Object?>) {
        final peers = settings['peers'];
        if (settings.containsKey('remoteDNS') ||
            peers is List<Object?> &&
                peers.whereType<Map<Object?, Object?>>().any(
                  (peer) => peer.containsKey('allowedIPs'),
                )) {
          return true;
        }
      }
      final stream = item['streamSettings'];
      if (stream is! Map<Object?, Object?>) continue;
      final ws = stream['wsSettings'];
      if (ws is Map<Object?, Object?>) {
        final headers = ws['headers'];
        if (headers is Map<Object?, Object?> &&
            headers.keys.any((key) => key != 'Host')) {
          return true;
        }
      }
      final mask = stream['finalmask'];
      if (mask is! Map<Object?, Object?>) continue;
      final quic = mask['quicParams'];
      if (quic is Map<Object?, Object?> &&
          (quic.containsKey('brutalUp') || quic.containsKey('brutalDown'))) {
        return true;
      }
      final udp = mask['udp'];
      if (udp is List<Object?>) {
        for (final entry in udp.whereType<Map<Object?, Object?>>()) {
          final options = entry['settings'];
          if (options is Map<Object?, Object?> &&
              options.containsKey('interval')) {
            return true;
          }
        }
      }
    }
    return false;
  }

  Future<void> _checkVersion(
    Broker broker, {
    bool profileOptions = false,
  }) async {
    final version = await broker.call('version');
    if (!WindowsBroker.compatible(
      version,
      coreHash,
      profileOptions: profileOptions,
    )) {
      throw const BrokerError(-2);
    }
  }

  static Future<LocalHttpProxy> _launch(
    Broker broker,
    Map<String, Object?> config,
    SidecarPorts ports, {
    required bool system,
  }) async {
    final auth = ports.inbound.auth;
    final phase = await broker.call('start', {
      'config': config,
      'stats': ports.stats,
      'http': ports.inbound.httpPort,
      'user': auth?.user ?? '',
      'password': auth?.password ?? '',
      'systemProxy': system,
    });
    if (phase != 'running') throw const BrokerError(-1);
    return LocalHttpProxy(
      port: ports.inbound.httpPort!,
      user: auth?.user,
      password: auth?.password,
    );
  }

  void _schedule(int id, int generation) {
    _timer = Timer(
      const Duration(seconds: 2),
      () => unawaited(_poll(id, generation)),
    );
  }

  Future<void> _poll(int id, int generation) async {
    final broker = _broker;
    if (broker == null || generation != _generation) return;
    try {
      if (await broker.call('status') != 'running') throw const BrokerError(-1);
      if (generation != _generation) return;
      // stats запускает отдельный процесс Xray. Пока окно скрыто, достаточно
      // проверять состояние сеанса. После возврата заново берём точку отсчёта.
      if (showRates?.call() == false) {
        _firstReply.reset();
        _lastMs = -1;
        _schedule(id, generation);
        return;
      }
      Map<dynamic, dynamic>? counts;
      try {
        counts = await broker.call('stats') as Map<dynamic, dynamic>?;
      } on BrokerError {
        /* The core may be restarting. */
      }
      if (generation != _generation) return;
      final ms = _clock.elapsedMilliseconds;
      final delta = _lastMs < 0 ? 0 : ms - _lastMs;
      final sent = counts?['up'] as int?;
      final received = counts?['down'] as int?;
      final valid =
          sent != null && received != null && sent >= 0 && received >= 0;
      final up = valid ? sent : _lastUp;
      final down = valid ? received : _lastDown;
      // При перезапуске ядра служба продолжает тот же сеанс.
      // Пропуск выборки не означает сброс счётчика.
      if (up < _lastUp) _previousUp += _lastUp;
      if (down < _lastDown) _previousDown += _lastDown;
      int rate(int n, int before) => delta <= 0 || n < before
          ? 0
          : ((n - before) * 1000 / (1024 * delta)).round();
      _emit(
        VpnSession(
          VpnPhase.connected,
          nodeId: id,
          seconds: ms ~/ 1000,
          waitingForReply: _firstReply.sample(
            seconds: ms ~/ 1000,
            sent: valid ? up : null,
            received: valid ? down : null,
          ),
          downloadKiB: rate(down, _lastDown),
          uploadKiB: rate(up, _lastUp),
          hasRateSample:
              valid && delta > 0 && down >= _lastDown && up >= _lastUp,
          sentBytes: valid ? _previousUp + up : null,
          receivedBytes: valid ? _previousDown + down : null,
        ),
      );
      if (valid) {
        _lastMs = ms;
        _lastDown = down;
        _lastUp = up;
      }
      _schedule(id, generation);
    } on Object {
      if (generation != _generation) return;
      final stopped = await _release();
      if (generation == _generation) {
        _emit(
          VpnSession(
            VpnPhase.error,
            nodeId: id,
            error: stopped ? VpnError.connectionLost : VpnError.cleanupFailed,
          ),
        );
      }
    }
  }

  Future<bool>? _releasing;
  Future<bool> _release() => _releasing ??= _closeSession().whenComplete(() {
    _releasing = null;
  });
  Future<bool> _closeSession() async {
    _timer?.cancel();
    _clock.stop();
    _proxy = null;
    _loopback = null;
    _profileRules = null;
    _sessionMode = null;
    final broker = _broker;
    _broker = null;
    if (broker == null) return true;
    var ok = true;
    final started = _startSent;
    _startSent = false;
    try {
      if (started) ok = await broker.call('stop') == 'stopped';
    } on Object {
      ok = false;
    }
    try {
      await broker.close();
    } on Object {
      ok = false;
    }
    if (started && !ok && _system) {
      try {
        await recover();
        ok = true;
      } on Object {
        /* Retry on next logon. */
      }
    }
    return ok;
  }

  @override
  void disconnect() {
    if (current.phase == VpnPhase.disconnected ||
        current.phase == VpnPhase.disconnecting) {
      return;
    }
    ++_generation;
    _emit(VpnSession(VpnPhase.disconnecting, nodeId: current.nodeId));
    unawaited(_disconnect());
  }

  Future<void> _disconnect() async {
    await _opening;
    final ok = await _release();
    _emit(
      VpnSession(
        ok ? VpnPhase.disconnected : VpnPhase.error,
        error: ok ? null : VpnError.cleanupFailed,
      ),
    );
  }

  final _direct = <EndpointProbe>{};
  @override
  void cancelMeasurements() {
    for (final probe in _direct) {
      probe.cancel();
    }

    _measuring.clear();
    for (final session in _probes) {
      session.cancelled = true;
      if (session.broker != null) session.close().ignore();
    }
  }

  @override
  Future<int?> measure(ServerNodeRow row) {
    final generation = db.serverNodesDao.generation(row.subscriptionId);
    final key = (row.id, row.rawSource, row.providerJson, generation);
    return _measuring.putIfAbsent(key, () {
      final session = _ProbeSession();
      _probes.add(session);
      // Общая очередь для карточки и списка. Медленный узел не должен
      // удерживать задания за собой, пока второй помощник свободен.
      final slot = Completer<void>();
      if (_activeProbes < probeLimit) {
        _activeProbes++;
        slot.complete();
      } else {
        _waiting.addLast(slot);
      }
      return slot.future
          .then((_) => _measure(row, session, generation))
          .whenComplete(() {
            _probes.remove(session);
            // После отмены тот же ключ уже может принадлежать новой серии.
            if (!session.cancelled) {
              _measuring.remove(key)?.ignore();
            }
            if (_waiting.isEmpty) {
              _activeProbes--;
            } else {
              _waiting.removeFirst().complete();
            }
          });
    });
  }

  Future<int?> _measure(
    ServerNodeRow row,
    _ProbeSession session,
    int generation,
  ) async {
    bool expired() =>
        session.cancelled ||
        db.serverNodesDao.generation(row.subscriptionId) != generation;
    if (expired()) return null;
    final node = NodeRows.toNode(row);
    if (node == null ||
        !node.isSupported ||
        node.summary.address == 'demo.invalid') {
      return null;
    }
    final options = await ProbeSettings.read(
      db,
      subscriptionId: row.subscriptionId,
    );
    int? result;
    try {
      if (expired()) return null;
      if (options.method == 'TCP' || options.method == 'ICMP') {
        final probe = EndpointProbe();
        _direct.add(probe);
        try {
          result = await probe.run(
            node.summary.address,
            node.summary.port,
            options,
          );
        } finally {
          _direct.remove(probe);
        }
      } else {
        final ports = await SidecarPorts.allocate(systemProxy: false);
        if (expired()) return null;
        final config = XrayConfigBuilder.buildProbe(
          node,
          ports.inbound,
          ports.stats,
        );
        final broker = session.broker = await open(false);
        if (expired()) return null;
        await _checkVersion(broker);
        if (expired()) return null;
        await _launch(broker, config, ports, system: false);
        if (expired()) return null;
        final ms = await broker.call('probe', {
          'mode': options.mode,
          'method': options.method,
          'service': options.service,
          'samples': options.samples,
          'timeout': options.timeout,
          if (config.containsKey('observatory') ||
              config.containsKey('burstObservatory'))
            'balanced': true,
        });
        if (ms is int && ms > 0) result = ms;
      }
    } on Object {
      result = null;
    } finally {
      try {
        await session.close();
      } on Object {
        result = null;
      }
    }
    if (expired()) return null;
    return await db.transaction(() async {
      if (await ProbeSettings.read(db, subscriptionId: row.subscriptionId) !=
              options ||
          expired()) {
        return null;
      }
      // До внедрения Keepalive кэш содержал только холодные замеры.
      if (await db.settingsDao.get(ProbeSettings.mode) == null) {
        await db.serverNodesDao.clearDelays(invalidate: false);
        await db.settingsDao.put(ProbeSettings.mode, options.mode);
      }
      final saved = await db.serverNodesDao.saveMeasuredDelay(
        row,
        result,
        DateTime.now(),
      );
      return saved == 1 ? result : null;
    });
  }
}

class _ProbeSession {
  Broker? broker;
  bool cancelled = false;
  Future<void>? _closing;
  Future<void> close() => _closing ??= broker?.close() ?? Future<void>.value();
}

// Предпросмотр передаёт условные номера портов, запуск — выделенные ОС.
// Правила маршрутизации, DNS и выбор источника у обоих путей общие.
Future<Map<String, Object?>> buildWindowsProfile(
  AppDatabase db,
  ServerNode node,
  Map<String, String> settings,
  SidecarPorts ports,
) async {
  final tun = settings['vpn.mode'] == 'tun';
  final useProfile =
      node is XrayJsonNode && settings['vpn.useProfileRules'] != 'off';
  return XrayConfigBuilder.build(
    node,
    XrayConfigOptions(
      inbound: tun ? const TunInbound() : ports.inbound,
      statsApiPort: ports.stats,
      idleTimeout: XrayConfigOptions.readIdle(settings['vpn.idleTimeout']),
      mux: settings['vpn.mux'] == 'on',
      linkTuning: LinkTuning.read(settings),
      useSubscriptionRules: useProfile,
      blockAds: settings['vpn.blockAds'] == 'on',
      blockUdp: settings['vpn.blockUdp'] == 'on',
      routeOnly: settings['vpn.routeOnly'] != 'off',
      lan: LanPolicy.read(settings['vpn.lan']),
      ipOrder: ServerIpOrder.read(settings['vpn.ipType']),
      defaultDirect:
          settings['vpn.customRouting'] != 'off' &&
          settings['vpn.defaultDirect'] == 'on',
      resolveRoutes: RouteResolution.read(settings['vpn.resolveRoutes']),
      // Служба TUN сама создаёт вход с распознаванием имён.
      detectDomains: tun || settings['vpn.detectDomains'] != 'off',
      fragment: settings['vpn.fragment'] == 'on',
      selectors: await resolveSelectors(db, settings, node),
      routing:
          RoutingPreset.values
              .where((p) => p.name == settings['vpn.routing'])
              .firstOrNull ??
          RoutingPreset.global,
      logLevel:
          XrayLogLevel.values
              .where((p) => p.name == settings['vpn.logLevel'])
              .firstOrNull ??
          XrayLogLevel.warning,
      dns: DnsOptions(
        useProfile: settings['dns.useProfile'] != 'off',
        resolveServer: settings['dns.resolveServer'] == 'on',
        queryStrategy: DnsQueryStrategy.fromSetting(settings['dns.query']),
        direct: settings['dns.direct'] ?? const DnsOptions().direct,
        remote:
            settings['dns.remote']
                ?.split('\n')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList() ??
            const DnsOptions().remote,
      ),
      directProcesses: (settings['vpn.directProcesses'] ?? '')
          .split('\n')
          .map(
            (s) => s.trim().replaceFirst(
              RegExp(r'\.exe$', caseSensitive: false),
              '',
            ),
          )
          .where((s) => s.isNotEmpty)
          .toSet()
          .toList(),
    ),
  );
}
