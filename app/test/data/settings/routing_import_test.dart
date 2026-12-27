import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/routing_import.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/data/settings/site_selectors.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/config/routing_geo_catalog.g.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';

const Map<String, Object> _sample = {
  'Name': 'Home',
  'RouteOrder': 'proxy-block-direct',
  'GlobalProxy': 'false',
  'DomainStrategy': 'IPIfNonMatch',
  'DirectSites': ['geosite:geolocation-!cn', 'geosite:google@cn'],
  'DirectIp': ['192.0.2.0/24', 'geoip:private'],
  'ProxySites': ['full:media.test', 'domain:Second.test', '*.second.test'],
  'ProxyIp': ['2001:db8::/32'],
  'BlockSites': ['geosite:category-ads-all'],
  'BlockIp': ['203.0.113.12'],
  'RemoteDNSType': 'DoH',
  'RemoteDNSDomain': 'https://dns.invalid/private',
  'DomesticDns': '192.0.2.1',
  'DnsHosts': {'internal.test': '192.0.2.99'},
  'FakeDNS': true,
  'Geoipurl': 'https://download.invalid/key',
  'Geositeurl': 'file:///local/path',
  'UseChunkFiles': 'false',
  'LastUpdated': 77,
};

String _label(SelectorAction action, int index) => '$index ${action.name}';

Future<RoutingPlan> _preview(
  AppDatabase db, [
  Map<String, Object> document = _sample,
]) => RoutingPlan.preview(
  db,
  RoutingImport.parse(jsonEncode(document)),
  defaultName: 'Imported',
  beforeName: 'Before',
  label: _label,
);

void main() {
  test('Stored policies reject duplicates and unrecognised values', () {
    for (final raw in [
      '{"x":{"direct":false,"direct":true,"strategy":"auto"}}',
      '{"x":{"direct":false,"strategy":"auto"},"x":{"direct":true,"strategy":"auto"}}',
      '{"x":{"direct":"true","strategy":"auto"}}',
      '{"x":{"direct":false,"strategy":"unknown"}}',
    ]) {
      expect(() => SelectorPolicies.decode(raw), throwsFormatException);
    }
    expect(
      () => SelectorProfiles.read('{"x":"[]","x":"[]"}'),
      throwsFormatException,
    );
  });

  test(
    'Explicit zones survive both exchange formats and never match by substring',
    () {
      final parsed = RoutingImport.parse(
        jsonEncode({
          'DirectSites': [
            'domain:ru',
            '*.su',
            'domain:xn--p1ai',
            'full:exact.test',
          ],
        }),
      );
      final groups = parsed.bind(_label);
      final rule = SiteSelector.decode(SiteSelector.encode(groups)).single;
      expect(rule.domains, [
        'domain:ru',
        'domain:su',
        'domain:xn--p1ai',
        'full:exact.test',
      ]);
      expect(rule.matches('demo.ru'), isTrue);
      expect(rule.matches('demo.su'), isTrue);
      expect(rule.matches('demo.xn--p1ai'), isTrue);
      expect(rule.matches('demo.notru'), isFalse);
      expect(rule.matches('ru.example'), isFalse);
      expect(rule.matches('other.exact.test'), isFalse);
      final draft = SelectorDraft.decode(SelectorDraft.encode(groups)).single;
      expect(draft.bind('New', null).domains, rule.domains);
      final profile = RoutingExport.create(
        groups,
        parsed.policy,
        RoutingPreset.global,
      );
      expect(
        RoutingImport.parse(utf8.decode(profile.bytes)).groups,
        parsed.groups,
      );
      for (final item in [
        'ru',
        'domain:!',
        'domain:192',
        'domain:abc/..',
        'domain:xn--',
      ]) {
        expect(() => SiteSelector.parseEntries(item), throwsFormatException);
      }
    },
  );

  test('Raw JSON and add / onadd links review the same typed rules, without DNS values', () {
    final raw = jsonEncode({..._sample, 'Name': 'Дом 🏠'});
    final data = utf8.encode(raw);
    final encoded = base64Encode(data);
    final unpadded = base64UrlEncode(data).replaceAll('=', '');
    for (final input in [
      '\ufeff$raw',
      'happ://routing/add/$encoded',
      'incy://routing/onadd/$unpadded',
      'PVPNASS://routing/onAdd/${Uri.encodeComponent(encoded)}',
      'routing/add/$unpadded',
      '://routing/add/$unpadded',
      '://routing/onadd/$encoded',
      'routing/onadd/$encoded',
    ]) {
      final profile = RoutingImport.parse(input);
      expect(
        profile.activateRequested,
        input.toLowerCase().contains('/onadd/'),
      );
      expect(profile.name, 'Дом 🏠');
      expect(profile.policy, (
        direct: true,
        strategy: RouteResolution.ifNoMatch,
      ));
      expect(profile.hasGeo, isTrue);
      expect(profile.ignored, [
        'RemoteDNSType',
        'RemoteDNSDomain',
        'DomesticDns',
        'DnsHosts',
        'FakeDNS',
        'Geoipurl',
        'Geositeurl',
        'UseChunkFiles',
        'LastUpdated',
      ]);
      final groups = profile.bind(_label);
      expect(groups.map((g) => g.action), [
        SelectorAction.primary,
        SelectorAction.block,
        SelectorAction.direct,
      ]);
      expect(groups.first.domains, ['full:media.test', 'domain:second.test']);
      expect(groups.first.ips, ['2001:db8::/32']);
      expect(groups.last.domains, [
        'geosite:geolocation-!cn',
        'geosite:google@cn',
      ]);
      expect(groups.last.ips, ['192.0.2.0/24', 'geoip:private']);
      expect(SiteSelector.encode(groups), isNot(contains('invalid')));
    }
  });

  test('Only bundled geo categories and existing attributes are accepted', () {
    final Object? pin = jsonDecode(
      File('../tools/xray-pin.json').readAsStringSync(),
    );
    expect(pin, isA<Map<String, Object?>>());
    if (pin case {
      'assets': {'windows-64': {'contents': final Map<String, Object?> hashes}},
    }) {
      expect(hashes['geoip.dat'], geoipSha256);
      expect(hashes['geosite.dat'], geositeSha256);
    } else {
      fail('Missing route data in xray-pin.json');
    }
    for (final tag in bundledRouteTags) {
      expect(
        tag,
        matches(
          RegExp(
            r'^geo(ip|site):[a-z0-9][a-z0-9_!\-]*(?:@[a-z0-9][a-z0-9_!\-]*)?$',
          ),
        ),
      );
      final (domains, ips) = SiteSelector.parseEntries(tag);
      expect([...domains, ...ips], [tag]);
    }
    for (final tag in [
      'geosite:google@absent',
      'geoip:unknown-category',
      'geosite:../../outside',
      r'geosite:..\..\outside',
      'geosite:google@cn:/etc/passwd',
      'geosite:google@cn@ads',
      'geosite:google%40cn',
      'geoip:private@cn',
      'geosite:/file.dat',
      'geoip:!cn',
    ]) {
      expect(
        () => RoutingImport.parse(
          jsonEncode({
            'ProxySites': ['example.test'],
            tag.startsWith('geoip:') ? 'DirectIp' : 'DirectSites': [tag],
          }),
        ),
        throwsA(RoutingImportIssue.geoUnavailable),
      );
    }
  });

  test('Reject the whole file for ambiguous fields, bad strategy or unrecognised routing', () {
    for (final source in [
      '{}',
      '[]',
      '{"GlobalProxy":false,"GlobalProxy":true,"ProxySites":["a.test"]}',
      '{"ProxySites":["a.test"],"proxysites":["b.test"]}',
      '{"ProxySites":["a.test"],"DnsHosts":{"a":"x","a":"y"}}',
      'happ://routing/onadd/not*base64',
      'https://other.invalid/routing/add/abc',
      'pvpnass://routing/off',
      'happ://routing/add/${base64Encode(utf8.encode(jsonEncode(_sample)))}?auto=1',
      for (final extra in <Map<String, Object?>>[
        {'Name': null},
        {'Name': ' '},
        {'Name': 'https://example.test/secret'},
        {'Name': 'short\u202eabc'},
        {'Name': 'x' * 65},
        {'RouteOrder': 'direct-direct-block'},
        {'RouteOrder': 'block-direct'},
        {
          'RouteOrder': ['block', 'proxy', 3],
        },
        {'DomainStrategy': 'UseIP'},
        {'GlobalProxy': 'off'},
        {'GlobalProxy': 1},
        {'GlobalProxy': null},
        {'RegexRules': []},
        {'Action': 'server'},
        {'outbounds': []},
        {'GlobalProxy': true, 'ProxySites': null},
        {'DirectSites': 'a.test'},
        {
          'DirectSites': ['203.0.113.1'],
        },
        {
          'DirectIp': ['google.test'],
        },
        {
          'ProxyIp': ['geoip:ru', 'domain:a.test'],
        },
        {
          'BlockSites': ['one.test,two.test'],
        },
        {
          'BlockSites': ['two.test\nthree.test'],
        },
        {
          'ProxySites': ['https://target.invalid/token'],
        },
        {
          'ProxySites': ['ext:geosite.dat:google'],
        },
        {
          'DirectIp': ['10.0.0.0/36'],
        },
        {
          'DirectSites': ['regexp:.*'],
        },
        {
          'ProxySites': ['keyword:media'],
        },
        {
          'DnsHosts': {'a': <String>[]},
        },
        {'Geositeurl': {}},
      ])
        jsonEncode({..._sample, ...extra}),
    ]) {
      expect(
        () => RoutingImport.parse(source),
        throwsA(isA<RoutingImportIssue>()),
      );
    }
  });

  test(
    'Bounded files, UTF-8, large rules and adjacent chunks retain priority',
    () async {
      final body = jsonEncode({
        'BlockSites': List.generate(
          1200,
          (i) => 'example-$i.subdomain.example.test',
        ),
        'DirectSites': ['secondary.test'],
        'ProxyIp': ['192.0.2.222'],
      });
      final source = await RoutingImportFiles.read(
        Stream.fromIterable([
          utf8.encode(body.substring(0, 40)),
          utf8.encode(body.substring(40)),
        ]),
      );
      final imported = await RoutingImport.parseAsync(source);
      expect(imported.policy, (direct: false, strategy: RouteResolution.asIs));
      final groups = imported.bind(_label);
      expect(
        groups.take(5).every((g) => g.action == SelectorAction.block),
        isTrue,
      );
      expect(groups.take(5).expand((g) => g.domains), hasLength(1200));
      expect(groups[5].action, SelectorAction.primary);
      expect(groups.last.action, SelectorAction.direct);
      expect(groups.first.domains.length, 256);
      await expectLater(
        RoutingImportFiles.read(
          Stream.fromIterable([
            Uint8List(RoutingImport.maxInput),
            [1],
          ]),
        ),
        throwsA(RoutingImportIssue.tooLarge),
      );
      await expectLater(
        RoutingImportFiles.read(Stream.value([255, 254])),
        throwsA(RoutingImportIssue.invalid),
      );
      expect(
        () => RoutingImport.parse('{"X":"${'x' * RoutingImport.maxBytes}"}'),
        throwsA(RoutingImportIssue.tooLarge),
      );
      expect(
        () => RoutingImport.parse(
          jsonEncode({
            'DirectSites': List.generate(6145, (i) => 'example-$i.test'),
          }),
        ),
        throwsA(RoutingImportIssue.tooLarge),
      );
    },
  );

  test('Compatible JSON and add links reproduce every rule and omit free text and metadata', () {
    final profile = RoutingImport.parse(jsonEncode(_sample));
    final rules = profile.bind((_, _) => 'https://secret.invalid/no-export');
    final portable = RoutingExport.create(
      rules,
      profile.policy,
      RoutingPreset.global,
    );
    final text = utf8.decode(portable.bytes);
    for (final secret in [
      'secret.invalid',
      'Home',
      '://',
      'DNS',
      'Geoipurl',
      'token',
      'target',
    ]) {
      expect(text, isNot(contains(secret)));
    }
    expect(text, contains('"RouteOrder":"proxy-block-direct"'));
    expect(text, contains('"GlobalProxy":"false"'));
    for (final client in RoutingClient.values) {
      final link = portable.link(client);
      expect(link, startsWith('${client.name}://routing/add/'));
      final roundTrip = RoutingImport.parse(link);
      expect(roundTrip.activateRequested, isFalse);
      expect(roundTrip.groups, profile.groups);
      expect(roundTrip.policy, profile.policy);
      expect(roundTrip.ignored, isEmpty);
    }
    final auto = RoutingExport.create(
      rules,
      SelectorPolicies.fallback,
      RoutingPreset.bypassLan,
    );
    expect(RoutingImport.parse(utf8.decode(auto.bytes)).policy, (
      direct: false,
      strategy: RouteResolution.ifNoMatch,
    ));
    for (final incompatible in [
      [rules.first.toggle()],
      [rules.first, rules[1], rules.first],
      [SiteSelector.parse('specific', 1, 'specific.test')],
    ]) {
      expect(
        () => RoutingExport.create(
          incompatible,
          profile.policy,
          RoutingPreset.global,
        ),
        throwsA(RoutingImportIssue.incompatibleExport),
      );
    }
  });

  group('Local snapshots', () {
    late AppDatabase db;
    late List<SiteSelector> current;
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      current = [
        SiteSelector.parse(
          'Previous',
          null,
          'example.test',
          action: SelectorAction.primary,
        ),
      ];
      await db.settingsDao.put(SiteSelector.key, SiteSelector.encode(current));
      await db.settingsDao.put('vpn.customRouting', 'off');
      await db.settingsDao.put('vpn.resolveRoutes', 'onDemand');
      await db.settingsDao.put('vpn.useProfileRules', 'on');
      await db.settingsDao.put('vpn.routing', 'bypassLanRu');
      await db.settingsDao.put('dns.remote', 'https://safe.invalid/dns');
    });

    test(
      'Save only always creates a distinct snapshot without enabling any rule',
      () async {
        final preview = await _preview(db);
        expect(preview.name, 'Home');
        expect(preview.previousName, 'Before');
        await preview.save(
          db,
          apply: false,
          invalidateProfile: () async => fail('cache changed'),
        );
        final after = await SelectorProfiles.revision(db);
        expect(after.active, preview.revision.active);
        expect(after.groups, preview.revision.groups);
        expect(after.enabled, isFalse);
        expect(SelectorProfiles.read(after.saved).keys, ['Home']);
        expect(
          SelectorPolicies.decode(after.policies)['Home'],
          preview.source.policy,
        );
        final again = await _preview(db, {..._sample, 'Name': 'home'});
        expect(again.name, 'home (2)');
        expect(again.previousName, 'Before');
      },
    );

    test('reuse, intentional replacement and stale assignments', () async {
      final initial = await _preview(db);
      await initial.save(db, apply: false, invalidateProfile: () async {});
      final same = await _preview(db);
      expect(same.update!.unchanged, isTrue);
      await same.save(
        db,
        apply: false,
        replace: true,
        invalidateProfile: () async => fail('cache'),
      );
      final next = {
        ..._sample,
        'Name': 'home',
        'GlobalProxy': 'true',
        'BlockIp': ['192.0.2.3'],
      };
      final changed = await _preview(db, next);
      expect(changed.update!.changed, [1]);
      expect(changed.update!.policyChanged, isTrue);
      final id = await db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(name: 'Sample', urlSecretKey: 'fixture'),
      );
      await db.settingsDao.put(
        ProviderOptions.key(id),
        ProviderOptions.encode({ProviderOptions.profile: 'Home'}),
      );
      await expectLater(
        changed.save(
          db,
          apply: false,
          replace: true,
          invalidateProfile: () async {},
        ),
        throwsA(RoutingImportIssue.outdated),
      );
      final safe = await _preview(db, next);
      expect(safe.update!.affected, 1);
      final before = await db.settingsDao.all();
      await expectLater(
        safe.save(
          db,
          apply: false,
          replace: true,
          invalidateProfile: () async => throw StateError('cache'),
        ),
        throwsStateError,
      );
      expect(await db.settingsDao.all(), before);
      var cleared = 0;
      await safe.save(
        db,
        apply: false,
        replace: true,
        invalidateProfile: () async {
          cleared++;
        },
      );
      expect(cleared, 1);
      expect(
        ProviderOptions.decode(
          await db.settingsDao.get(ProviderOptions.key(id)),
        ),
        {'vpn.customRouting': 'off'},
      );
      final saved = SelectorProfiles.read(
        await db.settingsDao.get(SelectorProfiles.key),
      );
      expect(saved.keys, ['Home']);
      expect(saved['Home'], contains('192.0.2.3'));
      expect(
        await db.settingsDao.get(SiteSelector.key),
        initial.revision.groups,
      );
    });

    test('Apply preserves modified current rules and order, enables local rules and keeps DNS', () async {
      var cleared = false;
      final preview = await _preview(db);
      await preview.save(
        db,
        apply: true,
        invalidateProfile: () async {
          cleared = true;
        },
      );
      expect(cleared, isTrue);
      final after = await SelectorProfiles.revision(db);
      expect(after.active, preview.source.policy);
      expect(after.enabled, isTrue);
      expect(after.preferProvider, isTrue);
      expect(after.preset, 'bypassLanRu');
      expect(SelectorProfiles.read(after.saved).keys, ['Before', 'Home']);
      expect(
        SelectorPolicies.decode(after.policies)['Before'],
        preview.revision.active,
      );
      expect(
        SelectorProfiles.read(after.saved)['Before'],
        SiteSelector.encode(current),
      );
      final settings = await db.settingsDao.all();
      expect(settings['dns.remote'], 'https://safe.invalid/dns');
      expect(jsonEncode(settings), isNot(contains('download.invalid')));
      expect(jsonEncode(settings), isNot(contains('internal.test')));
      final active = SiteSelector.decode(after.groups);
      expect(active.map((g) => g.action), [
        SelectorAction.primary,
        SelectorAction.block,
        SelectorAction.direct,
      ]);
      final node = SubscriptionParser.parse('socks://primary.invalid:1080')
          .nodes
          .single
          .node;
      final resolved = await resolveSelectors(db, settings, node);
      final config = AndroidProfile.build(node, settings, selectors: resolved);
      final routing = config['routing']! as Map<String, Object?>;
      expect(routing['domainStrategy'], 'IPIfNonMatch');
      final rules = (routing['rules']! as List<Object?>)
          .cast<Map<String, Object?>>();
      final selected = rules
          .where((r) => r.containsKey('domain') || r.containsKey('ip'))
          .take(6);
      expect(selected.map((r) => r['outboundTag']), [
        'proxy',
        'proxy',
        'block',
        'block',
        'direct',
        'direct',
      ]);
      expect(selected.elementAt(4)['domain'], [
        'geosite:geolocation-!cn',
        'geosite:google@cn',
      ]);
      expect(rules.any((r) => r['network'] == 'tcp,udp'), isFalse);
      expect(
        (config['outbounds']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .first['tag'],
        'direct',
      );
      final repeat = await _preview(db);
      expect(repeat.previousName, isNull);
      await SelectorProfiles.apply(
        db,
        current,
        after.groups,
        const {},
        policy: SelectorPolicies.decode(after.policies)['Before'],
        expected: after,
      );
      final restored = await SelectorProfiles.revision(db);
      expect(restored.active, preview.revision.active);
      expect(restored.enabled, isTrue);
      expect(restored.saved, after.saved);
    });

    test('Changed preview, full store and native failure leave groups and metadata untouched', () async {
      final previous = await db.settingsDao.all();
      final preview = await _preview(db);
      await expectLater(
        preview.save(
          db,
          apply: true,
          invalidateProfile: () async => throw StateError('cache'),
        ),
        throwsStateError,
      );
      expect(await db.settingsDao.all(), previous);
      await db.settingsDao.put('vpn.resolveRoutes', 'asIs');
      await expectLater(
        preview.save(db, apply: true, invalidateProfile: () async {}),
        throwsA(RoutingImportIssue.outdated),
      );
      expect(await db.settingsDao.get(SelectorProfiles.key), isNull);
      final stored = SiteSelector.encode([current.single.toggle()]);
      final saved = {for (var i = 0; i < 11; i++) 'Set-$i': stored};
      await db.settingsDao.put(SelectorProfiles.key, jsonEncode(saved));
      final limited = await _preview(db);
      expect(limited.canApply, isFalse);
      expect(limited.canStore, isTrue);
      await expectLater(
        limited.save(db, apply: true, invalidateProfile: () async {}),
        throwsA(RoutingImportIssue.full),
      );
      await limited.save(db, apply: false, invalidateProfile: () async {});
      final full = await _preview(db);
      expect(full.canStore, isFalse);
      expect(SelectorProfiles.read(full.revision.saved).keys, [
        ...saved.keys,
        'Home',
      ]);
    });
  });
}
