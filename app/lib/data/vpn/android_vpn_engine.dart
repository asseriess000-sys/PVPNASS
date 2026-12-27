import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart' show mapEquals;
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
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/android_dns_plan.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/data/vpn/android_runtime.dart';
import 'package:pvpnass/data/vpn/endpoint_probe.dart';
import 'package:pvpnass/data/vpn/server_switch.dart';
import 'package:pvpnass/data/vpn/session_engine.dart';
import 'package:pvpnass/data/xray/xray_config_builder.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/config/xray_profile_policy.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

part 'android_switch_plan.dart';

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
    final dnsPlan = AndroidDnsPlan.read(
      settings,
      panel: node is XrayJsonNode && settings['vpn.useProfileRules'] != 'off',
    );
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
        dns: dnsPlan.options,
      ),
    );
    dnsPlan.apply(config, settings, selectors);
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
        final dnsTag = XrayProfilePolicy.internalOutputTag(
          config,
          'pvpnass-local-query',
          tags,
        );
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

// Сравниваем только данные подключения. Сортировка, избранное и результаты
// замеров не меняют содержимое запроса. Записи с адресами остаются в памяти.
Record _source(ServerNodeRow row) => (
  row.subscriptionId,
  row.stableKey,
  row.kind,
  row.name,
  row.tags, // Метки only Mobile / only Wi-Fi влияют на выбор резерва.
  row.protocol,
  row.address,
  row.port,
  row.network,
  row.security,
  row.rawSource,
  row.providerJson,
);

/// Сохранённый профиль может устареть без смены id. Например, панель
/// обновила правила JSON, а основной выход остался прежним. Изменения
/// пинга и избранного не влияют на профиль и не требуют вызова Android.
class AndroidProfileWatch {
  Map<int, Record>? _previous;

  List<int>? retain(List<ServerNodeRow> rows) {
    final old = _previous;
    final next = {for (final r in rows) r.id: _source(r)};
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

class AndroidVpnEngine implements SessionEngine, GuardedServerSwitch {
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
  int? _eventSeq;
  int? _sessionSeq;
  int? _stoppingEpoch;
  ({int node, int session})? _validated;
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
      if (ids != null) {
        if (engine._estimates.isNotEmpty) {
          final retained = ids.toSet();
          engine._estimates.removeWhere((id, _) => !retained.contains(id));
        }
        unawaited(channel.invokeMethod<void>('retain', ids));
      }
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
  bool _switchingProxy = false;
  bool _withProxy = false;
  bool get hasLocalProxy => _proxyOnly || _withProxy;
  @override
  bool? profileRules;

  final _firstReply = FirstReplyWatch();

  void _accept(Object? event) {
    if (_stream.isClosed || event is! Map<Object?, Object?>) return;
    // Нативный экземпляр не смог завершить освобождение ресурсов. Его
    // состояние сохраняется до перезапуска процесса, в том числе при
    // запоздавшем disconnected от старой команды.
    if (current.phase == VpnPhase.error &&
        current.error == VpnError.cleanupFailed) {
      return;
    }
    if (event['pathChanged'] == true) {
      _firstReply.reset();
      _estimates.clear();
      _invalidateProbes();
      _paths.add(_probe);
      unawaited(db.serverNodesDao.clearDelays().catchError((Object _) {}));
      return;
    }
    final epoch = event['stopEpoch'] as int?;
    if (epoch != null && epoch < _stopEpoch) return;
    // Снимок при возврате из фона и отложенные события Flutter могут
    // прийти в любом порядке. В пределах одной ручной остановки также
    // возможны разные сеансы, например после быстрой смены сервера.
    final sequence = event['eventSeq'] as int?;
    if (_eventSeq case final previous?
        when sequence == null || sequence <= previous) {
      return;
    }
    final phase = VpnPhase.values
        .where((p) => p.name == event['phase'])
        .firstOrNull;
    if (phase == null) return;
    if (_stoppingEpoch != null &&
        epoch == _stoppingEpoch &&
        (phase == VpnPhase.connected || phase == VpnPhase.connecting)) {
      return;
    }
    _stoppingEpoch = null;
    _eventSeq = sequence;
    _sessionSeq = event['sessionSeq'] as int?;
    if (epoch != null && epoch > _stopEpoch) {
      _stopEpoch = epoch;
      // Остановка из шторки отменяет и ещё не переданный сервису запуск.
      ++_serial;
    }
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
        session.nodeId != current.nodeId ||
        session.waitingForReply != current.waitingForReply ||
        session.error != current.error) {
      onTransition?.call(session);
    }
    current = session;
    _stream.add(session);
  }

  @override
  void connect(int nodeId) => unawaited(_connect(nodeId, null));

  /// Команда относится к тому серверу, который пользователь видел на
  /// экране. Подписка могла уже заменить ссылку на JSON до нового кадра.
  void connectSelected(
    ServerNodeRow shown, {
    Future<bool> Function()? stillConfirmed,
  }) {
    unawaited(
      _connect(
        shown.id,
        null,
        stillSelected: () async {
          final selected = await db.settingsDao.get(
            SubscriptionRepository.selectedNodeKey,
          );
          if (selected != shown.id.toString()) return false;
          final current = await db.serverNodesDao.byId(shown.id);
          return current != null &&
              _source(current) == _source(shown) &&
              (stillConfirmed == null || await stillConfirmed());
        },
      ),
    );
  }

  /// После подтверждения восстановления и до ответа Android о MTU
  /// снимок установки тоже может устареть.
  Future<void> resumeConfirmed(
    int nodeId, {
    required int? stopEpoch,
    required Future<bool> Function() stillSelected,
  }) async {
    if (stopEpoch != null &&
        (stopEpoch != _stopEpoch || current.phase != VpnPhase.disconnected)) {
      return;
    }
    await _connect(nodeId, null, stillSelected: stillSelected);
  }

  @override
  Future<Map<int, SwitchGuard>> proxyGuards(Set<int> nodes) => db.transaction(
    () async {
      // Снимок нужен до validate и закрытия портов. Повторный запуск и
      // возврат сравнивают ту же строку даже после замены подписки под её id.
      final rows = await (db.select(
        db.serverNodes,
      )..where((row) => row.id.isIn(nodes))).get();
      final prefs = await db.settingsDao.all();
      final guards = <int, SwitchGuard>{};
      for (final row in rows) {
        if (row.kind != NodeRows.kindServer || row.address == 'demo.invalid') {
          continue;
        }
        final expected = _source(row);
        final policy = _policy(
          ProviderOptions.effective(prefs, row.subscriptionId),
        );
        guards[row.id] = () async {
          final latest = await db.serverNodesDao.byId(row.id);
          if (latest == null || _source(latest) != expected) return false;
          final options = ProviderOptions.effective(
            await db.settingsDao.all(),
            latest.subscriptionId,
          );
          return mapEquals(policy, _policy(options));
        };
      }
      return guards;
    },
  );

  @override
  void connectForSwitch(
    int nodeId,
    int stopEpoch, {
    SwitchGuard? stillSelected,
  }) {
    if (stopEpoch == _stopEpoch) {
      unawaited(_connect(nodeId, stopEpoch, stillSelected: stillSelected));
    }
  }

  /// Запуск приложения не отменяет ручную остановку, пока читалась база.
  /// После замены APK проверяем и снимок из журнала в той же транзакции,
  /// в которой проверяется подготовленный профиль.
  Future<void> connectOnLaunch(
    int nodeId,
    int stopEpoch, {
    Future<bool> Function()? stillSelected,
  }) async {
    if (stopEpoch != _stopEpoch || current.phase != VpnPhase.disconnected) {
      return;
    }
    _switchingProxy = false;
    // С момента выбора на старте уже мог прийти полный профиль. Сверяем
    // решение с БД внутри финальной транзакции _request прямо перед пуском.
    Future<bool> autoConnectAllowed() async {
      final settings = await db.settingsDao.all();
      if (settings[SubscriptionRepository.selectedNodeKey] !=
          nodeId.toString()) {
        return false;
      }
      final row = await db.serverNodesDao.byId(nodeId);
      return row != null &&
          row.kind == NodeRows.kindServer &&
          row.address != 'demo.invalid' &&
          NodeRows.toNode(row)?.isSupported == true &&
          ProviderOptions.effective(
                settings,
                row.subscriptionId,
              )['vpn.autoConnect'] ==
              'on';
    }

    await _connect(
      nodeId,
      stopEpoch,
      stillSelected: stillSelected ?? autoConnectAllowed,
    );
  }

  Future<void> _connect(
    int nodeId,
    int? epoch, {
    Future<bool> Function()? stillSelected,
  }) async {
    if (current.error == VpnError.cleanupFailed) return;
    if (current.phase != VpnPhase.disconnected &&
        current.phase != VpnPhase.error) {
      return;
    }
    if (epoch == null) _switchingProxy = false;
    profileRules = null;
    _emit(VpnSession(VpnPhase.connecting, nodeId: nodeId));
    await _start(nodeId, ++_serial, epoch ?? _stopEpoch, stillSelected);
  }

  Future<Map<int, Record>> _sources(Iterable<int> ids) async {
    if (ids.isEmpty) return {};
    final rows = await (db.select(
      db.serverNodes,
    )..where((row) => row.id.isIn(ids))).get();
    return {for (final row in rows) row.id: _source(row)};
  }

  static Map<String, String> _policy(Map<String, String> settings) => {
    for (final entry in settings.entries)
      if (entry.key.startsWith('vpn.') ||
          entry.key.startsWith('dns.') ||
          entry.key.startsWith('android.'))
        entry.key: entry.value,
  };

  // При запуске заново читаем профиль и ограничения. Пока владелец подтверждал
  // смену, подписка или список приложений могли обновиться.
  Future<Map<String, Object?>> _request(
    int id, {
    Future<bool> Function()? stillSelected,
  }) async {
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
    // Снимок дополнительных выходов должен соответствовать тем ссылкам,
    // которые попали в правила. Не держим транзакцию во время вызовов ОС.
    final (selectors, selectorIds, exits) = await db.transaction(() async {
      final resolved = await resolveSelectors(db, settings, node);
      final ids = resolved.map((s) => s.group.target).whereType<int>().toSet();
      return (resolved, ids.toList(), await _sources(ids));
    });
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
    final request = <String, Object?>{
      'node': id,
      'selectorIds': selectorIds,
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
    // Во время ожидания хранилища и MTU могли изменить запись под прежним
    // id. Финальная сверка относится к цели, всем выходам и правилам панели.
    final expected = {...exits, id: _source(row)};
    final matches = await db.transaction(() async {
      if (stillSelected != null && !await stillSelected()) return false;
      if (!mapEquals(expected, await _sources(expected.keys))) return false;
      try {
        final latest = ProviderOptions.forNodeConnection(
          await db.settingsDao.all(),
          row.subscriptionId,
          node,
        );
        return mapEquals(_policy(settings), _policy(latest));
      } on FormatException {
        return false;
      }
    });
    if (!matches) throw const _ProfileFailure(VpnError.selectionChanged);
    return request;
  }

  @override
  Future<VpnError?> validateSwitch(int nodeId) async {
    if (current.error == VpnError.cleanupFailed) return VpnError.cleanupFailed;
    _validated = null;
    final session = _sessionSeq;
    final epoch = _stopEpoch;
    final previous = current.nodeId;
    final connected = current.phase == VpnPhase.connected;
    try {
      final request = await _request(nodeId);
      if (connected && (request['mode'] == 'proxy') != _proxyOnly) {
        return VpnError.networkConflict;
      }
      final live = connected && !_proxyOnly;
      if (live && (session == null || session < 1 || previous == null)) {
        return VpnError.switchUnconfirmed;
      }
      final error = await channel.invokeMethod<String>('validate', {
        if (live) ...{
          'stopEpoch': epoch,
          'sessionSeq': session,
          'previous': previous,
        },
        for (final key in const [
          'config',
          'packages',
          'mode',
          'mtu',
          'autoMtu',
          'metered',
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
      if (live && error == null) {
        if (session != _sessionSeq ||
            epoch != _stopEpoch ||
            current.phase != VpnPhase.connected ||
            previous != current.nodeId) {
          return VpnError.selectionChanged;
        }
        _validated = (node: nodeId, session: session!);
      }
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

  @override
  Future<VpnError?> switchWhileConnected(
    int id,
    int epoch, {
    required bool restore,
    SwitchGuard? stillSelected,
  }) async {
    final previous = current.nodeId;
    final session = _sessionSeq;
    final serial = _serial;
    final checked = _validated;
    _validated = null;
    bool active() =>
        !_stream.isClosed && serial == _serial && epoch == _stopEpoch;
    bool unchanged() =>
        active() &&
        current.phase == VpnPhase.connected &&
        previous == current.nodeId &&
        session == _sessionSeq;
    if (!unchanged() ||
        previous == null ||
        _proxyOnly ||
        (checked?.node == id && checked?.session != session)) {
      return VpnError.selectionChanged;
    }
    if (session == null || session < 1) return VpnError.switchUnconfirmed;
    // После подтверждения читаем профиль заново. Смена сервера не вызывает
    // stop/connect даже при ошибке канала или неясном результате.
    final Map<String, Object?> request;
    try {
      request = await _request(
        id,
        stillSelected: stillSelected,
      ).timeout(const Duration(seconds: 4));
    } on _ProfileFailure catch (failure) {
      return failure.error;
    } on TimeoutException {
      return VpnError.switchUnconfirmed;
    } on Object {
      return VpnError.unsupportedProfile;
    }
    if (!unchanged()) return VpnError.selectionChanged;
    if (request['mode'] == 'proxy') return VpnError.networkConflict;
    bool confirmed() =>
        current.phase == VpnPhase.connected &&
        current.nodeId == id &&
        (profileRules == null || profileRules == request['profile']) &&
        (_sessionSeq ?? 0) > session;
    try {
      final reply = await channel
          .invokeMapMethod<String, Object?>('switchServer', {
            ...request,
            'stopEpoch': epoch,
            'sessionSeq': session,
            'previous': previous,
            'restore': restore,
          })
          .timeout(const Duration(seconds: 19));
      if (!active()) return VpnError.selectionChanged;
      final state = reply?['state'];
      if (state is! Map<Object?, Object?>) throw const FormatException();
      _accept(state);
      if (!active()) return VpnError.selectionChanged;
      if (reply?['error'] case final Object reason) {
        return VpnError.values.where((e) => e.name == reason).firstOrNull ??
            VpnError.switchUnconfirmed;
      }
      if (confirmed()) return null;
      return current.error ?? VpnError.switchUnconfirmed;
    } on Object {
      if (!active()) return VpnError.selectionChanged;
      // Очередь службы могла завершить смену до потери ответа Flutter.
      try {
        final snapshot = await channel
            .invokeMapMethod<String, Object?>('state')
            .timeout(const Duration(seconds: 1));
        if (!active()) return VpnError.selectionChanged;
        _accept(snapshot);
        if (!active()) return VpnError.selectionChanged;
        if (confirmed()) return null;
      } on Object {
        return VpnError.switchUnconfirmed;
      }
      return current.error ?? VpnError.switchUnconfirmed;
    }
  }

  Future<void> _start(
    int id,
    int serial,
    int epoch,
    Future<bool> Function()? stillSelected,
  ) async {
    // Пока читались настройки и MTU, Android мог сам начать подключение
    // того же узла. Это уже другая команда, даже если id и фаза совпали.
    final event = _eventSeq;
    bool pending() =>
        serial == _serial &&
        epoch == _stopEpoch &&
        !_stream.isClosed &&
        event == _eventSeq &&
        current.phase == VpnPhase.connecting &&
        current.nodeId == id;
    var failure = VpnError.unsupportedProfile;
    var prepared = false;
    try {
      final request = await _request(id, stillSelected: stillSelected);
      prepared = true;
      if (!pending()) return;
      if (_switchingProxy && request['mode'] != 'proxy') {
        throw const _ProfileFailure(VpnError.networkConflict);
      }
      request['stopEpoch'] = epoch;
      failure = VpnError.connectionFailed;
      await channel.invokeMethod<void>('connect', request);
    } on Object catch (e) {
      if (e is _ProfileFailure) failure = e.error;
      if (!pending()) return;
      if (!prepared && stillSelected != null) {
        // Удалённая или уже изменённая строка может не пройти даже разбор.
        // В этом случае до финальной сверки внутри _request дело не дошло.
        var stale = failure == VpnError.selectionChanged;
        if (!stale) {
          try {
            stale = !await stillSelected();
          } on Object {
            stale = true;
          }
          if (!pending()) return;
        }
        if (stale) {
          _emit(
            _switchingProxy
                ? UnsentProxyStart(id)
                : const VpnSession(VpnPhase.disconnected),
          );
          return;
        }
      }
      // После отправки команды приоритет всегда у свежего ответа Android.
      _emit(VpnSession(VpnPhase.error, nodeId: id, error: failure));
    }
  }

  @override
  void disconnect() => _disconnect(managed: false);

  @override
  void disconnectForSwitch() {
    _switchingProxy = _proxyOnly;
    _disconnect(managed: true);
  }

  void _disconnect({required bool managed}) {
    final previous = current;
    if (previous.error == VpnError.cleanupFailed &&
        previous.phase != VpnPhase.connecting) {
      return;
    }
    if (!managed) _stoppingEpoch = _stopEpoch;
    final serial = ++_serial;
    _emit(VpnSession(VpnPhase.disconnecting, nodeId: current.nodeId));
    unawaited(
      channel
          .invokeMethod<void>('stop', {if (managed) 'managed': true})
          .catchError((Object _) {
            if (serial != _serial || current.phase != VpnPhase.disconnecting) {
              return;
            }
            _stoppingEpoch = null;
            if (previous.phase == VpnPhase.connecting &&
                previous.error != null) {
              _emit(previous);
              return;
            }
            _emit(
              const VpnSession(VpnPhase.error, error: VpnError.connectionLost),
            );
          }),
    );
  }

  final _direct = <EndpointProbe>{};
  // В БД остаётся полное время ответа. Короткая метка нужна только до
  // перезапуска, чтобы чужой или старый замер не стал оценкой задним числом.
  // Drift хранит дату замера с точностью до секунды.
  final _estimates =
      <int, ({int? source, int generation, int second, int ms})>{};

  bool isHttpEstimate(ServerNodeRow row) {
    final mark = _estimates[row.id];
    return mark != null &&
        row.subscriptionId == mark.source &&
        row.lastDelayMs == mark.ms &&
        row.lastDelayAt != null &&
        row.lastDelayAt!.millisecondsSinceEpoch ~/ 1000 == mark.second &&
        db.serverNodesDao.generation(mark.source) == mark.generation;
  }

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
    final selected = await ProbeSettings.selection(
      db,
      subscriptionId: row.subscriptionId,
    );
    final options = selected.request;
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
    final savedAt = await db.transaction(() async {
      if (await ProbeSettings.selection(
                db,
                subscriptionId: row.subscriptionId,
              ) !=
              selected ||
          expired()) {
        return null;
      }
      final at = DateTime.now();
      final saved = await db.serverNodesDao.saveMeasuredDelay(row, ms, at);
      return saved == 1 ? at : null;
    });
    if (savedAt == null || expired()) return null;
    if (selected.estimate && ms != null) {
      _estimates[row.id] = (
        source: row.subscriptionId,
        generation: generation,
        second: savedAt.millisecondsSinceEpoch ~/ 1000,
        ms: ms,
      );
    } else {
      _estimates.remove(row.id);
    }
    return ms;
  }

  Future<void> dispose() async {
    ++_serial;
    _estimates.clear();
    cancelMeasurements();
    await _eventsSub.cancel();
    await _paths.close();
    await _rows.cancel();
    await _stream.close();
  }
}
