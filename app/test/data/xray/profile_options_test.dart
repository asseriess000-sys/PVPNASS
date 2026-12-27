import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/xray/xray_config_builder.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';

import 'config_builder_golden_test.dart' as fixture;

typedef _Data = Map<String, Object?>;
List<_Data> _items(_Data source, String key) =>
    (source[key]! as List).cast<_Data>();
List<_Data> _rules(_Data config) =>
    _items(config['routing']! as _Data, 'rules');

void main() {
  test('private routing override preserves country bypass and DNS', () {
    for (final lan in LanPolicy.values) {
      final c = XrayConfigBuilder.build(
        fixture.fixture(2),
        XrayConfigOptions(
          inbound: const TunInbound(),
          lan: lan,
          routing: RoutingPreset.bypassLanRu,
          blockUdp: true,
          routeOnly: false,
        ),
      );
      final items = _rules(c);
      expect(items.first['port'], '53');
      final deny = items.singleWhere((r) => r['port'] == '1-52,54-65535');
      expect(deny['network'], 'udp');
      expect(deny['inboundTag'], ['tun-in']);
      expect(deny['outboundTag'], 'block');
      for (final part in ['geosite:private', 'geoip:private']) {
        final rule = items.singleWhere((r) => jsonEncode(r).contains(part));
        expect(
          rule['outboundTag'],
          lan == LanPolicy.proxy ? 'proxy' : 'direct',
        );
      }
      expect(
        items.singleWhere(
          (r) => jsonEncode(r).contains('geoip:ru'),
        )['outboundTag'],
        'direct',
      );
      expect(
        _items(c, 'inbounds').single['sniffing'],
        containsPair('routeOnly', false),
      );
    }
  });
  test('domain endpoint order is applied to connections, never to literal IP addresses', () {
    for (final ip in ServerIpOrder.values) {
      final options = XrayConfigOptions(
        inbound: const LocalProxyInbound(socksPort: 12089),
        ipOrder: ip,
      );
      final domain = XrayConfigBuilder.build(
        fixture.link('socks://domain.example.invalid:1080'),
        options,
      );
      final literal = XrayConfigBuilder.build(
        fixture.link('socks://192.0.2.1:1080'),
        options,
      );
      expect(
        jsonEncode(domain['outbounds']).contains(ip.strategy),
        ip != ServerIpOrder.auto,
      );
      expect(
        jsonEncode(domain['dns']).contains('full:domain.example.invalid'),
        ip != ServerIpOrder.auto,
      );
      expect(
        jsonEncode(literal['outbounds']),
        isNot(contains('domainStrategy')),
      );
      expect(jsonEncode(literal['dns']), isNot(contains('full:192.0.2.1')));
    }
  });
  test('panel JSON keeps order and DNS, only an explicit UDP policy limits its live inputs', () {
    final json = fixture.xrayJson('fixture');
    final out = _items(json, 'outbounds').toList();
    (out.first['streamSettings']! as _Data)['sockopt'] = {
      'domainStrategy': 'UseIP',
    };
    out.add({'protocol': 'blackhole', 'tag': 'pvpnass-deny-udp'});
    json['outbounds'] = out;
    final node = SubscriptionParser.parse(jsonEncode([json])).nodes.single.node;
    const set = {
      'android.inbound': 'combined',
      'vpn.lan': 'proxy',
      'vpn.routeOnly': 'off',
      'vpn.ipType': 'ipv4',
    };
    const auth = LocalAuth('fixture', 'fixture-secret');
    final old = AndroidProfile.build(node, set, proxyAuth: auth);
    final config = AndroidProfile.build(node, {
      ...set,
      'vpn.blockUdp': 'on',
    }, proxyAuth: auth);
    final inputs = _items(config, 'inbounds');
    expect(inputs, hasLength(3));
    expect(
      inputs.every((i) => (i['sniffing']! as _Data)['routeOnly'] == true),
      isTrue,
    );
    final newRules = _rules(config);
    expect(newRules.skip(1), _rules(old));
    expect(newRules.first['inboundTag'], inputs.map((i) => i['tag']).toList());
    expect(newRules.first['outboundTag'], 'pvpnass-deny-udp-1');
    expect(_items(config, 'outbounds').last['protocol'], 'blackhole');
    expect(config['dns'], old['dns']);
    expect(jsonEncode(config['outbounds']), isNot(contains('UseIPv4v6')));
  });
  test(
    'empty socket set fails closed and HTTP can have a distinct password',
    () {
      final node = fixture.fixture(2);
      _Data build(LocalProxyInbound inbound) =>
          XrayConfigBuilder.build(node, XrayConfigOptions(inbound: inbound));
      expect(
        () => build(const LocalProxyInbound(socksPort: 0)),
        throwsFormatException,
      );
      const auth = LocalAuth('socks', 'fixture-socks');
      const http = LocalAuth('http', 'fixture-http');
      for (final port in [0, 10808]) {
        final conf = build(
          LocalProxyInbound(
            socksPort: port,
            httpPort: 10809,
            auth: auth,
            httpAuth: http,
          ),
        );
        final inputs = _items(conf, 'inbounds');
        expect(
          _rules(conf).first['inboundTag'],
          inputs.map((i) => i['tag']).toList(),
        );
        expect(jsonEncode(inputs.last), contains(http.password));
        expect(jsonEncode(inputs.last), isNot(contains(auth.password)));
        expect(inputs.length, port == 0 ? 1 : 2);
        if (port > 0) expect(jsonEncode(inputs.first), contains(auth.password));
      }
    },
  );
}
