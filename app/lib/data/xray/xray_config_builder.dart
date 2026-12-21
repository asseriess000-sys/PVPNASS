import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/subscription/xray_json_node.dart';
import 'package:pvpnass/data/xray/outbound_builder.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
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
  ) => switch (node) {
    final LinkNode n => _assemble(
      outbound: OutboundBuilder.build(
        n,
        resolveViaXrayDns: options.inbound is TunInbound,
        fragment: options.fragment,
        mux: options.mux,
      ),
      serverAddress: n.outbound.address,
      options: options,
    ),
    final XrayJsonNode n =>
      options.useSubscriptionRules
          ? _fromSubscriptionConfig(n, options)
          : _assemble(
              // Только сервер из чужого конфига, всё остальное — наше.
              outbound: {...n.mainOutbound, 'tag': proxyTag},
              serverAddress: n.summary.address,
              options: options,
            ),
  };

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
    final selectors =
        Json.list(b['selector'])?.whereType<String>().toList() ?? [];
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

  static Map<String, Object?> _assemble({
    required Map<String, Object?> outbound,
    required String serverAddress,
    required XrayConfigOptions options,
  }) {
    final tun = options.inbound is TunInbound;
    final bypassRu = options.routing == RoutingPreset.bypassLanRu;
    final serverIsDomain = _isDomain(serverAddress);
    var primary = outbound;
    if (tun && serverIsDomain) {
      final stream = Json.map(outbound['streamSettings']) ?? {};
      primary = {
        ...outbound,
        'streamSettings': {
          ...stream,
          'sockopt': {
            ...?Json.map(stream['sockopt']),
            'domainStrategy': 'UseIP',
          },
        },
      };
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
    final serverDomains = [
      if (tun && serverIsDomain) 'full:$serverAddress',
      if (tun)
        for (final address
            in endpoints.values.map((n) => n.outbound.address).toSet())
          if (address != serverAddress && _isDomain(address)) 'full:$address',
    ];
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
      if (options.routing != RoutingPreset.global) ...[
        {
          'ip': ['geoip:private'],
          'outboundTag': directTag,
        },
        {
          'domain': ['geosite:private'],
          'outboundTag': directTag,
        },
      ],
      if (bypassRu) ...[
        {'domain': ruDomains, 'outboundTag': directTag},
        {
          'ip': ['geoip:ru'],
          'outboundTag': directTag,
        },
      ],
      // Всё остальное — через сервер (явно, хотя ядро и так берёт первый выход).
      {'network': 'tcp,udp', 'outboundTag': proxyTag},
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
      ),
      'outbounds': [
        primary,
        for (final e in endpoints.entries)
          OutboundBuilder.build(
            e.value,
            tag: 'site-${e.key}',
            resolveViaXrayDns: tun,
          ),
        {'tag': directTag, 'protocol': 'freedom'},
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
    final config = Map<String, Object?>.of(node.config)
      ..remove('remarks')
      ..remove('meta')
      ..remove('inbounds')
      ..remove('log')
      ..remove('api')
      ..remove('stats')
      ..remove('policy');
    // Правила провайдера ссылаются на ЕГО теги входов (`socks`, `http`):
    // дадим нашим входам те же теги, чтобы правила продолжали работать.
    final theirTags = <String, String>{};
    final inputs = <(String, String)>[];
    for (final inbound in Json.list(node.config['inbounds']) ?? const []) {
      final m = Json.map(inbound);
      final protocol = Json.string(m?['protocol']);
      final tag = Json.string(m?['tag']);
      if (protocol != null && tag != null) {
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
      final mixed = protocol == 'mixed' || protocol == 'tun';
      aliases[tag] = {
        if (tun) 'tun-in',
        if (!tun &&
            (mixed || protocol == 'socks' || !theirTags.containsKey('socks')))
          theirTags['socks'] ?? 'socks-in',
        if (!tun &&
            (options.inbound as LocalProxyInbound).httpPort != null &&
            (mixed || protocol == 'http' || !theirTags.containsKey('http')))
          httpTag,
      };
    }
    final routing = Json.map(config['routing']);
    if (Json.list(routing?['rules']) case final rules?
        when tun || aliases.isNotEmpty) {
      config['routing'] = {
        ...?routing,
        'rules': [for (final raw in rules) _adaptInboundTags(raw, aliases)],
      };
    }
    if (options.inbound is TunInbound) {
      _adaptProviderTun(config, theirTags, options);
    }
    return {
      'log': _log(options),
      ...config,
      'inbounds': _inbounds(
        options.inbound,
        tagsByProtocol: options.inbound is TunInbound ? const {} : theirTags,
      ),
      ..._stats(options),
    };
  }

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
    final used = {
      ...inboundTags.values,
      dns['tag'],
      for (final item in [...outs, ...servers]) Json.map(item)?['tag'],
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
      final tag = availableTag(protocol);
      outs.add({'tag': tag, 'protocol': protocol});
      return tag;
    }

    // Домен самого узла нужно разрешить до первого запроса через туннель.
    final endpoints = <String>{};
    for (var i = 0; i < outs.length; i++) {
      final out = Json.map(outs[i]);
      if (out == null) continue;
      final address = XrayJsonNodes.summarize(out)?.address;
      if (address == null || !_isDomain(address)) continue;
      endpoints.add('full:$address');
      final stream = Json.map(out['streamSettings']) ?? {};
      if (Json.map(stream['sockopt'])?['domainStrategy'] != null) {
        continue;
      }
      outs[i] = {
        ...out,
        'streamSettings': {
          ...stream,
          'sockopt': {
            ...?Json.map(stream['sockopt']),
            'domainStrategy': 'UseIP',
          },
        },
      };
    }
    final bootstrapTag = availableTag('bootstrap');
    final direct = endpoints.isNotEmpty || options.directProcesses.isNotEmpty
        ? addExit('freedom')
        : null;
    final route = Json.map(config['routing']) ?? {};
    config['routing'] = {
      ...route,
      'rules': [
        // Windows посылает запросы адаптера на этот виртуальный адрес.
        // Остальные DNS-назначения обрабатывает исходная политика панели.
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
        if (options.directProcesses.isNotEmpty)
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
        'system': {'statsOutboundUplink': true, 'statsOutboundDownlink': true},
      },
    };
  }

  static List<String> _inboundTags(InboundMode mode) => switch (mode) {
    LocalProxyInbound(:final httpPort) => [
      'socks-in',
      if (httpPort != null) 'http-in',
    ],
    TunInbound() => ['tun-in'],
  };

  static const Map<String, Object?> _sniffing = {
    'enabled': true,
    'destOverride': ['http', 'tls', 'quic'],
    // Узнанный домен — только для правил маршрутизации; соединение идёт
    // на исходный IP (иначе ломаются некоторые сайты и игры).
    'routeOnly': true,
  };

  static List<Object?> _inbounds(
    InboundMode mode, {
    bool detectDomains = true,
    Map<String, String> tagsByProtocol = const {},
  }) => switch (mode) {
    final LocalProxyInbound m => [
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
        if (detectDomains) 'sniffing': _sniffing,
      },
      if (m.httpPort != null)
        {
          'tag': tagsByProtocol['http'] ?? 'http-in',
          'listen': m.listen,
          'port': m.httpPort,
          'protocol': 'http',
          'settings': {
            if (m.auth != null)
              'accounts': [
                {'user': m.auth!.user, 'pass': m.auth!.password},
              ],
          },
          if (detectDomains) 'sniffing': _sniffing,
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
        if (detectDomains) 'sniffing': _sniffing,
      },
    ],
  };

  static bool _isDomain(String address) =>
      !RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(address) &&
      !address.contains(':');
}
