import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/import/manual_profile.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_description.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

const id = '31d7b516-a311-4732-bb89-000000000022';

ManualProfile sample(ProxyProtocol protocol) {
  final form = ManualProfile(protocol)
    ..change(ProfileField.address, 'profile.example.invalid')
    ..change(ProfileField.name, 'Test profile');
  String key(int value) => base64.encode(List.filled(32, value));
  switch (protocol) {
    case ProxyProtocol.vless:
    case ProxyProtocol.vmess:
      form.change(ProfileField.id, id);
    case ProxyProtocol.wireguard:
      form
        ..change(ProfileField.privateKey, key(1))
        ..change(ProfileField.peerKey, key(2))
        ..change(ProfileField.sharedKey, key(3))
        ..change(ProfileField.addresses, '192.0.2.2/32')
        ..change(ProfileField.dns, '192.0.2.53')
        ..change(ProfileField.keepAlive, '25')
        ..change(ProfileField.reserved, '10, 0, 1');
    case ProxyProtocol.shadowsocks:
    case ProxyProtocol.trojan:
      form.change(ProfileField.password, 'test:@+ /%&?#🔒');
    case ProxyProtocol.hysteria2:
      form
        ..change(ProfileField.password, 'test:@+ /%&?#🔒')
        ..change(ProfileField.obfsPassword, 'example')
        ..change(ProfileField.hopPorts, '443,2000-2010')
        ..change(ProfileField.hopInterval, '10')
        ..change(ProfileField.up, '100')
        ..change(ProfileField.down, '150');
    case ProxyProtocol.socks:
    case ProxyProtocol.http:
      form
        ..change(ProfileField.user, 'example')
        ..change(ProfileField.password, 'test:@+ /%&?#🔒');
  }
  return form;
}

LinkNode _node(String source) => (LinkParser.parse(source) as LinkParsed).node;

void main() {
  for (final p in ProxyProtocol.values) {
    test('${p.name} → import → edit → import with the same credentials', () {
      final n = sample(p).finish();
      expect(n.summary.protocol, p.xrayName);
      final imported = ImportService.analyze(n.rawSource) as ImportNodes;
      final data = imported.parsed.nodes.single.node;
      expect(data == n, isTrue);
      final edit = ManualProfile.fromNode(data)!;
      expect(identical(edit.finish(), data), isTrue);
      edit
        ..change(ProfileField.name, 'Проверка + 🔵')
        ..change(ProfileField.address, '[2001:db8::1]')
        ..change(ProfileField.port, '1234');
      final next = edit.finish();
      expect(next.name, 'Проверка + 🔵');
      expect(next.summary.address, '2001:db8::1');
      expect(next.summary.port, 1234);
      final reopened = ManualProfile.fromNode(next)!;
      for (final f in edit.credentials) {
        expect(edit.value(f) == reopened.value(f), isTrue, reason: f.name);
      }
    });
  }
  for (final p in [
    ProxyProtocol.vless,
    ProxyProtocol.vmess,
    ProxyProtocol.trojan,
  ]) {
    for (final network in [
      'tcp',
      'ws',
      'grpc',
      'xhttp',
      'httpupgrade',
      'kcp',
    ]) {
      test('${p.name} $network only offers compatible security choices', () {
        final form = sample(p)..change(ProfileField.network, network);
        final allowed = const {'tcp', 'grpc', 'xhttp'}.contains(network);
        expect(
          form.choices(ProfileField.security)!.contains('reality'),
          allowed,
        );
        if (form.transport.contains(ProfileField.path)) {
          form.change(ProfileField.path, '/endpoint?ed=2048');
        }
        if (network == 'grpc') {
          form.change(ProfileField.service, 'example');
        }
        if (network == 'kcp') {
          form.change(ProfileField.header, 'srtp');
        }
        expect(form.finish().summary.security, 'tls');
        if (allowed) {
          form
            ..change(ProfileField.security, 'reality')
            ..change(ProfileField.sni, 'site.example.invalid')
            ..change(
              ProfileField.publicKey,
              base64Url.encode(List.filled(32, 1)).replaceAll('=', ''),
            )
            ..change(ProfileField.shortId, 'ffeedd');
          expect(form.finish().summary.security, 'reality');
          form.change(ProfileField.network, 'ws');
          expect(form.finish().summary.security, 'tls');
        }
      });
    }
  }
  test('changing a URI preserves duplicate extensions, headers and server caption', () {
    final caption = TextCodecs.toBase64('Тест');
    final json = Uri.encodeComponent('{"User-Agent":"Example"}');
    final node = _node(
      'vless://$id@a.example.invalid:443/custom?type=ws&security=tls&'
      'peer=old.invalid&path=%2Fa&headers=$json&heartbeatPeriod=18&'
      'unknown=A+B&unknown=2&empty=&flag&raw=%FF#Example?serverDescription=$caption',
    );
    final form = ManualProfile.fromNode(node)!
      ..change(ProfileField.name, 'Name + &')
      ..change(ProfileField.address, 'b.example.invalid')
      ..change(ProfileField.sni, 'new.invalid');
    final result = form.finish() as LinkNode;
    expect(
      result.rawSource,
      contains('unknown=A+B&unknown=2&empty=&flag&raw=%FF'),
    );
    expect(result.rawSource, contains(':443/custom?'));
    expect(result.rawSource, contains('headers=$json&heartbeatPeriod=18'));
    expect(result.rawSource, isNot(contains('old.invalid')));
    expect(result.outbound.stream.security.serverName, 'new.invalid');
    expect(ServerDescription.fromLink(result.rawSource), 'Тест');
  });
  test(
    'VMess keeps extra nested JSON fields and ignores no ambiguous objects',
    () {
      final map = <String, Object?>{
        'add': 'old.invalid',
        'port': 443,
        'net': 'ws',
        'type': 'none',
        'id': id,
        'ps': 'Example',
        'tls': 'tls',
        'custom': {
          'flags': [true, 42],
        },
        'headers': {'User-Agent': 'Example'},
        'future': false,
      };
      String link(String text) =>
          'vmess://${TextCodecs.toBase64(text)}?x-flag=1#test';
      final node = _node(link(jsonEncode(map)));
      final form = ManualProfile.fromNode(node)!
        ..change(ProfileField.address, 'new.invalid');
      final result = form.finish();
      final json = TextCodecs.base64Text(
        result.rawSource.substring(8).split('?').first,
      )!;
      expect(Json.tryDecode(json), {...map, 'add': 'new.invalid'});
      expect(result.rawSource, endsWith('?x-flag=1#test'));
      final ambiguous = _node(
        link('{"add":"a.invalid","add":"b.invalid","port":443,"id":"$id"}'),
      );
      final blocked = ManualProfile.fromNode(ambiguous)!
        ..change(ProfileField.name, 'new');
      expect(blocked.finish, throwsA(isA<ProfileError>()));
    },
  );
  test('HTTP means a local Xray JSON node, never a subscription request', () {
    final node =
        (sample(ProxyProtocol.http)
                  ..change(ProfileField.security, 'tls')
                  ..change(ProfileField.sni, 'test.invalid'))
                .finish()
            as XrayJsonNode;
    expect(node.summary.security, 'tls');
    expect(ImportService.analyze(node.rawSource), isA<ImportNodes>());
    final complex = SubscriptionParser.parse(
      jsonEncode({
        ...node.config,
        'dns': {
          'servers': ['localhost'],
        },
      }),
    ).nodes.single.node;
    expect(ManualProfile.fromNode(complex), isNull);
  });
  test('provider finalmask, XHTTP fields and VMess extensions survive simple edits', () {
    final extra = Uri.encodeComponent(
      '{"noSSEHeader":true,"xPaddingBytes":"80-100"}',
    );
    final mask = Uri.encodeComponent('{"tcp":[]}');
    final pin = '12' * 32;
    for (final p in ['vless', 'vmess']) {
      final node = _node(
        '$p://$id@old.invalid:443?security=tls&encryption=auto&type=xhttp&'
        'mode=packet-up&extra=$extra&fm=$mask&pcs=$pin&fp=chrome#Name',
      );
      final edit = ManualProfile.fromNode(node)!
        ..change(ProfileField.path, '/example');
      final result = edit.finish() as LinkNode;
      expect(
        result.outbound.stream ==
            node.outbound.stream.copyWith(path: '/example'),
        isTrue,
      );
      expect(
        result.rawSource,
        contains('extra=$extra&fm=$mask&pcs=$pin&fp=chrome'),
      );
    }
  });
  test(
    'simple edits allow a transport switch, provider options remain locked',
    () {
      final first = sample(ProxyProtocol.trojan).finish();
      final simple = ManualProfile.fromNode(first)!;
      expect(simple.locked(ProfileField.network), isFalse);
      simple
        ..change(ProfileField.network, 'ws')
        ..change(ProfileField.path, '/test');
      final ws = simple.finish() as LinkNode;
      expect(ws.outbound.stream.path, '/test');
      final decorated = ManualProfile.fromNode(ws)!;
      expect(decorated.locked(ProfileField.network), isTrue);
      decorated.change(ProfileField.network, 'tcp');
      expect(decorated.finish, throwsA(isA<ProfileError>()));
      final simpleHttp =
          ManualProfile.fromNode(sample(ProxyProtocol.http).finish())!
            ..change(ProfileField.security, 'tls')
            ..change(ProfileField.sni, 'http.example.invalid');
      expect(simpleHttp.finish().summary.security, 'tls');
    },
  );
  test('only an exact local HTTP wizard record follows personal routes', () {
    const prefs = {'vpn.useProfileRules': 'on', 'vpn.routing': 'bypassLan'};
    final node = sample(ProxyProtocol.http).finish() as XrayJsonNode;
    final own = ProviderOptions.forNodeConnection(prefs, null, node);
    final provider = ProviderOptions.forNodeConnection(prefs, 42, node);
    expect(own['vpn.useProfileRules'], 'off');
    expect(provider['vpn.useProfileRules'], 'on');
    expect(prefs['vpn.useProfileRules'], 'on');
    for (final config in [
      Map.of(node.config)..remove('meta'),
      {
        ...node.config,
        'routing': {'rules': <Object?>[]},
      },
      {
        ...node.config,
        'dns': {
          'servers': ['localhost'],
        },
      },
      {
        ...node.config,
        'meta': {'pvpnassManualHttp': 1, 'other': true},
      },
    ]) {
      final changed = node.copyWith(config: config);
      expect(
        ProviderOptions.forNodeConnection(
          prefs,
          null,
          changed,
        )['vpn.useProfileRules'],
        'on',
      );
    }
    final local = AndroidProfile.build(node, own);
    final supplied = AndroidProfile.build(node, provider);
    expect(jsonEncode(local['routing']), contains('geoip:private'));
    expect(jsonEncode(supplied['routing']), isNot(contains('geoip:private')));
  });
  test('Hysteria2 ports inside authority survive address changes', () {
    final node = _node(
      'hy2://example@a.invalid:443,2000-2010?mportHopInt=10#Example',
    );
    final edit = ManualProfile.fromNode(node)!
      ..change(ProfileField.address, 'b.invalid');
    expect(
      (edit.finish() as LinkNode).outbound.settings == node.outbound.settings,
      isTrue,
    );
  });
  test('invalid input never appears in error strings or drafts', () {
    for (final (protocol, field, bad) in [
      (ProxyProtocol.socks, ProfileField.address, 'private.invalid/a'),
      (ProxyProtocol.vmess, ProfileField.id, 'bad-uuid'),
      (ProxyProtocol.shadowsocks, ProfileField.password, 'abc\nexample'),
      (ProxyProtocol.wireguard, ProfileField.privateKey, 'invalid-key'),
      (
        ProxyProtocol.wireguard,
        ProfileField.addresses,
        '192.0.2.0/32\nPostUp=invalid',
      ),
      (ProxyProtocol.hysteria2, ProfileField.hopPorts, '443,80000'),
      (ProxyProtocol.http, ProfileField.name, 'https://private.invalid/a'),
      (ProxyProtocol.trojan, ProfileField.port, '70000'),
    ]) {
      final edit = sample(protocol)..change(field, bad);
      expect(edit.toString(), isNot(contains(bad)));
      expect(
        edit.finish,
        throwsA(
          isA<ProfileError>().having(
            (e) => e.toString(),
            'safe',
            isNot(contains(bad)),
          ),
        ),
      );
    }
  });
  test('plain VLESS to a public address is blocked before confirmation', () {
    final input = sample(ProxyProtocol.vless)
      ..change(ProfileField.security, 'none');
    expect(
      input.finish,
      throwsA(
        isA<ProfileError>().having(
          (e) => e.issue,
          'issue',
          NodeIssue.plaintextProhibited,
        ),
      ),
    );
  });
}
