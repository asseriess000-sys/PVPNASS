import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:pvpnass/app/app.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/settings_repository.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/vpn/session_engine.dart';
import 'package:pvpnass/data/xray/xray_config_builder.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

abstract final class AndroidProfile {
  static Map<String, Object?> build(
    ServerNode node,
    Map<String, String> settings,
  ) {
    final config = XrayConfigBuilder.build(
      node,
      XrayConfigOptions(
        inbound: const TunInbound(),
        routing:
            RoutingPreset.values
                .where((v) => v.name == settings['vpn.routing'])
                .firstOrNull ??
            RoutingPreset.global,
        useSubscriptionRules: settings['vpn.useProfileRules'] != 'off',
        logLevel: XrayLogLevel.none,
        dns: DnsOptions(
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
    // Маршруты и DNS Android задаёт через Builder. У ядра только fd и MTU.
    final tun =
        (config['inbounds']! as List<Object?>).single! as Map<String, Object?>;
    // Без явного имени Xray вызывает net.Interfaces(), недоступный на части Android.
    tun['settings'] = <String, Object?>{'name': 'pvpnass-tun', 'mtu': 1500};
    config['stats'] = <String, Object?>{};
    config['policy'] = {
      'system': {'statsInboundUplink': true, 'statsInboundDownlink': true},
    };
    return sanitize(config);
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

  static Future<AndroidVpnEngine> create(
    AppDatabase db, {
    void Function(VpnSession)? onTransition,
  }) async {
    final device = await channel.invokeMapMethod<String, String>('device');
    final engine = AndroidVpnEngine._(db, device ?? {}, onTransition)
      .._accept(await channel.invokeMapMethod<String, Object?>('state'));
    engine._eventsSub = _events.receiveBroadcastStream().listen(engine._accept);
    engine._rows = db.serverNodesDao.watchAll().listen((rows) {
      unawaited(
        channel.invokeMethod<void>('retain', rows.map((r) => r.id).toList()),
      );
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

  void _accept(Object? event) {
    if (event is! Map<Object?, Object?>) return;
    profileRules = event['profile'] as bool?;
    _emit(
      VpnSession(
        VpnPhase.values.byName(event['phase']! as String),
        nodeId: event['node'] as int?,
        seconds: event['seconds'] as int? ?? 0,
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
      final row = await db.serverNodesDao.byId(id);
      if (row == null) throw const FormatException();
      if (row.address == 'demo.invalid') {
        failure = VpnError.sampleNode;
        throw const FormatException();
      }
      final node = NodeRows.toNode(row);
      if (node == null || !node.isSupported) throw const FormatException();
      final settings = await db.settingsDao.all();
      final language = (await SettingsRepository(
        db.settingsDao,
      ).load()).language.languageCode;
      final l = await AppLocalizations.delegate.load(
        language == null
            ? resolveLocale(
                PlatformDispatcher.instance.locale,
                AppLocalizations.supportedLocales,
              )
            : Locale(language),
      );
      final config = AndroidProfile.build(node, settings);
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
        'config': jsonEncode(config),
        'name': row.name,
        'mode': mode,
        'packages': packages,
        'unit': l.speedUnit,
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

  @override
  void cancelMeasurements() {
    ++_probe;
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
      // Берём проверенные маршруты замера. Go передаёт тег прямо диспетчеру,
      // поэтому фиктивные порты удаляются до передачи в библиотеку.
      final config = XrayConfigBuilder.buildProbe(
        node,
        LocalProxyInbound(socksPort: 1, httpPort: 2, auth: LocalAuth.random()),
        3,
      );
      final tag =
          ((config.remove('inbounds')! as List<Object?>).single!
              as Map<String, Object?>)['tag'];
      final value = await channel.invokeMethod<int>('measure', {
        'config': jsonEncode(AndroidProfile.sanitize(config)),
        'tag': tag,
        'fresh': options.mode == 'fresh',
        'samples': options.samples,
        'timeout': options.timeout,
      });
      if (value != null && value > 0) ms = value;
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
    await _eventsSub.cancel();
    await _rows.cancel();
    await _stream.close();
  }
}
