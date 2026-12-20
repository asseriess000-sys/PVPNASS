import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:pvpnass/app/app.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/settings_repository.dart';
import 'package:pvpnass/data/settings/site_selectors.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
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
  static int mtu(Map<String, String> prefs) => switch (prefs['android.mtu']) {
    '1280' => 1280,
    '1380' => 1380,
    '1400' => 1400,
    '1420' => 1420,
    _ => 1500,
  };
  static Map<String, Object?> build(
    ServerNode node,
    Map<String, String> settings, {
    List<ResolvedSelector> selectors = const [],
  }) {
    final config = XrayConfigBuilder.build(
      node,
      XrayConfigOptions(
        inbound: const TunInbound(),
        selectors: selectors,
        blockAds: settings['vpn.blockAds'] == 'on',
        resolveRoutes: RouteResolution.read(settings['vpn.resolveRoutes']),
        routing:
            RoutingPreset.values
                .where((v) => v.name == settings['vpn.routing'])
                .firstOrNull ??
            RoutingPreset.global,
        useSubscriptionRules: settings['vpn.useProfileRules'] != 'off',
        logLevel: XrayLogLevel.none,
        dns: DnsOptions(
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
    if (node is XrayJsonNode && settings['vpn.useProfileRules'] != 'off') {
      _routeBalancedDns(config);
    }
    // Маршруты и DNS Android задаёт через Builder. У ядра только fd и MTU.
    final tun =
        (config['inbounds']! as List<Object?>).single! as Map<String, Object?>;
    // Без явного имени Xray вызывает net.Interfaces(), недоступный на части Android.
    tun['settings'] = <String, Object?>{
      'name': 'pvpnass-tun',
      'mtu': mtu(settings),
    };
    config['stats'] = <String, Object?>{};
    config['policy'] = {
      'system': {'statsInboundUplink': true, 'statsInboundDownlink': true},
    };
    return sanitize(config);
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

class AndroidVpnEngine implements SessionEngine {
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
  String get sessionMode => 'android';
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
    final phase = VpnPhase.values.byName(event['phase']! as String);
    final nodeId = event['node'] as int?;
    final seconds = event['seconds'] as int? ?? 0;
    if (phase != VpnPhase.connected || nodeId != current.nodeId) {
      _firstReply.reset();
    }
    profileRules = event['profile'] as bool?;
    _emit(
      VpnSession(
        phase,
        nodeId: nodeId,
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
        error: VpnError.values
            .where((e) => e.name == event['error'])
            .firstOrNull,
      ),
    );
  }

  void _emit(VpnSession session) {
    if (session.phase != current.phase) onTransition?.call(session);
    current = session;
    _stream.add(session);
  }

  @override
  void connect(int nodeId) {
    if (current.phase != VpnPhase.disconnected &&
        current.phase != VpnPhase.error) {
      return;
    }
    _emit(VpnSession(VpnPhase.connecting, nodeId: nodeId));
    unawaited(_start(nodeId, ++_serial));
  }

  Future<void> _start(int id, int serial) async {
    var failure = VpnError.unsupportedProfile;
    try {
      final (row, settings) = await (
        db.serverNodesDao.byId(id),
        db.settingsDao.all(),
      ).wait;
      if (serial != _serial) return;
      if (row == null) throw const FormatException();
      if (row.address == 'demo.invalid') {
        failure = VpnError.sampleNode;
        throw const FormatException();
      }
      final node = NodeRows.toNode(row);
      if (node == null || !node.isSupported) throw const FormatException();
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
      if (serial != _serial) return;
      final config = AndroidProfile.build(node, settings, selectors: selectors);
      final mode = settings['android.mode'] ?? 'all';
      final packages = mode == 'all'
          ? <String>[]
          : (settings['android.apps'] ?? '')
                .split('\n')
                .where((p) => p.isNotEmpty)
                .toList();
      if (mode == 'allow' && packages.isEmpty) {
        failure = VpnError.appMissing;
        throw const FormatException();
      }
      if (serial != _serial) return;
      failure = VpnError.connectionFailed;
      await channel.invokeMethod<void>('connect', {
        'node': id,
        'selectorIds': selectors.map((s) => s.group.target).toSet().toList(),
        'config': jsonEncode(config),
        'name': row.name,
        'mode': mode,
        'mtu': AndroidProfile.mtu(settings),
        'metered': settings['android.metered'] == 'on',
        'packages': packages,
        'unit': l.speedUnit,
        'change': l.swapNow,
        if (row.lastDelayMs case final ms?) 'delay': l.delayValue(ms),
        'stop': l.disconnectAction,
        'busy': l.statusBusy,
        'on': l.statusOn,
        'profile':
            node is XrayJsonNode && settings['vpn.useProfileRules'] != 'off',
      });
    } on Object {
      if (serial == _serial) {
        _emit(VpnSession(VpnPhase.error, nodeId: id, error: failure));
      }
    }
  }

  @override
  void disconnect() {
    ++_serial;
    _emit(VpnSession(VpnPhase.disconnecting, nodeId: current.nodeId));
    unawaited(
      channel.invokeMethod<void>('stop').catchError((Object _) {
        _emit(const VpnSession(VpnPhase.error, error: VpnError.connectionLost));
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
    final options = await ProbeSettings.read(db);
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
      if (await ProbeSettings.read(db) != options || expired()) return null;
      final saved = await db.serverNodesDao.saveMeasuredDelay(
        row,
        ms,
        DateTime.now(),
      );
      return saved == 1 ? ms : null;
    });
  }

  Future<void> dispose() async {
    cancelMeasurements();
    await _eventsSub.cancel();
    await _paths.close();
    await _rows.cancel();
    await _stream.close();
  }
}
