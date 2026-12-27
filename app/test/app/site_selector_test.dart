import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/site_selectors.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/xray_json_node.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/features/home/server_folders.dart';

void main() {
  test(
    'numeric server IDs remain compatible and malformed actions fail closed',
    () {
      const old =
          '[{"name":"old","target":7,"entries":"old.test","enabled":true}]';
      final oldRule = SiteSelector.decode(old).single;
      expect(oldRule.action, SelectorAction.server);
      expect(oldRule.target, 7);
      expect(SiteSelector.encode([oldRule]), old);
      for (final invalid in ['0', '-1', 'null', '"server"', '"7"', '"other"']) {
        expect(
          () => SiteSelector.decode(old.replaceFirst('7', invalid)),
          throwsFormatException,
        );
      }
      expect(
        () => SiteSelector.parse(
          'test',
          7,
          'a.test',
          action: SelectorAction.direct,
        ),
        throwsFormatException,
      );
      expect(
        () => SiteSelector.parse('test', null, 'a.test'),
        throwsFormatException,
      );
    },
  );

  test('scope, wildcard boundaries, CIDR, geo and disabled groups', () {
    final rule = SiteSelector.parse(
      'Demo',
      3,
      '*.example.org EXAMPLE.org,full:exact.test 192.0.2.0/25 2001:db8::/32',
    );
    expect(rule.domains, ['domain:example.org', 'full:exact.test']);
    for (final name in [
      'a.example.org',
      'example.org',
      'exact.test',
      '192.0.2.127',
      '2001:db8:0:1::2',
    ]) {
      expect(rule.matches(name), isTrue);
    }
    for (final name in [
      'notexample.org',
      'a.exact.test',
      '192.0.2.128',
      '2001:db9::1',
    ]) {
      expect(rule.matches(name), isFalse);
    }
    expect(
      SiteSelector.parse('Geo', 1, 'geosite:youtube').matches('video.test'),
      isNull,
    );
    expect(
      SiteSelector.parse('Geo', 1, 'geoip:ru').matches('192.0.2.1'),
      isNull,
    );
    final stored = SiteSelector.decode(
      SiteSelector.encode([rule, rule.toggle()]),
    );
    expect(stored.last.enabled, isFalse);
    expect(stored.first.entries, rule.entries);
    for (final bad in [
      'https://example.com',
      '1.2.3.4/33',
      '*.',
      'file:test',
      '1.2.3.421',
      'geoip:../../x',
      'main',
      '::/129',
      '',
    ]) {
      expect(() => SiteSelector.parse('N', 1, bad), throwsFormatException);
    }
    expect(() => SiteSelector.decode('[{}]'), throwsFormatException);
  });
  test('Android isolates extra servers, splits matcher types, refuses missing exits and respects full JSON', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    Future<ServerNodeRow> add(String title, String host) async {
      final id = await db.serverNodesDao.insert(
        ServerNodesCompanion.insert(
          stableKey: host,
          name: title,
          protocol: 'socks',
          address: host,
          port: 1080,
          rawSource: 'socks://$host:1080',
        ),
      );
      return (await db.serverNodesDao.byId(id))!;
    }

    final primary = await add('Main', 'a.invalid');
    final secondary = await add('Auto', 'b.invalid');
    final other = await add('📶', 'c.invalid');
    expect(availableTabs([primary]), {0, 1, 2});
    expect(availableTabs([primary, secondary, other]), {0, 1, 2, 6, 7, 8});
    final a = NodeRows.toNode(primary)!;
    final entries = [
      SiteSelector.parse(
        'Main',
        null,
        'full:main.example.org',
        action: SelectorAction.primary,
      ),
      SiteSelector.parse(
        'Blocked',
        null,
        'deny.example.org 192.0.2.1',
        action: SelectorAction.block,
      ),
      SiteSelector.parse(
        'Direct',
        null,
        'direct.example.org, 2001:db8::/32',
        action: SelectorAction.direct,
      ),
      SiteSelector.parse('A', secondary.id, 'example.org, 192.0.2.0/24'),
      SiteSelector.parse('B', secondary.id, 'www.test'),
      SiteSelector.parse('C', other.id, 'never.test', enabled: false),
      SiteSelector.parse(
        'Hidden',
        null,
        'hidden.test',
        action: SelectorAction.block,
      ).toggle(),
    ];
    final settings = {SiteSelector.key: SiteSelector.encode(entries)};
    final groups = await resolveSelectors(db, settings, a);
    expect(groups.take(3).map((s) => s.group.action), [
      SelectorAction.primary,
      SelectorAction.block,
      SelectorAction.direct,
    ]);
    expect(groups.take(3).every((s) => s.node == null), isTrue);
    final config = AndroidProfile.build(a, settings, selectors: groups);
    final tag = 'site-${secondary.id}';
    final outs = (config['outbounds']! as List<Object?>)
        .cast<Map<String, Object?>>();
    expect(outs.where((o) => o['tag'] == tag), hasLength(1));
    final rules =
        ((config['routing']! as Map<String, Object?>)['rules']!
                as List<Object?>)
            .cast<Map<String, Object?>>();
    final sites = rules.where((r) => r['outboundTag'] == tag).toList();
    expect(outs.map((o) => o['tag']), [
      'proxy',
      tag,
      'direct',
      'block',
      'dns-out',
    ]);
    expect(
      rules
          .where((r) => r.containsKey('domain') || r.containsKey('ip'))
          .take(5),
      [
        {
          'domain': ['full:main.example.org'],
          'outboundTag': 'proxy',
        },
        {
          'domain': ['domain:deny.example.org'],
          'outboundTag': 'block',
        },
        {
          'ip': ['192.0.2.1'],
          'outboundTag': 'block',
        },
        {
          'domain': ['domain:direct.example.org'],
          'outboundTag': 'direct',
        },
        {
          'ip': ['2001:db8::/32'],
          'outboundTag': 'direct',
        },
      ],
    );
    expect(sites, hasLength(3));
    expect(sites.first['domain'], ['domain:example.org']);
    expect(sites[1]['ip'], ['192.0.2.0/24']);
    expect(rules.last['outboundTag'], 'proxy');
    expect(jsonEncode(config['dns']), contains('full:b.invalid'));
    expect(jsonEncode(config), isNot(contains('never.test')));
    expect(jsonEncode(config), isNot(contains('hidden.test')));
    expect(jsonEncode(config['dns']), isNot(contains('direct.example.org')));
    final json = <String, Object?>{
      'outbounds': [outs.first],
      'routing': {
        'rules': [
          {
            'domain': ['domain:provider.test'],
            'outboundTag': 'proxy',
          },
        ],
      },
    };
    final provider = XrayJsonNodes.fromConfig(json, jsonEncode(json))!;
    expect(await resolveSelectors(db, settings, provider), isEmpty);
    final result = AndroidProfile.build(provider, settings, selectors: groups);
    expect(jsonEncode(result), contains('domain:provider.test'));
    expect(jsonEncode(result), isNot(contains(tag)));
    expect(jsonEncode(result), isNot(contains('deny.example.org')));
    final custom = {...settings, 'vpn.useProfileRules': 'off'};
    final own = AndroidProfile.build(
      provider,
      custom,
      selectors: await resolveSelectors(db, custom, provider),
    );
    expect(jsonEncode(own), contains('deny.example.org'));
    expect(jsonEncode(own), isNot(contains('domain:provider.test')));
    await (db.delete(
      db.serverNodes,
    )..where((t) => t.id.equals(secondary.id))).go();
    await expectLater(resolveSelectors(db, settings, a), throwsFormatException);
  });
}
