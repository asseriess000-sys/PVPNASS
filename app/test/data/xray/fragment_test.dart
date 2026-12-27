import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/xray/xray_config_builder.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

import 'config_builder_golden_test.dart' as fixtures;

void main() {
  const inbound = LocalProxyInbound(
    socksPort: 20808,
    httpPort: 20809,
    auth: LocalAuth('pvpnass-fixture', 'fixture-local-password'),
  );
  const enabled = XrayConfigOptions(inbound: inbound, fragment: true);
  const defaults = XrayConfigOptions(inbound: inbound);
  LinkNode primary() =>
      fixtures.cases()['vless-raw-tls-fragment']!.$1() as LinkNode;

  test('only an opted-in TLS primary gets a ClientHello mask', () {
    final link = primary();
    final raw = link.rawSource;
    for (final node in [
      link,
      fixtures.link(
        raw
            .replaceFirst('vless://', 'vmess://')
            .replaceFirst('security=tls', 'security=tls&encryption=auto'),
      ),
      fixtures.link('trojan://fixture-pass@tls.example.com:443?security=tls'),
    ]) {
      expect(
        XrayConfigBuilder.buildJson(node, defaults),
        isNot(contains('finalmask')),
      );
      final cfg = AndroidProfile.build(node, {'vpn.fragment': 'on'});
      final main = (cfg['outbounds']! as List).first as Map;
      expect((main['streamSettings'] as Map)['finalmask'], {
        'tcp': [
          {
            'type': 'fragment',
            'settings': {
              'packets': 'tlshello',
              'length': '100-200',
              'delay': 0,
            },
          },
        ],
      });
      expect(
        jsonEncode(AndroidProfile.build(node, {})),
        isNot(contains('finalmask')),
      );
    }
    final config = XrayConfigBuilder.build(
      link,
      XrayConfigOptions(
        inbound: inbound,
        fragment: true,
        mux: true,
        selectors: [
          (
            group: SiteSelector.parse('other', 3, 'example.org'),
            node: primary(),
          ),
        ],
      ),
    );
    final outbound = (config['outbounds']! as List)
        .cast<Map<String, Object?>>();
    expect(outbound.first['mux'], containsPair('enabled', true));
    expect(jsonEncode(outbound.first), contains('tlshello'));
    expect(jsonEncode(outbound[1]), isNot(contains('finalmask')));
    expect(
      jsonEncode(XrayConfigBuilder.buildProbe(link, inbound, 20810)),
      isNot(contains('finalmask')),
    );
    expect(link.rawSource, raw);
    expect(link.outbound.stream.finalmask, isNull);
  });

  test(
    'custom masks, JSON, Vision, ECH and other transports stay unchanged',
    () {
      final raw = primary().rawSource.split('#').first;
      final mask = Uri.encodeComponent(
        '{"tcp":[{"type":"fragment","settings":{"length":"300-400","packets":"tlshello"}}]}',
      );
      for (final node in [
        for (final option in [
          'fm=$mask',
          'fm=invalid',
          'flow=xtls-rprx-vision',
          'headerType=http',
          'ech=fixture',
        ])
          fixtures.link('$raw&$option'),
        for (final name in [
          'vless-raw-reality-vision',
          'vless-raw-none-lan',
          'vless-ws-tls-earlydata',
          'vless-grpc-tls-multi',
          'vmess-kcp-header-seed',
          'hysteria2-salamander',
          'socks',
        ])
          fixtures.cases()[name]!.$1(),
      ]) {
        expect(
          XrayConfigBuilder.build(node, enabled),
          XrayConfigBuilder.build(node, defaults),
        );
      }
      final main =
          (XrayConfigBuilder.build(primary(), defaults)['outbounds']! as List)
                  .first
              as Map<String, Object?>;
      final profile = (fixtures.jsonNode() as XrayJsonNode).copyWith(
        config: {
          'outbounds': [main],
        },
        mainOutbound: main,
      );
      for (final respectRules in ['on', 'off']) {
        final settings = {'vpn.useProfileRules': respectRules};
        expect(
          AndroidProfile.build(profile, {
            ...settings,
            'vpn.fragment': 'on',
            'vpn.mux': 'on',
          }),
          AndroidProfile.build(profile, settings),
        );
      }
    },
  );
}
