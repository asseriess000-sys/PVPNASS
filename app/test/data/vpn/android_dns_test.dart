import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/android_dns.dart';
import 'package:pvpnass/data/settings/routing_import.dart';
import 'package:pvpnass/data/settings/site_selectors.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

import '../xray/config_builder_golden_test.dart' as fixture;

const _bootstrap = 'https://9.9.9.9/dns-query';
const Map<String, Object?> _source = {
  'Name': 'Office',
  'ProxySites': ['full:secure.example.invalid'],
  'DirectSites': ['public.example.invalid'],
  'BlockSites': ['full:denied.example.invalid'],
  'RemoteDNSType': 'DoH',
  'RemoteDNSDomain': 'https://cloudflare-dns.com/dns-query',
  'RemoteDNSIP': '1.1.1.1',
  'DomesticDNSType': 'DoU',
  'DomesticDns': '8.8.8.8',
  'DnsHosts': {'tools.example.invalid': '9.9.9.9'},
  'FakeDNS': 'true',
};
final ServerNode _node = fixture.link('socks://node.example.invalid:1080');
typedef _Config = Map<String, Object?>;

List<_Config> _rules(_Config config) =>
    ((config['routing']! as Map)['rules']! as List).cast<_Config>();
List<Object?> _servers(_Config config) =>
    ((config['dns']! as Map)['servers']! as List).cast<Object?>();
ResolvedSelector _selector(SelectorAction action, String text) =>
    (group: SiteSelector.parse('Demo', null, text, action: action), node: null);

Future<void> _fixture(String name, _Config config) async {
  if (!const bool.fromEnvironment('PVPNASS_DNS_FIXTURES')) return;
  expect(
    (config['inbounds']! as List).cast<_Config>().first['protocol'],
    'tun',
  );
  final file = File('build/dns-fixtures/$name.json');
  await file.parent.create(recursive: true);
  await file.writeAsString(jsonEncode(config));
}

void main() {
  test('explicit resolvers accept public literals, never a userinfo, local target or secret', () {
    for (final ip in [
      '9.9.9.9',
      '2606:4700:4700::1111',
      '2001:4860:4860::8888',
    ]) {
      expect(AndroidDnsSettings.resolver(ip), ip);
    }
    for (final bad in [
      '0.0.0.0',
      '::',
      '::1',
      '::ffff:127.0.0.1',
      'fd64::1',
      'fe80::1',
      '2001:db8::1',
      '198.19.1.1',
      '198.51.100.1',
      '100.64.0.1',
      '10.1.1.1',
      '172.19.0.2',
      '127.0.0.1',
      '192.168.10.1',
      '2001:2:0:5056::1',
      '172.16.0.1',
      '255.255.255.255',
      'https://u@9.9.9.9/dns-query',
      'https://9.9.9.9/secret',
      '$_bootstrap#fragment',
      '$_bootstrap?key=fake',
      'https://dns.invalid/dns-query',
      'https+local://1.1.1.1/dns-query',
      'https://[::1]/dns-query',
      'https://9.9.9.9:8080/dns-query',
      'localhost',
      '0x01010101',
    ]) {
      expect(AndroidDnsSettings.resolver(bad), isNull, reason: bad);
    }
    expect(AndroidDnsSettings.resolver(_bootstrap), _bootstrap);
    expect(
      AndroidDnsSettings.resolver('https://[2606:4700:4700::1111]/dns-query'),
      isNotNull,
    );
  });
  test(
    'hosts accept exact bounded lines without aliases, duplicates or controls',
    () {
      expect(AndroidDnsSettings.parseHosts('WWW.example.invalid  1.1.1.1'), {
        'www.example.invalid': '1.1.1.1',
      });
      for (final text in [
        'x 1.1.1.1',
        '*.test.invalid 9.9.9.9',
        'test.invalid 172.19.0.1',
        'test.invalid 1.1.1.1\ntest.INVALID 8.8.8.8',
        'one.invalid\ta 1.1.1.1',
        'a.invalid 8.8.8.8\t',
        'a.invalid 8.8.8.8 b.invalid',
        'full:a.invalid 1.1.1.1',
        'a.invalid 1.1.1.1\n\u202eb.invalid 8.8.8.8',
        [for (var i = 0; i < 33; i++) 'd$i.invalid 1.1.1.1'].join('\n'),
      ]) {
        expect(AndroidDnsSettings.validHosts(text), isFalse);
      }
      expect(
        () => AndroidProfile.build(_node, {
          AndroidDnsSettings.hosts: 'node.example.invalid 9.9.9.9',
        }),
        throwsFormatException,
      );
    },
  );
  test('unrecognized DNS proposals keep safe routes and cannot be approved by accident', () {
    for (final value in <Map<String, Object?>>[
      {'FakeDNS': 'unknown'},
      {
        'DnsHosts': {'router.invalid': '127.0.0.1'},
      },
      {
        'DnsHosts': {'host.invalid 1.1.1.1\ninjected.invalid': '9.9.9.9'},
      },
      {'RemoteDNSDomain': 'https://example.invalid/secret'},
      {'RemoteDNSIP': '9.9.9.9'},
      {'DomesticDNSType': 'DoT'},
      {'DomesticDNSIP': '1.0.0.1'},
    ]) {
      final next = RoutingImport.parse(jsonEncode({..._source, ...value}));
      expect(next.androidDns, isNull);
      expect(next.groups, isNotEmpty);
      expect(next.ignored, contains('RemoteDNSDomain'));
    }
  });
  test('explicit bootstrap has its own direct tag and cannot fall back to another DNS', () async {
    final config = AndroidProfile.build(_node, {
      AndroidDnsSettings.bootstrap: _bootstrap,
      'dns.direct': '8.8.8.8',
      'vpn.ipType': 'ipv4',
    });
    final first = _servers(config).first! as Map;
    expect(first['address'], _bootstrap);
    expect(first['domains'], ['full:node.example.invalid']);
    expect(first['skipFallback'], isTrue);
    expect((config['dns']! as Map)['disableFallbackIfMatch'], isTrue);
    expect(_rules(config).first, {
      'inboundTag': [first['tag']],
      'outboundTag': 'direct',
    });
    expect(jsonEncode(config['outbounds']), contains('ForceIPv4v6'));
    expect(jsonEncode(config['dns']), isNot(contains('localhost')));
    await _fixture('bootstrap', config);
  });
  test('direct DNS can only claim non-overlapping domains and never the primary endpoint', () async {
    final config = AndroidProfile.build(
      _node,
      {
        AndroidDnsSettings.split: 'on',
        'dns.direct': '8.8.8.8',
        AndroidDnsSettings.bootstrap: _bootstrap,
      },
      selectors: [
        _selector(SelectorAction.block, 'full:deny.example.invalid'),
        _selector(SelectorAction.primary, 'vpn.invalid'),
        _selector(
          SelectorAction.direct,
          'public.invalid example.invalid full:child.vpn.invalid',
        ),
      ],
    );
    final servers = _servers(config).whereType<_Config>();
    final direct = servers.singleWhere((s) => s['tag'] == 'dns-direct');
    expect(direct['address'], '8.8.8.8');
    expect(direct['domains'], ['domain:public.invalid']);
    expect(direct['skipFallback'], isTrue);
    expect(
      _rules(config),
      contains(
        equals({
          'inboundTag': ['dns-direct'],
          'outboundTag': 'direct',
        }),
      ),
    );
    expect(
      _rules(config),
      contains(
        equals({
          'inboundTag': ['dns-remote'],
          'outboundTag': 'proxy',
        }),
      ),
    );
    expect(servers.singleWhere((s) => s['address'] == _bootstrap)['domains'], [
      'full:node.example.invalid',
    ]);
    await _fixture('split', config);
  });
  test(
    'a direct zone cannot forward the VPN server name to an imported resolver',
    () {
      final config = AndroidProfile.build(
        _node,
        {AndroidDnsSettings.split: 'on'},
        selectors: [
          _selector(SelectorAction.direct, 'example.invalid safe.invalid'),
        ],
      );
      final local = _servers(config)
          .whereType<_Config>()
          .singleWhere((s) => s['address'] == 'localhost');
      final direct = _servers(config)
          .whereType<_Config>()
          .singleWhere((s) => s['tag'] == 'dns-direct');
      expect(local['finalQuery'], isTrue);
      expect(direct['domains'], ['domain:safe.invalid']);
    },
  );
  test(
    'full provider JSON takes precedence over personal settings by default',
    () async {
      final node = fixture.jsonNode();
      final before = AndroidProfile.build(node, {});
      const settings = {
        AndroidDnsSettings.split: 'on',
        AndroidDnsSettings.fake: 'on',
        AndroidDnsSettings.bootstrap: _bootstrap,
        AndroidDnsSettings.hosts: 'example.invalid 9.9.9.9',
      };
      expect(AndroidProfile.build(node, settings), before);
      final personal = AndroidProfile.build(node, {
        ...settings,
        'dns.useProfile': 'off',
      });
      expect((personal['dns']! as Map)['hosts'], {
        'example.invalid': '9.9.9.9',
      });
      expect(personal['routing'], before['routing']);
      expect(personal.containsKey('fakedns'), isFalse);
      await _fixture('personal', personal);
    },
  );
  test('FakeDNS is opt-in and limited to pure VPN with a compatible address family', () async {
    expect(AndroidProfile.build(_node, {}).containsKey('fakedns'), isFalse);
    for (final override in [
      {'dns.local': 'on'},
      {'android.inbound': 'combined'},
      {'android.inbound': 'proxy'},
    ]) {
      expect(
        AndroidProfile.build(_node, {
          ...override,
          AndroidDnsSettings.fake: 'on',
        }).containsKey('fakedns'),
        isFalse,
      );
    }
    for (final (strategy, count) in [
      ('useIp', 2),
      ('useIpv4', 1),
      ('useIpv6', 1),
    ]) {
      final config = AndroidProfile.build(_node, {
        AndroidDnsSettings.fake: 'on',
        'vpn.detectDomains': 'off',
        'dns.query': strategy,
      });
      final pools = (config['fakedns']! as List).cast<_Config>();
      expect(pools, hasLength(count));
      expect(_servers(config).first, 'fakedns');
      final sniff =
          ((config['inbounds']! as List).first as Map)['sniffing']! as Map;
      expect(sniff['enabled'], isTrue);
      expect(sniff['metadataOnly'], isTrue);
      expect(sniff['destOverride'], ['fakedns']);
      expect(_rules(config).first['ip'], pools.map((v) => v['ipPool']));
      expect(_rules(config).first['outboundTag'], 'block');
      await _fixture('fake-$strategy', config);
    }
  });
  test('FakeDNS refuses a conflicting endpoint, excluded network, resolver or selector before start', () {
    for (final excluded in [
      '198.18.0.0/15',
      '198.19.128.0/17',
      '2001:2::/48',
      '2001:2:0:5056::1/128',
    ]) {
      expect(
        () => AndroidProfile.build(_node, {
          AndroidDnsSettings.fake: 'on',
          'android.excludedRoutes': excluded,
        }),
        throwsFormatException,
      );
    }
    final other = fixture.link('socks://198.19.1.1:1080');
    expect(
      () => AndroidProfile.build(other, {AndroidDnsSettings.fake: 'on'}),
      throwsFormatException,
    );
    expect(
      () => AndroidProfile.build(_node, {
        AndroidDnsSettings.fake: 'on',
        'dns.direct': '198.19.1.1',
      }),
      throwsFormatException,
    );
    expect(
      () => AndroidProfile.build(
        _node,
        {AndroidDnsSettings.fake: 'on'},
        selectors: [_selector(SelectorAction.direct, '198.19.1.0/24')],
      ),
      throwsFormatException,
    );
  });
  group('Android routing DNS consent', () {
    late AppDatabase db;
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.settingsDao.put('dns.remote', 'https://9.9.9.9/dns-query');
    });
    Future<RoutingPlan> plan() => RoutingPlan.preview(
      db,
      RoutingImport.parse(jsonEncode(_source)),
      defaultName: 'Import',
      beforeName: 'Previous',
      label: (action, i) => '$i ${action.name}',
    );
    test('only explicit apply consents, stale reviews and snapshot errors roll back both parts', () async {
      final stale = await plan();
      await db.settingsDao.put('dns.direct', '1.0.0.1');
      await expectLater(
        stale.save(
          db,
          apply: true,
          applyAndroidDns: true,
          invalidateProfile: () async {},
        ),
        throwsA(RoutingImportIssue.outdated),
      );
      final next = await plan();
      await expectLater(
        next.save(
          db,
          apply: false,
          applyAndroidDns: true,
          invalidateProfile: () async {},
        ),
        throwsA(RoutingImportIssue.invalid),
      );
      await expectLater(
        next.save(
          db,
          apply: true,
          applyAndroidDns: true,
          invalidateProfile: () async => throw StateError('offline'),
        ),
        throwsStateError,
      );
      expect(await db.settingsDao.get(SiteSelector.key), isNull);
      expect(await db.settingsDao.get(AndroidDnsSettings.imported), isNull);
      await next.save(
        db,
        apply: true,
        applyAndroidDns: false,
        invalidateProfile: () async {},
      );
      expect(await db.settingsDao.get(AndroidDnsSettings.imported), isNull);
      expect(await db.settingsDao.get('dns.remote'), _bootstrap);
    });
    test('confirmed values are tied to the active local rules and cannot leak into other profiles', () async {
      final next = await plan();
      await next.save(
        db,
        apply: true,
        applyAndroidDns: true,
        invalidateProfile: () async {},
      );
      final settings = await db.settingsDao.all();
      final effective = AndroidDnsSettings.current(settings)!;
      expect(effective.direct, '8.8.8.8');
      expect(effective.remote, 'https://1.1.1.1/dns-query');
      expect(effective.hosts, {'tools.example.invalid': '9.9.9.9'});
      expect(effective.fake, isTrue);
      final groups = await resolveSelectors(db, settings, _node);
      final config = AndroidProfile.build(_node, settings, selectors: groups);
      expect(_servers(config).first, 'fakedns');
      expect(jsonEncode(_servers(config)), contains('localhost'));
      expect(jsonEncode(_servers(config)), isNot(contains(_bootstrap)));
      expect((config['dns']! as Map)['hosts'], effective.hosts);
      expect(settings['dns.remote'], _bootstrap);
      for (final other in [
        {'vpn.customRouting': 'off'},
        {SiteSelector.key: '[]'},
        {'vpn.routingProfile': 'Other'},
        {'dns.remote': '1.0.0.1'},
      ]) {
        expect(AndroidDnsSettings.current({...settings, ...other}), isNull);
      }
      await _fixture('consent', config);
    });
  });
}
