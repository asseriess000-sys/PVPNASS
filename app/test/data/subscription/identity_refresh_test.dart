import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';

import '../../support/test_server.dart';

Map<String, Object?> _profile(String name, {int port = 1080, String? rule}) => {
  'remarks': name,
  'outbounds': [
    {
      'tag': 'proxy',
      'protocol': 'socks',
      'settings': {
        'servers': [
          {'address': 'edge.invalid', 'port': port},
        ],
      },
    },
    {'tag': 'deny', 'protocol': 'blackhole'},
  ],
  'routing': {
    'rules': [
      {
        'type': 'field',
        'port': rule ?? (name == 'Oslo' ? '22' : '25'),
        'outboundTag': 'deny',
      },
    ],
  },
};

void main() {
  group('identity of a complete profile', () {
    late AppDatabase db;
    late List<Map<String, Object?>> profiles;
    late SubscriptionRepository repo;
    late TestServer server;
    late int checks;
    late int protected;
    late int protectAfter;
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      checks = 0;
      protected = -1;
      protectAfter = 0;
      server = await TestServer.start((r) => respond(r, jsonEncode(profiles)));
      repo = SubscriptionRepository(
        db: db,
        secrets: InMemorySecureStore(),
        canReplaceNodes: (ids) async =>
            ++checks <= protectAfter || !ids.contains(protected),
        client: SubscriptionClient(
          appVersion: 'test',
          osName: 'Android',
          options: const SubscriptionClientOptions(retryDelays: []),
          identity: () async => const DeviceIdentity(
            hwid: 'synthetic-identity-0000',
            os: 'Android',
            osVersion: '15',
            model: 'Test',
          ),
        ),
      );
    });
    tearDown(() async {
      await server.close();
      await db.close();
    });

    for (final operation in [
      'delete subscription',
      'delete node',
      'edit manual',
    ]) {
      for (final delayed in [false, true]) {
        test(
          'protect selector used by another subscription on $operation, late=$delayed',
          () async {
            profiles = [_profile('Amsterdam'), _profile('Oslo', port: 1082)];
            final url = server.url('/sample');
            final id = (await repo.add(url)).subscriptionId;
            final nodes = await db.serverNodesDao.bySubscription(id);
            final manual = operation == 'edit manual';
            protected = manual
                ? (await repo.addManualNodes([
                    (await repo.nodeById(nodes.first.id))!,
                  ])).single
                : nodes.first.id;
            final before = await db.serverNodesDao.byId(protected);
            await db.settingsDao.put(
              SubscriptionRepository.selectedNodeKey,
              nodes.last.id.toString(),
            );
            checks = 0;
            protectAfter = delayed ? 1 : 0;
            Future<void> change() async {
              if (manual) {
                await repo.editManualNode(
                  protected,
                  (await repo.nodeById(nodes.last.id))!,
                );
              } else if (operation == 'delete node') {
                await repo.removeNode(protected);
              } else {
                await repo.remove(id);
              }
            }

            await expectLater(
              change(),
              throwsA(
                isA<SubscriptionFailure>().having(
                  (failure) => failure.code,
                  'kind',
                  SubscriptionFailureCode.activeProfileChanged,
                ),
              ),
            );
            expect(checks, protectAfter + 1);
            expect(await db.serverNodesDao.byId(protected), before);
            expect(await db.serverNodesDao.bySubscription(id), nodes);
            expect(await repo.findByUrl(url), id);
            expect(
              await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
              nodes.last.id.toString(),
            );
          },
        );
      }
    }

    for (final delayed in [false, true]) {
      test(
        'active primary or selector stays pinned during sync (later=$delayed)',
        () async {
          profiles = [_profile('Amsterdam'), _profile('Oslo', port: 1082)];
          final id = (await repo.add(server.url('/sample'))).subscriptionId;
          final initial = await db.serverNodesDao.bySubscription(id);
          protected = initial.first.id;
          await db.settingsDao.put(
            SubscriptionRepository.selectedNodeKey,
            protected.toString(),
          );
          profiles[1] = _profile('Oslo', port: 1083);
          await repo.refresh(id);
          final accepted = await db.serverNodesDao.bySubscription(id);
          expect(accepted.first.id, protected);
          expect(accepted.last.id, isNot(initial.last.id));
          for (final next in [
            _profile('Amsterdam', rule: '53'),
            _profile('Amsterdam', port: 1081),
          ]) {
            checks = 0;
            protectAfter = delayed ? 1 : 0;
            profiles[0] = next;
            await expectLater(
              repo.refresh(id),
              throwsA(
                isA<SubscriptionFailure>().having(
                  (e) => e.code,
                  'reason',
                  SubscriptionFailureCode.activeProfileChanged,
                ),
              ),
            );
            expect(checks, protectAfter + 1);
            expect(await db.serverNodesDao.bySubscription(id), accepted);
            expect(
              await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
              protected.toString(),
            );
          }
          protected = -1;
          expect(
            (await repo.refresh(id)).sync.removedIds,
            contains(accepted.first.id),
          );
        },
      );
    }

    test(
      'same name and endpoint, another routing variant disappears',
      () async {
        final oslo = _profile('Oslo', rule: '23');
        profiles = [oslo];
        final id = (await repo.add(server.url('/sample'))).subscriptionId;
        final initial = (await db.serverNodesDao.bySubscription(id)).single;
        await db.settingsDao.put(
          SubscriptionRepository.selectedNodeKey,
          initial.id.toString(),
        );
        await db.serverNodesDao.setFavorite(initial.id, favorite: true);
        profiles = [_profile('Oslo', rule: '24'), oslo, _profile('Amsterdam')];
        await repo.refresh(id);
        profiles = [_profile('Amsterdam'), oslo];
        final refreshed = await repo.refresh(id);
        expect(refreshed.sync.removedIds, isNot(contains(initial.id)));
        final row = await db.serverNodesDao.byId(initial.id);
        expect(row?.rawSource, initial.rawSource);
        expect(row?.isFavorite, true);
        expect(
          await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
          initial.id.toString(),
        );
      },
    );

    test(
      'unrelated routing cannot replace the old rules after a move',
      () async {
        profiles = [_profile('Amsterdam'), _profile('Oslo', port: 1082)];
        final id = (await repo.add(server.url('/sample'))).subscriptionId;
        final initial = await db.serverNodesDao.bySubscription(id);
        await db.settingsDao.put(
          SubscriptionRepository.selectedNodeKey,
          initial.first.id.toString(),
        );
        profiles = [
          _profile('Amsterdam', port: 1081)..remove('routing'),
          _profile('Oslo', port: 1082),
        ];
        await expectLater(
          repo.refresh(id),
          throwsA(
            isA<SubscriptionFailure>().having(
              (e) => e.code,
              'guard',
              SubscriptionFailureCode.missingProfile,
            ),
          ),
        );
        expect(await db.serverNodesDao.bySubscription(id), initial);
        profiles.first = _profile('Amsterdam', port: 1081);
        expect(
          (await repo.refresh(id)).sync.removedIds,
          contains(initial.first.id),
        );
      },
    );
  });

  for (final hasJson in [true, false]) {
    test(
      'late recovery cannot replace a newer revision (json=$hasJson)',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        var revision = '';
        final server = await TestServer.start((request) async {
          if (!request.uri.path.endsWith('/json')) {
            return await respond(
              request,
              'socks://edge.invalid:1080#Amsterdam',
            );
          }
          if (revision.isNotEmpty) {
            // Второй экземпляр успел обновить данные в ту же секунду.
            await db.settingsDao.put(revision, '7');
            if (hasJson) {
              return await respond(
                request,
                jsonEncode([_profile('Amsterdam')]),
              );
            }
          }
          return await respond(request, '', status: 404);
        });
        addTearDown(server.close);
        final repo = SubscriptionRepository(
          db: db,
          secrets: InMemorySecureStore(),
          client: SubscriptionClient(
            appVersion: 'test',
            osName: 'Android',
            options: const SubscriptionClientOptions(retryDelays: []),
            identity: () async => const DeviceIdentity(
              hwid: 'synthetic-identity-0000',
              os: 'Android',
              osVersion: '15',
              model: 'Test',
            ),
          ),
        );
        final id = (await repo.add(server.url('/sample'))).subscriptionId;
        revision = 'subs.jsonChecked.$id';
        await db.settingsDao.remove(revision);
        await repo.refreshDue(canRefresh: () => true, recoverProfiles: true);
        expect(await db.settingsDao.get(revision), '7');
        expect(
          (await db.serverNodesDao.bySubscription(id)).single.providerJson,
          isNull,
        );
      },
    );
  }

  for (final format in ['json', 'links', 'paired']) {
    test(
      'active $format survives adding the same endpoint under another name',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        var names = ['Amsterdam'];
        var omit = false;
        var port = 1080;
        final server = await TestServer.start((request) {
          final extra = request.uri.path.endsWith('/json');
          if (extra && format == 'links') {
            return respond(request, '', status: 404);
          }
          if (format == 'json' || extra) {
            return respond(
              request,
              jsonEncode([
                for (final n in names)
                  if (!omit || n != 'Amsterdam') _profile(n, port: port),
              ]),
            );
          }
          return respond(
            request,
            names.map((name) => 'socks://edge.invalid:$port#$name').join('\n'),
          );
        });
        addTearDown(server.close);
        final repo = SubscriptionRepository(
          db: db,
          secrets: InMemorySecureStore(),
          client: SubscriptionClient(
            appVersion: 'test',
            osName: 'Android',
            options: const SubscriptionClientOptions(retryDelays: []),
            identity: () async => const DeviceIdentity(
              hwid: 'synthetic-identity-0000',
              os: 'Android',
              osVersion: '15',
              model: 'Test',
            ),
          ),
        );
        final id = (await repo.add(server.url('/sample'))).subscriptionId;
        Future<List<ServerNodeRow>> rows() =>
            db.serverNodesDao.bySubscription(id);
        final old = (await rows()).single;
        final selected = old.id.toString();
        await db.settingsDao.put(
          SubscriptionRepository.selectedNodeKey,
          selected,
        );
        await db.serverNodesDao.setFavorite(old.id, favorite: true);
        expect(old.providerJson != null, format == 'paired');
        if (format == 'paired') {
          omit = true;
          names = ['Oslo', 'Amsterdam'];
          await expectLater(
            repo.refresh(id),
            throwsA(isA<SubscriptionFailure>()),
          );
          expect((await rows()).single.id, old.id);
          omit = false;
        }
        for (final ordered in [
          ['Oslo', 'Amsterdam'],
          ['Amsterdam', 'Oslo'],
          ['Amsterdam'],
          ['Amsterdam', 'Oslo'],
        ]) {
          names = ordered;
          final result = await repo.refresh(id);
          expect(result.sync.removedIds, isNot(contains(old.id)));
          expect(result.sync.changedIds, isNot(contains(old.id)));
          final current = await rows();
          expect(current.map((r) => r.name), ordered);
          final retained = current.singleWhere((r) => r.name == 'Amsterdam');
          expect(retained.id, old.id);
          expect(retained.rawSource, old.rawSource);
          expect(retained.providerJson, old.providerJson);
          expect(retained.isFavorite, isTrue);
          expect(
            await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
            selected,
          );
          if (ordered.length == 2) {
            final other = current.singleWhere((r) => r.name == 'Oslo');
            expect(other.isFavorite, isFalse);
            expect(other.id, isNot(old.id));
            if (format == 'paired') {
              expect(jsonDecode(other.providerJson!), _profile('Oslo'));
            }
          }
        }
        // Нельзя переносить id, если поменялось само подключение.
        port = 1081;
        final changed = await repo.refresh(id);
        expect(changed.sync.removedIds, contains(old.id));
        expect(
          await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
          isNull,
        );
      },
    );
  }
}
