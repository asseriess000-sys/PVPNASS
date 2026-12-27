import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/parsers/link_encoder.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/data/parsers/wireguard_config.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/data/xray/outbound_builder.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';

String _key(int n) => base64.encode(List.filled(32, n));

String get _file =>
    '''
# Test-only data
# fallback-url: ignored
[Interface]
PrivateKey = ${_key(1)}
Address = 192.0.2.2/32, 2001:db8::2/128
DNS = 192.0.2.53, 2001:db8::53
MTU = 1280
[Peer]
PublicKey = ${_key(2)}
PresharedKey = ${_key(3)}
PersistentKeepalive = 25
AllowedIPs = 192.0.2.0/24, 2001:db8::/32
Endpoint = [2001:db8::1]:51820 # comments stay private
''';

LinkNode _node(String link) => (LinkParser.parse(link) as LinkParsed).node;
Map<String, Object?> _settings(LinkNode n) =>
    OutboundBuilder.build(n)['settings']! as Map<String, Object?>;
Map<String, Object?> _stream(
  LinkNode n, {
  bool fragment = false,
  LinkTuning tuning = LinkTuning.defaults,
}) =>
    OutboundBuilder.build(
          n,
          fragment: fragment,
          tuning: tuning,
        )['streamSettings']!
        as Map<String, Object?>;

void main() {
  test(
    'WireGuard .conf, Base64 and deep link round trip via canonical storage',
    () {
      final encoded = base64.encode(utf8.encode(_file));
      for (final source in [
        _file,
        '\ufeff${_file.replaceAll('\n', '\r\n')}',
        encoded,
        'incy://import/$encoded',
      ]) {
        final result = ImportService.analyze(source) as ImportNodes;
        expect(result.parsed.format, SubscriptionFormat.wireguardConfig);
        final node = result.parsed.nodes.single.node as LinkNode;
        expect(node.rawSource, startsWith('wireguard://'));
        expect(node.rawSource, isNot(contains('comments')));
        expect(node.rawSource, isNot(contains('fallback-url')));
        expect(node.name, isNot(contains('Test-only')));
        expect(_node(node.rawSource).outbound, node.outbound);
        expect(_node(LinkEncoder.encode(node)).outbound, node.outbound);
        final settings = _settings(node);
        expect(settings['noKernelTun'], isTrue);
        expect(settings['address'], ['192.0.2.2/32', '2001:db8::2/128']);
        expect(settings['remoteDNS'], ['192.0.2.53', '2001:db8::53']);
        expect(settings.containsKey('dns'), isFalse);
        expect(settings['mtu'], 1280);
        final peer =
            (settings['peers']! as List<Object?>).single!
                as Map<String, Object?>;
        expect(peer['endpoint'], '[2001:db8::1]:51820');
        expect(peer['allowedIPs'], ['192.0.2.0/24', '2001:db8::/32']);
        expect(peer['keepAlive'], 25);
        expect(peer['preSharedKey'] == _key(3), isTrue);
        expect(peer['publicKey'] == _key(2), isTrue);
        expect(settings['secretKey'] == _key(1), isTrue);
      }
      final comments = <String>[];
      SubscriptionParser.parse(_file, onComment: comments.add);
      expect(comments, isEmpty);
    },
  );

  test(
    'WireGuard accepts a DNS hostname as endpoint with optional fields omitted',
    () {
      final simple = _file
          .replaceAll(RegExp('^(DNS|PresharedKey|MTU).*', multiLine: true), '')
          .replaceFirst('192.0.2.2/32, 2001:db8::2/128', '192.0.2.2')
          .replaceFirst('[2001:db8::1]', 'wg.example.invalid')
          .replaceFirst('25\nAllowedIPs', 'off\nAllowedIPs')
          .replaceFirst('192.0.2.0/24, 2001:db8::/32', '0.0.0.0/0, ::/0');
      final node = _node(WireguardConfig.toLink(simple));
      final wg = node.outbound.settings as WireguardSettings;
      expect(node.outbound.address, 'wg.example.invalid');
      expect(wg.addresses, ['192.0.2.2/32']);
      expect(wg.allowedIPs, ['0.0.0.0/0', '::/0']);
      expect(wg.keepAlive, 0);
      expect(_settings(node).containsKey('remoteDNS'), isFalse);
      expect(wg.preSharedKey, isNull);
      expect(wg.mtu, isNull);
    },
  );

  test('unrecognized extensions, commands, malformed addresses or keys reject the whole document', () {
    for (final file in [
      for (final field in [
        'PreUp',
        'PostUp',
        'PreDown',
        'PostDown',
        'Table',
        'ListenPort',
        'SaveConfig',
        'Jc',
        'I1',
        'Unknown',
      ])
        _file.replaceFirst('[Peer]', '$field = not-a-command\n[Peer]'),
      '$_file\n[Peer]\nPublicKey = ${_key(3)}',
      '$_file\n[Device]',
      '$_file\nEndpoint=duplicate.invalid:123',
      '$_file\nsocks://extra.invalid:123',
      'socks://extra.invalid:123\n$_file',
      _file.replaceFirst('AllowedIPs', '# AllowedIPs'),
      _file.replaceFirst('192.0.2.0/24', '192.0.2.0/33'),
      _file.replaceFirst('192.0.2.0/24', '192.0.2.0'),
      _file.replaceFirst('192.0.2.0/24', '192.0.2.0/24,'),
      _file.replaceFirst(_key(1), _key(0)),
      _file.replaceFirst(_key(2), 'bad'),
      _file.replaceFirst('1280', '800'),
      _file.replaceFirst('25\nAllowedIPs', '-1\nAllowedIPs'),
      _file.replaceFirst('51820', '65536'),
      _file.replaceFirst('[2001:db8::1]', 'user@host.invalid'),
      _file.replaceFirst('[2001:db8::1]', '127.0.0.1'),
      for (final bad in [
        'https://example.invalid',
        '::1',
        '::ffff:127.0.0.1',
        'fd00::1%net',
        '::',
        '255.255.255.255',
        '192.0.2.1:53',
        '192.0.2.1,' * 5,
      ])
        _file.replaceFirst('192.0.2.53', bad),
      '$_file#${'x' * WireguardConfig.maxBytes}',
    ]) {
      for (final input in [file, base64.encode(utf8.encode(file))]) {
        final rejected = ImportService.analyze(input);
        expect(rejected, isA<ImportFailure>());
        expect(
          (rejected as ImportFailure).code,
          ImportFailureCode.wireguardConfig,
        );
      }
    }
  });

  test('multiple complete WireGuard profiles stay separate and atomic', () {
    final other = _file
        .replaceFirst('[2001:db8::1]', 'test.invalid')
        .replaceFirst(_key(1), _key(4));
    final text = '$_file\n$other';
    for (final body in [text, base64Url.encode(utf8.encode(text))]) {
      final parsed = (ImportService.analyze(body) as ImportNodes).parsed;
      expect(parsed.format, SubscriptionFormat.wireguardConfig);
      expect(parsed.nodes.map((e) => e.node.summary.address), [
        '2001:db8::1',
        'test.invalid',
      ]);
      expect(parsed.nodes.last.node.rawSource, isNot(contains('fallback-url')));
      expect(parsed.nodes.last.node.rawSource, isNot(contains(_key(1))));
    }
    for (final bad in [
      '$_file\n[Interface]',
      '$_file\n$other\nPostUp=unsupported',
      '$_file\n${other.replaceFirst('[Peer]', 'Jc=5\n[Peer]')}',
      '$_file\n[Peer]\n$other',
    ]) {
      expect(
        (ImportService.analyze(bad) as ImportFailure).code,
        ImportFailureCode.wireguardConfig,
      );
    }
  });

  test('wrong UDP or TCP mask shape is rejected before config generation', () {
    for (final prefix in [
      'hy2://demo@server.invalid:443?',
      'trojan://demo@server.invalid:443?type=kcp&',
      'trojan://demo@server.invalid:443?',
    ]) {
      for (final value in [
        '{"udp":{}}',
        '{"udp":null}',
        '{"tcp":[0]}',
        '{"udp":[{}]}',
        '{"udp":[{"type":"udphop","settings":"bad"}]}',
        '{"quicParams":false}',
        '{"udp":"bad"}',
        '{"udp":1}',
      ]) {
        expect(
          LinkParser.parse('${prefix}fm=${Uri.encodeComponent(value)}'),
          isA<LinkRejected>(),
        );
      }
    }
  });
  const hy = 'hy2://demo@server.invalid:443?mport=443,5000-5200';
  test(
    'Hysteria2 round trip with speed and hopping produces explicit Xray units',
    () {
      final n = _node('$hy&mportHopInt=15&up=12&down=25');
      final mask = _stream(n)['finalmask']! as Map<String, Object?>;
      expect(mask['quicParams'], {
        'brutalUp': '12 Mbps',
        'brutalDown': '25 Mbps',
      });
      expect(mask['udp'], [
        {
          'type': 'udphop',
          'settings': {
            'mode': 'intervalRemote',
            'remotePorts': '443,5000-5200',
            'interval': 15,
          },
        },
      ]);
      expect(_node(LinkEncoder.encode(n)).outbound, n.outbound);
      for (final bad in [
        'up=-1',
        'up=10&up=12',
        'down=100001',
        'down=1.5',
        'mportHopInt=4',
        'mportHopInt=86401',
        'mport=555',
      ]) {
        expect(LinkParser.parse('$hy&$bad'), isA<LinkRejected>());
      }
      for (final ports in ['-1', '65536', '300-200', '443,', '443,1-65535']) {
        expect(
          LinkParser.parse('hy2://demo@server.invalid:443?mport=$ports'),
          isA<LinkRejected>(),
        );
      }
    },
  );
  test('explicit masks and congestion mode take precedence over Hysteria shorthand', () {
    for (final mode in ['bbr', 'reno', 'brutal']) {
      final mask = {
        'quicParams': {'congestion': mode, 'brutalUp': '8 Mbps'},
        'udp': [
          {
            'type': 'udphop',
            'settings': {
              'mode': 'intervalRemote',
              'remotePorts': '443',
              'interval': 35,
            },
          },
        ],
      };
      final n = _node(
        '$hy&mportHopInt=15&up=12&fm=${Uri.encodeComponent(jsonEncode(mask))}',
      );
      expect(_stream(n)['finalmask'], mask);
    }
  });
  test('per-server fragment values require consent and respect explicit personal defaults', () {
    const base = 'trojan://demo@server.invalid:443?security=tls';
    final n = _node(
      '$base&fragmentLength=20-30&fragmentInterval=2-8&fragmentPackets=tlshello',
    );
    expect(_stream(n).containsKey('finalmask'), isFalse);
    Map<String, Object?> fragment(
      LinkNode node, [
      Map<String, String> prefs = const {},
    ]) {
      final stream = _stream(
        node,
        fragment: true,
        tuning: LinkTuning.read(prefs),
      );
      final mask = stream['finalmask']! as Map<String, Object?>;
      final tcp =
          (mask['tcp']! as List<Object?>).single! as Map<String, Object?>;
      return tcp['settings']! as Map<String, Object?>;
    }

    expect(fragment(n), {
      'packets': 'tlshello',
      'length': '20-30',
      'delay': '2-8',
    });
    expect(
      fragment(n, {LinkTuning.lengthKey: '100-200', LinkTuning.delayKey: '0'}),
      fragment(_node(base)),
    );
    expect(
      fragment(_node('$base&fragmentLength=30-20')),
      fragment(_node(base)),
    );
    expect(
      fragment(_node('$base&fragmentLength=20-30&fragmentPackets=all')),
      fragment(_node(base)),
    );
    for (final fields in [
      'fragment=20-30,2-8,tlshello',
      'fragment=tlshello%2C20-30%2C2-8',
    ]) {
      final compact = _node('$base&$fields');
      expect(_stream(compact).containsKey('finalmask'), isFalse);
      expect(fragment(compact), fragment(n));
      expect(fragment(_node(LinkEncoder.encode(compact))), fragment(n));
    }
    for (final parts in ['4', '2-8']) {
      final request = _node('$base&fragment=24,2,tlshello,$parts');
      expect(fragment(request), {
        'packets': 'tlshello',
        'length': '24',
        'delay': 2,
        'maxSplit': int.tryParse(parts) ?? parts,
      });
      expect(
        fragment(request, {
          LinkTuning.lengthKey: '120',
          LinkTuning.delayKey: '0',
        }),
        {
          'packets': 'tlshello',
          'length': '120',
          'delay': 0,
          'maxSplit': int.tryParse(parts) ?? parts,
        },
      );
    }
    for (final invalid in [
      'fragment=20-30,2-8,all',
      'fragment=20-30,2-8,tlshello&fragmentInterval=2',
      'fragment=20-30,2-8,tlshello&fragment=21,3,tlshello',
      'fragmentLength=10&fragmentLength=25',
      'fragmentLength=20-30&fragmentDelay=3',
      'fragment=20-30,2-8,tlshello,0',
      'fragment=20-30,2-8,tlshello,256-257',
      'fragment=20-30,2-8,tlshello,100-3',
      'fragment=20,5,tlshello,1,2',
    ]) {
      expect(fragment(_node('$base&$invalid')), fragment(_node(base)));
    }
    final provider = _node(
      '$base&fragment=20,2,tlshello&fm=${Uri.encodeComponent('{"tcp":[]}')}',
    );
    expect(_stream(provider, fragment: true)['finalmask'], {
      'tcp': <Object?>[],
    });
  });
}
