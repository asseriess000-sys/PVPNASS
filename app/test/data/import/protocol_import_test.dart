import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/import/manual_profile.dart';
import 'package:pvpnass/data/parsers/link_encoder.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/data/parsers/subscription_url.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/data/xray/outbound_builder.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';

const _http = 'http://user:p%3Ass%2B%2540@[2001:db8::1]:8080#Демо';
const _link = 'trojan://demo@test.invalid:443#First';
const _config = <String, Object?>{
  'remarks': 'Profile',
  'outbounds': [
    {
      'tag': 'proxy',
      'protocol': 'trojan',
      'settings': {'address': 'demo.invalid', 'port': 443, 'password': 'demo'},
      'streamSettings': {'security': 'tls'},
    },
  ],
  'routing': {
    'rules': [
      {
        'domain': ['full:example.invalid'],
        'outboundTag': 'proxy',
      },
    ],
  },
  'extension': {'pattern': r'[] } { " \ [', 'future': true},
};

LinkNode _node(String source) => (LinkParser.parse(source) as LinkParsed).node;

void main() {
  test('full profiles match the pinned Xray check on every literal server', () {
    final key = TextCodecs.toBase64Url(
      String.fromCharCodes(List.generate(32, (i) => i + 1)),
    );
    String profile(
      String protocol,
      String host, {
      required bool legacy,
      String mode = 'none',
      bool unused = false,
    }) {
      final endpoint = {'address': host, 'port': 443};
      final user = {
        'id': '11111111-2222-4333-8444-555555555555',
        'encryption': mode == 'encryption'
            ? 'mlkem768x25519plus.native.0rtt.$key'
            : 'none',
      };
      final server = {...endpoint, 'password': 'synthetic'};
      final outbound = {
        'protocol': protocol,
        'tag': 'proxy',
        'settings': protocol == 'vless'
            ? legacy
                  ? {
                      'vnext': [
                        {
                          ...endpoint,
                          'users': [user],
                        },
                      ],
                    }
                  : {...endpoint, ...user}
            : legacy
            ? {
                'servers': [server],
              }
            : server,
        'streamSettings': {
          'network': 'raw',
          'security': mode == 'encryption' ? 'none' : mode,
          if (mode == 'tls') 'tlsSettings': {'serverName': 'synthetic.invalid'},
          if (mode == 'reality')
            'realitySettings': {
              'serverName': 'synthetic.invalid',
              'publicKey': key,
              'fingerprint': 'chrome',
              'shortId': 'abcdef0123456789',
              'spiderX': '/',
            },
        },
      };
      return jsonEncode({
        'remarks': 'offline',
        'inbounds': [
          {
            'tag': 'entry',
            'listen': '127.0.0.1',
            'port': 10802,
            'protocol': 'socks',
            'settings': {'auth': 'noauth'},
          },
        ],
        'dns': {
          'servers': ['1.1.1.1'],
        },
        'outbounds': [
          if (!unused) outbound,
          {'tag': 'direct', 'protocol': 'freedom'},
          if (unused) outbound,
          {'tag': 'blocked', 'protocol': 'blackhole'},
        ],
        'routing': {
          'rules': [
            {
              'type': 'field',
              'network': 'tcp,udp',
              'outboundTag': unused ? 'blocked' : 'proxy',
            },
          ],
        },
      });
    }

    for (final protocol in ['vless', 'trojan']) {
      for (final legacy in [false, true]) {
        for (final host in ['192.0.2.1', '2001:db8::1', '::ffff:192.0.2.1']) {
          for (final unused in [false, true]) {
            final body = profile(
              protocol,
              host,
              legacy: legacy,
              unused: unused,
            );
            expect(
              () => SubscriptionParser.parse(body),
              throwsA(isA<SubscriptionFailure>()),
            );
          }
          for (final mode in [
            'tls',
            'reality',
            if (protocol == 'vless') 'encryption',
          ]) {
            final body = profile(protocol, host, legacy: legacy, mode: mode);
            expect(
              SubscriptionParser.parse(body).nodes.single.node.rawSource,
              body,
            );
          }
        }
        for (final host in [
          '10.0.0.2',
          '127.0.0.1',
          '169.254.0.1',
          'fe90::1',
          'fcab::1',
          '::1',
          '::ffff:192.168.10.1',
          'private.local',
        ]) {
          final body = profile(protocol, host, legacy: legacy);
          expect(
            SubscriptionParser.parse(body).nodes.single.node.rawSource,
            body,
          );
        }
        final notice = SubscriptionParser.parse(
          profile(protocol, '0.0.0.0', legacy: legacy),
        );
        expect(notice.nodes, isEmpty);
        expect(notice.separators.single.kind, SeparatorKind.notice);
      }
    }
  });

  test(
    'malformed addresses cannot opt into the private plaintext exception',
    () {
      for (final host in [
        '10.0.0.999',
        '0.1.2.3',
        '127.256.2.3',
        '010.0.0.1',
        'fc::1',
        'fd::1',
      ]) {
        expect(LinkParser.isPrivateAddress(host), isFalse, reason: host);
        final literal = host.contains(':') ? '[$host]' : host;
        final node = _node('trojan://demo@$literal:443?security=none');
        expect(node.issues, contains(NodeIssue.plaintextProhibited));
      }
      for (final host in [
        '10.0.0.4',
        '172.20.1.1',
        '192.168.9.4',
        '169.254.0.2',
        '127.0.0.1',
        '::1',
        'fc00::1',
        'fdab::1',
        'fe80::a',
        'printer.local',
      ]) {
        expect(LinkParser.isPrivateAddress(host), isTrue, reason: host);
      }
    },
  );

  test('a rendered template inherits only its missing title', () {
    final template = Map.of(_config)..remove('remarks');
    final body = jsonEncode({
      'response': {
        'profiles': [
          {'name': 'First', 'config': jsonEncode(template)},
          {'name': 'Ignored', 'config': _config},
        ],
      },
    });
    final parsed = SubscriptionParser.parse(body);
    expect(parsed.failures, isEmpty);
    expect(parsed.nodes.map((e) => e.node.name), ['First', 'Profile']);
    final first = parsed.nodes.first.node as XrayJsonNode;
    expect(first.config, {...template, 'remarks': 'First'});
  });

  test('unrendered host placeholders cannot become usable nodes', () {
    final json = jsonEncode(_config);
    for (final host in ['{{address}}', r'${server}', '%7B%7Bnode%7D%7D']) {
      expect(LinkParser.parse('socks://$host:1080#Node'), isA<LinkRejected>());
      final damaged = json.replaceFirst('demo.invalid', host);
      expect(
        () => SubscriptionParser.parse(damaged),
        throwsA(isA<SubscriptionFailure>()),
      );
      final mixed = SubscriptionParser.parse('[$damaged,$json]');
      expect(mixed.failures.single.position, 1);
      expect(mixed.nodes.single.node.summary.address, 'demo.invalid');
    }
    const source =
        'trojan://p%7Btext%7D@test.invalid:443?extra=%7Bcustom%7D#Node%7B1%7D';
    final accepted = _node(source);
    expect(accepted.name, 'Node{1}');
    expect(accepted.outbound.settings.credential, 'p{text}');
    expect(accepted.extra, {'extra': '{custom}'});
    final rendered = jsonEncode({
      ..._config,
      'remarks': 'Profile {1}',
      'extension': {'value': '{{custom}}'},
    });
    final document =
        SubscriptionParser.parse(rendered).nodes.single.node as XrayJsonNode;
    expect(document.name, 'Profile {1}');
    expect(document.config['extension'], {'value': '{{custom}}'});
  });

  test(
    'full nested URL is protected even with an unescaped parameter list',
    () {
      final source = Uri.parse('https://primary.invalid/path?one=1&two=2');
      bool blocked(String target) =>
          SubscriptionUrl.exposesCredentials(source, Uri.parse(target));
      expect(blocked('https://cdn.invalid/file?next=$source&outer=1'), isTrue);
      expect(blocked('https://cdn.invalid/file?next=${source}abc'), isFalse);
      expect(blocked('https://primary.invalid/file?next=$source'), isFalse);
    },
  );

  test('large lists preserve duplicate variants, line numbers and aliases', () {
    final lines = List.generate(
      2500,
      (i) => 'socks://node$i.invalid:1080#Node$i',
    );
    final extra = [
      lines.first,
      'socks://node0.invalid:1080#Alias',
      'socks://demo.invalid:1080?Network=raw&NET=tcp',
      'socks://other.invalid:443?TYPE=tcp&Network=tcp&NewField=a%2Bb',
      'socks://other.invalid:1080?type=tcp%00',
      'socks://host.invalid:08080#Name:443',
    ];
    for (final separator in ['\n', '\r\n', '\r']) {
      final parsed = SubscriptionParser.parse(
        [...lines, ...extra].join(separator),
      );
      expect(parsed.nodes, hasLength(2503));
      expect(parsed.duplicatesRemoved, 1);
      expect(parsed.nodes[2500].stableKey, isNot(parsed.nodes.first.stableKey));
      expect((parsed.nodes[2501].node as LinkNode).extra, {'NewField': 'a+b'});
      expect(parsed.nodes.last.node.name, 'Name:443');
      expect(parsed.nodes.last.node.summary.port, 8080);
      expect(parsed.failures.map((entry) => entry.position), [2503, 2505]);
    }
    for (final port in [
      '0',
      '65536',
      '000001',
      '+123',
      '1.0',
      '0x50',
      '1 ',
      'o1',
    ]) {
      expect(
        LinkParser.parse('socks://node.invalid:$port#Demo'),
        isA<LinkRejected>(),
      );
    }
  });

  test('HTTP proxy credentials are never sent to a subscription endpoint', () {
    final parsed = (ImportService.analyze(_http) as ImportNodes).parsed;
    final node = parsed.nodes.single.node as LinkNode;
    expect(node.summary.address, '2001:db8::1');
    expect(node.name, 'Демо');
    expect(
      node.outbound.settings,
      const ProtocolSettings.http(user: 'user', pass: 'p:ss+%40'),
    );
    final out = OutboundBuilder.build(node);
    expect(out['protocol'], 'http');
    expect((out['settings']! as Map)['pass'], 'p:ss+%40');
    expect(_node(LinkEncoder.encode(node)).outbound, node.outbound);
    expect(ImportService.singleSubscription(_http), isA<ImportFailure>());
    final edit = ManualProfile.fromNode(node)!
      ..change(ProfileField.name, 'Edited');
    expect(edit.finish().name, 'Edited');
    expect(SubscriptionParser.parse('$_link\n$_http').nodes, hasLength(2));
    for (final url in [
      'http://localhost:8080/subscribe',
      'http://localhost:8080',
      'https://test.invalid/api?name=first@second',
      'http://test.invalid/at@name',
    ]) {
      expect(ImportService.analyze(url), isA<ImportSubscriptions>());
      expect(ImportService.singleSubscription(url), isA<ImportSubscriptions>());
      expect(LinkParser.isNodeLink(url), isFalse);
    }
    for (final bad in [
      'http://@test.invalid:8080',
      'https://user:pass@test.invalid:443',
      'http://user:pass@test.invalid/subscribe',
      'http://user:pass@test.invalid:8080/path',
      'http://user:pass@test.invalid:8080?security=tls',
      'http://user:pass@test.invalid:8080?remote=1',
    ]) {
      expect(ImportService.analyze(bad), isA<ImportFailure>());
      expect(ImportService.singleSubscription(bad), isA<ImportFailure>());
    }
  });

  test('deep links require one unambiguous import action and one target', () {
    const url = 'https://sub.invalid/a%2Fb+%40?url=inside%3A%2F%2F';
    for (final wrapper in [
      'incy://import/$url',
      'happ://add/$url',
      'pvpnass://add?url=${Uri.encodeComponent(url)}',
    ]) {
      expect(
        (ImportService.analyze(
          wrapper,
        ) as ImportSubscriptions).links.single.url,
        url,
      );
    }
    for (final value in [
      'pvpnass://install/$url',
      'pvpnass://disconnect?url=$url',
      'happ://add?url=$url&URL=https://example.invalid',
      'happ://add?url=$url&config=https://example.invalid',
      'pvpnass://add?url=$url&url=',
      'http://user:pass@sub.invalid:8080/sub',
      'https://@sub.invalid/sub',
      'https://sub.invalid:/sub',
      'https://sub.invalid/%0d%0aevil',
    ]) {
      expect(ImportService.analyze(value), isA<ImportFailure>());
      expect(ImportService.singleSubscription(value), isA<ImportFailure>());
    }
  });

  test('deep links keep a nested server label without exposing a fallback', () {
    for (final input in [
      'incy://add/trojan://demo@test.invalid:443#First%20%252B',
      'happ://add/${Uri.encodeComponent('trojan://demo@test.invalid:443#First%20%252B')}',
      'incy://import/trojan://demo@test.invalid:443#First%20%252B?fallback-url=https://other.invalid/private',
    ]) {
      final result = ImportService.analyze(input) as ImportNodes;
      final node = result.parsed.nodes.single.node;
      expect(node.name, 'First %2B');
      expect(node.rawSource, isNot(contains('other.invalid')));
      expect(ImportService.singleSubscription(input), isA<ImportFailure>());
    }
    for (final input in ['incy://crypt1/demo', 'happ://crypt5/demo']) {
      expect(
        (ImportService.analyze(input) as ImportFailure).code,
        ImportFailureCode.encryptedLink,
      );
      expect(
        (ImportService.singleSubscription(input) as ImportFailure).code,
        ImportFailureCode.encryptedLink,
      );
    }
  });

  test('files only offer one text shortcut for explicit review', () {
    const url = 'https://test.invalid/a%2Fb?token=a+b';
    const shortcut = '[InternetShortcut]\r\nURL=$url\r\n';
    expect(
      (ImportService.analyze(shortcut) as ImportSubscriptions).links.single.url,
      url,
    );
    expect(ImportService.singleSubscription(shortcut), isA<ImportFailure>());
    for (final invalid in [
      '${shortcut}url=https://another.invalid',
      '${shortcut}IconFile=executable',
      '[InternetShortcut]\nURL=file:///fixture',
      '[InternetShortcut]\nURL=trojan://demo@test.invalid:443',
      '[InternetShortcut]\nURL=$url\n$_link',
      '\x00$_link\n$_link',
    ]) {
      expect(ImportService.analyze(invalid), isA<ImportFailure>());
    }
  });

  test('VMess URI keeps transport security separate from its cipher', () {
    final node = _node('vmess://demo@test.invalid:443?security=tls&type=ws');
    expect((node.outbound.settings as VmessSettings).security, 'auto');
    expect(node.outbound.stream.security.type, SecurityType.tls);
    final old = _node('vmess://demo@test.invalid:443?security=tls&aid=1');
    expect(old.issues, contains(NodeIssue.vmessLegacyAlterId));
    final explicit = _node(
      'vmess://demo@test.invalid:443?security=tls&scy=aes-128-gcm',
    );
    expect(
      (explicit.outbound.settings as VmessSettings).security,
      'aes-128-gcm',
    );
  });

  test('VMess XHTTP and Reality extensions survive a v2rayN round trip', () {
    final source =
        'vmess://demo@test.invalid:443?security=tls&type=xhttp'
        '&pcs=${'ab' * 32}&vcn=verify.invalid&ech=fixture&sit=number&sil=10'
        '&fm=${Uri.encodeComponent('{"tcp":[]}')}';
    final n = _node(source);
    final encoded = LinkEncoder.encode(n);
    final decoded = _node(encoded);
    expect(decoded.outbound, n.outbound);
    expect(decoded.outbound.stream.xhttpExtra, {
      'sessionIDTable': 'number',
      'sessionIDLength': '10',
    });
    final reality = _node(
      'vmess://demo@test.invalid:443?security=reality&type=xhttp'
      '&pbk=example&sid=1234&pqv=demo',
    );
    expect(_node(LinkEncoder.encode(reality)).outbound, reality.outbound);
    for (final fields in [
      {'net': 'xhttp', 'extra': <Object?>[]},
      {
        'net': 'xhttp',
        'extra': {'sessionIDLength': 10},
      },
      {'net': 'kcp', 'tti': '0'},
      {'net': 'ws', 'tls': 'reality'},
      {'net': 'ws', 'aid': 'broken'},
    ]) {
      final raw = jsonEncode({
        'add': 'example.invalid',
        'port': 443,
        'id': 'demo',
        ...fields,
      });
      expect(
        LinkParser.parse('vmess://${TextCodecs.toBase64(raw)}'),
        isA<LinkRejected>(),
      );
    }
  });

  test('TLS pin chains and peer-name aliases survive URI, VMess JSON and full profiles', () {
    final first = 'ab' * 32;
    final second = List.filled(32, 'CD').join(':');
    final pins = '$first,$second';
    const names = 'first.invalid,second.invalid';
    String vmess(Map<String, Object?> fields) =>
        'vmess://${TextCodecs.toBase64(jsonEncode({'add': 'node.invalid', 'port': 443, 'id': 'demo', 'tls': 'tls', ...fields}))}';
    String profile(Object pin) => jsonEncode({
      'outbounds': [
        {
          'protocol': 'trojan',
          'settings': {
            'address': 'test.invalid',
            'port': 443,
            'password': 'demo',
          },
          'streamSettings': {
            'security': 'tls',
            'tlsSettings': {
              'pinnedPeerCertSha256': pin,
              'verifyPeerCertByName': names,
            },
          },
        },
      ],
    });
    final query =
        'pcn=${Uri.encodeComponent(names)}&pcs=${Uri.encodeComponent(pins)}';
    for (final source in [
      'trojan://demo@test.invalid:443?$query',
      'vless://demo@test.invalid:443?security=tls&$query&vcn=$names',
      'vmess://demo@test.invalid:443?security=tls&$query',
      'hy2://demo@test.invalid:443?$query',
      vmess({'pcs': pins, 'pcn': names}),
    ]) {
      final node = _node(source);
      final out = OutboundBuilder.build(node);
      final tls = (out['streamSettings']! as Map)['tlsSettings']! as Map;
      expect(tls['pinnedPeerCertSha256'], pins);
      expect(tls['verifyPeerCertByName'], names);
      expect(_node(LinkEncoder.encode(node)).outbound, node.outbound);
    }
    expect(ImportService.analyze(profile(pins)), isA<ImportNodes>());
    for (final invalid in [
      'AA:BB',
      '$pins,01',
      '${first}0',
      'zz' * 32,
      ',,',
      '::::',
    ]) {
      expect(
        LinkParser.parse('trojan://demo@test.invalid:443?pcs=$invalid'),
        isA<LinkRejected>(),
      );
      expect(
        LinkParser.parse('hy2://demo@test.invalid:443?pinSHA256=$invalid'),
        isA<LinkRejected>(),
      );
      expect(LinkParser.parse(vmess({'pcs': invalid})), isA<LinkRejected>());
      expect(ImportService.analyze(profile(invalid)), isA<ImportFailure>());
    }
    expect(ImportService.analyze(profile([first])), isA<ImportFailure>());
    for (final source in [
      vmess({'vcn': 'one.invalid', 'pcn': 'two.invalid'}),
      vmess({'pcn': <Object?>[]}),
      'trojan://demo@test.invalid:443?pcn=one.invalid&vcn=two.invalid',
      'hy2://demo@test.invalid:443?pcn=one.invalid&vcn=two.invalid',
      'trojan://demo@test.invalid:443?pcn=one.invalid%0d%0aevil',
    ]) {
      expect(LinkParser.parse(source), isA<LinkRejected>());
    }
  });

  test('bounded input and ambiguous aliases are rejected before expansion', () {
    expect(
      LinkParser.parse('$_link${'a' * (1024 * 1024)}'),
      isA<LinkRejected>(),
    );
    expect(
      LinkParser.parse('trojan://demo@test.invalid:443?${'x=1&' * 513}'),
      isA<LinkRejected>(),
    );
    for (final link in [
      'happ://add?url=https://panel.invalid/&name=one&remarks=other',
      'pvpnass://add?url=https://panel.invalid&name=title%0aevil',
      'hiddify://import/https://a.invalid%0d%0a',
    ]) {
      expect(ImportService.analyze(link), isA<ImportFailure>());
    }
    for (final link in [
      'http://user:%ff@test.invalid:8080',
      'http://user:%0d%0a@test.invalid:8080',
      'socks://real.invalid:443/path@other.invalid:443',
      'vmess://demo@test.invalid:443?aid=0&alterId=1',
      'trojan://demo@test.invalid:443?type=ws&alpn=h2%0A',
    ]) {
      expect(LinkParser.parse(link), isA<LinkRejected>(), reason: 'unsafe URI');
    }
  });

  test('repeated extension fields survive editing, ALPN combines, '
      'conflicting transport and credentials fail closed', () {
    const node = 'vless://demo@test.invalid:443?security=tls';
    final parsed = _node(
      '$node&alpn=h2&alpn=http%2F1.1&future=A&future=B&flag#One',
    );
    expect(parsed.outbound.stream.security.alpn, ['h2', 'http/1.1']);
    expect(parsed.rawSource, contains('&future=A&future=B&flag'));
    expect(LinkEncoder.encode(parsed), contains('&future=A&future=B&flag'));
    for (final value in [
      '$node&security=none',
      '$node&type=tcp&network=xhttp',
      '$node&sni=front.invalid&peer=other.invalid',
      '$node&type=xhttp&extra=%7Bbad',
      '$node&type=ws&path=%0d%0a',
      'hy2://demo@test.invalid:443?obfs=unsupported',
      'hy2://demo@test.invalid:443?obfs=salamander',
      'socks://host%2fother:443',
      'socks://host%0afoo:443',
      'socks://[not-ip]:443',
      'socks://host:0x100',
    ]) {
      expect(LinkParser.parse(value), isA<LinkRejected>());
    }
  });

  test('legacy Shadowsocks preserves slash inside standard base64', () {
    final encoded = TextCodecs.toBase64(
      'aes-128-gcm:demo?+/💻@example.invalid:8443',
    );
    expect(encoded, contains('/'));
    for (final body in [encoded, '$encoded/']) {
      final s = _node('ss://$body#test').outbound.settings;
      expect((s as ShadowsocksSettings).password, 'demo?+/💻');
    }
  });

  test('SOCKS accepts one Base64 authority without nested import actions', () {
    const raw = 'user:p%40ss%252B@[2001:db8::1]:1080';
    for (final payload in [
      TextCodecs.toBase64(raw),
      TextCodecs.toBase64Url('socks5://$raw'),
      Uri.encodeComponent(TextCodecs.toBase64(raw)),
    ]) {
      final source = 'socks://$payload#Demo%20IPv6';
      final node = _node(source);
      expect(node.name, 'Demo IPv6');
      expect(node.rawSource, source);
      expect(node.summary.address, '2001:db8::1');
      expect(
        node.outbound.settings,
        const ProtocolSettings.socks(user: 'user', pass: 'p@ss%2B'),
      );
      expect(_node(LinkEncoder.encode(node)).outbound, node.outbound);
      expect(ImportService.analyze(source), isA<ImportNodes>());
    }
    for (final nested in [
      'https://user:pass@hidden.invalid:8080',
      'happ://add/https://other.invalid:443',
      'socks://${TextCodecs.toBase64Url(raw)}',
      'user:pass@hidden.invalid:8080\nuser:pass@other.invalid:8080',
      'user:pass@hidden.invalid:8080?security=tls',
      'user:pass@hidden.invalid:8080/unexpected',
    ]) {
      final source = 'socks://${TextCodecs.toBase64Url(nested)}';
      expect(LinkParser.parse(source), isA<LinkRejected>());
    }
  });

  test(
    'URL-escaped credentials survive exactly once, damaged ones are refused',
    () {
      final escaped = _node('http://user:%20aa%2520bb%20@node.invalid:8080');
      expect(
        escaped.outbound.settings,
        const ProtocolSettings.http(user: 'user', pass: ' aa%20bb '),
      );
      final trojan = _node('trojan://%20aa%2520bb%20@node.invalid:443');
      expect(
        (trojan.outbound.settings as TrojanSettings).password,
        ' aa%20bb ',
      );
      expect(_node(LinkEncoder.encode(trojan)).outbound, trojan.outbound);
      for (final bad in [
        'socks://@node.invalid:1080',
        'socks://user:bad%00value@node.invalid:1080',
        'socks://user:bad%ffvalue@node.invalid:1080',
        'trojan://bad%ff@node.invalid:443',
        'hy2://bad%0d%0a@node.invalid:443',
        'ss://aes-128-gcm:bad%00@node.invalid:443',
      ]) {
        expect(LinkParser.parse(bad), isA<LinkRejected>());
      }
    },
  );

  test('unsupported engines, masked WireGuard and unsafe link options do not downgrade', () {
    for (final scheme in ['awg', 'amneziawg', 'tuic', 'hysteria', 'ssr']) {
      expect(
        (LinkParser.parse(
          '$scheme://demo@test.invalid:443',
        ) as LinkRejected).reason,
        EntryFailureReason.unsupportedScheme,
      );
    }
    for (final uri in [
      for (final option in [
        'Jc=5',
        'jMIN=25',
        'H1=12',
        'i5=abc',
        'S3=44',
        'reserved=1,2',
        'keepalive=65536',
        'mtu=123',
        'type=awg',
      ])
        'wg://demo@test.invalid:51820?publickey=demo&$option',
      'ss://aes-128-gcm:demo@test.invalid:443?type=grpc',
      'socks://test.invalid:1080?security=tls',
      'vless://demo@test.invalid:443?security=reality&pbk=example&type=ws',
      'trojan://demo@test.invalid:443?type=xhttp&mode=other',
      'vmess://demo@test.invalid:443?type=xhttp&mode=stream-one&extra=${Uri.encodeComponent('{"downloadSettings":{}}')}',
      for (final extra in [
        '{"downloadSettings":{"sockopt":{"dialerProxy":"external"}}}',
        '{"downloadSettings":{"tlsSettings":{"masterKeyLog":"somefile"}}}',
        '{"sessionIDTable":"Base62","SessionIDLength":65535}',
        '{"useBrowserForwarding":true}',
      ])
        'trojan://demo@test.invalid:443?type=xhttp&extra=${Uri.encodeComponent(extra)}',
      'hy2://demo@test.invalid:443?fm=${Uri.encodeComponent('{"udp":[{"type":"script","settings":{"script":"noop"}}]}')}',
    ]) {
      expect(LinkParser.parse(uri), isA<LinkRejected>());
    }
  });

  test('XHTTP and mKCP fields reach matching transport settings', () {
    final xhttp = _node(
      'trojan://demo@test.invalid:443?type=splithttp&sit=Base62&sil=10-20',
    );
    final xout = OutboundBuilder.build(xhttp)['streamSettings']! as Map;
    expect(xout['xhttpSettings'], containsPair('sessionIDTable', 'Base62'));
    expect(xout['xhttpSettings'], containsPair('sessionIDLength', '10-20'));
    final kcp = _node('vmess://demo@test.invalid:443?type=kcp&mtu=1350&tti=30');
    final kout = OutboundBuilder.build(kcp)['streamSettings']! as Map;
    expect(kout['kcpSettings'], {'mtu': 1350, 'tti': 30});
    expect(_node(LinkEncoder.encode(kcp, vmessUri: true)).extra, kcp.extra);
    for (final value in [
      'type=kcp&tti=1001',
      'type=kcp&mtu=20',
      'type=kcp&mtu=1200&MTU=1400',
      'type=xhttp&sit=Base62&sil=20-10',
      'type=xhttp&sit=Base62&sil=2',
      'type=xhttp&sit=hex&sil=65535',
      'type=xhttp&sit=hex&sil=15&extra=%7B%22sessionIDLength%22%3A12%7D',
    ]) {
      expect(
        LinkParser.parse('trojan://demo@test.invalid:443?$value'),
        isA<LinkRejected>(),
      );
    }
  });

  test('mixed multiline JSON, Base64 records and URI stay in source order', () {
    final pretty = const JsonEncoder.withIndent('  ').convert(_config);
    final legacy = TextCodecs.toBase64Url('socks://unit.invalid:1080#Last');
    for (final lines in [
      '$_link\n$pretty\n$legacy',
      '$pretty\r\n$_link\r\n$legacy',
      '${jsonEncode([_config])}\r$_link\r$legacy',
      '${jsonEncode({
        'profiles': [_config],
      })}\n$_link\n$legacy',
    ]) {
      for (final body in [lines, TextCodecs.toBase64Url('\ufeff$lines')]) {
        final parsed = SubscriptionParser.parse(body);
        expect(parsed.failures, isEmpty);
        expect(parsed.nodes, hasLength(3));
        expect(parsed.nodes.last.node.name, 'Last');
        final node = parsed.nodes
            .map((e) => e.node)
            .whereType<XrayJsonNode>()
            .single;
        expect(node.config, _config);
      }
    }
  });

  test('damaged or oversized JSON cannot be reinterpreted as nested links', () {
    final raw = jsonEncode(_config);
    for (final value in [
      '{\n  "profiles":[\n$_link\n',
      '$raw\n{\n$_link\n',
      '{"remarks":"a", "remarks":"b",${raw.substring(1)}',
      '{"untrusted":1e9999,${raw.substring(1)}',
      '{"untrusted":${'[' * 90}0${']' * 90},${raw.substring(1)}',
      '<head>portal</head>\n$_link',
      '#header\n<html>\n$_link\n</html>',
    ]) {
      expect(
        () => SubscriptionParser.parse(value),
        throwsA(isA<SubscriptionFailure>()),
      );
    }
    expect(
      (ImportService.analyze(
        '$_link\nunknown://example.invalid',
      ) as ImportNodes).parsed.failures.single.reason,
      EntryFailureReason.unsupportedScheme,
    );
  });
}
