import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/xray/outbound_builder.dart';
import 'package:pvpnass/data/xray/xray_config_builder.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

import '../../support/fixtures.dart';

// Golden-тесты генератора конфигов (план 2.8).
//
// Каждый случай: узел + настройки → JSON. Он сравнивается с эталоном в
// test/golden/xray/<имя>.json. Эталоны затем проверяет НАСТОЯЩЕЕ ядро:
// tools/check-xray-configs.ps1 (`xray run -test`, для TUN/WireGuard —
// `xray convert pb`, без создания адаптеров и без сети, D20).
//
// Обновить эталоны после осознанного изменения генератора:
//   $env:UPDATE_GOLDENS=1; flutter test test/data/xray; Remove-Item env:UPDATE_GOLDENS
// Все ключи, пароли и адреса — поддельные (fixtures).

const _uuid = 'd3ee0e18-a3dd-4f32-9b5a-d665e2e44fad';
const _pbk = 'HUMciOvIjko-VxkwHYGud4ANiLMPHq2kmegbjUFxTQE';
final String _pin = 'ab' * 32;
final String _ss2022Key = base64.encode(
  utf8.encode('0123456789abcdef'),
); // 16 байт
final String _wgPrivate = base64.encode(
  utf8.encode('fixture-wireguard-private-key-32'),
);
final String _wgPublic = base64.encode(
  utf8.encode('fixture-wireguard-public-key--32'),
);

const _proxy = XrayConfigOptions(
  inbound: LocalProxyInbound(
    socksPort: 20808,
    httpPort: 20809,
    auth: LocalAuth('pvpnass-fixture', 'fixture-local-password'),
  ),
  statsApiPort: 20810,
);
const _systemProxy = XrayConfigOptions(
  // Режим «системный прокси»: без пароля (WinINet не умеет его передавать).
  inbound: LocalProxyInbound(socksPort: 20808, httpPort: 20809),
  routing: RoutingPreset.bypassLanRu,
  statsApiPort: 20810,
);
const _tun = XrayConfigOptions(
  inbound: TunInbound(),
  routing: RoutingPreset.bypassLanRu,
  statsApiPort: 20810,
);
const _delayTest = XrayConfigOptions(
  // Временное ядро для замера задержки (§6.8). Помощник использует HTTP.
  inbound: LocalProxyInbound(
    socksPort: 20811,
    httpPort: 20812,
    auth: LocalAuth('pvpnass-ping', 'fixture-ping-password'),
  ),
  routing: RoutingPreset.global,
  statsApiPort: 20813,
);

ServerNode link(String l) => (LinkParser.parse(l) as LinkParsed).node;

ServerNode fixture(int line) =>
    link(Fixtures.lines('subscription/remnawave-links.txt')[line]);

Map<String, Object?> xrayJson(String remarks) => {
  'remarks': remarks,
  'dns': {
    'servers': ['https://8.8.8.8/dns-query'],
  },
  'inbounds': [
    {'tag': 'socks', 'protocol': 'socks', 'listen': '0.0.0.0', 'port': 1080},
  ],
  'outbounds': [
    {
      'tag': 'proxy',
      'protocol': 'vless',
      'settings': {
        'vnext': [
          {
            'address': 'json.example.com',
            'port': 443,
            'users': [
              {'id': _uuid, 'encryption': 'none', 'flow': 'xtls-rprx-vision'},
            ],
          },
        ],
      },
      'streamSettings': {
        'network': 'raw',
        'security': 'reality',
        'realitySettings': {
          'serverName': 'www.example.com',
          'fingerprint': 'chrome',
          'publicKey': _pbk,
          'shortId': 'a1',
        },
      },
    },
    {'tag': 'direct', 'protocol': 'freedom'},
  ],
  'routing': {
    'rules': [
      {
        'inboundTag': ['socks'],
        'domain': ['geosite:private'],
        'outboundTag': 'direct',
      },
    ],
  },
};

ServerNode jsonNode() =>
    SubscriptionParser.parse(jsonEncode([xrayJson('🇳🇱 JSON-профиль')]))
        .nodes
        .single
        .node;

/// Имя эталона → (узел, настройки).
Map<String, (ServerNode Function(), XrayConfigOptions)> cases() => {
  // --- VLESS × транспорты × безопасность ---
  'vless-raw-reality-vision': (() => fixture(2), _proxy),
  'vless-raw-reality-vision-tun': (() => fixture(2), _tun),
  'vless-raw-reality-ipv6-system-proxy': (() => fixture(3), _systemProxy),
  'vless-ws-tls-earlydata': (() => fixture(6), _proxy),
  'vless-httpupgrade-tls': (() => fixture(4), _proxy),
  'vless-httpupgrade-tls-alpn-h3': (() => fixture(5), _proxy),
  'vless-grpc-tls-multi': (
    () => link(
      'vless://$_uuid@g.example.com:443?type=grpc&serviceName=svc&mode=multi&authority=a.example.com&security=tls&sni=g.example.com&fp=chrome#gRPC',
    ),
    _proxy,
  ),
  'vless-xhttp-tls-extra': (
    () => link(
      'vless://$_uuid@x.example.com:443?type=xhttp&mode=packet-up&path=%2Fxh&host=x.example.com&security=tls&sni=x.example.com&alpn=h2&extra=${Uri.encodeComponent('{"xPaddingBytes":"100-1000","noGRPCHeader":true}')}#XHTTP',
    ),
    _proxy,
  ),
  'vless-xhttp-reality': (
    () => link(
      'vless://$_uuid@x.example.com:443?type=xhttp&path=%2F&security=reality&pbk=$_pbk&sid=0f&sni=www.example.com&fp=firefox#XHTTP-R',
    ),
    _proxy,
  ),
  // VMess шифрует сам, поэтому ему можно и без TLS (VLESS/Trojan — нельзя).
  'vmess-raw-http-header': (
    () => link(
      'vmess://$_uuid@h.example.com:80?type=tcp&headerType=http&host=a.example.com,b.example.com&path=%2Findex#HTTP-mask',
    ),
    _proxy,
  ),
  'vmess-kcp-header-seed': (
    () => link(
      'vmess://$_uuid@k.example.com:9000?type=kcp&headerType=wechat-video&seed=fixture-seed#mKCP',
    ),
    _proxy,
  ),
  'vless-raw-tls-fragment': (
    () => link(
      'vless://$_uuid@tls.example.com:443?type=tcp&security=tls&sni=tls.example.com#TLS',
    ),
    const XrayConfigOptions(
      inbound: LocalProxyInbound(socksPort: 20808),
      fragment: true,
    ),
  ),
  // VLESS без шифрования ядро разрешает только к частному адресу (своя сеть).
  'vless-raw-none-lan': (
    () => link('vless://$_uuid@192.168.1.50:8080?type=tcp#LAN'),
    _tun,
  ),
  // --- другие протоколы ---
  'vmess-ws-tls': (
    () => link(
      'vmess://${TextCodecs.toBase64(jsonEncode({'v': '2', 'ps': 'VMess', 'add': 'vm.example.com', 'port': '443', 'id': _uuid, 'aid': '0', 'scy': 'auto', 'net': 'ws', 'host': 'vm.example.com', 'path': '/vm', 'tls': 'tls', 'sni': 'vm.example.com'}))}',
    ),
    _proxy,
  ),
  'vmess-raw-none': (
    () => link(
      'vmess://$_uuid@vm.example.com:10086?type=tcp&encryption=aes-128-gcm#VMess-raw',
    ),
    _proxy,
  ),
  'vmess-raw-mux': (
    () => link(
      'vmess://$_uuid@vm.example.com:10086?type=tcp&encryption=aes-128-gcm#VMess-Mux',
    ),
    const XrayConfigOptions(
      inbound: LocalProxyInbound(socksPort: 20808, httpPort: 20809),
      mux: true,
    ),
  ),
  'trojan-raw-tls-pinned': (
    () => link(
      'trojan://fixture-pass@tr.example.com:443?sni=tr.example.com&allowInsecure=1&pcs=$_pin#Trojan',
    ),
    _proxy,
  ),
  'trojan-grpc-tls': (
    () => link(
      'trojan://fixture-pass@tr.example.com:443?type=grpc&serviceName=tr&security=tls#Trojan-gRPC',
    ),
    _proxy,
  ),
  'shadowsocks-aead': (
    () => link(
      'ss://${TextCodecs.toBase64Url('chacha20-ietf-poly1305:fixture-pass')}@ss.example.com:8388#SS',
    ),
    _proxy,
  ),
  'shadowsocks-2022': (
    () => link(
      'ss://2022-blake3-aes-128-gcm:${Uri.encodeComponent(_ss2022Key)}@ss.example.com:443#SS2022',
    ),
    _proxy,
  ),
  'hysteria2-finalmask': (() => fixture(9), _proxy),
  'hysteria2-salamander': (() => fixture(10), _proxy),
  'hysteria2-rates-and-hopping': (
    () => link(
      'hy2://fixture-auth@rate.example.invalid:443?mport=443,5000-5200&mportHopInt=15&up=12&down=25',
    ),
    _proxy,
  ),
  'wireguard-conf': (
    () => SubscriptionParser.parse('''
[Interface]
Address = 192.0.2.2/32, 2001:db8::2/128
PrivateKey = $_wgPrivate
DNS = 192.0.2.53, 2001:db8::53
MTU = 1280
[Peer]
PublicKey = $_wgPublic
AllowedIPs = 192.0.2.0/24, 2001:db8::/32
Endpoint = [2001:db8::1]:51820
PersistentKeepalive = 25
''').nodes.single.node,
    _tun,
  ),
  'hysteria2-salamander-tun': (() => fixture(10), _tun),
  'hysteria2-port-hopping': (
    () => link(
      'hy2://fixture-auth@hy.example.com:443,20000-30000/?sni=hy.example.com&pinSHA256=$_pin#Hop',
    ),
    _proxy,
  ),
  'wireguard': (
    () => link(
      'wireguard://${Uri.encodeComponent(_wgPrivate)}@wg.example.com:51820?publickey=${Uri.encodeComponent(_wgPublic)}&address=10.0.0.2/32&reserved=1,2,3&mtu=1280#WG',
    ),
    _proxy,
  ),
  'socks': (
    () =>
        link('socks://${TextCodecs.toBase64('u:p')}@s.example.com:1080#SOCKS'),
    _proxy,
  ),
  // --- полный JSON-конфиг (XRAY_JSON) ---
  'xray-json-subscription-rules': (jsonNode, _proxy),
  'xray-json-subscription-tun': (jsonNode, _tun),
  'xray-json-own-rules': (
    jsonNode,
    const XrayConfigOptions(
      inbound: LocalProxyInbound(socksPort: 20808),
      useSubscriptionRules: false,
    ),
  ),
  // --- пресеты ---
  'preset-global-block-ads': (
    () => fixture(2),
    const XrayConfigOptions(
      inbound: LocalProxyInbound(socksPort: 20808),
      routing: RoutingPreset.global,
      blockAds: true,
      dns: DnsOptions(
        remote: ['tls://1.1.1.1'],
        queryStrategy: DnsQueryStrategy.useIpv4,
      ),
    ),
  ),
  'delay-test': (() => fixture(2), _delayTest),
  'delay-balanced': (
    () {
      final config = xrayJson('Auto');
      config['routing'] = {
        'balancers': [
          {
            'tag': 'auto',
            'selector': ['proxy'],
          },
        ],
        'rules': [
          {'network': 'tcp,udp', 'outboundTag': 'direct'},
        ],
      };
      return SubscriptionParser.parse(jsonEncode([config])).nodes.single.node;
    },
    _delayTest,
  ),
};

final String goldenDir = p.join(
  Directory.current.path,
  'test',
  'golden',
  'xray',
);
final bool update = Platform.environment['UPDATE_GOLDENS'] == '1';

void main() {
  test('эталоны: каждый случай совпадает с файлом', () {
    const auth = LocalAuth('pvpnass-fixture', 'fixture-local-password');
    final extra = {
      'android-tun-tls-pins': AndroidProfile.build(
        link(
          'trojan://fixture-pass@tr.example.com:443?security=tls'
          '&pcs=$_pin,${List.filled(32, 'CD').join(':')}'
          '&pcn=first.invalid,second.invalid#Pins',
        ),
        const {},
      ),
      'android-mux-xudp-fragment': AndroidProfile.build(
        cases()['vless-raw-tls-fragment']!.$1(),
        const {
          'vpn.mux': 'on',
          'vpn.muxTcp': '256',
          'vpn.muxUdpMode': 'separate',
          'vpn.muxUdp': '32',
          'vpn.muxQuic': 'allow',
          'vpn.fragment': 'on',
          'vpn.fragmentLength': '110-140',
          'vpn.fragmentDelay': '2-8',
        },
      ),
      'android-combined-udp-order': AndroidProfile.build(
        fixture(2),
        const {
          'android.inbound': 'combined',
          'vpn.ipType': 'ipv4',
          'vpn.routeOnly': 'off',
          'vpn.lan': 'proxy',
          'vpn.routing': 'bypassLanRu',
          'vpn.blockUdp': 'on',
        },
        proxyAuth: auth,
        httpAuth: const LocalAuth('test-http', 'fixture-http-password'),
      ),
      'android-http-json-udp': AndroidProfile.build(jsonNode(), const {
        'android.inbound': 'proxy',
        'android.socksEnabled': 'off',
        'vpn.ipType': 'ipv6',
        'vpn.blockUdp': 'on',
      }, proxyAuth: auth),
      'android-combined-local-dns': AndroidProfile.build(jsonNode(), const {
        'android.inbound': 'combined',
        'dns.local': 'on',
        'dns.localPort': '12053',
        'dns.useProfile': 'off',
        'dns.query': 'useIpv4',
        'vpn.idleTimeout': '65',
      }, proxyAuth: auth),
      'android-combined-socks': AndroidProfile.build(fixture(2), const {
        'android.inbound': 'combined',
        'android.httpEnabled': 'off',
        'vpn.resolveRoutes': 'ifNoMatch',
        'vpn.defaultDirect': 'on',
        'vpn.routing': 'bypassLanRu',
        'dns.local': 'on',
        'dns.query': 'useIpv6',
      }, proxyAuth: auth),
      'android-proxy-only-socks': AndroidProfile.build(jsonNode(), const {
        'android.inbound': 'proxy',
        'android.httpEnabled': 'off',
        'dns.resolveServer': 'on',
        'vpn.idleTimeout': '30',
      }, proxyAuth: auth),
    };
    final names = {...cases().keys, ...extra.keys};
    if (update) Directory(goldenDir).createSync(recursive: true);
    void verify(String name, String json) {
      final file = File(p.join(goldenDir, '$name.json'));
      if (update) {
        file.writeAsStringSync(json);
      } else {
        expect(
          file.existsSync(),
          isTrue,
          reason: 'нет эталона $name — UPDATE_GOLDENS=1',
        );
        expect(
          json,
          file.readAsStringSync().replaceAll('\r\n', '\n'),
          reason: name,
        );
      }
    }

    for (final MapEntry(key: name, value: (node, options)) in cases().entries) {
      final json = identical(options, _delayTest)
          ? '${Json.pretty(XrayConfigBuilder.buildProbe(node(), options.inbound as LocalProxyInbound, options.statsApiPort!))}\n'
          : XrayConfigBuilder.buildJson(node(), options);
      verify(name, json);
    }
    for (final item in extra.entries) {
      verify(item.key, '${Json.pretty(item.value)}\n');
    }
    // Лишних эталонов (от удалённых случаев) быть не должно.
    final files = Directory(goldenDir)
        .listSync()
        .whereType<File>()
        .map((f) => p.basenameWithoutExtension(f.path))
        .toSet();
    expect(files, names);
  });

  group('свойства, которые важнее точного текста', () {
    for (final MapEntry(key: name, value: (node, options)) in cases().entries) {
      test(name, () {
        final config = XrayConfigBuilder.build(node(), options);
        final text = jsonEncode(config);
        // В 26.11.9 allowInsecure — ошибка загрузки конфига.
        expect(text, isNot(contains('allowInsecure')));
        final outbounds = config['outbounds']! as List<Object?>;
        expect(
          (outbounds.first! as Map)['tag'],
          'proxy',
          reason: 'сервер — первый выход',
        );
        final inbounds = (config['inbounds']! as List<Object?>)
            .cast<Map<String, Object?>>();
        for (final inbound in inbounds) {
          if (inbound['protocol'] == 'tun') continue;
          // Никогда не слушаем на всю сеть, даже если чужой конфиг просил 0.0.0.0.
          expect(inbound['listen'], '127.0.0.1');
        }
        final log = config['log']! as Map;
        expect(log['access'], 'none', reason: 'журнал соединений выключен');
      });
    }
  });

  group('детали', () {
    test('IPIfNonMatch only falls back after the DNS retry', () {
      for (final direct in [true, false]) {
        for (final name in ['asIs', 'ifNoMatch', 'onDemand']) {
          final config = AndroidProfile.build(fixture(2), {
            'vpn.resolveRoutes': name,
            if (direct) 'vpn.defaultDirect': 'on',
            'vpn.routing': 'bypassLan',
          });
          final rules = Json.list(Json.map(config['routing'])?['rules'])!;
          final all = rules
              .map(Json.map)
              .nonNulls
              .where(
                (rule) => rule['network'] == 'tcp,udp' && rule.length == 2,
              );
          final fallback = direct ? 'direct' : 'proxy';
          if (name == 'ifNoMatch') {
            expect(all, isEmpty);
            expect(
              Json.map(Json.list(config['outbounds'])!.first)?['tag'],
              fallback,
            );
          } else {
            expect(all.single['outboundTag'], fallback);
          }
          expect(rules, contains(containsPair('ip', ['geoip:private'])));
          expect(
            rules,
            contains(
              allOf(
                containsPair('inboundTag', ['dns-remote']),
                containsPair('outboundTag', 'proxy'),
              ),
            ),
          );
        }
      }
    });

    test('pausing custom rules also pauses the direct default', () {
      final config = AndroidProfile.build(fixture(2), {
        'vpn.defaultDirect': 'on',
        'vpn.customRouting': 'off',
        'vpn.resolveRoutes': 'ifNoMatch',
      });
      expect(Json.map(Json.list(config['outbounds'])!.first)?['tag'], 'proxy');
    });

    test('provider inbound aliases preserve Xray string-list semantics and rule order', () {
      final node = jsonNode() as XrayJsonNode;
      final profile = node.copyWith(
        config: {
          ...node.config,
          'inbounds': [
            {'tag': 'first', 'protocol': 'socks'},
            {'tag': 'second', 'protocol': 'socks'},
            {'tag': 'web', 'protocol': 'http'},
          ],
          'routing': {
            'rules': [
              {'inboundTag': 'second', 'outboundTag': 'proxy'},
              {'inboundTag': 'web,dns,first,second', 'outboundTag': 'direct'},
              {
                'inboundTag': ['web,dns', 'second'],
                'outboundTag': 'proxy',
              },
              {'inboundTag': 'first, web', 'outboundTag': 'direct'},
              {'network': 'udp', 'outboundTag': 'proxy'},
            ],
          },
        },
      );
      final original = jsonEncode(profile.config);
      const socksOnly = XrayConfigOptions(
        inbound: LocalProxyInbound(socksPort: 20808),
      );
      for (final mode in [_tun, _proxy, socksOnly]) {
        final tun = mode == _tun;
        final config = XrayConfigBuilder.build(profile, mode);
        final rules = (config['routing']! as Map)['rules']! as List;
        final first = tun ? 'tun-in' : 'first';
        expect(rules.sublist(rules.length - 5), [
          {
            'inboundTag': [first],
            'outboundTag': 'proxy',
          },
          {
            'inboundTag': tun ? ['tun-in', 'dns'] : ['web', 'dns', 'first'],
            'outboundTag': 'direct',
          },
          {
            'inboundTag': ['web,dns', first],
            'outboundTag': 'proxy',
          },
          {
            'inboundTag': [first, ' web'],
            'outboundTag': 'direct',
          },
          {'network': 'udp', 'outboundTag': 'proxy'},
        ]);
        expect(jsonEncode(profile.config), original);
      }
    });

    test('Android detects the general TUN balancer for scalar and array inbound tags', () {
      final node = jsonNode() as XrayJsonNode;
      for (final value in <Object>[
        'socks',
        'socks,web',
        ['socks', 'web'],
        'tun-in',
      ]) {
        final profile = node.copyWith(
          config: {
            ...node.config,
            'inbounds': [
              if (value != 'tun-in') ...[
                {'tag': 'socks', 'protocol': 'socks'},
                {'tag': 'web', 'protocol': 'http'},
              ],
            ],
            'routing': {
              'balancers': [
                {
                  'tag': 'pool',
                  'selector': ['proxy'],
                },
              ],
              'rules': [
                {'inboundTag': 'pvpnass-resolver', 'outboundTag': 'direct'},
                {
                  'inboundTag': value,
                  'network': 'tcp,udp',
                  'balancerTag': 'pool',
                },
              ],
            },
          },
        );
        final original = jsonEncode(profile.config);
        final built = AndroidProfile.build(profile, {});
        final rules = (built['routing']! as Map)['rules']! as List;
        expect((built['dns']! as Map)['tag'], 'pvpnass-resolver-1');
        expect(rules.sublist(rules.length - 2), [
          {
            'inboundTag': ['tun-in'],
            'network': 'tcp,udp',
            'balancerTag': 'pool',
          },
          {
            'inboundTag': ['pvpnass-resolver-1'],
            'balancerTag': 'pool',
          },
        ]);
        expect(jsonEncode(profile.config), original);
      }
    });

    test(
      'TUN limits only the first default remote DNS, preserving panel DNS',
      () {
        List<Object?> servers(ServerNode node, XrayConfigOptions options) =>
            (XrayConfigBuilder.build(node, options)['dns']! as Map)['servers']!
                as List<Object?>;
        final standard = servers(fixture(2), _tun);
        expect((standard.first! as Map)['timeoutMs'], 1800);
        expect(
          jsonEncode(standard.skip(1).toList()),
          isNot(contains('timeoutMs')),
        );
        const custom = XrayConfigOptions(
          inbound: TunInbound(),
          dns: DnsOptions(remote: ['https://1.1.1.1/dns-query']),
        );
        for (final options in [_systemProxy, custom]) {
          expect(
            jsonEncode(servers(fixture(2), options)),
            isNot(contains('timeoutMs')),
          );
        }
        final node = jsonNode() as XrayJsonNode;
        final config = {...node.config}..remove('dns');
        expect(
          jsonEncode(servers(node.copyWith(config: config), _tun)),
          contains('timeoutMs'),
        );
        final provider = {'servers': const DnsOptions().remote};
        expect(
          servers(
            node.copyWith(config: {...config, 'dns': provider}),
            _tun,
          ).skip(1),
          const DnsOptions().remote,
        );
      },
    );

    test('both probes expose only the private HTTP input', () {
      for (final key in ['delay-test', 'delay-balanced']) {
        final (node, options) = cases()[key]!;
        final probe = XrayConfigBuilder.buildProbe(
          node(),
          options.inbound as LocalProxyInbound,
          options.statsApiPort!,
        );
        final input = (probe['inbounds']! as List).single as Map;
        expect(input['protocol'], 'http');
        expect(input['listen'], '127.0.0.1');
        expect(input.containsKey('sniffing'), isFalse);
        expect((input['settings']! as Map)['accounts'], isNotEmpty);
      }
    });

    test('TUN: защита от петли и утечек, IPv6 заворачивается', () {
      final c = XrayConfigBuilder.build(fixture(2), _tun);
      final tun = ((c['inbounds']! as List).single as Map)['settings']! as Map;
      expect(tun['autoOutboundsInterface'], 'auto');
      expect(tun['autoSystemWfpBlockLeak'], ['dns', 'misconfigtun']);
      expect(tun['autoSystemRoutingTable'], ['0.0.0.0/0', '::/0']);
      // Домен сервера — через прямой DNS, а сам выход резолвит адрес встроенным DNS.
      final servers = (c['dns']! as Map)['servers']! as List;
      expect(jsonEncode(servers), contains('full:nl1.example.com'));
      final proxy = (c['outbounds']! as List).first as Map;
      expect((proxy['streamSettings']! as Map)['sockopt'], {
        'domainStrategy': 'UseIP',
      });
    });

    test(
      'DNS через VPN по умолчанию: Cloudflare и Google, прямой — Яндекс',
      () {
        final c = XrayConfigBuilder.build(fixture(2), _systemProxy);
        final servers = ((c['dns']! as Map)['servers']! as List)
            .cast<Map<Object?, Object?>>();
        expect(
          servers
              .where((s) => s['tag'] == 'dns-remote')
              .map((s) => s['address']),
          ['https://1.1.1.1/dns-query', 'https://8.8.8.8/dns-query'],
        );
        expect(
          servers.singleWhere((s) => s['tag'] == 'dns-direct')['address'],
          '77.88.8.8',
        );
      },
    );

    test('TUN без IPv6 и сервер по IP — без лишних правил', () {
      final c = XrayConfigBuilder.build(
        link('vless://$_uuid@203.0.113.10:443?security=tls#ip'),
        const XrayConfigOptions(inbound: TunInbound(ipv6: false)),
      );
      final tun = ((c['inbounds']! as List).single as Map)['settings']! as Map;
      expect(tun['autoSystemRoutingTable'], ['0.0.0.0/0']);
      expect(jsonEncode(c), isNot(contains('full:')));
      expect(jsonEncode(c), isNot(contains('sockopt')));
    });

    test(
      'XRAY_JSON: чужой вход 0.0.0.0 заменён нашим, теги правил сохранены',
      () {
        final c = XrayConfigBuilder.build(jsonNode(), _proxy);
        final socks = (c['inbounds']! as List).first as Map;
        expect(
          socks['tag'],
          'socks',
          reason: 'правило провайдера ссылается на «socks»',
        );
        expect(socks['listen'], '127.0.0.1');
        expect(c.containsKey('remarks'), isFalse);
        expect((c['dns']! as Map)['servers'], ['https://8.8.8.8/dns-query']);
      },
    );

    test('VLESS/Trojan без TLS к публичному адресу — запрещено ядром', () {
      for (final l in [
        'vless://$_uuid@v.example.com:443?type=tcp',
        'vless://$_uuid@203.0.113.10:443',
        'trojan://p@t.example.com:443?security=none',
      ]) {
        final n = link(l) as LinkNode;
        expect(n.issues, contains(NodeIssue.plaintextProhibited), reason: l);
        expect(
          () => XrayConfigBuilder.build(n, _proxy),
          throwsA(isA<UnsupportedNodeException>()),
        );
      }
      for (final l in [
        'vless://$_uuid@192.168.0.2:443', // своя сеть
        'vless://$_uuid@nas.local:443',
        'vless://$_uuid@[fd00::2]:443',
        'vless://$_uuid@v.example.com:443?security=tls', // с TLS — можно
        'vless://$_uuid@v.example.com:443?encryption=mlkem768x25519plus.native.0rtt.fixture', // VLESS Encryption
        'vmess://$_uuid@v.example.com:443', // у VMess своё шифрование
      ]) {
        expect(
          (link(l) as LinkNode).issues,
          isNot(contains(NodeIssue.plaintextProhibited)),
          reason: l,
        );
      }
    });

    test('неподдерживаемый узел — понятное исключение', () {
      final h2 = link('vless://$_uuid@x.example.com:443?type=h2');
      expect(
        () => XrayConfigBuilder.build(h2, _proxy),
        throwsA(
          isA<UnsupportedNodeException>().having(
            (e) => e.issue,
            'issue',
            NodeIssue.removedTransport,
          ),
        ),
      );
      final plugin = link(
        'ss://${TextCodecs.toBase64Url('aes-128-gcm:p')}@s.example.com:1/?plugin=v2ray-plugin',
      );
      expect(
        () => XrayConfigBuilder.build(plugin, _proxy),
        throwsA(isA<UnsupportedNodeException>()),
      );
      expect(
        const UnsupportedNodeException(NodeIssue.legacyXtls).toString(),
        contains('legacyXtls'),
      );
    });

    test('случайные логин/пароль локального прокси', () {
      final a = LocalAuth.random();
      final b = LocalAuth.random();
      expect(a.user, startsWith('pvpnass-'));
      expect(a.password, hasLength(32));
      expect(a.password, isNot(b.password));
    });
  });
}
