import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/backup/backup_settings.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/windows/windows_vpn_engine.dart';
import 'package:pvpnass/data/vpn/windows/windows_xray_sidecar.dart';
import 'package:pvpnass/data/xray/xray_config_builder.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

import 'config_builder_golden_test.dart' as fixtures;

const _inbound = LocalProxyInbound(
  socksPort: 20808,
  httpPort: 20809,
  auth: LocalAuth('fixture-user', 'fixture-password'),
);
const Map<String, Object> _mux = {
  'enabled': true,
  'concurrency': 128,
  'xudpConcurrency': -1,
  'xudpProxyUDP443': 'skip',
};

Iterable<Object?> muxes(Map<String, Object?> config) =>
    Json.list(config['outbounds'])!
        .map((out) => Json.map(out)!['mux'])
        .nonNulls;

void main() {
  final cases = fixtures.cases();
  test(
    'Compatible profiles use actual Xray bounds and preserve private overrides',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final node = cases['vless-raw-tls-fragment']!.$1();
      const prefs = {
        'vpn.mux': 'on',
        'vpn.muxTcp': '512',
        'vpn.muxUdpMode': 'separate',
        'vpn.muxUdp': '200',
        'vpn.muxQuic': 'allow',
        'vpn.fragment': 'on',
        'vpn.fragmentLength': '128-224',
        'vpn.fragmentDelay': '1-4',
      };
      expect(
        BackupSettings.map(
          prefs,
          subscriptions: {},
          servers: {},
          selectorTargets: {},
          pictures: {},
        ),
        prefs,
      );
      final raw = node.rawSource;
      for (final config in [
        AndroidProfile.build(node, prefs),
        await buildWindowsProfile(db, node, {
          ...prefs,
          'vpn.mode': 'tun',
        }, const SidecarPorts(_inbound, 20810)),
      ]) {
        final first = Json.map(Json.list(config['outbounds'])!.first)!;
        expect(muxes(config).single, {
          'enabled': true,
          'concurrency': 512,
          'xudpConcurrency': 200,
          'xudpProxyUDP443': 'allow',
        });
        final stream = Json.map(first['streamSettings'])!;
        final masks = Json.map(stream['finalmask'])!;
        expect(Json.map(Json.list(masks['tcp'])!.single)!['settings'], {
          'packets': 'tlshello',
          'length': '128-224',
          'delay': '1-4',
        });
      }
      expect(raw, node.rawSource);
      expect(
        muxes(AndroidProfile.build(node, {...prefs, 'vpn.blockUdp': 'on'}))
            .single,
        {..._mux, 'concurrency': 512},
      );
      expect(
        muxes(
          AndroidProfile.build(node, {
            ...prefs,
            'vpn.muxUdpMode': 'shared',
            'vpn.muxQuic': 'reject',
          }),
        ).single,
        {
          ..._mux,
          'concurrency': 512,
          'xudpConcurrency': 0,
          'xudpProxyUDP443': 'reject',
        },
      );
      expect(
        muxes(AndroidProfile.build(node, {...prefs, 'vpn.muxUdpMode': 'skip'}))
            .single,
        {..._mux, 'concurrency': 512},
      );
      expect(
        muxes(AndroidProfile.build(node, {...prefs, 'vpn.mux': 'off'})),
        isEmpty,
      );
      expect(muxes(AndroidProfile.build(fixtures.jsonNode(), prefs)), isEmpty);
    },
  );
  test('Malformed numbers and arbitrary modes never reach Xray', () {
    const bad = {
      LinkTuning.tcpKey: '6',
      LinkTuning.udpKey: '1025',
      LinkTuning.udpModeKey: 'none',
      LinkTuning.quicKey: 'drop',
      LinkTuning.lengthKey: '0-4',
      LinkTuning.delayKey: '2-1',
    };
    for (final e in bad.entries) {
      expect(LinkTuning.valid(e.key, e.value), isFalse);
    }
    for (final v in ['', '-1', '1-3-7', '1--3', '01', '16385', '0xff', ' 40']) {
      expect(LinkTuning.valid(LinkTuning.lengthKey, v), isFalse);
    }
    final parsed = LinkTuning.read(bad);
    expect(parsed.tcp, 128);
    expect(parsed.udp, -1);
    expect(parsed.quic, 'skip');
    expect(parsed.length, '100-200');
    expect(parsed.delay, 0);
    expect(LinkTuning.valid(LinkTuning.delayKey, '0-1000'), isTrue);
    expect(LinkTuning.valid(LinkTuning.lengthKey, '1-16384'), isTrue);
    expect(LinkTuning.valid(LinkTuning.tcpKey, '1024'), isTrue);
    expect(LinkTuning.valid(LinkTuning.udpKey, '1'), isTrue);
  });
  test('Mux reaches both session builders but never changes probes', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    for (final name in ['vmess-raw-mux', 'vless-raw-tls-fragment']) {
      final node = cases[name]!.$1();
      final raw = node.rawSource;
      for (final enabled in [false, true]) {
        final prefs = <String, String>{if (enabled) 'vpn.mux': 'on'};
        final expected = [if (enabled) _mux];
        expect(muxes(AndroidProfile.build(node, prefs)), expected);
        for (final mode in ['tun', 'ports']) {
          final config = await buildWindowsProfile(db, node, {
            ...prefs,
            'vpn.mode': mode,
          }, const SidecarPorts(_inbound, 20810));
          expect(muxes(config), expected);
        }
      }
      expect(
        muxes(XrayConfigBuilder.buildProbe(node, _inbound, 20810)),
        isEmpty,
      );
      expect(node.rawSource, raw);
    }
  });

  test('Mux skips provider profiles, Vision, masks and other transports', () {
    final link = cases['vless-raw-tls-fragment']!
        .$1()
        .rawSource
        .split('#')
        .first;
    for (final option in [
      'flow=xtls-rprx-vision',
      'mux=off',
      'packetEncoding=xudp',
      'fm=invalid',
      'ech=fixture',
    ]) {
      final node = fixtures.link('$link&$option');
      expect(
        muxes(AndroidProfile.build(node, {'vpn.mux': 'on'})),
        isEmpty,
        reason: option,
      );
    }
    for (final name in [
      'vless-raw-reality-vision',
      'vless-ws-tls-earlydata',
      'vless-grpc-tls-multi',
      'vless-xhttp-tls-extra',
      'vmess-raw-http-header',
      'vmess-kcp-header-seed',
      'trojan-raw-tls-pinned',
      'socks',
      'xray-json-subscription-rules',
      'xray-json-own-rules',
    ]) {
      final (make, options) = cases[name]!;
      final node = make();
      final settings = <String, String>{
        if (!options.useSubscriptionRules) 'vpn.useProfileRules': 'off',
      };
      expect(
        AndroidProfile.build(node, {...settings, 'vpn.mux': 'on'}),
        AndroidProfile.build(node, settings),
        reason: name,
      );
    }
  });

  test('only the primary link receives Mux, never a site selector', () {
    final node = cases['vmess-raw-mux']!.$1() as LinkNode;
    final config = AndroidProfile.build(
      node,
      {'vpn.mux': 'on'},
      selectors: [
        (group: SiteSelector.parse('other', 7, 'example.org'), node: node),
      ],
    );
    expect(muxes(config), [_mux]);
    expect(Json.map(Json.list(config['outbounds'])!.first)!['mux'], _mux);
  });
}
