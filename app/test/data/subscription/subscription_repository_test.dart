import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/subscription/update_schedule.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';

import '../../support/fixtures.dart';
import '../../support/test_server.dart';

const _uuid = 'd3ee0e18-a3dd-4f32-9b5a-d665e2e44fad';

String link(String host, String name) =>
    'vless://$_uuid@$host:443?type=tcp&security=none#$name';

void main() {
  late AppDatabase db;
  late InMemorySecureStore secrets;
  late TestServer server;
  late SubscriptionRepository repo;
  final refreshed = <int>[];
  late DateTime now;
  // Ответ панели, который отдаёт тестовый сервер; меняем по ходу теста.
  late String body;
  late Map<String, String> headers;
  late int status;

  setUp(() async {
    refreshed.clear();
    db = AppDatabase(NativeDatabase.memory());
    secrets = InMemorySecureStore();
    now = DateTime(2026, 11, 19, 12);
    body = Fixtures.read('subscription/remnawave-base64.txt');
    headers = Fixtures.headers('subscription/remnawave-headers.txt');
    status = 200;
    server = await TestServer.start(
      (r) => respond(r, body, status: status, headers: headers),
    );
    repo = SubscriptionRepository(
      db: db,
      secrets: secrets,
      client: SubscriptionClient(
        appVersion: '0.1.0',
        identity: () async => const DeviceIdentity(
          hwid: 'fixture0hwid0000000000000000000',
          os: 'Windows',
          osVersion: '10.0',
          model: 'Fixture',
        ),
        options: const SubscriptionClientOptions(retryDelays: []),
        sleep: (_) async {},
      ),
      clock: () => now,
      onRefreshed: refreshed.add,
    );
  });

  tearDown(() async {
    await server.close();
    await db.close();
  });

  Future<List<ServerNodeRow>> rows(int subId) =>
      db.serverNodesDao.bySubscription(subId);

  test(
    'removing a subscription updates a running list before replacement',
    () async {
      final stream = StreamIterator(db.serverNodesDao.watchAll());
      addTearDown(stream.cancel);
      expect(await stream.moveNext(), isTrue);
      body = link('old.invalid', 'Same');
      final old = (await repo.add(server.url('/old'))).subscriptionId;
      await stream.moveNext();
      final selected = stream.current.single.id;
      await db.settingsDao.put(
        SubscriptionRepository.selectedNodeKey,
        '$selected',
      );
      await repo.remove(old);
      await stream.moveNext().timeout(const Duration(seconds: 3));
      expect(stream.current, isEmpty);
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        isNull,
      );
      body = link('new.invalid', 'Same');
      final fresh = (await repo.add(server.url('/new'))).subscriptionId;
      await stream.moveNext();
      expect(stream.current.single.subscriptionId, fresh);
      expect(stream.current.single.address, 'new.invalid');
    },
  );

  test(
    'refresh attaches the matching panel profile to the existing link',
    () async {
      body = [
        link('fi.example.com', 'FI'),
        link('de.example.com', 'DE'),
      ].join('\n');
      final url = server.url('/sub/fixture/?v=1');
      final id = (await repo.add(url)).subscriptionId;
      final original = (await rows(id)).first;
      await db.serverNodesDao.setFavorite(original.id, favorite: true);
      var ruExit = 'direct';
      Map<String, Object?> profile(String country) => {
        'remarks': country,
        'outbounds': [
          {
            'protocol': 'vless',
            'settings': {
              'address': '${country.toLowerCase()}.example.com',
              'port': 443,
              'id': _uuid,
            },
          },
          {'protocol': 'freedom', 'tag': 'direct'},
          {'protocol': 'blackhole', 'tag': 'other'},
        ],
        'routing': {
          'rules': [
            {
              'domain': ['domain:ru'],
              'outboundTag': ruExit,
            },
          ],
        },
      };
      server.handler = (r) {
        if (!r.uri.path.endsWith('/json')) {
          return respond(r, body, headers: headers);
        }
        expect(r.uri.query, 'v=1');
        return respond(r, jsonEncode([profile('DE'), profile('FI')]));
      };
      await repo.refresh(id);
      final row = (await rows(id)).first;
      expect(row.id, original.id);
      expect(row.isFavorite, isTrue);
      expect(row.rawSource, original.rawSource);
      expect((NodeRows.toNode(row)! as XrayJsonNode).config, profile('FI'));
      await db.serverNodesDao.saveMeasuredDelay(row, 23, now);
      ruExit = 'other';
      await repo.refresh(id);
      expect(
        (await repo.nodeById(row.id) as XrayJsonNode?)?.config,
        profile('FI'),
      );
      await db.serverNodesDao.saveMeasuredDelay(row, 99, now);
      expect((await rows(id)).first.lastDelayMs, isNull);
      final saved = await rows(id);
      for (final extra in [
        '<html>login</html>',
        jsonEncode([profile('DE')]),
      ]) {
        server.handler = (r) => r.uri.path.endsWith('/json')
            ? respond(r, extra)
            : respond(r, body, headers: headers);
        await expectLater(
          repo.refresh(id),
          throwsA(
            isA<SubscriptionFailure>().having(
              (f) => f.code,
              'code',
              SubscriptionFailureCode.missingProfile,
            ),
          ),
        );
        expect(await rows(id), saved);
        expect(
          (await db.subscriptionsDao.byId(id))!.lastError,
          'missingProfile',
        );
      }
    },
  );

  test(
    'concurrent add and refresh share both requests per subscription',
    () async {
      headers = {};
      final first = repo.add(server.url());
      final second = repo.add('${server.url()}/');
      expect((await first).subscriptionId, (await second).subscriptionId);
      expect(server.requests, hasLength(2));
      expect(server.requests.last.uri.path, endsWith('/json'));
      final id = (await first).subscriptionId;
      final entered = Completer<void>();
      final release = Completer<void>();
      server.handler = (r) async {
        if (r.uri.path.endsWith('/json')) {
          await respond(r, '', status: 404);
          return;
        }
        entered.complete();
        await release.future;
        await respond(r, body, headers: {'profile-title': 'New'});
      };
      final refresh = repo.refresh(id);
      await entered.future;
      final other = repo.refresh(id);
      await repo.rename(id, 'Custom');
      release.complete();
      await Future.wait([refresh, other]);
      expect(server.requests, hasLength(4));
      expect((await db.subscriptionsDao.byId(id))!.name, 'Custom');
    },
  );

  test(
    'a scheduled response cannot interrupt a newly started session',
    () async {
      final id = (await repo.add(server.url())).subscriptionId;
      final before = await rows(id);
      now = now.add(const Duration(hours: 2));
      var idle = true;
      server.handler = (r) {
        idle = false;
        // Последняя, разрешённая попытка должна содержать рабочий сервер.
        // Публичный VLESS без TLS отклоняет отдельная защита обновления.
        return respond(r, 'socks://new.example.invalid:1080#New');
      };
      expect(await repo.refreshDue(canRefresh: () => idle), isEmpty);
      expect(await rows(id), before);
      expect((await db.subscriptionsDao.byId(id))!.lastError, isNull);
      expect(await repo.refreshDue(canRefresh: () => idle), isEmpty);
      expect(await repo.refreshDue(), [id]);
    },
  );

  test('manual edit preserves id and favorite, duplicate edit is atomic, deleting clears selection', () async {
    ServerNode parse(String uri) => (LinkParser.parse(uri) as LinkParsed).node;
    final first = parse('socks://a.invalid:1080#First');
    final second = parse('socks://b.invalid:1080#Second');
    final changed = parse('socks://c.invalid:1080#Changed');
    final ids = await repo.addManualNodes([first, second]);
    await db.settingsDao.put(
      SubscriptionRepository.selectedNodeKey,
      ids.first.toString(),
    );
    await db.serverNodesDao.setFavorite(ids.first, favorite: true);
    expect(await repo.editManualNode(ids.first, second), isFalse);
    expect((await db.serverNodesDao.byId(ids.first))!.name, 'First');
    expect(await repo.editManualNode(ids.first, changed), isTrue);
    final row = (await db.serverNodesDao.byId(ids.first))!;
    expect(row.isFavorite, isTrue);
    expect(row.name, 'Changed');
    await repo.removeNode(row.id);
    expect(
      await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
      isNull,
    );
  });

  group('добавление', () {
    test(
      'new provider defaults are independent from existing profiles',
      () async {
        final first = (await repo.add(server.url())).subscriptionId;
        await db.settingsDao.put('subs.hwid', 'off');
        await db.settingsDao.put('subs.agent', 'Example-Client/2.5');
        await db.settingsDao.put('subs.allowDuplicates', 'on');
        final second = (await repo.add(
          server.url(),
          name: 'Work',
        )).subscriptionId;
        expect(second, isNot(first));
        expect(refreshed, isEmpty);
        expect(server.requests.last.headers.value('x-hwid'), isNull);
        expect(
          server.requests.last.headers.value('user-agent'),
          'Example-Client/2.5',
        );
        final old = (await db.subscriptionsDao.byId(first))!;
        final copy = (await db.subscriptionsDao.byId(second))!;
        expect(copy.urlSecretKey, isNot(old.urlSecretKey));
        expect(copy.userAgentOverride, 'Example-Client/2.5');
        expect(copy.hwidEnabled, isFalse);
        expect(old.hwidEnabled, isTrue);
        expect(old.userAgentOverride, isNull);
        await repo.refresh(first);
        expect(server.requests.last.headers.value('x-hwid'), isNotNull);
        expect(
          server.requests.last.headers.value('user-agent'),
          startsWith('PVPNASS/'),
        );
        expect(refreshed, [first]);
      },
    );

    test(
      'startup coalesces refresh events, checks idle and skips failures',
      () async {
        final id = (await repo.add(server.url())).subscriptionId;
        final count = server.requests.length;
        expect(await repo.refreshOnStart(() => false), isEmpty);
        expect(server.requests, hasLength(count));
        expect(await repo.refreshDue(), isEmpty);
        final started = await Future.wait([
          repo.refreshOnStart(() => true),
          repo.refreshOnStart(() => true),
        ]);
        expect(started, [
          [id],
          [id],
        ]);
        expect(refreshed, [id]);
        status = 500;
        expect(await repo.refreshOnStart(() => true), isEmpty);
        expect(refreshed, [id]);
        expect((await db.subscriptionsDao.byId(id))!.lastError, isNotNull);
      },
    );

    test('invalid imported default cannot inject a header', () async {
      await db.settingsDao.put('subs.agent', 'Bad\r\nX-Header: test');
      await repo.add(server.url());
      expect(server.requests.first.headers.value('x-header'), isNull);
      expect(
        server.requests.first.headers.value('user-agent'),
        startsWith('PVPNASS/'),
      );
    });

    test('подписка, метаданные и все записи по порядку', () async {
      final r = await repo.add(server.url());
      final sub = (await db.subscriptionsDao.byId(r.subscriptionId))!;
      expect(sub.name, '🔴 PVPNASS Fixture');
      expect(sub.nameIsCustom, isFalse);
      expect(sub.updateIntervalHours, 2);
      expect(sub.totalBytes, 0);
      expect(sub.neverExpires, isTrue);
      expect(sub.refillAt!.isAtSameMomentAs(DateTime.utc(2026)), isTrue);
      expect(sub.supportUrl, 'https://t.me/example_support');
      expect(sub.announce, startsWith('📢'));
      expect(sub.lastUpdatedAt, now);
      expect(sub.lastError, isNull);
      expect(sub.hwidEnabled, isTrue);

      final list = await rows(r.subscriptionId);
      expect(list, hasLength(13), reason: '11 серверов + 2 разделителя');
      expect(
        list.map((n) => n.kind).where((k) => k == 'section'),
        hasLength(2),
      );
      expect(list.map((n) => n.sortOrder), List.generate(13, (i) => i));
      expect(r.sync.added, 13);
    });

    test('URL хранится только в SecureStore, не в базе', () async {
      final r = await repo.add(server.url());
      final sub = (await db.subscriptionsDao.byId(r.subscriptionId))!;
      expect(sub.urlSecretKey, startsWith(SecretKeys.subscriptionPrefix));
      expect(await secrets.read(sub.urlSecretKey), server.url());
      expect(await repo.urlOf(r.subscriptionId), server.url());
      final dump = (await db.subscriptionsDao.all()).toString();
      expect(dump, isNot(contains('fixture-token')));
    });

    test('своё имя не перезаписывается панелью', () async {
      final r = await repo.add(server.url(), name: '  Работа  ');
      final sub = (await db.subscriptionsDao.byId(r.subscriptionId))!;
      expect(sub.name, 'Работа');
      expect(sub.nameIsCustom, isTrue);
      await repo.refresh(r.subscriptionId);
      expect(
        (await db.subscriptionsDao.byId(r.subscriptionId))!.name,
        'Работа',
      );
    });

    test('та же ссылка (иначе записанная) — не дубликат', () async {
      final a = await repo.add(server.url());
      final b = await repo.add(
        '  ${server.url().replaceFirst('127.0.0.1', '127.0.0.1')}/ ',
      );
      expect(b.subscriptionId, a.subscriptionId);
      expect(await db.subscriptionsDao.all(), hasLength(1));
    });

    test('ошибка загрузки — в базе и хранилище ничего не остаётся', () async {
      status = 404;
      await expectLater(
        repo.add(server.url()),
        throwsA(isA<SubscriptionFailure>()),
      );
      expect(await db.subscriptionsDao.all(), isEmpty);
      expect(await secrets.keys(), isEmpty);
    });
  });

  group('обновление с diff', () {
    test(
      'избранное, id и выбор сохраняются, пинг сброшен, порядок новый',
      () async {
        body = [
          link('a.example.com', 'A'),
          link('b.example.com', 'B'),
          link('c.example.com', 'C'),
        ].join('\n');
        final id = (await repo.add(server.url())).subscriptionId;
        final before = {for (final n in await rows(id)) n.name: n};
        await db.serverNodesDao.setFavorite(before['B']!.id, favorite: true);
        await db.serverNodesDao.saveDelay(before['B']!.id, 87, now);
        await db.settingsDao.put(
          SubscriptionRepository.selectedNodeKey,
          '${before['B']!.id}',
        );

        // Панель: переименовала B, убрала A, добавила D и поменяла порядок.
        body = [
          link('d.example.com', 'D'),
          link('c.example.com', 'C'),
          link('b.example.com', 'B-new'),
        ].join('\n');
        now = now.add(const Duration(hours: 3));
        final r = await repo.refresh(id);
        expect(r.sync.added, 1);
        expect(r.sync.updated, 2);
        expect(r.sync.removedIds, [before['A']!.id]);

        final after = await rows(id);
        expect(after.map((n) => n.name), ['D', 'C', 'B-new']);
        final b = after.last;
        expect(b.id, before['B']!.id, reason: 'тот же сервер — та же запись');
        expect(b.isFavorite, isTrue);
        expect(b.lastDelayMs, isNull);
        expect(b.lastDelayAt, isNull);
        expect(
          await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
          '${b.id}',
        );
        expect((await db.subscriptionsDao.byId(id))!.lastUpdatedAt, now);
      },
    );

    test('выбранный сервер пропал из подписки — выбор сбрасывается', () async {
      body = [
        link('a.example.com', 'A'),
        link('b.example.com', 'B'),
      ].join('\n');
      final id = (await repo.add(server.url())).subscriptionId;
      final a = (await rows(id)).first;
      await db.settingsDao.put(
        SubscriptionRepository.selectedNodeKey,
        '${a.id}',
      );
      body = link('b.example.com', 'B');
      await repo.refresh(id);
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        isNull,
      );
    });

    test(
      'ошибка обновления: код и время попытки записаны, серверы на месте',
      () async {
        final id = (await repo.add(server.url())).subscriptionId;
        status = 503;
        now = now.add(const Duration(hours: 3));
        await expectLater(
          repo.refresh(id),
          throwsA(isA<SubscriptionFailure>()),
        );
        final sub = (await db.subscriptionsDao.byId(id))!;
        expect(sub.lastError, SubscriptionFailureCode.serverError.name);
        expect(sub.lastAttemptAt, now);
        expect(sub.lastUpdatedAt, now.subtract(const Duration(hours: 3)));
        expect(await rows(id), hasLength(13), reason: 'старый список не стёрт');
        // Следующий успех очищает ошибку.
        status = 200;
        await repo.refresh(id);
        expect((await db.subscriptionsDao.byId(id))!.lastError, isNull);
      },
    );

    test('HWID выключен для подписки — заголовок не отправляется', () async {
      final id = (await repo.add(server.url())).subscriptionId;
      await repo.setHwidEnabled(id, enabled: false);
      await repo.refresh(id);
      expect(server.requests.last.headers.value('x-hwid'), isNull);
      expect(server.requests.first.headers.value('x-hwid'), isNotNull);
    });

    test('потерян секрет → invalidUrl с записью ошибки', () async {
      final id = (await repo.add(server.url())).subscriptionId;
      await secrets.delete((await db.subscriptionsDao.byId(id))!.urlSecretKey);
      await expectLater(
        repo.refresh(id),
        throwsA(
          isA<SubscriptionFailure>().having(
            (f) => f.code,
            'code',
            SubscriptionFailureCode.invalidUrl,
          ),
        ),
      );
      expect((await db.subscriptionsDao.byId(id))!.lastError, 'invalidUrl');
      expect(() => repo.refresh(999), throwsStateError);
    });

    test('refreshDue обновляет только тех, кому пора', () async {
      final id = (await repo.add(server.url())).subscriptionId;
      expect(await repo.refreshDue(), isEmpty, reason: 'только что обновили');
      now = now.add(const Duration(hours: 2));
      expect(await repo.refreshDue(), [id], reason: 'интервал панели — 2 часа');
      status = 500;
      now = now.add(const Duration(hours: 2));
      expect(
        await repo.refreshDue(),
        isEmpty,
        reason: 'ошибка записана, не брошена',
      );
    });
  });

  group('прочее', () {
    test(
      'переименование и удаление (вместе с серверами, секретом и выбором)',
      () async {
        final id = (await repo.add(server.url())).subscriptionId;
        await repo.rename(id, 'Новое');
        expect((await db.subscriptionsDao.byId(id))!.nameIsCustom, isTrue);
        expect(() => repo.rename(id, '  '), throwsArgumentError);
        final node = (await rows(id)).first;
        await db.settingsDao.put(
          SubscriptionRepository.selectedNodeKey,
          '${node.id}',
        );
        await db.settingsDao.put(ServerSort.key, '1');
        await db.settingsDao.put(ServerSort.forSubscription(id), '2');
        await repo.remove(id);
        expect(
          await db.settingsDao.get(ServerSort.forSubscription(id)),
          isNull,
        );
        expect(await db.settingsDao.get(ServerSort.key), '1');
        expect(await db.subscriptionsDao.all(), isEmpty);
        expect(await rows(id), isEmpty);
        expect(await secrets.keys(), isEmpty);
        expect(
          await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
          isNull,
        );
        await repo.remove(id); // повторное удаление не падает
      },
    );

    test(
      'серверы вручную: без дубликатов, восстанавливаются из базы',
      () async {
        final nodes = [
          (LinkParser.parse(link('m1.example.com', 'M1')) as LinkParsed).node,
          (LinkParser.parse(link('m2.example.com', 'M2')) as LinkParsed).node,
        ];
        final ids = await repo.addManualNodes(nodes);
        expect(ids, hasLength(2));
        expect(await repo.addManualNodes(nodes), isEmpty);
        final restored = await repo.nodeById(ids.first);
        expect(restored, isA<LinkNode>());
        expect((restored! as LinkNode).outbound, nodes.first.outbound);
        expect(await repo.nodeById(12345), isNull);
      },
    );

    test('NodeRows: разделитель — не сервер; JSON-узел восстанавливается', () async {
      final id = (await repo.add(server.url())).subscriptionId;
      final list = await rows(id);
      expect(NodeRows.toNode(list[1]), isNull);
      expect(NodeRows.separatorKind(list[1])?.name, 'section');
      expect(NodeRows.separatorKind(list[0]), isNull);
      expect(NodeRows.toNode(list[0])?.name, '🎯 Автовыбор VPN');

      const json =
          '{"remarks":"J","outbounds":[{"protocol":"trojan","settings":{"servers":[{"address":"j.example.com","port":443,"password":"p"}]}}]}';
      final row = list[0].copyWith(rawSource: json, name: 'Своё имя');
      final n = NodeRows.toNode(row);
      expect(n, isA<XrayJsonNode>());
      expect(n!.name, 'Своё имя');
      expect(NodeRows.toNode(list[0].copyWith(rawSource: 'garbage')), isNull);
    });
  });

  group('расписание', () {
    SubscriptionRow row({
      int? hours,
      DateTime? updated,
      DateTime? attempt,
      String? error,
    }) => SubscriptionRow(
      id: 1,
      name: 'x',
      nameIsCustom: false,
      urlSecretKey: 'k',
      updateIntervalHours: hours,
      lastUpdatedAt: updated,
      lastAttemptAt: attempt,
      lastError: error,
      neverExpires: false,
      hwidEnabled: true,
      sortOrder: 0,
      createdAt: DateTime(2026),
    );
    final t = DateTime(2026, 11, 19, 12);

    test('ни разу не обновлялась — пора сразу', () {
      expect(UpdateSchedule.nextUpdateAt(row()), isNull);
      expect(UpdateSchedule.isDue(row(), t), isTrue);
    });

    test('интервал: панель → по умолчанию 12 ч, границы 1 ч…7 дней, настройка пользователя', () {
      expect(
        UpdateSchedule.intervalFor(row(hours: 2)),
        const Duration(hours: 2),
      );
      expect(UpdateSchedule.intervalFor(row()), const Duration(hours: 12));
      expect(
        UpdateSchedule.intervalFor(row(hours: 0)),
        const Duration(hours: 1),
      );
      expect(
        UpdateSchedule.intervalFor(row(hours: 1000)),
        const Duration(days: 7),
      );
      expect(
        UpdateSchedule.intervalFor(
          row(hours: 2),
          userOverride: const Duration(hours: 6),
        ),
        const Duration(hours: 6),
      );
      expect(
        UpdateSchedule.isDue(
          row(hours: 2, updated: t),
          t.add(const Duration(hours: 1)),
        ),
        isFalse,
      );
      expect(
        UpdateSchedule.isDue(
          row(hours: 2, updated: t),
          t.add(const Duration(hours: 2)),
        ),
        isTrue,
      );
    });

    test('после ошибки — пауза 30 минут (или интервал, если он короче)', () {
      final failed = row(
        hours: 2,
        updated: t.subtract(const Duration(hours: 5)),
        attempt: t,
        error: 'timeout',
      );
      expect(
        UpdateSchedule.nextUpdateAt(failed),
        t.add(const Duration(minutes: 30)),
      );
      expect(
        UpdateSchedule.isDue(failed, t.add(const Duration(minutes: 29))),
        isFalse,
      );
      final neverOk = row(attempt: t, error: 'timeout');
      expect(
        UpdateSchedule.nextUpdateAt(neverOk),
        t.add(const Duration(minutes: 30)),
      );
      // Старая ошибка (до последнего успеха) не мешает.
      final oldError = row(
        hours: 2,
        updated: t,
        attempt: t.subtract(const Duration(hours: 1)),
        error: 'x',
      );
      expect(
        UpdateSchedule.nextUpdateAt(oldError),
        t.add(const Duration(hours: 2)),
      );
    });
  });

  test(
    'syncSubscription: повтор ключа в новом списке не ломает уникальность',
    () async {
      final id = await db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(name: 's', urlSecretKey: 'k'),
      );
      ServerNodesCompanion n(String key) => ServerNodesCompanion.insert(
        stableKey: key,
        name: key,
        protocol: 'vless',
        address: '$key.example.com',
        port: 1,
        rawSource: '',
      );
      final r = await db.serverNodesDao.syncSubscription(id, [
        n('a'),
        n('a'),
        n('b'),
      ]);
      expect(r.added, 2);
      expect((await rows(id)).map((e) => e.sortOrder), [0, 2]);
    },
  );
}
