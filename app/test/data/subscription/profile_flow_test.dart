import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/parsers/subscription_text.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/features/home/node_details.dart';

import '../../support/test_server.dart';

const link = 'socks://unit.invalid:1080#Test';
Map<String, Object?> config([String target = 'direct']) => {
  'remarks': 'Test',
  'inbounds': [
    {'tag': 'one', 'protocol': 'socks'},
    {'tag': 'two', 'protocol': 'socks'},
  ],
  'outbounds': [
    {
      'tag': 'proxy',
      'protocol': 'socks',
      'settings': {
        'servers': [
          {'address': 'unit.invalid', 'port': 1080},
        ],
      },
    },
    {'tag': 'direct', 'protocol': 'freedom'},
  ],
  'dns': {
    'servers': ['1.1.1.1'],
  },
  'routing': {
    'rules': [
      {
        'inboundTag': ['two'],
        'domain': ['domain:example.org'],
        'outboundTag': target,
      },
      {'network': 'tcp,udp', 'outboundTag': 'proxy'},
    ],
  },
  'meta': {'weight': 0.4},
};

void main() {
  test('Panel may grow and shrink servers, groups and routing rules', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var size = 2;
    var groups = 1;
    var ruleCount = 1;
    final server = await TestServer.start((r) {
      if (!r.uri.path.endsWith('/json')) {
        return respond(
          r,
          List.generate(
            size,
            (i) => 'socks://node$i.invalid:1080#N$i',
          ).join('\n'),
        );
      }
      return respond(
        r,
        jsonEncode(
          List.generate(size, (i) {
            final pool = i < groups;
            return {
              'remarks': 'N$i',
              'outbounds': [
                {
                  'tag': 'proxy',
                  'protocol': 'socks',
                  'settings': {
                    'servers': [
                      {
                        'address': pool ? 'other$i.invalid' : 'node$i.invalid',
                        'port': 1080,
                      },
                    ],
                  },
                },
              ],
              'routing': {
                if (pool)
                  'balancers': [
                    {
                      'tag': 'pool',
                      'selector': ['proxy'],
                    },
                  ],
                'rules': List.generate(
                  ruleCount,
                  (j) => {
                    'domain': ['domain:example$j.invalid'],
                    if (pool) 'balancerTag': 'pool' else 'outboundTag': 'proxy',
                  },
                ),
              },
            };
          }),
        ),
      );
    });
    addTearDown(server.close);
    final repo = SubscriptionRepository(
      db: db,
      secrets: InMemorySecureStore(),
      client: SubscriptionClient(
        appVersion: '1.0.7',
        identity: () async => const DeviceIdentity(
          hwid: 'test',
          os: 'Android',
          osVersion: '15',
          model: 'test',
        ),
      ),
    );
    final id = (await repo.add(server.url())).subscriptionId;
    final initial = await db.serverNodesDao.bySubscription(id);
    expect(initial, hasLength(3));
    final persistent = initial.first.id;
    await db.serverNodesDao.setFavorite(persistent, favorite: true);
    await db.settingsDao.put(
      SubscriptionRepository.selectedNodeKey,
      '$persistent',
    );
    for (final (servers, pools, rules) in [
      (31, 7, 9),
      (5, 2, 3),
      (1, 0, 1),
      (12, 4, 6),
      (3, 0, 2),
    ]) {
      size = servers;
      groups = pools;
      ruleCount = rules;
      await repo.refresh(id);
      final rows = await db.serverNodesDao.bySubscription(id);
      expect(rows, hasLength(size + groups));
      expect(rows.first.id, persistent);
      expect(rows.first.isFavorite, isTrue);
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        (servers == 12 ? rows[servers].id : persistent).toString(),
      );
      final profiles = rows
          .map(NodeRows.toNode)
          .whereType<XrayJsonNode>()
          .toList();
      expect(profiles, hasLength(size));
      final routes = profiles.map((p) => p.config['routing']! as Map);
      expect(
        routes.where((m) => m.containsKey('balancers')),
        hasLength(groups),
      );
      expect(
        routes.every((m) => (m['rules'] as List).length == ruleCount),
        isTrue,
      );
    }
    final kept = await db.serverNodesDao.bySubscription(id);
    size = 0;
    await expectLater(repo.refresh(id), throwsA(isA<SubscriptionFailure>()));
    expect(await db.serverNodesDao.bySubscription(id), kept);
  });
  for (final prefer in [true, false]) {
    test(
      'Automatic recovery with no panel headers and JSON preference $prefer',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        var offer = false;
        final server = await TestServer.start((r) {
          if (!r.uri.path.endsWith('/json')) {
            return respond(r, '$link\nsocks://pool.invalid:1080#Auto');
          }
          if (!offer) return respond(r, '', status: 404);
          final pool = config()
            ..['remarks'] = 'Auto'
            ..['routing'] = {
              'balancers': [
                {
                  'tag': 'auto',
                  'selector': ['proxy'],
                },
              ],
              'rules': [
                {'network': 'tcp,udp', 'balancerTag': 'auto'},
              ],
            };
          return respond(r, jsonEncode([config(), pool]));
        });
        addTearDown(server.close);
        final repo = SubscriptionRepository(
          db: db,
          secrets: InMemorySecureStore(),
          client: SubscriptionClient(
            appVersion: '1.0.7',
            identity: () async => const DeviceIdentity(
              hwid: 'test',
              os: 'Android',
              osVersion: '15',
              model: 'test',
            ),
          ),
        );
        final id = (await repo.add(server.url())).subscriptionId;
        final original = await db.serverNodesDao.bySubscription(id);
        expect(original, hasLength(2));
        final selected = original.last.id;
        await db.settingsDao.put(
          SubscriptionRepository.selectedNodeKey,
          '$selected',
        );
        await db.serverNodesDao.setFavorite(selected, favorite: true);
        if (!prefer) await db.settingsDao.put('vpn.useProfileRules', 'off');
        // Как на 1.0.6 — только ссылки, без отметки о проверке.
        await db.settingsDao.remove('subs.jsonChecked.$id');
        offer = true;
        Future<void> start(bool idle) async {
          await repo.refreshDue(canRefresh: () => idle, recoverProfiles: true);
        }

        await start(false);
        expect(server.requests, hasLength(2));
        await start(true);
        expect(server.requests, hasLength(4));
        final rows = await db.serverNodesDao.bySubscription(id);
        expect(rows, hasLength(3));
        expect(rows.first.providerJson, isNotNull);
        expect(rows[1].id, selected);
        expect(rows[1].isFavorite, isTrue);
        expect(rows[1].rawSource, original.last.rawSource);
        expect(rows.last.rawSource, contains('balancerTag'));
        expect(
          await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
          (prefer ? rows.last.id : selected).toString(),
        );
        await start(true);
        expect(server.requests, hasLength(4));
        await repo.refresh(id);
        expect(
          (await db.serverNodesDao.bySubscription(id)).map((r) => r.id),
          rows.map((r) => r.id),
        );
      },
    );
  }
  test('Automatic change to JSON cannot remove the original links', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var body = link;
    var now = DateTime.utc(2026);
    final server = await TestServer.start((r) => respond(r, body));
    addTearDown(server.close);
    final repo = SubscriptionRepository(
      db: db,
      clock: () => now,
      secrets: InMemorySecureStore(),
      client: SubscriptionClient(
        appVersion: '1.0.7',
        identity: () async => const DeviceIdentity(
          hwid: 'test',
          os: 'Android',
          osVersion: '15',
          model: 'test',
        ),
      ),
    );
    final id = (await repo.add(server.url())).subscriptionId;
    final before = await db.serverNodesDao.bySubscription(id);
    now = now.add(const Duration(days: 1));
    body = jsonEncode(config());
    expect(await repo.refreshDue(canRefresh: () => true), isEmpty);
    expect(await db.serverNodesDao.bySubscription(id), before);
    expect((await db.subscriptionsDao.byId(id))!.lastError, 'formatChange');
    await repo.refresh(id);
    expect(
      await repo.nodeById(
        (await db.serverNodesDao.bySubscription(id)).single.id,
      ),
      isA<XrayJsonNode>(),
    );
  });
  test('Reordered profiles keep their row ids, manual variants survive and missing targets do not overwrite', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final a = config();
    final b = config('proxy');
    var body = jsonEncode([a, b]);
    final server = await TestServer.start((r) => respond(r, body));
    addTearDown(server.close);
    final repo = SubscriptionRepository(
      db: db,
      secrets: InMemorySecureStore(),
      client: SubscriptionClient(
        appVersion: '1.0.7',
        identity: () async => const DeviceIdentity(
          hwid: 'test',
          os: 'Windows',
          osVersion: '11',
          model: 'test',
        ),
      ),
    );
    final id = (await repo.add(server.url())).subscriptionId;
    final rows = await db.serverNodesDao.bySubscription(id);
    await db.serverNodesDao.setFavorite(rows.first.id, favorite: true);
    body = jsonEncode([b, a]);
    await repo.refresh(id);
    final swapped = await db.serverNodesDao.bySubscription(id);
    expect(swapped.map((r) => r.id), rows.reversed.map((r) => r.id));
    expect(swapped.last.isFavorite, isTrue);
    final nodes = swapped.map((r) => NodeRows.toNode(r)!).toList();
    final manual = await repo.addManualNodes(nodes);
    expect(manual, hasLength(2));
    expect(await repo.addManualNodes(nodes), isEmpty);
    expect(await repo.editManualNode(manual.first, nodes.last), isFalse);
    body = jsonEncode([
      a,
      config()
        ..['routing'] = {
          'rules': [
            {'network': 'tcp'},
          ],
        },
    ]);
    await expectLater(repo.refresh(id), throwsA(isA<SubscriptionFailure>()));
    expect(await db.serverNodesDao.bySubscription(id), swapped);
  });
  test('Read BOM and declared Unicode, reject incomplete characters', () {
    final units = '🚀$link'.codeUnits;
    for (final little in [true, false]) {
      final b = Uint8List.fromList([
        for (final v in [0xfeff, ...units])
          if (little) ...[v & 255, v >> 8] else ...[v >> 8, v & 255],
      ]);
      expect(SubscriptionText.decode(b), '🚀$link');
      expect(
        SubscriptionText.decode(
          b.sublist(2),
          charset: little ? 'utf-16le' : 'UTF-16BE',
        ),
        '🚀$link',
      );
    }
    expect(
      () => SubscriptionText.decode(Uint8List.fromList([255, 254, 1])),
      throwsFormatException,
    );
    expect(
      () => SubscriptionText.decode(Uint8List.fromList([255, 254, 1, 216])),
      throwsFormatException,
    );
    expect(
      SubscriptionText.decode(Uint8List.fromList([233]), charset: 'latin1'),
      'é',
    );
  });
  test(
    'Profiles with identical main exit and different routes stay distinct',
    () {
      final p = SubscriptionParser.parse(
        jsonEncode([config(), config('proxy'), config()]),
      );
      expect(p.nodes, hasLength(2));
      expect(p.duplicatesRemoved, 1);
      expect(p.nodes.map((e) => e.stableKey).toSet(), hasLength(2));
    },
  );
  test('Nested templates and mixed formats retain order and record errors', () {
    final parsed = SubscriptionParser.parse(
      jsonEncode({
        'data': {
          'profiles': [
            {'config': jsonEncode(config())},
            'bad',
            link,
            config('missing'),
          ],
        },
      }),
    );
    expect(parsed.nodes, hasLength(2));
    expect(parsed.failures.map((f) => f.position), [2, 4]);
    expect((parsed.nodes.first.node as XrayJsonNode).config, config());
    final json = jsonEncode(config());
    expect(
      SubscriptionParser.parse('$link\rsocks://unit2.invalid:1080\r$json')
          .nodes,
      hasLength(3),
    );
  });
  test(
    'Custom links get a full preview without fabricating a panel profile',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final node = SubscriptionParser.parse(link).nodes.single.node;
      for (final android in [true, false]) {
        final result = await previewConfig(db, node, android: android);
        expect(
          result.keys,
          containsAll(['inbounds', 'outbounds', 'routing', 'dns']),
        );
      }
      final node2 = SubscriptionParser.parse(jsonEncode(config()))
          .nodes
          .single
          .node;
      final result = await previewConfig(db, node2, android: true);
      final rules = (result['routing']! as Map)['rules'] as List;
      expect(
        (rules[rules.length - 2] as Map)['inboundTag'],
        contains('tun-in'),
      );
      expect((node2 as XrayJsonNode).config, config());
    },
  );

  test(
    'Missing HWID response markers do not suppress a panel profile',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var supplement = jsonEncode([config()]);
      var offer = false;
      final server = await TestServer.start((r) {
        if (r.uri.path.endsWith('/json')) {
          return offer ? respond(r, supplement) : respond(r, '', status: 404);
        }
        return respond(
          r,
          base64.encode(utf8.encode(link)),
          headers: offer
              ? {
                  'Subscription-Userinfo': 'upload=1; total=9',
                  'profile-title': 'test',
                }
              : {},
        );
      });
      addTearDown(server.close);
      final client = SubscriptionClient(
        appVersion: '1.0.7',
        osName: 'Android',
        identity: () async => const DeviceIdentity(
          hwid: 'test',
          os: 'Android',
          osVersion: '15',
          model: 'test',
        ),
      );
      final secrets = InMemorySecureStore();
      SubscriptionRepository open() =>
          SubscriptionRepository(db: db, secrets: secrets, client: client);
      final id = (await open().add(server.url('/sub/entry/?type=1')))
          .subscriptionId;
      final original = (await db.serverNodesDao.bySubscription(id)).single;
      expect(original.providerJson, isNull);
      await db.serverNodesDao.setFavorite(original.id, favorite: true);
      offer = true;
      final report = await open().inspect(id);
      expect(report.response.extraCount, 1);
      expect(report.response.providerProfiles, hasLength(1));
      expect((await db.serverNodesDao.byId(original.id))!.providerJson, isNull);
      expect(server.requests.last.uri.toString(), '/sub/entry/json?type=1');
      expect(
        server.requests.last.headers.value('user-agent'),
        'PVPNASS/1.0.7 (Android)',
      );
      expect(server.requests.last.headers.value('x-hwid'), 'test');
      final source = (await db.subscriptionsDao.byId(id))!;
      final missing = SubscriptionRepository.missingProfiles([
        original,
      ], report);
      expect(missing.length, 1);
      final count = server.requests.length;
      await open().fillMissing(source, missing);
      expect(server.requests.length, count);
      expect(await db.subscriptionsDao.byId(id), source);
      final attached = (await db.serverNodesDao.byId(original.id))!;
      expect(attached.rawSource, original.rawSource);
      expect(attached.isFavorite, isTrue);
      expect(attached.providerJson, isNotNull);
      expect(
        SubscriptionRepository.missingProfiles([attached], report).isEmpty,
        isTrue,
      );
      await expectLater(open().fillMissing(source, missing), throwsStateError);
      expect(await db.serverNodesDao.byId(original.id), attached);
      await open().refresh(id);
      final updated = (await db.serverNodesDao.bySubscription(id)).single;
      expect(updated.id, original.id);
      expect(updated.isFavorite, isTrue);
      expect(updated.rawSource, original.rawSource);
      expect((NodeRows.toNode(updated)! as XrayJsonNode).config, config());
      expect(
        (await open().nodeById(original.id) as XrayJsonNode?)?.config,
        config(),
      );
      for (final broken in [
        jsonEncode([config(), 'bad']),
        jsonEncode([config()..remove('routing')]),
        '[]',
        link,
      ]) {
        supplement = broken;
        await expectLater(
          open().refresh(id),
          throwsA(isA<SubscriptionFailure>()),
        );
        expect((await db.serverNodesDao.bySubscription(id)).single, updated);
      }
    },
  );
  test('Marzban typed endpoint, mixed links, explicit path and stale profile protection', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    late TestServer server;
    server = await TestServer.start((r) {
      if (r.uri.path.endsWith('/json')) return respond(r, '', status: 404);
      if (r.uri.path.endsWith('/v2ray-json')) {
        return respond(r, jsonEncode([config()]));
      }
      return respond(
        r,
        link,
        headers: {
          'subscription-userinfo': 'total=99',
          'profile-web-page-url': server.url(),
        },
      );
    });
    addTearDown(server.close);
    final client = SubscriptionClient(
      appVersion: '1.0.7',
      identity: () async => const DeviceIdentity(
        hwid: 'test',
        os: 'Windows',
        osVersion: '11',
        model: 'test',
      ),
    );
    final repo = SubscriptionRepository(
      db: db,
      secrets: InMemorySecureStore(),
      client: client,
    );
    expect((await client.fetch(server.url())).extraCount, 1);
    expect(server.requests, hasLength(3));
    final id = (await repo.add('${server.url()}/v2ray-json')).subscriptionId;
    expect(server.requests, hasLength(4));
    server.handler = (r) => respond(r, link);
    await expectLater(repo.refresh(id), throwsA(isA<SubscriptionFailure>()));
    expect(
      NodeRows.toNode((await db.serverNodesDao.bySubscription(id)).single),
      isA<XrayJsonNode>(),
    );
  });
}
