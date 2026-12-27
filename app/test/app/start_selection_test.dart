import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/app/start_selection.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/features/home/node_details.dart';

import '../data/xray/config_builder_golden_test.dart' as fixture;

void main() {
  late AppDatabase db;
  late int first;
  late int other;
  late int node;
  const key = SubscriptionRepository.selectedNodeKey;
  final now = DateTime.utc(2026, 12, 21, 9, 20);
  Future<int> add(
    int source,
    String name,
    int? ms, {
    int? seconds = 5,
    bool demo = false,
    bool profile = false,
    String? bad,
  }) {
    final host = demo ? 'demo.invalid' : '$name.example.invalid';
    return db.serverNodesDao.insert(
      ServerNodesCompanion.insert(
        subscriptionId: Value(source),
        stableKey: name,
        name: name,
        protocol: 'socks',
        address: host,
        port: 1080,
        rawSource: bad ?? 'socks://$host:1080',
        providerJson: Value(
          profile ? jsonEncode(fixture.xrayJson(name)) : null,
        ),
        lastDelayAt: Value(
          seconds == null ? null : now.subtract(Duration(seconds: seconds)),
        ),
        lastDelayMs: Value(ms),
      ),
    );
  }

  Future<void> put(Map<String, String> values) => db.settingsDao.put(
    ProviderOptions.key(first),
    ProviderOptions.encode(values),
  );
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    Future<int> source(String name) => db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(name: name, urlSecretKey: 'fixture-$name'),
    );
    first = await source('first');
    other = await source('other');
    node = await add(first, 'active', 300);
    await add(other, 'foreign', 1);
    await db.settingsDao.put(key, '$node');
  });
  tearDown(() => db.close());
  for (final mode in ['fastest', 'random']) {
    test(
      'Android $mode cannot replace a paired JSON by its ordinary link',
      () async {
        await put({'vpn.autoConnect': 'on', 'vpn.startChoice': mode});
        final alias = await add(first, 'alias', 1);
        final json = await db.serverNodesDao.insert(
          ServerNodesCompanion.insert(
            subscriptionId: Value(first),
            stableKey: 'json-alias',
            name: 'alias',
            protocol: 'socks',
            address: 'fixture.invalid',
            port: 1080,
            rawSource: '{"routing":{"balancers":[{"tag":"fixture"}]}}',
          ),
        );
        final random = Random(21);
        for (var i = 0; i < 12; i++) {
          expect(
            await startSelection(db, android: true, now: now, random: random),
            node,
          );
        }
        expect(await db.settingsDao.get(key), '$node');
        expect(await db.serverNodesDao.byId(json), isNotNull);
        if (mode == 'fastest') {
          await db.settingsDao.put('vpn.useProfileRules', 'off');
          expect(await startSelection(db, android: true, now: now), alias);
          await db.settingsDao.put('vpn.useProfileRules', 'on');
          expect(await startSelection(db, android: true, now: now), alias);
        }
      },
    );
  }
  test(
    'no selected node, missing profile and personal opt-out never auto-connect',
    () async {
      expect(await startSelection(db), isNull);
      await db.settingsDao.put('vpn.autoConnect', 'on');
      await put({'vpn.autoConnect': 'off'});
      expect(await startSelection(db), isNull);
      await put({});
      expect(await startSelection(db), node);
      await db.settingsDao.put(key, '567845');
      expect(await startSelection(db), isNull);
      await db.settingsDao.remove(key);
      expect(await startSelection(db), isNull);
    },
  );
  test('fastest at launch only considers fresh supported nodes with matching routes', () async {
    await db.settingsDao.put('vpn.startChoice', 'random');
    await put({'vpn.autoConnect': 'on', 'vpn.startChoice': 'fastest'});
    await add(first, 'expired', 2, seconds: 301);
    await add(first, 'future', 3, seconds: -10);
    await add(first, 'sample', 4, demo: true);
    await add(first, 'notsupported', 5, bad: 'malformed');
    await add(first, 'balanced', 6, profile: true);
    await add(first, 'zero', 0);
    final winner = await add(first, 'recent', 70, seconds: 300);
    expect(await startSelection(db, now: now), winner);
    expect(await db.settingsDao.get(key), '$winner');
    expect(
      await startSelection(db, now: now.add(const Duration(hours: 2))),
      winner,
    );
  });
  test(
    'random respects profile boundary and never selects demo or foreign nodes',
    () async {
      await put({'vpn.autoConnect': 'on', 'vpn.startChoice': 'random'});
      final second = await add(first, 'secondary', 50);
      await add(first, 'balanced', 1, profile: true);
      await add(first, 'sample', 1, demo: true);
      final random = Random(72);
      final results = <int?>{};
      for (var i = 0; i < 30; i++) {
        results.add(await startSelection(db, now: now, random: random));
      }
      expect(results, {node, second});
    },
  );
  test('random on Android excludes stale, absent, failed and future probes without triggering a check', () async {
    await put({'vpn.autoConnect': 'on', 'vpn.startChoice': 'random'});
    await add(first, 'stale', 5, seconds: 301);
    await add(first, 'future', 15, seconds: -10);
    await add(first, 'zero', 0);
    await add(first, 'timeout', -1);
    await add(first, 'missing', null, seconds: null);
    await add(first, 'balanced', 1, profile: true);
    final winner = await add(first, 'edge', 20, seconds: 300);
    final random = Random(31);
    final selection = <int?>{};
    for (var i = 0; i < 30; i++) {
      selection.add(
        await startSelection(db, android: true, now: now, random: random),
      );
    }
    expect(selection, {node, winner});
    await db.settingsDao.put(key, '$winner');
    expect(
      await startSelection(
        db,
        android: true,
        now: now.add(const Duration(hours: 1)),
        random: random,
      ),
      winner,
    );
    expect(await db.settingsDao.get(key), '$winner');
  });
  test(
    'individual method, service, DNS and selector opt-out affect one source',
    () async {
      await db.settingsDao.put('ping.method', 'GET');
      await db.settingsDao.put('vpn.defaultDirect', 'on');
      await db.settingsDao.put(
        'dns.remote',
        'https://default.example.invalid/dns-query',
      );
      const custom = 'https://dns.example.invalid/dns-query';
      await put({
        'ping.method': 'HEAD',
        'ping.service': 'https://custom.example.invalid/status',
        'dns.remote': custom,
        'vpn.customRouting': 'off',
      });
      final own = await ProbeSettings.read(db, subscriptionId: first);
      expect(own.method, 'HEAD');
      expect(own.service, 'https://custom.example.invalid/status');
      expect(
        (await ProbeSettings.read(db, subscriptionId: other)).method,
        'GET',
      );
      for (final android in [true, false]) {
        final link = fixture.link('socks://target.example.invalid:1080');
        final local = await previewConfig(
          db,
          link,
          android: android,
          subscriptionId: first,
        );
        final global = await previewConfig(
          db,
          link,
          android: android,
          subscriptionId: other,
        );
        for (final (config, own) in [(local, true), (global, false)]) {
          expect(jsonEncode(config['dns']).contains(custom), own);
          final rules = (config['routing']! as Map)['rules']! as List;
          expect((rules.last as Map)['outboundTag'], own ? 'proxy' : 'direct');
        }
        final provider = await previewConfig(
          db,
          fixture.jsonNode(),
          android: android,
          subscriptionId: first,
        );
        expect(jsonEncode(provider['dns']), isNot(contains(custom)));
        await db.settingsDao.put('dns.useProfile', 'off');
        final replacement = await previewConfig(
          db,
          fixture.jsonNode(),
          android: android,
          subscriptionId: first,
        );
        expect(jsonEncode(replacement['dns']), contains(custom));
        expect(jsonEncode(replacement['routing']), contains('geosite:private'));
        await db.settingsDao.remove('dns.useProfile');
      }
    },
  );
}
