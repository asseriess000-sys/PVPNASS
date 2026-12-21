import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:pvpnass/app/app.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/settings_repository.dart';
import 'package:pvpnass/data/settings/site_selectors.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/data/vpn/android_runtime.dart';
import 'package:pvpnass/data/vpn/endpoint_probe.dart';
import 'package:pvpnass/data/vpn/session_engine.dart';
import 'package:pvpnass/data/xray/xray_config_builder.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

abstract final class AndroidProfile {
  static int mtu(Map<String, String> prefs, {int? networkMtu}) =>
      switch (prefs['android.mtu']) {
        'auto' => (networkMtu ?? 1280).clamp(1280, 1500),
        '1280' => 1280,
        '1380' => 1380,
        '1400' => 1400,
        '1420' => 1420,
        _ => 1500,
      };

  static Future<int?> readNetworkMtu(Map<String, String> prefs) async {
    if (prefs['android.mtu'] != 'auto' ||
        prefs[AndroidProxy.modeKey] == 'proxy') {
      return null;
    }
    try {
      return await AndroidVpnEngine.channel.invokeMethod<int>('autoMtu');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Map<String, Object?> build(
    ServerNode node,
    Map<String, String> settings, {
    List<ResolvedSelector> selectors = const [],
    LocalAuth? proxyAuth,
    LocalAuth? httpAuth,
    int? networkMtu,
  }) {
    final proxy = AndroidProxy.read(settings);
    final proxyOnly = settings[AndroidProxy.modeKey] == 'proxy';
    final sockets = proxy?.inbound(
      proxyAuth ?? LocalAuth.random(),
      httpAuth: httpAuth,
    );
    final inbound = proxyOnly ? sockets! : const TunInbound();
    final config = XrayConfigBuilder.build(
      node,
      XrayConfigOptions(
        inbound: inbound,
        fragment: settings['vpn.fragment'] == 'on',
        selectors: selectors,
        blockAds: settings['vpn.blockAds'] == 'on',
        blockUdp: settings['vpn.blockUdp'] == 'on',
        routeOnly: settings['vpn.routeOnly'] != 'off',
        lan: !proxyOnly && settings[AndroidRuntime.lan] == 'on'
            ? LanPolicy.auto
            : LanPolicy.read(settings['vpn.lan']),
        ipOrder: ServerIpOrder.read(settings['vpn.ipType']),
        defaultDirect:
            settings['vpn.customRouting'] != 'off' &&
            settings['vpn.defaultDirect'] == 'on',
        resolveRoutes: RouteResolution.read(settings['vpn.resolveRoutes']),
        detectDomains: settings['vpn.detectDomains'] != 'off',
        routing:
            RoutingPreset.values
                .where((v) => v.name == settings['vpn.routing'])
                .firstOrNull ??
            RoutingPreset.global,
        mux: settings['vpn.mux'] == 'on',
        linkTuning: LinkTuning.read(settings),
        useSubscriptionRules: settings['vpn.useProfileRules'] != 'off',
        logLevel: XrayLogLevel.none,
        dns: DnsOptions(
          useProfile: settings['dns.useProfile'] != 'off',
          resolveServer: settings['dns.resolveServer'] == 'on',
          systemForEndpoints: settings['dns.direct'] == null,
          queryStrategy: DnsQueryStrategy.fromSetting(settings['dns.query']),
          direct: settings['dns.direct'] ?? const DnsOptions().direct,
          remote:
              settings['dns.remote']
                  ?.split('\n')
                  .map((v) => v.trim())
                  .where((v) => v.isNotEmpty)
                  .toList() ??
              const DnsOptions().remote,
        ),
      ),
    );
    if (!proxyOnly &&
        node is XrayJsonNode &&
        settings['vpn.useProfileRules'] != 'off') {
      _routeBalancedDns(config);
    }
    final inputs = (config['inbounds']! as List<Object?>)
        .cast<Map<String, Object?>>();
    if (!proxyOnly) {
      inputs.single['settings'] = <String, Object?>{
        'name': 'pvpnass-tun',
        'mtu': mtu(settings, networkMtu: networkMtu),
      };
      if (sockets != null) {
        final ports = XrayConfigBuilder.loopbackInputs(
          sockets,
          detectDomains: inputs.single['sniffing'] != null,
          routeOnly: Json.map(inputs.single['sniffing'])?['routeOnly'] != false,
        );
        inputs.addAll(ports);
        _includeLoopback(config, ports);
      }
      if (settings['dns.local'] == 'on') {
        final port = AndroidProxy.parsePort(
          settings['dns.localPort'] ?? '10853',
        );
        if (port == null || port == proxy?.socks || port == proxy?.http) {
          throw const FormatException();
        }
        final routing = Json.map(config['routing']);
        final dns = Json.map(config['dns']);
        final used = {
          dns?['tag'],
          for (final raw in Json.list(dns?['servers']) ?? const [])
            Json.map(raw)?['tag'],
          for (final raw in Json.list(routing?['rules']) ?? const [])
            ...?Json.list(Json.map(raw)?['inboundTag']),
        };
        final local = _uniqueTag('pvpnass-dns-local', used);
        inputs.add({
          'protocol': 'dokodemo-door',
          'tag': local,
          'listen': '127.0.0.1',
          'port': port,
          'settings': {'address': '1.1.1.1', 'port': 53, 'network': 'tcp,udp'},
        });
        final outs = [...?Json.list(config['outbounds'])];
        final tags = {for (final item in outs) Json.map(item)?['tag']};
        final dnsTag = _uniqueTag('pvpnass-local-query', tags);
        config['outbounds'] = [
          ...outs,
          {'protocol': 'dns', 'tag': dnsTag},
        ];
        config['routing'] = {
          ...?routing,
          'rules': [
            {
              'inboundTag': [local],
              'outboundTag': dnsTag,
            },
            ...?Json.list(routing?['rules']),
          ],
        };
      }
    }
    if (sockets != null && sockets.socksPort != 0) {
      // Пароль проверяется при установке TCP-соединения. Не оставляем
      // отдельный приём UDP-пакетов на том же порту.
      final socks = inputs.singleWhere((i) => i['protocol'] == 'socks');
      socks['settings'] = {...Json.map(socks['settings'])!, 'udp': false};
    }
    config['stats'] = <String, Object?>{};
    config['policy'] = {
      if (XrayConfigOptions.readIdle(settings['vpn.idleTimeout'])
          case final seconds?)
        'levels': {
          '0': {'connIdle': seconds},
        },
      'system': {'statsInboundUplink': true, 'statsInboundDownlink': true},
    };
    return sanitize(config);
  }

  static String _uniqueTag(String base, Set<Object?> used) {
    final name = StringBuffer(base);
    while (used.contains(name.toString())) {
      name.write('-1');
      if (name.length > 128) throw const FormatException();
    }
    return name.toString();
  }

  // В смешанном режиме те же правила панели охватывают локальный TCP.
  // Внутренние метки DNS и балансировщика не меняем.
  static void _includeLoopback(
    Map<String, Object?> config,
    List<Map<String, Object?>> ports,
  ) {
    final route = Json.map(config['routing']);
    final rules = Json.list(route?['rules']);
    if (rules == null) return;
    final used = <Object?>{
      for (final raw in rules) ...?Json.list(Json.map(raw)?['inboundTag']),
      Json.map(config['dns'])?['tag'],
      for (final item
          in Json.list(Json.map(config['dns'])?['servers']) ?? const [])
        Json.map(item)?['tag'],
    };
    for (final port in ports) {
      final tag = _uniqueTag('pvpnass-local-${port['protocol']}', used);
      used.add(tag);
      port['tag'] = tag;
    }
    config['routing'] = {
      ...?route,
      'rules': [
        for (final raw in rules)
          if (Json.map(raw) case final rule?
              when Json.list(rule['inboundTag'])?.contains('tun-in') == true)
            {
              ...rule,
              'inboundTag': [
                ...Json.list(rule['inboundTag'])!,
                for (final port in ports) port['tag'],
              ],
            }
          else
            raw,
      ],
    };
  }

  // Встроенный DNS Xray создаёт запросы со своим тегом, а не с tun-in.
  // Если у панели один общий балансировщик, не оставляем эти запросы на
  // первом выходе по умолчанию. Явные правила и теги панели приоритетнее.
  static void _routeBalancedDns(Map<String, Object?> config) {
    final dns = Json.map(config['dns']);
    final route = Json.map(config['routing']);
    if (dns == null || route == null || dns['tag'] != null) return;
    final balances = Json.list(route['balancers']);
    if (balances == null || balances.length != 1) return;
    final target = Json.string(Json.map(balances.single)?['tag']);
    if (target == null || target.isEmpty) return;
    final rules = Json.list(route['rules']) ?? const [];
    final tags = <Object?>{
      for (final s in Json.list(dns['servers']) ?? const [])
        Json.map(s)?['tag'],
    };
    var general = false;
    for (final raw in rules) {
      final rule = Json.map(raw);
      if (rule == null) continue;
      final inbound = Json.list(rule['inboundTag']) ?? const [];
      tags.addAll(inbound);
      if (rule['balancerTag'] == target &&
          inbound.contains('tun-in') &&
          rule.keys.every(
            const {
              'type',
              'inboundTag',
              'network',
              'balancerTag',
              'ruleTag',
            }.contains,
          ) &&
          const {null, 'tcp,udp', 'udp,tcp'}.contains(rule['network'])) {
        general = true;
      }
    }
    if (!general) return;
    var tag = 'pvpnass-resolver';
    var suffix = 0;
    while (tags.contains(tag)) {
      tag = 'pvpnass-resolver-${++suffix}';
    }
    config['dns'] = {...dns, 'tag': tag};
    config['routing'] = {
      ...route,
      'rules': [
        ...rules,
        {
          'inboundTag': [tag],
          'balancerTag': target,
        },
      ],
    };
  }

  static Map<String, Object?> sanitize(Map<String, Object?> config) {
    const allowed = {
      'dns',
      'routing',
      'outbounds',
      'inbounds',
      'observatory',
      'burstObservatory',
      'stats',
      'policy',
      'fakedns',
    };
    config.removeWhere((key, _) => !allowed.contains(key));
    config['log'] = {'loglevel': 'none', 'access': 'none', 'error': 'none'};
    return config;
  }
}

/// Сохранённый профиль может устареть без смены id. Например, панель
/// обновила правила JSON, а основной выход остался прежним. Изменения
/// пинга и избранного не влияют на профиль и не требуют вызова Android.
class AndroidProfileWatch {
  Map<int, (String, String, String?)>? _previous;

  List<int>? retain(List<ServerNodeRow> rows) {
    final old = _previous;
    final next = {
      for (final r in rows) r.id: (r.name, r.rawSource, r.providerJson),
    };
    _previous = next;
    if (old == null) return next.keys.toList();
    final valid = <int>[];
    var changed = false;
    for (final entry in old.entries) {
      if (next[entry.key] == entry.value) {
        valid.add(entry.key);
      } else {
        changed = true;
      }
    }
    if (!changed) return null;
    valid.addAll(next.keys.where((id) => !old.containsKey(id)));
    return valid;
  }
}

class _ProfileFailure implements Exception {
  const _ProfileFailure(this.error);
  final VpnError error;
}

class AndroidVpnEngine implements SessionEngine, ManagedSwitchEngine {
  AndroidVpnEngine._(this.db, this.device, this.onTransition);
  final void Function(VpnSession)? onTransition;
  static const channel = MethodChannel('pvpnass/vpn');
  static const _events = EventChannel('pvpnass/events');
  final AppDatabase db;
  final Map<String, String> device;
  final _stream = StreamController<VpnSession>.broadcast();
  late final StreamSubscription<dynamic> _eventsSub;
  late final StreamSubscription<List<ServerNodeRow>> _rows;
  int _serial = 0;
  int _stopEpoch = 0;
  @override
  int get stopEpoch => _stopEpoch;
  int _probe = 0;
  final _paths = StreamController<int>.broadcast();
  Stream<int> get pathChanges => _paths.stream;

  static Future<AndroidVpnEngine> create(
    AppDatabase db, {
    void Function(VpnSession)? onTransition,
  }) async {
    final device = await channel.invokeMapMethod<String, String>('device');
    final engine = AndroidVpnEngine._(db, device ?? {}, onTransition)
      .._accept(await channel.invokeMapMethod<String, Object?>('state'));
    engine._eventsSub = _events.receiveBroadcastStream().listen(engine._accept);
    final profiles = AndroidProfileWatch();
    engine._rows = db.serverNodesDao.watchAll().listen((rows) {
      final ids = profiles.retain(rows);
      if (ids != null) unawaited(channel.invokeMethod<void>('retain', ids));
    });
    return engine;
  }

  @override
  VpnSession current = const VpnSession(VpnPhase.disconnected);
  @override
  Stream<VpnSession> get changes => _stream.stream;
  @override
  String get sessionMode => _proxyOnly ? 'proxyOnly' : 'android';
  bool _proxyOnly = false;
  bool _withProxy = false;
  bool get hasLocalProxy => _proxyOnly || _withProxy;
  @override
  bool? profileRules;

  final _firstReply = FirstReplyWatch();

  void _accept(Object? event) {
    if (event is! Map<Object?, Object?>) return;
    if (event['pathChanged'] == true) {
      _firstReply.reset();
      _invalidateProbes();
      _paths.add(_probe);
      unawaited(db.serverNodesDao.clearDelays().catchError((Object _) {}));
      return;
    }
    final epoch = event['stopEpoch'] as int?;
    if (epoch != null && epoch < _stopEpoch) return;
    if (epoch != null && epoch > _stopEpoch) {
      _stopEpoch = epoch;
      // Остановка из шторки отменяет и ещё не переданный сервису запуск.
      ++_serial;
    }
    final phase = VpnPhase.values.byName(event['phase']! as String);
    _proxyOnly = event['proxyOnly'] == true;
    _withProxy = event['localProxy'] == true;
    final nodeId = event['node'] as int?;
    final seconds = event['seconds'] as int? ?? 0;
    if (phase != VpnPhase.connected || nodeId != current.nodeId) {
      _firstReply.reset();
    }
    // При сбое события могут относиться к отвергнутой цели. Её метку JSON
    // нельзя показывать возле выбранной ранее обычной ссылки.
    profileRules = phase == VpnPhase.error || phase == VpnPhase.disconnected
        ? null
        : event['profile'] as bool?;
    _emit(
      VpnSession(
        phase,
        nodeId: nodeId,
        alwaysOn: !_proxyOnly && event['alwaysOn'] == true,
        seconds: seconds,
        waitingForReply:
            phase == VpnPhase.connected &&
            _firstReply.sample(
              seconds: seconds,
              sent: event['sentBytes'] as int?,
              received: event['receivedBytes'] as int?,
            ),
        uploadKiB: event['up'] as int? ?? 0,
        downloadKiB: event['down'] as int? ?? 0,
        hasRateSample:
            event['sentBytes'] is int && event['receivedBytes'] is int,
        // После смены сети счётчики нового ядра могут начаться с нуля.
        // Для ожидания ответа выше нужны именно они, для экрана — весь сеанс.
        sentBytes:
            (event['accumulatedSentBytes'] ?? event['sentBytes']) as int?,
        receivedBytes:
            (event['accumulatedReceivedBytes'] ?? event['receivedBytes'])
                as int?,
        error: VpnError.values
            .where((e) => e.name == event['error'])
            .firstOrNull,
      ),
    );
  }

  void _emit(VpnSession session) {
    if (session.phase != current.phase ||
        session.waitingForReply != current.waitingForReply ||
        session.error != current.error) {
      onTransition?.call(session);
    }
    current = session;
    _stream.add(session);
  }

  @override
  void connect(int nodeId) => _connect(nodeId, null);

  @override
  void connectForSwitch(int nodeId, int stopEpoch) {
    if (stopEpoch == _stopEpoch) _connect(nodeId, stopEpoch);
  }

  void _connect(int nodeId, int? epoch) {
    if (current.phase != VpnPhase.disconnected &&
        current.phase != VpnPhase.error) {
      return;
    }
    profileRules = null;
    _emit(VpnSession(VpnPhase.connecting, nodeId: nodeId));
    unawaited(_start(nodeId, ++_serial, epoch));
  }

  // При запуске заново читаем профиль и ограничения. Пока владелец подтверждал
  // смену, подписка или список приложений могли обновиться.
  Future<Map<String, Object?>> _request(int id) async {
    final (row, prefs) = await (
      db.serverNodesDao.byId(id),
      db.settingsDao.all(),
    ).wait;
    if (row == null) throw const FormatException();
    if (row.address == 'demo.invalid') {
      throw const _ProfileFailure(VpnError.sampleNode);
    }
    final node = NodeRows.toNode(row);
    if (node == null || !node.isSupported) throw const FormatException();
    final settings = ProviderOptions.forNodeConnection(
      prefs,
      row.subscriptionId,
      node,
    );
    final language = LanguagePreference.values
        .where((v) => v.name == settings[SettingsRepository.languageKey])
        .firstOrNull
        ?.languageCode;
    final l = await AppLocalizations.delegate.load(
      language == null
          ? resolveLocale(
              PlatformDispatcher.instance.locale,
              AppLocalizations.supportedLocales,
            )
          : Locale(language),
    );
    final selectors = await resolveSelectors(db, settings, node);
    final accounts = AndroidProxy.read(settings) == null
        ? null
        : await AndroidProxy.sessionAccounts(settings, PlatformSecureStore());
    final networkMtu = await AndroidProfile.readNetworkMtu(settings);
    final config = AndroidProfile.build(
      node,
      settings,
      selectors: selectors,
      networkMtu: networkMtu,
      proxyAuth: accounts?.socks,
      httpAuth: accounts?.http,
    );
    final proxyOnly = settings[AndroidProxy.modeKey] == 'proxy';
    final mode = proxyOnly ? 'proxy' : settings['android.mode'] ?? 'all';
    if (!proxyOnly && !const {'all', 'allow', 'deny'}.contains(mode)) {
      throw const FormatException();
    }
    final packages = proxyOnly || mode == 'all'
        ? <String>[]
        : (settings['android.apps'] ?? '')
              .split('\n')
              .where((p) => p.isNotEmpty)
              .toList();
    if (mode == 'allow' && packages.isEmpty) {
      throw const _ProfileFailure(VpnError.appMissing);
    }
    return {
      'node': id,
      'selectorIds': selectors
          .map((s) => s.group.target)
          .whereType<int>()
          .toSet()
          .toList(),
      'config': jsonEncode(config),
      'name': row.name,
      'mode': mode,
      'mtu': AndroidProfile.mtu(settings, networkMtu: networkMtu),
      if (!proxyOnly) 'autoMtu': settings['android.mtu'] == 'auto',
      'metered': settings['android.metered'] == 'on',
      'packages': packages,
      ...AndroidRuntime.arguments(settings, proxyOnly: proxyOnly),
      'unit': l.speedUnit,
      'unitMiB': l.nativeMiBRate,
      'unitGiB': l.nativeGiBRate,
      'change': l.swapNow,
      if (row.lastDelayMs case final ms?) 'delay': l.delayValue(ms),
      'stop': proxyOnly ? l.proxyStop : l.disconnectAction,
      'vpnSettings': l.sysVpn,
      'busy': l.statusBusy,
      'on': proxyOnly ? l.proxyRunning : l.statusOn,
      'profile':
          node is XrayJsonNode && settings['vpn.useProfileRules'] != 'off',
    };
  }

  @override
  Future<VpnError?> validateSwitch(int nodeId) async {
    try {
      final request = await _request(nodeId);
      final error = await channel.invokeMethod<String>('validate', {
        for (final key in const [
          'config',
          'packages',
          'mode',
          'mtu',
          'autoMtu',
          'memoryLimit',
          'tcpLimit',
          'udpLimit',
          'wake',
          'screenStop',
          'excludeLan',
          'excludedRoutes',
        ])
          if (request.containsKey(key)) key: request[key],
      });
      if (error == null) return null;
      return VpnError.values.where((e) => e.name == error).firstOrNull ??
          VpnError.unsupportedProfile;
    } on _ProfileFailure catch (failure) {
      return failure.error;
    } on PlatformException {
      return VpnError.connectionFailed;
    } on Object {
      return VpnError.unsupportedProfile;
    }
  }

  Future<void> _start(int id, int serial, int? epoch) async {
    var failure = VpnError.unsupportedProfile;
    try {
      final request = await _request(id);
      if (serial != _serial || _stream.isClosed) return;
      if (epoch != null) request['stopEpoch'] = epoch;
      failure = VpnError.connectionFailed;
      await channel.invokeMethod<void>('connect', request);
    } on Object catch (e) {
      if (e is _ProfileFailure) failure = e.error;
      if (serial == _serial) {
        _emit(VpnSession(VpnPhase.error, nodeId: id, error: failure));
      }
    }
  }

  @override
  void disconnect() => _disconnect(managed: false);

  @override
  void disconnectForSwitch() => _disconnect(managed: true);

  void _disconnect({required bool managed}) {
    final serial = ++_serial;
    _emit(VpnSession(VpnPhase.disconnecting, nodeId: current.nodeId));
    unawaited(
      channel
          .invokeMethod<void>('stop', {if (managed) 'managed': true})
          .catchError((Object _) {
            if (serial != _serial) return;
            _emit(
              const VpnSession(VpnPhase.error, error: VpnError.connectionLost),
            );
          }),
    );
  }

  final _direct = <EndpointProbe>{};
  void _invalidateProbes() {
    for (final probe in _direct) {
      probe.cancel();
    }

    ++_probe;
  }

  @override
  void cancelMeasurements() {
    _invalidateProbes();
    unawaited(channel.invokeMethod<void>('cancel'));
  }

  @override
  Future<int?> measure(ServerNodeRow row) async {
    final serial = _probe;
    final generation = db.serverNodesDao.generation(row.subscriptionId);
    bool expired() =>
        serial != _probe ||
        generation != db.serverNodesDao.generation(row.subscriptionId);
    final node = NodeRows.toNode(row);
    if (node == null || !node.isSupported || row.address == 'demo.invalid') {
      return null;
    }
    final options = await ProbeSettings.read(
      db,
      subscriptionId: row.subscriptionId,
    );
    if (expired()) return null;
    int? ms;
    try {
      if (options.method == 'TCP' || options.method == 'ICMP') {
        final probe = EndpointProbe();
        _direct.add(probe);
        try {
          ms = await probe.run(
            node.summary.address,
            node.summary.port,
            options,
          );
        } finally {
          _direct.remove(probe);
        }
      } else {
        // Берём проверенные маршруты замера. Go передаёт тег прямо диспетчеру,
        // поэтому фиктивные порты удаляются до передачи в библиотеку.
        final config = XrayConfigBuilder.buildProbe(
          node,
          LocalProxyInbound(
            socksPort: 1,
            httpPort: 2,
            auth: LocalAuth.random(),
          ),
          3,
        );
        final tag =
            ((config.remove('inbounds')! as List<Object?>).single!
                as Map<String, Object?>)['tag'];
        final value = await channel.invokeMethod<int>('measure', {
          'config': jsonEncode(AndroidProfile.sanitize(config)),
          'tag': tag,
          'mode': options.mode,
          'balanced':
              config.containsKey('observatory') ||
              config.containsKey('burstObservatory'),
          'method': options.method,
          'service': options.service,
          'samples': options.samples,
          'timeout': options.timeout,
        });
        if (value != null && value > 0) ms = value;
      }
    } on Object {
      ms = null;
    }
    if (expired()) return null;
    return await db.transaction(() async {
      if (await ProbeSettings.read(db, subscriptionId: row.subscriptionId) !=
              options ||
          expired()) {
        return null;
      }
      final saved = await db.serverNodesDao.saveMeasuredDelay(
        row,
        ms,
        DateTime.now(),
      );
      return saved == 1 ? ms : null;
    });
  }

  Future<void> dispose() async {
    ++_serial;
    cancelMeasurements();
    await _eventsSub.cancel();
    await _paths.close();
    await _rows.cancel();
    await _stream.close();
  }
}
