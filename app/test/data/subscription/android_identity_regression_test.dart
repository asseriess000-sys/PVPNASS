import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/app/start_selection.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/features/home/server_groups.dart';

const _link = 'socks://fixture.invalid:1080#West';
const _other = 'socks://near.invalid:1080#Other';
const String _selected = SubscriptionRepository.selectedNodeKey;

class _Fixture implements HttpClientAdapter {
  List<String> links = [_link, _other];
  List<String> exits = [];
  bool changedLog = false;
  String title = 'West';
  Map<String, String> labels = {};

  Map<String, Object?> _server(String tag) => {
    'protocol': 'socks',
    'tag': tag,
    'settings': {
      'servers': [
        {'address': '$tag.invalid', 'port': 1080},
      ],
    },
  };

  Map<String, Object?> _profile(String exit) => {
    'remarks': labels[exit] ?? title,
    'outbounds': [_server('main'), _server(exit)],
    'routing': {
      'balancers': [
        {
          'tag': 'pool-$exit',
          'selector': [exit],
        },
      ],
      'rules': [
        {'network': 'tcp,udp', 'balancerTag': 'pool-$exit'},
      ],
    },
    'log': {'loglevel': changedLog ? 'error' : 'warning'},
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    if (links.isNotEmpty && !options.uri.path.endsWith('/json')) {
      return ResponseBody.fromString(links.join('\n'), 200);
    }
    return exits.isEmpty
        ? ResponseBody.fromString('', 404)
        : ResponseBody.fromString(
            jsonEncode(exits.map(_profile).toList()),
            200,
          );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late AppDatabase db;
  late _Fixture input;
  late SubscriptionRepository repo;
  late DateTime now;
  late Set<int> invalidated;
  int? active;

  setUp(() async {
    input = _Fixture();
    now = DateTime.utc(2026, 12, 27);
    active = null;
    invalidated = {};
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('vpn.autoConnect', 'on');
    repo = SubscriptionRepository(
      db: db,
      secrets: InMemorySecureStore(),
      clock: () => now,
      canReplaceNodes: (ids) async => !ids.contains(active),
      invalidateNodes: (ids) async {
        invalidated.addAll(ids);
        return true;
      },
      client: SubscriptionClient(
        appVersion: 'test',
        osName: 'Android',
        identity: () async => const DeviceIdentity(
          hwid: 'test',
          os: 'Android',
          osVersion: '15',
          model: 'test',
        ),
        options: const SubscriptionClientOptions(retryDelays: []),
        directAdapter: (_) => input,
      ),
    );
  });
  tearDown(() => db.close());
  Future<int> add() async =>
      (await repo.add('https://one.invalid/main')).subscriptionId;
  Future<int?> launch() => startSelection(db, android: true, now: now);
  Future<void> choose(int id) => db.settingsDao.put(_selected, id.toString());

  test(
    'Android rotates four routes between attached and standalone profiles',
    () async {
      input
        ..links = [
          for (var i = 0; i < 4; i++)
            if (i.isEven)
              'socks://main.invalid:1080#West$i'
            else
              'socks://fixture.invalid:1080#West$i',
        ]
        ..exits = ['alpha', 'beta', 'gamma', 'delta'];
      void labels(int step) {
        input.labels = {
          for (var i = 0; i < input.exits.length; i++)
            input.exits[i]: 'West${(i + step) % input.exits.length}',
        };
      }

      labels(0);
      final id = await add();
      bool alpha(ServerNodeRow r) =>
          (r.providerJson ?? r.rawSource).contains('pool-alpha');
      final previous = (await db.serverNodesDao.bySubscription(id))
          .singleWhere(alpha);
      await choose(previous.id);
      await db.serverNodesDao.setFavorite(previous.id, favorite: true);
      labels(1);
      await repo.refresh(id);
      final current = (await db.serverNodesDao.bySubscription(id))
          .singleWhere(alpha);
      expect(current.name, 'West1');
      expect(current.id, previous.id);
      expect(current.isFavorite, isTrue);
      expect(await launch(), previous.id);
    },
  );

  test('Android retired JSON after the other branch has disappeared', () async {
    input
      ..links = []
      ..exits = ['alpha', 'beta'];
    final id = await add();
    final original = (await db.serverNodesDao.bySubscription(id)).first;
    await choose(original.id);
    await db.serverNodesDao.setFavorite(original.id, favorite: true);
    input.exits = ['alpha'];
    await repo.refresh(id);
    expect(await launch(), original.id);
    input.changedLog = true;
    await repo.refresh(id);
    expect(await launch(), original.id);
    input.exits = ['delta'];
    await repo.refresh(id);
    final current = (await db.serverNodesDao.bySubscription(id)).single;
    expect(current.isFavorite, isFalse);
    expect(current.id, isNot(original.id));
    expect(await launch(), isNull);
  });

  for (final attached in ['West', 'East', 'both']) {
    for (final action in ['swap', 'remove', 'active', 'rollback']) {
      test(
        'Android $action of profiles sharing a main, attached $attached',
        () async {
          input
            ..links = [
              for (final name in ['West', 'East'])
                if (name == attached || attached == 'both')
                  'socks://main.invalid:1080#$name'
                else
                  'socks://fixture.invalid:1080#$name',
            ]
            ..labels = {'gamma': 'East'}
            ..exits = ['alpha', 'gamma'];
          final id = await add();
          bool alpha(ServerNodeRow row) =>
              (row.providerJson ?? row.rawSource).contains('pool-alpha');
          final original = (await db.serverNodesDao.bySubscription(id))
              .singleWhere(alpha);
          await choose(original.id);
          await db.serverNodesDao.setFavorite(original.id, favorite: true);
          final snapshot = await db.serverNodesDao.bySubscription(id);
          input.changedLog = true;
          if (action == 'remove') {
            input.exits = ['gamma', 'delta'];
          } else {
            input
              ..labels = {'alpha': 'East'}
              ..exits = ['gamma', 'alpha'];
          }
          if (action == 'active') {
            active = original.id;
            await expectLater(
              repo.refresh(id),
              throwsA(
                isA<SubscriptionFailure>().having(
                  (f) => f.code,
                  'code',
                  SubscriptionFailureCode.activeProfileChanged,
                ),
              ),
            );
            expect(await db.serverNodesDao.bySubscription(id), snapshot);
            expect(await launch(), original.id);
            return;
          }
          if (action == 'rollback') {
            // Сбой происходит уже после освобождения обоих ключей. Все
            // предварительные изменения должны откатиться вместе.
            await db.customStatement(
              'CREATE TEMP TRIGGER fail_rotation BEFORE UPDATE ON server_nodes '
              "WHEN OLD.stable_key LIKE 'moving:%' AND NEW.stable_key NOT LIKE 'moving:%' "
              "BEGIN SELECT RAISE(ABORT, 'fixture'); END",
            );
            await expectLater(repo.refresh(id), throwsA(isA<Exception>()));
            expect(await db.serverNodesDao.bySubscription(id), snapshot);
            expect(await launch(), original.id);
            await db.customStatement('DROP TRIGGER fail_rotation');
          }
          await repo.refresh(id);
          final current = await db.serverNodesDao.bySubscription(id);
          expect(
            current.map((r) => r.stableKey).toSet().length,
            current.length,
          );
          if (action == 'remove') {
            expect(current.where(alpha), isEmpty);
            expect(current.where((r) => r.isFavorite), isEmpty);
            expect(current.where((r) => r.id == original.id), isEmpty);
            expect(await launch(), isNull);
          } else {
            final route = current.singleWhere(alpha);
            expect(route.name, 'East');
            expect(route.id, original.id);
            expect(route.isFavorite, isTrue);
            expect(await launch(), original.id);
          }
          await repo.refresh(id);
          final repeated = await db.serverNodesDao.bySubscription(id);
          expect(repeated.map((r) => r.id), current.map((r) => r.id));
        },
      );
    }
  }

  for (final initiallySingle in [true, false]) {
    test(
      'Android does not give a new group id 1 of a removed plan, initially single=$initiallySingle',
      () async {
        input
          ..links = []
          ..labels = {'gamma': 'East'}
          ..exits = [
            'alpha',
            if (!initiallySingle) ...['beta', 'gamma'],
          ];
        final id = await add();
        await choose(1);
        await db.serverNodesDao.setFavorite(1, favorite: true);
        input.exits = ['alpha', 'gamma'];
        await repo.refresh(id);
        final current = await db.serverNodesDao.bySubscription(id);
        expect(current.map((r) => r.stableKey.split(':').first), [
          if (initiallySingle) 'j1' else 'n1d',
          'n1d',
        ]);
        expect(current.first.id, 1);
        input.exits = ['delta', 'gamma'];
        final source = (await db.subscriptionsDao.byId(id))!;
        final change = repo.startAddressChange(
          source,
          'https://changed.invalid/main',
          idle: () => true,
        );
        final preview = await change.check();
        expect(await change.apply(), isTrue);
        final after = await db.serverNodesDao.bySubscription(id);
        final delta = after.singleWhere(
          (r) => r.rawSource.contains('pool-delta'),
        );
        expect(delta.id, isNot(1));
        expect(delta.isFavorite, isFalse);
        expect(await launch(), isNull);
        expect(preview.selectionLost, isTrue);
        expect(preview.favoritesLost, 1);
      },
    );
  }

  for (final flow in ['manual', 'scheduled', 'address']) {
    for (final sameUri in [true, false]) {
      test(
        'Android expires retired JSON even with a paired URI: $flow, shared=$sameUri',
        () async {
          input
            ..links = [
              _link,
              if (sameUri)
                'socks://fixture.invalid:1080#East'
              else
                'socks://east.invalid:1080#East',
            ]
            ..labels = {'gamma': 'East'}
            ..exits = ['alpha', 'gamma'];
          final id = await add();
          final previous = (await db.serverNodesDao.bySubscription(id))
              .singleWhere((r) => r.rawSource.contains('pool-alpha'));
          await choose(previous.id);
          await db.serverNodesDao.setFavorite(previous.id, favorite: true);
          input.exits = ['delta', 'gamma'];
          now = now.add(const Duration(days: 8));
          if (flow == 'manual') {
            await repo.refresh(id);
          } else if (flow == 'scheduled') {
            await repo.refreshDue(canRefresh: () => true);
          } else {
            final source = (await db.subscriptionsDao.byId(id))!;
            final change = repo.startAddressChange(
              source,
              'https://panel.invalid/second',
              idle: () => true,
            );
            final summary = await change.check();
            expect(summary.selectionLost, isTrue);
            expect(summary.favoritesLost, 1);
            expect(await change.apply(), isTrue);
          }
          final current = (await db.serverNodesDao.bySubscription(id))
              .singleWhere((r) => r.rawSource.contains('pool-delta'));
          expect(current.isFavorite, isFalse);
          expect(current.id, isNot(previous.id));
          expect(await launch(), isNull);
        },
      );
    }

    test('Android preserves JSON when aliases trade names: $flow', () async {
      input
        ..exits = ['alpha', 'beta', 'gamma']
        ..labels = {'alpha': 'West', 'beta': 'East', 'gamma': 'North'}
        ..links = [
          for (final name in input.labels.values)
            'socks://fixture.invalid:1080#$name',
        ];
      final id = await add();
      final previous = (await db.serverNodesDao.bySubscription(id))
          .singleWhere((r) => r.rawSource.contains('pool-alpha'));
      await choose(previous.id);
      await db.serverNodesDao.setFavorite(previous.id, favorite: true);
      input
        ..exits = ['beta', 'alpha', 'gamma']
        ..labels = {'alpha': 'East', 'beta': 'North', 'gamma': 'West'};
      now = now.add(const Duration(days: 8));
      if (flow == 'manual') {
        await repo.refresh(id);
      } else if (flow == 'scheduled') {
        await repo.refreshDue(canRefresh: () => true);
      } else {
        final source = (await db.subscriptionsDao.byId(id))!;
        final change = repo.startAddressChange(
          source,
          'https://panel.invalid/second',
          idle: () => true,
        );
        final summary = await change.check();
        expect(summary.selectionLost, isFalse);
        expect(summary.favoritesLost, 0);
        expect(await change.apply(), isTrue);
      }
      final current = (await db.serverNodesDao.bySubscription(id))
          .singleWhere((r) => r.rawSource.contains('pool-alpha'));
      expect(current.name, 'East');
      expect(current.isFavorite, isTrue);
      expect(current.id, previous.id);
      expect(await launch(), previous.id);
    });

    for (final renamed in [true, false]) {
      test(
        'Android preserves routing across two $flow changes, rename=$renamed',
        () async {
          input
            ..links = []
            ..exits = ['alpha', 'beta', 'gamma'];
          final id = await add();
          final rows = await db.serverNodesDao.bySubscription(id);
          final initial = rows.singleWhere(
            (r) => r.rawSource.contains('pool-alpha'),
          );
          await choose(initial.id);
          await db.serverNodesDao.setFavorite(initial.id, favorite: true);
          for (final round in [1, 2]) {
            now = now.add(const Duration(days: 8));
            input.changedLog = round == 1;
            if (round == 2 && renamed) input.title = 'Winter';
            input.exits = round == 1
                ? ['gamma', 'alpha', 'beta']
                : ['delta', 'beta', 'gamma', if (renamed) 'alpha'];
            AddressChangeSummary? preview;
            if (flow == 'manual') {
              await repo.refresh(id);
            } else if (flow == 'scheduled') {
              await repo.refreshDue(canRefresh: () => true);
            } else {
              final source = (await db.subscriptionsDao.byId(id))!;
              final change = repo.startAddressChange(
                source,
                'https://panel$round.invalid/main',
                idle: () => true,
              );
              preview = await change.check();
              expect(await change.apply(), isTrue);
            }
            final next = await db.serverNodesDao.bySubscription(id);
            expect(next, hasLength(round == 2 && renamed ? 4 : 3));
            if (round == 2 && renamed) {
              expect(next.every((row) => row.name == 'Winter'), isTrue);
            }
            final alpha = next
                .where((r) => r.rawSource.contains('pool-alpha'))
                .firstOrNull;
            expect(await launch(), alpha?.id);
            expect(next.where((r) => r.isFavorite).firstOrNull?.id, alpha?.id);
            if (preview != null) {
              expect(preview.selectionLost, alpha == null);
              expect(preview.favoritesLost, alpha == null ? 1 : 0);
            }
          }
        },
      );
    }
  }

  for (final mode in ['manual', 'background', 'tile', 'active']) {
    test(
      'Android first ambiguous profiles invalidate previous plain default: $mode',
      () async {
        final id = await add();
        final rows = await db.serverNodesDao.bySubscription(id);
        final previous = ServerGroup.firstUsable(rows, protectPairs: true)!;
        expect(previous, rows.singleWhere((r) => r.rawSource == _link).id);
        final other = rows.singleWhere((r) => r.rawSource == _other);
        await choose(mode == 'tile' ? other.id : previous);
        input.exits = ['alpha', 'beta'];
        if (mode == 'active') {
          active = previous;
          await expectLater(
            repo.refresh(id),
            throwsA(
              isA<SubscriptionFailure>().having(
                (f) => f.code,
                'code',
                SubscriptionFailureCode.activeProfileChanged,
              ),
            ),
          );
          expect(await db.serverNodesDao.bySubscription(id), hasLength(2));
          return;
        }
        if (mode == 'background') {
          now = now.add(const Duration(days: 7));
          await repo.refreshDue(canRefresh: () => true);
        } else {
          await repo.refresh(id);
        }
        expect(await db.serverNodesDao.bySubscription(id), hasLength(4));
        expect(invalidated, contains(previous));
        expect(await launch(), mode == 'tile' ? other.id : isNot(previous));
      },
    );
  }

  for (final extraLink in [false, true]) {
    test(
      'Android keeps explicitly selected URI after one extra ${extraLink ? "URI" : "JSON"} disappears',
      () async {
        input.exits = ['alpha', if (!extraLink) 'beta'];
        if (extraLink) input.links.add('socks://second.invalid:1080#West');
        final id = await add();
        final rows = await db.serverNodesDao.bySubscription(id);
        final previous = rows.singleWhere((r) => r.rawSource == _link);
        await choose(previous.id);
        input
          ..links = [_link, _other]
          ..exits = ['alpha'];
        await repo.refresh(id);
        expect(await launch(), previous.id);
        expect(invalidated, isNot(contains(previous.id)));
      },
    );
  }

  for (final jsonOnly in [true, false]) {
    for (final exit in ['alpha', 'beta']) {
      test(
        'Android same-title plans preserve $exit after order and log level change, JSON-only=$jsonOnly',
        () async {
          input
            ..exits = ['alpha', 'beta']
            ..links = [if (!jsonOnly) _other];
          final id = await add();
          final rows = await db.serverNodesDao.bySubscription(id);
          final previous = rows.singleWhere(
            (r) => r.rawSource.contains('pool-$exit'),
          );
          await choose(previous.id);
          await db.serverNodesDao.setFavorite(previous.id, favorite: true);
          input
            ..exits = ['beta', 'alpha']
            ..changedLog = true;
          await repo.refresh(id);
          final fresh = await db.serverNodesDao.bySubscription(id);
          final matching = fresh.singleWhere(
            (r) => r.rawSource.contains('pool-$exit'),
          );
          expect(await launch(), matching.id);
          expect(fresh.singleWhere((r) => r.isFavorite).id, matching.id);
        },
      );
    }
  }
}
