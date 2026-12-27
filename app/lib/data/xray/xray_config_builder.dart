import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/subscription/xray_json_node.dart';
import 'package:pvpnass/data/xray/outbound_builder.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/config/xray_profile_policy.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

/// Генератор полного конфига Xray (план 2.7, §6.5).
///
/// Вход: сервер + настройки (режим входа, маршрутизация, DNS) → выход:
/// JSON, который ядро загружает как есть. Результат детерминирован
/// (одинаковый вход → одинаковый текст) — на этом построены golden-тесты.
///
/// Теги (имена) частей конфига — постоянные, на них ссылаются правила:
///   входы: `socks-in`, `http-in`, `tun-in`;
///   выходы: `proxy` (сервер), `direct` (напрямую), `block`, `dns-out`;
///   DNS: `dns-remote` (через VPN), `dns-direct` (мимо VPN).
abstract final class XrayConfigBuilder {
  static const proxyTag = 'proxy';
  static const directTag = 'direct';
  static const blockTag = 'block';
  static const dnsOutTag = 'dns-out';
  static const dnsRemoteTag = 'dns-remote';
  static const dnsDirectTag = 'dns-direct';

  /// Российские домены для пресета «обход РФ»: список из geosite + зоны.
  static const ruDomains = [
    'geosite:category-ru',
    'domain:ru',
    'domain:su',
    'domain:xn--p1ai', // .рф
  ];

  static String buildJson(ServerNode node, XrayConfigOptions options) =>
      '${Json.pretty(build(node, options))}\n';

  static Map<String, Object?> build(
    ServerNode node,
    XrayConfigOptions options,
  ) {
    // Проверяем до добавления наших тегов, иначе оборванная ссылка в
    // старой базе могла случайно найти созданный приложением выход.
    if (node is XrayJsonNode) XrayProfilePolicy.validate(node.config);
    final config = switch (node) {
      final LinkNode n => _assemble(
        outbound: OutboundBuilder.build(
          n,
          resolveViaXrayDns: options.resolveServer,
          ipOrder: options.ipOrder,
          fragment: options.fragment,
          mux: options.mux,
          tuning: options.linkTuning,
        ),
        serverAddress: n.outbound.address,
        options: options,
      ),
      final XrayJsonNode n =>
        options.useSubscriptionRules
            ? _fromSubscriptionConfig(n, options)
            : _localProfile(n, options),
    };
    // В ссылке тоже бывает вложенный JSON (XHTTP, FinalMask). Проверка
    // готовой копии нужна и после обновления клиента со старой базой.
    XrayProfilePolicy.validate(config);
    return config;
  }

  static Map<String, Object?> _localProfile(
    XrayJsonNode node,
    XrayConfigOptions options,
  ) {
    final path = XrayProfilePolicy.localChain(
      node.config,
      node.mainOutbound,
      proxyTag,
    );
    return _assemble(
      outbound: _safeOutput(path.first),
      via: path.skip(1).map(_safeOutput).toList(),
      serverAddress: node.summary.address,
      options: options,
    );
  }

  static Map<String, Object?> _safeOutput(Map<String, Object?> out) {
    if (Json.string(out['protocol'])?.toLowerCase() != 'wireguard') return out;
    final settings = Json.map(out['settings']) ?? {};
    return {
      ...out,
      'settings': {
        for (final entry in settings.entries)
          if (entry.key.toLowerCase() != 'nokerneltun') entry.key: entry.value,
        // Только наша служба владеет системным TUN. WireGuard нужен
        // программный стек даже при явном false в документе провайдера.
        'noKernelTun': true,
      },
    };
  }

  /// Замер не должен случайно уйти по правилу direct. В профиле
  /// автовыбора проверяем сам балансировщик, а не первый сервер JSON.
  static Map<String, Object?> buildProbe(
    ServerNode node,
    LocalProxyInbound inbound,
    int statsPort,
  ) {
    final routing = node is XrayJsonNode
        ? Json.map(node.config['routing'])
        : null;
    final balancers = Json.list(routing?['balancers']) ?? const [];
    final config = build(
      node,
      XrayConfigOptions(
        inbound: inbound,
        statsApiPort: statsPort,
        routing: RoutingPreset.global,
        useSubscriptionRules: balancers.isNotEmpty,
      ),
    );
    // Единственный клиент замера — GET через локальный HTTP с паролем.
    // SOCKS, распознавание трафика и подсчёт байтов здесь не нужны.
    // API оставляем для проверки готовности по двум портам в помощнике.
    if (inbound.auth == null || inbound.listen != '127.0.0.1') {
      throw const FormatException('private HTTP required');
    }
    final http = Json.list(config['inbounds'])!
        .map(Json.map)
        .nonNulls
        .singleWhere((i) => i['protocol'] == 'http');
    config['inbounds'] = [Map<String, Object?>.of(http)..remove('sniffing')];
    config.remove('policy');
    if (balancers.isEmpty) return config;
    final rules = Json.list(routing?['rules']) ?? const [];
    final tags = rules
        .map((r) => Json.string(Json.map(r)?['balancerTag']))
        .nonNulls
        .toSet();
    final choices = balancers
        .map(Json.map)
        .nonNulls
        .where((b) => tags.isEmpty || tags.contains(b['tag']))
        .toList();
    if (choices.length != 1) throw const FormatException('ambiguous balancer');
    final b = choices.single;
    final tag = Json.string(b['tag']);
    final fallback = Json.string(b['fallbackTag']);
    final selectors = XrayProfilePolicy.stringList(b['selector']);
    final outs = Json.list(config['outbounds'])!.map(Json.map).nonNulls;
    var hasMember = false;
    for (final out in outs) {
      final name = out['tag'];
      if (name is! String) continue;
      final member = selectors.any(name.startsWith);
      if (member) hasMember = true;
      if ((member || name == fallback) &&
          !XrayJsonNodes.proxyProtocols.contains(out['protocol'])) {
        throw const FormatException('non-proxy probe target');
      }
    }
    if (fallback != null && !outs.any((o) => o['tag'] == fallback)) {
      throw const FormatException('unknown probe fallback');
    }
    if (tag == null || !hasMember || selectors.any((s) => s.isEmpty)) {
      throw const FormatException('invalid probe route');
    }
    final route = Json.map(config['routing'])!;
    config['routing'] = {
      ...route,
      'rules': [
        {
          'inboundTag': [http['tag']],
          'balancerTag': tag,
        },
        ...?Json.list(route['rules']),
      ],
    };
    return config;
  }

  // Только для стандартной пары приложения в TUN. Сохраняем порядок
  // запросов и полный срок ожидания у последнего DNS.
  static List<Object> _remoteDns(
    XrayConfigOptions options, {
    required bool tagged,
  }) {
    final remote = options.dns.remote;
    const defaults = DnsOptions();
    final fastFallback =
        options.inbound is TunInbound &&
        remote.length == defaults.remote.length &&
        remote.first == defaults.remote.first &&
        remote.last == defaults.remote.last;
    return [
      for (final (i, address) in remote.indexed)
        if (tagged || (fastFallback && i == 0))
          {
            'address': address,
            if (tagged) 'tag': dnsRemoteTag,
            if (fastFallback && i == 0) 'timeoutMs': 1800,
          }
        else
          address,
    ];
  }

  static Set<String> _directTags(Iterable<Map<String, Object?>> outbounds) => {
    for (final out in outbounds)
      if (const {
        'freedom',
        'direct',
      }.contains(Json.string(out['protocol'])?.toLowerCase()))
        if (out['tag'] case final String tag) tag,
  };

  // Xray применяет sockopt.domainStrategy до передачи запроса dialerProxy.
  // Добавив UseIP на внутреннем звене цепочки, мы раскрыли бы его имя
  // локальному DNS, даже когда его должен разрешить удалённый сервер.
  static bool _localEndpoint(Map<String, Object?> out, Set<String> directTags) {
    final stream = Json.map(out['streamSettings']);
    final dialer = Json.string(Json.map(stream?['sockopt'])?['dialerProxy']);
    return dialer == null || dialer.isEmpty || directTags.contains(dialer);
  }

  static Map<String, Object?> _resolveEndpoint(
    Map<String, Object?> out,
    XrayConfigOptions options,
  ) {
    final stream = Json.map(out['streamSettings']) ?? {};
    final socket = Json.map(stream['sockopt']);
    if (socket?['domainStrategy'] != null) return out;
    return {
      ...out,
      'streamSettings': {
        ...stream,
        'sockopt': {...?socket, 'domainStrategy': options.ipOrder.strategy},
      },
    };
  }

  static Map<String, Object?> _assemble({
    required Map<String, Object?> outbound,
    required String serverAddress,
    required XrayConfigOptions options,
    List<Map<String, Object?>> via = const [],
  }) {
    final tun = options.inbound is TunInbound;
    final bypassRu = options.routing == RoutingPreset.bypassLanRu;
    final directTags = _directTags(via);
    final serverIsDomain =
        _isDomain(serverAddress) && _localEndpoint(outbound, directTags);
    final resolve = options.resolveServer;
    final primary = resolve && serverIsDomain
        ? _resolveEndpoint(outbound, options)
        : outbound;
    final viaDomains = <String>{};
    final hops = <Map<String, Object?>>[];
    for (final hop in via) {
      final address = XrayJsonNodes.summarize(hop)?.address;
      if (resolve &&
          address != null &&
          _isDomain(address) &&
          _localEndpoint(hop, directTags)) {
        viaDomains.add(address);
        hops.add(_resolveEndpoint(hop, options));
      } else {
        hops.add(hop);
      }
    }

    // Домены, которые резолвим ПРЯМЫМ DNS (мимо VPN): российские сайты
    // (пресет «обход РФ») и — в режиме TUN — адрес самого сервера (иначе
    // петля: чтобы попасть в VPN, нужно узнать адрес сервера через VPN).
    final endpoints = {
      for (final s in options.selectors)
        if (s.group.action == SelectorAction.server)
          s.group.target!: s.node ?? (throw const FormatException()),
    };
    String destination(SiteSelector group) => switch (group.action) {
      SelectorAction.primary => proxyTag,
      SelectorAction.direct => directTag,
      SelectorAction.block => blockTag,
      SelectorAction.server => 'site-${group.target}',
    };
    final serverDomains = {
      if (resolve && serverIsDomain) 'full:$serverAddress',
      if (resolve)
        for (final address in {
          for (final n in endpoints.values) n.outbound.address,
          ...viaDomains,
        })
          if (_isDomain(address)) 'full:$address',
    }.toList();
    final directDomains = [
      if (bypassRu) ...ruDomains,
      if (!options.dns.systemForEndpoints) ...serverDomains,
    ];
    final dnsServers = <Object?>[
      if (options.dns.systemForEndpoints && serverDomains.isNotEmpty)
        {
          'address': 'localhost',
          'domains': serverDomains,
          'skipFallback': true,
        },
      ..._remoteDns(options, tagged: true),
      if (directDomains.isNotEmpty)
        {
          'address': options.dns.direct,
          'domains': directDomains,
          'skipFallback': true,
          'tag': dnsDirectTag,
        },
    ];

    // IPIfNonMatch повторяет проход с IP только при отсутствии совпадения.
    // Безусловный network в конце прерывал этот проход ещё до запроса DNS.
    final resolveAfterMiss =
        options.resolveRoutes.xrayName(options.routing) == 'IPIfNonMatch';
    final directFirst = resolveAfterMiss && options.defaultDirect;
    final local = switch (options.lan) {
      LanPolicy.direct => directTag,
      LanPolicy.proxy => proxyTag,
      LanPolicy.auto =>
        options.routing == RoutingPreset.global ? null : directTag,
    };
    final rules = <Object?>[
      // Любые DNS-запросы программ (UDP/53) — во встроенный DNS ядра:
      // там они уйдут через VPN или по правилам выше. Защита от утечек.
      {
        'inboundTag': _inboundTags(options.inbound),
        'port': '53',
        'network': 'udp',
        'outboundTag': dnsOutTag,
      },
      {
        'inboundTag': [dnsRemoteTag],
        'outboundTag': proxyTag,
      },
      if (directDomains.isNotEmpty)
        {
          'inboundTag': [dnsDirectTag],
          'outboundTag': directTag,
        },
      if (options.blockUdp) _denyUdp(_inboundTags(options.inbound), blockTag),
      if (options.blockAds)
        {
          'domain': ['geosite:category-ads-all'],
          'outboundTag': blockTag,
        },
      if (tun && options.directProcesses.isNotEmpty)
        {
          'inboundTag': ['tun-in'],
          'process': options.directProcesses,
          'outboundTag': directTag,
        },
      // Отдельные правила для доменов и IP. В одном правиле Xray
      // объединяет разные поля условием «и».
      for (final s in options.selectors) ...[
        if (s.group.domains.isNotEmpty)
          {'domain': s.group.domains, 'outboundTag': destination(s.group)},
        if (s.group.ips.isNotEmpty)
          {'ip': s.group.ips, 'outboundTag': destination(s.group)},
      ],
      if (local != null) ...[
        {
          'ip': ['geoip:private'],
          'outboundTag': local,
        },
        {
          'domain': ['geosite:private'],
          'outboundTag': local,
        },
      ],
      if (bypassRu) ...[
        {'domain': ruDomains, 'outboundTag': directTag},
        {
          'ip': ['geoip:ru'],
          'outboundTag': directTag,
        },
      ],
      if (!resolveAfterMiss)
        {
          'network': 'tcp,udp',
          'outboundTag': options.defaultDirect ? directTag : proxyTag,
        },
    ];

    return {
      'log': _log(options),
      'dns': {
        'servers': dnsServers,
        'queryStrategy': options.dns.queryStrategy.xrayName,
      },
      'inbounds': _inbounds(
        options.inbound,
        detectDomains: options.detectDomains,
        routeOnly: options.routeOnly,
      ),
      'outbounds': [
        if (directFirst) {'tag': directTag, 'protocol': 'freedom'},
        primary,
        ...hops,
        for (final e in endpoints.entries)
          OutboundBuilder.build(
            e.value,
            tag: 'site-${e.key}',
            resolveViaXrayDns: resolve,
            ipOrder: options.ipOrder,
          ),
        if (!directFirst) {'tag': directTag, 'protocol': 'freedom'},
        {'tag': blockTag, 'protocol': 'blackhole'},
        {'tag': dnsOutTag, 'protocol': 'dns'},
      ],
      'routing': {
        // Для обхода по IP-спискам ядру нужно узнать IP домена (IPIfNonMatch);
        // в режиме «всё через VPN» это лишняя работа — AsIs.
        'domainStrategy': options.resolveRoutes.xrayName(options.routing),
        'rules': rules,
      },
      ..._stats(options),
    };
  }

  /// Режим «правила подписки» для XRAY_JSON: берём outbounds/routing/dns/…
  /// провайдера, но входы, журнал и статистику ставим свои — чужие входы
  /// могли бы открыть порт без пароля или на всю сеть.
  static Map<String, Object?> _fromSubscriptionConfig(
    XrayJsonNode node,
    XrayConfigOptions options,
  ) {
    final config = <String, Object?>{
      for (final entry in node.config.entries)
        if (XrayProfilePolicy.providerFields.contains(entry.key))
          (entry.key == 'fakeDns' ? 'fakedns' : entry.key): entry.value,
    };
    config['outbounds'] = [
      for (final raw in Json.list(config['outbounds']) ?? const [])
        _safeOutput(Json.map(raw) ?? (throw const FormatException())),
    ];
    // Правила провайдера ссылаются на ЕГО теги входов (`socks`, `http`):
    // дадим нашим входам те же теги, чтобы правила продолжали работать.
    final theirTags = <String, String>{};
    final inputs = <(String, String)>[];
    final declared = Json.list(node.config['inbounds']) ?? const [];
    final routing = Json.map(config['routing']);
    final dns = Json.map(config['dns']);
    final internal = {
      dns?['tag'],
      for (final server in Json.list(dns?['servers']) ?? const [])
        Json.map(server)?['tag'],
      for (final out in Json.list(config['outbounds']) ?? const [])
        if (Json.string(Json.map(out)?['protocol'])?.toLowerCase() ==
            'loopback')
          Json.map(Json.map(out)?['settings'])?['inboundTag'],
    };
    for (final inbound in declared) {
      final m = Json.map(inbound);
      final protocol = Json.string(m?['protocol'])?.toLowerCase();
      final tag = Json.string(m?['tag']);
      if (protocol != null && tag != null) {
        theirTags[protocol] ??= tag;
        inputs.add((protocol, tag));
      }
    }
    // У некоторых шаблонов остаются правила для стандартных портов клиента,
    // хотя самих слушателей в документе нет. Не угадываем неизвестные имена
    // и не превращаем источники встроенного DNS в пользовательский трафик.
    if (declared.isEmpty) {
      final references = {
        for (final rule in Json.list(routing?['rules']) ?? const [])
          if (Json.map(rule)?['inboundTag'] case final value?)
            ...XrayProfilePolicy.stringList(value),
      };
      for (final tag in references) {
        if (internal.contains(tag)) continue;
        final protocol = switch (tag) {
          'socks' || 'socks-in' => 'socks',
          'http' || 'http-in' => 'http',
          'mixed' || 'mixed-in' => 'mixed',
          'tun' || 'tun-in' => 'tun',
          _ => null,
        };
        if (protocol == null) continue;
        theirTags[protocol] ??= tag;
        inputs.add((protocol, tag));
      }
    }
    // Если в шаблоне есть только SOCKS, браузер Windows всё равно приходит
    // на наш HTTP-вход. На него распространяются правила того же профиля.
    const sockets = {'socks', 'http', 'mixed'};
    final aliases = <String, Set<String>>{};
    final tun = options.inbound is TunInbound;
    final httpTag = tun ? 'http-in' : theirTags['http'] ?? 'http-in';
    // В шаблоне допустимы несколько входов одного протокола. Правила,
    // ссылающиеся на второй SOCKS, тоже должны достигать нового входа.
    for (final (protocol, tag) in inputs) {
      if (!sockets.contains(protocol) && protocol != 'tun') continue;
      if (internal.contains(tag)) {
        throw const FormatException('ambiguous input');
      }
      final mixed = protocol == 'mixed' || protocol == 'tun';
      aliases[tag] = {
        if (tun) 'tun-in',
        if (!tun &&
            (options.inbound as LocalProxyInbound).socksPort != 0 &&
            (mixed || protocol == 'socks' || !theirTags.containsKey('socks')))
          theirTags['socks'] ?? 'socks-in',
        if (!tun &&
            (options.inbound as LocalProxyInbound).httpPort != null &&
            (mixed || protocol == 'http' || !theirTags.containsKey('http')))
          httpTag,
      };
    }
    if (Json.list(routing?['rules']) case final rules?
        when tun || aliases.isNotEmpty) {
      config['routing'] = {
        ...?routing,
        'rules': [for (final raw in rules) _adaptInboundTags(raw, aliases)],
      };
    }
    if (!options.dns.useProfile) {
      // Замена DNS не меняет порядок правил и выбор выходов провайдера.
      config['dns'] = {
        'queryStrategy': options.dns.queryStrategy.xrayName,
        'servers': _remoteDns(options, tagged: false),
        if (Json.map(config['dns'])?['tag'] case final String tag) 'tag': tag,
      };
    }
    if (options.resolveServer) {
      _adaptProviderTun(config, theirTags, options);
    }
    final actualInputs = _inbounds(
      options.inbound,
      tagsByProtocol: tun ? const {} : theirTags,
    );
    if (actualInputs.any((raw) => internal.contains(Json.map(raw)?['tag']))) {
      throw const FormatException('ambiguous input');
    }
    if (options.blockUdp) {
      final outs = Json.list(config['outbounds']) ?? const [];
      final route = Json.map(config['routing']);
      final used = {
        for (final out in outs) Json.map(out)?['tag'],
        for (final b in Json.list(route?['balancers']) ?? const [])
          Json.map(b)?['tag'],
        for (final rule in Json.list(route?['rules']) ?? const [])
          Json.map(rule)?['outboundTag'],
      };
      final tag = XrayProfilePolicy.internalOutputTag(
        config,
        'pvpnass-deny-udp',
        used,
      );
      final tags = [
        for (final entry in actualInputs) Json.map(entry)!['tag']! as String,
      ];
      config['outbounds'] = [
        ...outs,
        {'protocol': 'blackhole', 'tag': tag},
      ];
      config['routing'] = {
        ...?route,
        'rules': [_denyUdp(tags, tag), ...?Json.list(route?['rules'])],
      };
    }
    return {
      'log': _log(options),
      ...config,
      'inbounds': actualInputs,
      ..._stats(options),
    };
  }

  // Блокируется пользовательский трафик на входах клиента. DNS на 53-м
  // порту, балансировщики, служебные запросы и транспорт самого VPN
  // продолжают идти по своим правилам даже в профиле с отдельными тегами.
  static Map<String, Object?> _denyUdp(List<String> tags, String exit) => {
    'inboundTag': tags,
    'network': 'udp',
    'port': '1-52,54-65535',
    'outboundTag': exit,
  };

  static Object? _adaptInboundTags(
    Object? raw,
    Map<String, Set<String>> aliases,
  ) {
    final rule = Json.map(raw);
    if (rule == null) return raw;
    final value = rule['inboundTag'];
    // Как в Xray StringList, запятая разделяет только строку целиком.
    // Пробелы и запятые внутри элементов массива остаются частью тега.
    // Один формат нужен и при проверке маршрута встроенного DNS на Android.
    final tags = value is String ? value.split(',') : Json.list(value);
    if (tags == null) return raw;
    final mapped = <Object?>{};
    for (final tag in tags) {
      final replacements = aliases[tag];
      // Пустой список снял бы ограничение на вход для всего правила.
      if (replacements == null || replacements.isEmpty) {
        mapped.add(tag);
      } else {
        mapped.addAll(replacements);
      }
    }
    return {...rule, 'inboundTag': mapped.toList()};
  }

  static void _adaptProviderTun(
    Map<String, Object?> config,
    Map<String, String> inboundTags,
    XrayConfigOptions options,
  ) {
    final outs = [...?Json.list(config['outbounds'])];
    final dns = Json.map(config['dns']) ?? {};
    final servers =
        Json.list(dns['servers']) ??
        (dns.isEmpty ? _remoteDns(options, tagged: false) : options.dns.remote);
    final route = Json.map(config['routing']) ?? {};
    final used = {
      ...inboundTags.values,
      dns['tag'],
      for (final item in [...outs, ...servers]) Json.map(item)?['tag'],
      for (final rule in Json.list(route['rules']) ?? const [])
        if (Json.map(rule)?['inboundTag'] case final value?)
          ...XrayProfilePolicy.stringList(value),
      for (final pool in Json.list(route['balancers']) ?? const [])
        Json.map(pool)?['tag'],
    };
    String availableTag(String purpose) {
      var tag = 'pvpnass-$purpose';
      var suffix = 0;
      while (!used.add(tag)) {
        tag = 'pvpnass-$purpose-${++suffix}';
      }
      return tag;
    }

    String addExit(String protocol) {
      final tag = XrayProfilePolicy.internalOutputTag(
        config,
        'pvpnass-$protocol',
        used,
      );
      outs.add({'tag': tag, 'protocol': protocol});
      return tag;
    }

    // Домен самого узла нужно разрешить до первого запроса через туннель.
    final endpoints = <String>{};
    final directTags = _directTags(outs.map(Json.map).nonNulls);
    for (var i = 0; i < outs.length; i++) {
      final out = Json.map(outs[i]);
      if (out == null || !_localEndpoint(out, directTags)) continue;
      final address = XrayJsonNodes.summarize(out)?.address;
      if (address == null || !_isDomain(address)) continue;
      endpoints.add('full:$address');
      outs[i] = _resolveEndpoint(out, options);
    }
    final bootstrapTag = availableTag('bootstrap');
    final direct = endpoints.isNotEmpty || options.directProcesses.isNotEmpty
        ? addExit('freedom')
        : null;
    config['routing'] = {
      ...route,
      'rules': [
        // Windows посылает запросы адаптера на этот виртуальный адрес.
        // Остальные DNS-назначения обрабатывает исходная политика панели.
        if (options.inbound is TunInbound)
          {
            'inboundTag': ['tun-in'],
            'ip': ['172.19.0.2/32'],
            'port': '53',
            'outboundTag': addExit('dns'),
          },
        if (endpoints.isNotEmpty)
          {
            'inboundTag': [bootstrapTag],
            'outboundTag': direct,
          },
        if (options.inbound is TunInbound && options.directProcesses.isNotEmpty)
          {
            'inboundTag': ['tun-in'],
            'process': options.directProcesses,
            'outboundTag': direct,
          },
        ...?Json.list(route['rules']),
      ],
    };
    config['outbounds'] = outs;
    config['dns'] = {
      ...dns,
      'servers': [
        if (endpoints.isNotEmpty)
          {
            'address': options.dns.systemForEndpoints
                ? 'localhost'
                : options.dns.direct,
            'domains': endpoints.toList(),
            'skipFallback': true,
            'tag': bootstrapTag,
          },
        ...servers,
      ],
    };
  }

  static Map<String, Object?> _log(XrayConfigOptions options) => {
    'loglevel': options.logLevel.name,
    // Журнал соединений выключен: в нём были бы все посещённые адреса.
    'access': 'none',
    // Маскировать IP в журнале ядра (половина адреса) — приватность (§6.7).
    'maskAddress': 'half',
  };

  static Map<String, Object?> _stats(XrayConfigOptions options) {
    final port = options.statsApiPort;
    if (port == null) return const {};
    return {
      'stats': <String, Object?>{},
      'api': {
        'tag': 'api',
        'listen': '127.0.0.1:$port',
        'services': ['StatsService'],
      },
      'policy': {
        if (options.idleTimeout case final int seconds)
          'levels': {
            '0': {'connIdle': seconds},
          },
        'system': {'statsOutboundUplink': true, 'statsOutboundDownlink': true},
      },
    };
  }

  static List<String> _inboundTags(InboundMode mode) => switch (mode) {
    LocalProxyInbound(:final socksPort, :final httpPort) => [
      if (socksPort != 0) 'socks-in',
      if (httpPort != null) 'http-in',
    ],
    TunInbound() => ['tun-in'],
  };

  static Map<String, Object?> _sniffing(bool routeOnly) => {
    'enabled': true,
    'destOverride': ['http', 'tls', 'quic'],
    // Узнанный домен — только для правил маршрутизации; соединение идёт
    // на исходный IP (иначе ломаются некоторые сайты и игры).
    'routeOnly': routeOnly,
  };

  static List<Map<String, Object?>> loopbackInputs(
    LocalProxyInbound mode, {
    required bool detectDomains,
    bool routeOnly = true,
  }) => _inbounds(
    mode,
    detectDomains: detectDomains,
    routeOnly: routeOnly,
  ).cast<Map<String, Object?>>();

  static List<Object?> _inbounds(
    InboundMode mode, {
    bool detectDomains = true,
    bool routeOnly = true,
    Map<String, String> tagsByProtocol = const {},
  }) => switch (mode) {
    final LocalProxyInbound m => [
      if (m.socksPort == 0 && m.httpPort == null)
        throw const FormatException('empty inbounds'),
      if (m.socksPort != 0)
        {
          'tag': tagsByProtocol['socks'] ?? 'socks-in',
          'listen': m.listen,
          'port': m.socksPort,
          'protocol': 'socks',
          'settings': {
            'auth': m.auth == null ? 'noauth' : 'password',
            if (m.auth != null)
              'accounts': [
                {'user': m.auth!.user, 'pass': m.auth!.password},
              ],
            'udp': true,
          },
          if (detectDomains) 'sniffing': _sniffing(routeOnly),
        },
      if (m.httpPort != null)
        {
          'tag': tagsByProtocol['http'] ?? 'http-in',
          'listen': m.listen,
          'port': m.httpPort,
          'protocol': 'http',
          'settings': {
            if (m.httpAccount case final account?)
              'accounts': [
                {'user': account.user, 'pass': account.password},
              ],
          },
          if (detectDomains) 'sniffing': _sniffing(routeOnly),
        },
    ],
    final TunInbound t => [
      {
        'tag': tagsByProtocol['tun'] ?? 'tun-in',
        'protocol': 'tun',
        'settings': {
          'name': t.name,
          'desc': 'PVPNASS', // i18n-ignore: имя адаптера в системе, бренд
          'mtu': t.mtu,
          'gateway': ['172.19.0.1/30', if (t.ipv6) 'fdfe:dcba:9876::1/126'],
          'dns': ['172.19.0.2'],
          // Ядро само ставит маршруты «весь трафик → TUN»…
          'autoSystemRoutingTable': ['0.0.0.0/0', if (t.ipv6) '::/0'],
          // …привязывает исходящие к физическому адаптеру (без петли)…
          'autoOutboundsInterface': 'auto',
          // …и через WFP закрывает DNS мимо туннеля (Windows).
          'autoSystemWfpBlockLeak': ['dns', 'misconfigtun'],
        },
        if (detectDomains) 'sniffing': _sniffing(routeOnly),
      },
    ],
  };

  static bool _isDomain(String address) =>
      !RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(address) &&
      !address.contains(':');
}
