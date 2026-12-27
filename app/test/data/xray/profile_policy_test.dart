import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/xray/xray_config_builder.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/config/xray_profile_policy.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

import 'config_builder_golden_test.dart' as fixtures;

Map<String, Object?> _fixture() => {
  'outbounds': <Object?>[
    <String, Object?>{
      'tag': 'vpn',
      'protocol': 'socks',
      'settings': {'address': 'node.example.com', 'port': 1080},
      'streamSettings': {
        'sockopt': {'dialerProxy': 'bridge'},
      },
    },
    {'tag': 'bridge', 'protocol': 'freedom'},
    {'tag': 'direct', 'protocol': 'freedom'},
    {'tag': 'blocked', 'protocol': 'blackhole'},
  ],
  'routing': <String, Object?>{
    'balancers': [
      {
        'tag': 'pool',
        'selector': ['vpn'],
        'fallbackTag': 'vpn',
      },
    ],
    'rules': [
      {
        'inboundTag': ['captured'],
        'balancerTag': 'pool',
      },
      {'network': 'tcp,udp', 'outboundTag': 'blocked'},
    ],
  },
  'observatory': {
    'subjectSelector': ['vpn'],
  },
};

Map<String, Object?> _route(Map<String, Object?> c) =>
    c['routing']! as Map<String, Object?>;
Map<String, Object?> _first(Map<String, Object?> c) =>
    (c['outbounds']! as List).first as Map<String, Object?>;

void main() {
  const peers = [
    {'endpoint': '[2001:db8::4]:51820'},
  ];
  test('a broken second server cannot replace a working chain', () {
    void add(Map<String, Object?> out) {
      final config = _fixture();
      (config['outbounds']! as List).add({'tag': 'second', ...out});
      XrayProfilePolicy.validate(config);
    }

    for (final broken in [
      {'protocol': 'socks'},
      {
        'protocol': 'trojan',
        'settings': {'address': 'test.invalid'},
      },
      {
        'protocol': 'http',
        'settings': {
          'servers': [
            {'address': 'test.invalid', 'port': '443'},
          ],
        },
      },
      {
        'protocol': 'shadowsocks',
        'settings': {
          'servers': [
            {'address': '', 'port': 443},
          ],
        },
      },
      {
        'protocol': 'vless',
        'settings': {
          'vnext': [
            {'address': 'test.invalid', 'port': 65536},
          ],
        },
      },
      {
        'protocol': 'vmess',
        'settings': {
          'vnext': [null],
        },
      },
      {
        'protocol': 'hysteria',
        'settings': {'address': 'test.invalid', 'port': 0},
      },
      {
        'protocol': 'wireguard',
        'settings': {
          'peers': [
            ...peers,
            {'endpoint': 'bad'},
          ],
        },
      },
    ]) {
      expect(() => add(broken), throwsFormatException);
    }
    add({
      'protocol': 'wireguard',
      'settings': {'peers': peers},
    });
    add({
      'protocol': 'http',
      'settings': {
        'servers': [
          {'address': 'demo.invalid', 'port': 65535},
        ],
      },
    });
  });
  test('URI extras cannot refer to local outbounds or run scripts', () {
    XrayProfilePolicy.validateLinkOptions(
      xhttp: {'sessionIDTable': 'hex', 'sessionIDLength': '10-20'},
      finalmask: {
        'udp': [
          {
            'type': 'salamander',
            'settings': {'password': 'fixture'},
          },
        ],
      },
    );
    for (final opts in [
      {'script': 'file.lua'},
      {
        'downloadSettings': {
          'sockopt': {'dialerProxy': 'direct'},
        },
      },
      {
        'downloadSettings': {
          'xhttpSettings': {'sessionIDTable': 'hex', 'sessionIDLength': 900},
        },
      },
      {
        'tcp': [
          {
            'type': 'noise',
            'settings': {'script': 'outside'},
          },
        ],
      },
    ]) {
      expect(
        () => XrayProfilePolicy.validateLinkOptions(xhttp: opts),
        throwsFormatException,
      );
      expect(
        () => XrayProfilePolicy.validateLinkOptions(finalmask: opts),
        throwsFormatException,
      );
    }
  });
  test(
    'AmneziaWG options are not passed silently to a plain WireGuard peer',
    () {
      for (final key in [
        'Jc',
        'jMin',
        'JMAX',
        'S1',
        's4',
        'h1',
        'H4',
        'i1',
        'I5',
      ]) {
        final config = {
          'outbounds': [
            {
              'tag': 'wg',
              'protocol': 'wireguard',
              'settings': {key: 1, 'peers': peers},
            },
          ],
        };
        expect(() => XrayProfilePolicy.validate(config), throwsFormatException);
      }
    },
  );
  test('outbound relationships survive validation without source edits', () {
    final original = _fixture();
    final bytes = jsonEncode(original);
    XrayProfilePolicy.validate(original);
    expect(jsonEncode(original), bytes);
    XrayProfilePolicy.validate({
      ...original,
      'routing': {
        ..._route(original),
        'balancers': [
          {'tag': 'pool', 'selector': 'vpn,backup'},
        ],
      },
    });
  });
  test('health-aware pools require an observer at core initialization', () {
    for (final type in ['leastPing', 'leastLoad', 'random', 'roundRobin']) {
      final config = _fixture()..remove('observatory');
      _route(config)['balancers'] = [
        {
          'tag': 'pool',
          'selector': ['vpn'],
          if (!type.startsWith('least')) 'fallbackTag': 'vpn',
          'strategy': {'type': type},
        },
      ];
      expect(() => XrayProfilePolicy.validate(config), throwsFormatException);
      config['burstObservatory'] = {
        'subjectSelector': ['vpn'],
      };
      XrayProfilePolicy.validate(config);
    }
  });
  test(
    'opaque credentials do not trigger parsing of environment variables',
    () {
      final config = _fixture();
      _first(config)['settings'] = {
        'servers': [
          {
            'address': 'demo.invalid',
            'port': 1080,
            'users': [
              {'user': 'sample', 'pass': 'env:literal'},
            ],
          },
        ],
      };
      XrayProfilePolicy.validate(config);
    },
  );
  test(
    'case aliases cannot hide routing or dependency keys from adaptation',
    () {
      for (final change in <void Function(Map<String, Object?>)>[
        (c) => _route(c)['Rules'] = _route(c).remove('rules'),
        (c) => _route(c)['Balancers'] = _route(c).remove('balancers'),
        (c) => _route(c)['rules'] = [
          {
            'InboundTag': ['captured'],
            'outboundTag': 'vpn',
          },
        ],
        (c) => _route(c)['rules'] = [
          {'network': 'tcp', 'outboundTag': 'vpn', 'BalancerTag': 'pool'},
        ],
        (c) => _first(c)['ProxySettings'] = {'tag': 'bridge'},
        (c) => _first(c)['streamSettings'] = {'Security': 'tls'},
        (c) => _first(c)['streamSettings'] = {
          'sockopt': {'DialerProxy': 'bridge'},
        },
        (c) => c['observatory'] = {
          'SubjectSelector': ['missing'],
        },
      ]) {
        final config = _fixture();
        change(config);
        expect(() => XrayProfilePolicy.validate(config), throwsFormatException);
      }
    },
  );
  test('broken connections fail before a subscription can replace rows', () {
    for (final change in <void Function(Map<String, Object?>)>[
      (c) => c['outbounds'] = [],
      (c) => c['outbounds'] = [null],
      (c) => c['outbounds'] = [...c['outbounds']! as List, _first(c)],
      (c) => c['routing'] = 'not a map',
      (c) => _route(c)['rules'] = 'not a list',
      (c) => _route(c)['rules'] = [null],
      (c) => _route(c)['rules'] = [
        {'network': 'tcp', 'outboundTag': 'missing'},
      ],
      (c) => _route(c)['rules'] = [
        {'network': 'tcp', 'balancerTag': 'missing'},
      ],
      (c) => _route(c)['rules'] = [
        {'network': 'tcp', 'balancerTag': 'pool', 'outboundTag': 'direct'},
      ],
      (c) => _route(c)['rules'] = [
        {'network': 'tcp'},
      ],
      (c) => _route(c)['rules'] = [
        {
          'inboundTag': [true],
          'outboundTag': 'vpn',
        },
      ],
      (c) => _route(c)['balancers'] = [
        {
          'tag': 'pool',
          'selector': ['unknown'],
        },
      ],
      (c) => _route(c)['balancers'] = [
        {
          'tag': 'pool',
          'selector': ['vpn'],
          'fallbackTag': 'nothing',
        },
      ],
      (c) => _route(c)['balancers'] = [
        {
          'tag': 'pool',
          'selector': ['vpn'],
        },
        {
          'tag': 'pool',
          'selector': ['direct'],
        },
      ],
      (c) => c['observatory'] = {
        'subjectSelector': ['missing'],
      },
      (c) => _first(c)['streamSettings'] = {
        'sockopt': {'dialerProxy': 'unknown'},
      },
      (c) => _first(c)['streamSettings'] = {
        'sockopt': {'dialerProxy': 'vpn'},
      },
      (c) => _first(c)['proxySettings'] = {'tag': 'missing'},
      (c) => _first(c)['streamSettings'] = {'network': 'h2'},
      (c) => _first(c)['protocol'] = 'unsupported',
      (c) => (c['outbounds']! as List)[1] = {
        'tag': 'bridge',
        'protocol': 'freedom',
        'streamSettings': {
          'sockopt': {'dialerProxy': 'vpn'},
        },
      },
    ]) {
      final config = _fixture();
      change(config);
      expect(() => XrayProfilePolicy.validate(config), throwsFormatException);
    }
  });
  test(
    'no scripts, arbitrary files, trace sinks or sockets from a profile',
    () {
      for (final change in <void Function(Map<String, Object?>)>[
        (c) => _route(c)['Script'] = 'rule.lua',
        (c) => _route(c)['rules'] = [
          {
            'network': 'tcp',
            'outboundTag': 'direct',
            'webhook': {'url': 'https://example.invalid'},
          },
        ],
        (c) => _route(c)['rules'] = [
          {
            'domain': 'domain:example.invalid,ext:other.dat:all',
            'outboundTag': 'direct',
          },
        ],
        (c) => c['dns'] = {'script': 'dns.lua'},
        (c) => c['dns'] = {
          'hosts': {'pass': 'env:ADDRESS'},
        },
        (c) => c['dns'] = {
          'hosts': {'!ext-site:other.dat:en': '192.0.2.1'},
        },
        (c) => _route(c)['rules'] = [
          {
            'ip': 'geoip:private,!!ext-ip:other.dat:all',
            'outboundTag': 'direct',
          },
        ],
        (c) => c['dns'] = {'useSystemHosts': true},
        (c) => _first(c)['sendThrough'] = '192.0.2.7',
        (c) => _first(c)['streamSettings'] = {
          'hysteriaSettings': {
            'masquerade': {'type': 'file', 'dir': 'outside'},
          },
        },
        (c) => _first(c)['streamSettings'] = {
          'tlsSettings': {'masterKeyLog': 'out'},
        },
        (c) => _first(c)['streamSettings'] = {
          'tlsSettings': {'MaſterKeyLog': 'out'},
        },
        (c) => _first(c)['streamSettings'] = {
          'tlsSettings': {
            'certificates': [
              {'keyFile': 'private.pem'},
            ],
          },
        },
        (c) => _first(c)['streamSettings'] = {
          'sockopt': {
            'customSockopt': [<String, Object?>{}],
          },
        },
        (c) => _first(c)['streamSettings'] = {
          'sockopt': {'interface': 'eth0'},
        },
        (c) => _first(c)['streamSettings'] = {
          'sockopt': {'mark': 19},
        },
        (c) => _first(c)['streamSettings'] = {
          'xhttpSettings': {
            'downloadSettings': {
              'tlsSettings': {'allowInsecure': true},
            },
          },
        },
        (c) => _first(c)['settings'] = {'address': 'env:ADDRESS', 'port': 1080},
        (c) => _first(c)['settings'] = {'address': '/tmp/socket', 'port': 1080},
        (c) => _first(c)['settings'] = {
          'reverse': {'tag': 'tunnel'},
        },
        (c) => _first(c)['Protocol'] = 'freedom',
      ]) {
        final config = _fixture();
        change(config);
        expect(() => XrayProfilePolicy.validate(config), throwsFormatException);
      }
    },
  );
  const proxy = LocalProxyInbound(
    socksPort: 10808,
    httpPort: 10809,
    auth: LocalAuth('fixture', 'fixture-pass-phrase'),
  );
  test(
    'only the transport reached by this device gets direct bootstrap DNS',
    () {
      final source = fixtures.jsonNode() as XrayJsonNode;
      final primary = {
        ...source.mainOutbound,
        'streamSettings': {
          'sockopt': {'dialerProxy': 'entry'},
        },
      };
      final node = source.copyWith(
        mainOutbound: primary,
        config: {
          ...source.config,
          'outbounds': [
            primary,
            {
              'protocol': 'socks',
              'tag': 'entry',
              'settings': {'address': 'outer.invalid', 'port': 1080},
            },
            {'protocol': 'freedom', 'tag': 'direct'},
          ],
        },
      );
      for (final mode in ['on', 'off']) {
        final built = AndroidProfile.build(node, {'vpn.useProfileRules': mode});
        final outs = (built['outbounds']! as List).cast<Map<String, Object?>>();
        final initial = outs.first;
        final settings = (initial['streamSettings']! as Map)['sockopt']! as Map;
        expect(settings.containsKey('domainStrategy'), isFalse);
        final via = outs.singleWhere(
          (o) => o['tag'] == settings['dialerProxy'],
        );
        final socket = (via['streamSettings']! as Map)['sockopt']! as Map;
        expect(socket['domainStrategy'], 'UseIP');
        final servers = (built['dns']! as Map)['servers']! as List;
        final direct = servers.whereType<Map<Object?, Object?>>().where(
          (s) => s['skipFallback'] == true,
        );
        expect(direct.single['domains'], ['full:outer.invalid']);
      }
    },
  );
  test('templates without listeners retain common inbound references and private DNS', () {
    final source = fixtures.jsonNode() as XrayJsonNode;
    final config = {
      ...source.config,
      'dns': {
        'tag': 'http',
        'servers': ['192.0.2.53'],
      },
      'routing': {
        'rules': [
          {'inboundTag': 'socks,socks-in', 'outboundTag': 'proxy'},
          {
            'inboundTag': ['http'],
            'outboundTag': 'direct',
          },
          {
            'inboundTag': ['custom-internal'],
            'outboundTag': 'direct',
          },
        ],
      },
    }..remove('inbounds');
    final built = AndroidProfile.build(source.copyWith(config: config), {});
    final last = (_route(built)['rules']! as List).reversed
        .take(3)
        .toList()
        .reversed;
    expect(last.map((r) => (r as Map)['inboundTag']), [
      ['tun-in'],
      ['http'],
      ['custom-internal'],
    ]);
  });
  test('an internal DNS source cannot impersonate the TUN', () {
    final source = fixtures.jsonNode() as XrayJsonNode;
    final config = {
      ...source.config,
      'dns': {
        'tag': 'tun-in',
        'servers': ['192.0.2.53'],
      },
    };
    expect(
      () => AndroidProfile.build(source.copyWith(config: config), {}),
      throwsFormatException,
    );
  });
  test(
    'adding transport, DNS and UDP exits does not widen a provider pool',
    () {
      final source = fixtures.jsonNode() as XrayJsonNode;
      final config = {
        ...source.config,
        'observatory': {
          'subjectSelector': ['p', 'a'],
        },
        'routing': {
          'balancers': [
            {
              'tag': 'pool',
              'selector': ['p', 'b'],
            },
          ],
          'rules': [
            {'inboundTag': 'pvpnass-bootstrap', 'outboundTag': 'proxy'},
            {
              'inboundTag': ['socks'],
              'network': 'tcp,udp',
              'balancerTag': 'pool',
            },
          ],
        },
      };
      final built = AndroidProfile.build(source.copyWith(config: config), {
        'vpn.blockUdp': 'on',
        'dns.local': 'on',
      });
      final outboundTags = (built['outbounds']! as List).map(
        (out) => (out as Map)['tag']! as String,
      );
      for (final prefix in ['p', 'a', 'b']) {
        expect(
          outboundTags.where((tag) => tag.startsWith(prefix)),
          prefix == 'p' ? ['proxy'] : isEmpty,
        );
      }
      final servers = (built['dns']! as Map)['servers']! as List;
      expect((servers.first as Map)['tag'], isNot('pvpnass-bootstrap'));
      expect(_route(built)['balancers'], _route(config)['balancers']);
    },
  );
  test('a chained exit must not resolve to a local direct route in probe or custom mode', () {
    final source = fixtures.jsonNode() as XrayJsonNode;
    final changed = {
      ...source.mainOutbound,
      'streamSettings': {
        'sockopt': {'dialerProxy': 'direct'},
      },
    };
    final chain = {...source.mainOutbound, 'tag': 'direct'};
    final node = source.copyWith(
      config: {
        ...source.config,
        'outbounds': [changed, chain],
      },
      mainOutbound: changed,
    );
    for (final built in [
      XrayConfigBuilder.buildProbe(node, proxy, 10080),
      XrayConfigBuilder.build(
        node,
        const XrayConfigOptions(inbound: proxy, useSubscriptionRules: false),
      ),
    ]) {
      final outputs = (built['outbounds']! as List)
          .cast<Map<String, Object?>>();
      final primary = outputs.singleWhere((o) => o['tag'] == 'proxy');
      final next =
          ((primary['streamSettings']! as Map)['sockopt']!
              as Map)['dialerProxy'];
      final via = outputs.singleWhere((o) => o['tag'] == next);
      expect(via['protocol'], chain['protocol']);
      expect(via['settings'], chain['settings']);
      expect(next, isNot('direct'));
    }
  });
  test('bounds apply to both directions of raw XHTTP and to mKCP', () {
    const valid = {'sessionIDTable': 'hex', 'sessionIDLength': '8-16'};
    final config = _fixture();
    void setStream(Map<String, Object?> options) {
      _first(config)['streamSettings'] = options;
    }

    setStream({
      'network': 'xhttp',
      'xhttpSettings': {
        ...valid,
        'downloadSettings': {
          'network': 'splithttp',
          'splithttpSettings': valid,
        },
      },
    });
    XrayProfilePolicy.validate(config);
    for (final invalid in [
      {'sessionIDLength': 10},
      {'sessionIDTable': 'hex', 'sessionIDLength': 4},
      {'sessionIDTable': 'hex', 'sessionidlength': 10},
      {'sessionIDTable': 'hex', 'sessionIDLength': '8-2147483647'},
    ]) {
      for (final xhttp in [
        invalid,
        {'extra': invalid},
        {
          'downloadSettings': {'xhttpSettings': invalid},
        },
      ]) {
        setStream({'network': 'xhttp', 'xhttpSettings': xhttp});
        expect(() => XrayProfilePolicy.validate(config), throwsFormatException);
      }
    }
    for (final bad in [
      {'mode': 'unknown'},
      {
        'mode': 'stream-one',
        'downloadSettings': {'network': 'raw'},
      },
      {
        'mode': 'stream-one',
        'extra': {
          'downloadSettings': {'network': 'raw'},
        },
      },
    ]) {
      setStream({'network': 'xhttp', 'xhttpSettings': bad});
      expect(() => XrayProfilePolicy.validate(config), throwsFormatException);
    }
    setStream({
      'network': 'kcp',
      'kcpSettings': {'mtu': 1400, 'tti': 50},
    });
    XrayProfilePolicy.validate(config);
    for (final invalid in [
      {'mtu': '1400'},
      {'TTI': 10},
      {'tti': 0},
      {'mtu': 65508},
    ]) {
      setStream({'network': 'kcp', 'kcpSettings': invalid});
      expect(() => XrayProfilePolicy.validate(config), throwsFormatException);
    }
  });
  test(
    'provider listeners and key aliases cannot overwrite local settings',
    () {
      final node = fixtures.jsonNode() as XrayJsonNode;
      final unsafe = node.copyWith(
        config: {
          ...node.config,
          'INBOUNDS': [
            {'protocol': 'socks', 'listen': '0.0.0.0', 'port': 10808},
          ],
          'API': {'listen': '0.0.0.0:18080'},
          'metrics': {'listen': '0.0.0.0:18081'},
          'policy': {
            'system': {'statsInboundUplink': false},
          },
          'reverse': {
            'portals': [
              {'tag': 'redirect'},
            ],
          },
          'env': {'key': 'value'},
          'geodata': {'file': 'unknown'},
          'log': {'error': 'path'},
          'rawExtra': 'retained',
          'routing': {..._route(node.config), 'futureOption': 17},
        },
      );
      final before = jsonEncode(unsafe.config);
      for (final built in [
        XrayConfigBuilder.build(
          unsafe,
          const XrayConfigOptions(inbound: proxy),
        ),
        AndroidProfile.build(unsafe, {}),
      ]) {
        expect(
          built.keys.map((k) => k.toLowerCase()),
          isNot(
            anyElement(isIn(['metrics', 'api', 'reverse', 'env', 'geodata'])),
          ),
        );
        expect(
          (built['inbounds']! as List).where(
            (i) => (i as Map)['listen'] == '0.0.0.0',
          ),
          isEmpty,
        );
        expect(built['INBOUNDS'], isNull);
        expect(_route(built)['futureOption'], 17);
        expect((built['log']! as Map)['error'], isNot('path'));
      }
      expect(jsonEncode(unsafe.config), before);
    },
  );
  test(
    'wireguard full profiles use the userspace engine without changing source',
    () {
      final node = fixtures.jsonNode() as XrayJsonNode;
      final export = {
        'tag': 'wg',
        'protocol': 'wireguard',
        'settings': {'noKernelTun': false, 'peers': peers},
      };
      final n = node.copyWith(
        config: {
          ...node.config,
          'outbounds': [...node.config['outbounds']! as List, export],
        },
      );
      final built = XrayConfigBuilder.build(
        n,
        const XrayConfigOptions(inbound: proxy),
      );
      expect(
        ((built['outbounds']! as List).last as Map)['settings'],
        containsPair('noKernelTun', true),
      );
      expect(export['settings'], containsPair('noKernelTun', false));
    },
  );
  test('profile data cannot load an active script through a private probe', () {
    final source = fixtures.jsonNode() as XrayJsonNode;
    final changed = {
      ...source.mainOutbound,
      'streamSettings': {
        'finalmask': {
          'udp': [
            {
              'type': 'noise',
              'settings': {'script': 'sample.lua'},
            },
          ],
        },
      },
    };
    final n = source.copyWith(
      config: {
        ...source.config,
        'outbounds': [
          changed,
          {'tag': 'direct', 'protocol': 'freedom'},
        ],
      },
      mainOutbound: changed,
    );
    expect(
      () => XrayConfigBuilder.buildProbe(n, proxy, 10080),
      throwsFormatException,
    );
    expect(
      () => XrayConfigBuilder.build(n, const XrayConfigOptions(inbound: proxy)),
      throwsFormatException,
    );
  });
}
