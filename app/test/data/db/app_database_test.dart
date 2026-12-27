import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';

// База в памяти: каждый тест получает чистую SQLite, на диск ничего не пишется.
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> addSubscription(String name, {String? key}) =>
      db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(
          name: name,
          urlSecretKey: key ?? 'pvpnass.sub.$name.url',
        ),
      );

  ServerNodesCompanion node(int? subId, String key, {int order = 0}) =>
      ServerNodesCompanion.insert(
        subscriptionId: Value(subId),
        stableKey: key,
        name: 'Узел $key',
        protocol: 'vless',
        address: '$key.example.com',
        port: 443,
        rawSource: 'vless://fixture@$key.example.com:443',
        sortOrder: Value(order),
      );

  group('подписки', () {
    test('значения по умолчанию', () async {
      final id = await addSubscription('Моя');
      final row = (await db.subscriptionsDao.byId(id))!;
      expect(row.name, 'Моя');
      expect(row.hwidEnabled, isTrue, reason: 'D17: HWID включён по умолчанию');
      expect(row.neverExpires, isFalse);
      expect(row.totalBytes, isNull);
      expect(row.createdAt.isAfter(DateTime(2026)), isTrue);
    });

    test('ключ секрета уникален', () async {
      await addSubscription('a', key: 'same');
      expect(
        () => addSubscription('b', key: 'same'),
        throwsA(isA<Exception>()),
      );
    });

    test('частичное обновление меняет только указанные поля', () async {
      final id = await addSubscription('Старое');
      await db.subscriptionsDao.patch(
        id,
        const SubscriptionsCompanion(
          totalBytes: Value(0),
          neverExpires: Value(true),
        ),
      );
      final row = (await db.subscriptionsDao.byId(id))!;
      expect(row.name, 'Старое');
      expect(row.totalBytes, 0);
      expect(row.neverExpires, isTrue);
    });

    test('watchAll присылает новое состояние после вставки', () async {
      final stream = db.subscriptionsDao.watchAll();
      final names = stream.map((rows) => rows.map((r) => r.name).toList());
      final expectation = expectLater(
        names,
        emitsInOrder([
          <String>[],
          ['A'],
        ]),
      );
      await Future<void>.delayed(Duration.zero);
      await addSubscription('A');
      await expectation;
    });
  });

  group('серверы', () {
    test('удаление подписки удаляет её серверы (cascade)', () async {
      final sub = await addSubscription('S');
      await db.serverNodesDao.insert(node(sub, 'n1'));
      await db.serverNodesDao.insert(node(null, 'manual'));

      await db.subscriptionsDao.remove(sub);

      expect(await db.serverNodesDao.bySubscription(sub), isEmpty);
      // Ручной сервер (без подписки) не пострадал.
      expect(await db.serverNodesDao.bySubscription(null), hasLength(1));
    });

    test(
      'stableKey уникален в пределах подписки, но не между подписками',
      () async {
        final a = await addSubscription('A');
        final b = await addSubscription('B');
        await db.serverNodesDao.insert(node(a, 'same'));
        await db.serverNodesDao.insert(node(b, 'same'));
        expect(
          () => db.serverNodesDao.insert(node(a, 'same')),
          throwsA(isA<Exception>()),
        );
      },
    );

    test(
      'replaceForSubscription заменяет список целиком и по порядку',
      () async {
        final sub = await addSubscription('S');
        await db.serverNodesDao.replaceForSubscription(sub, [
          node(sub, 'old1'),
          node(sub, 'old2'),
        ]);
        await db.serverNodesDao.replaceForSubscription(sub, [
          node(sub, 'b', order: 2),
          node(sub, 'a', order: 1),
        ]);
        final keys = (await db.serverNodesDao.bySubscription(sub))
            .map((n) => n.stableKey);
        expect(keys, ['a', 'b']);
      },
    );

    test('ошибка в середине замены откатывает всё (транзакция)', () async {
      final sub = await addSubscription('S');
      await db.serverNodesDao.replaceForSubscription(sub, [node(sub, 'keep')]);
      // Два одинаковых ключа → нарушение уникальности → откат.
      await expectLater(
        db.serverNodesDao.replaceForSubscription(sub, [
          node(sub, 'dup'),
          node(sub, 'dup'),
        ]),
        throwsA(isA<Exception>()),
      );
      final keys = (await db.serverNodesDao.bySubscription(sub))
          .map((n) => n.stableKey);
      expect(keys, ['keep']);
    });

    test('избранное и задержка сохраняются', () async {
      final id = await db.serverNodesDao.insert(node(null, 'n'));
      final at = DateTime.utc(2026, 11, 19, 12);
      await db.serverNodesDao.setFavorite(id, favorite: true);
      await db.serverNodesDao.saveDelay(id, 87, at);
      final row = (await db.serverNodesDao.byId(id))!;
      expect(row.isFavorite, isTrue);
      expect(row.lastDelayMs, 87);
      expect(row.lastDelayAt!.isAtSameMomentAs(at), isTrue);
      expect(row.tags, '[]');
    });
  });

  group('настройки (ключ → значение)', () {
    test('put перезаписывает значение, remove удаляет', () async {
      final dao = db.settingsDao;
      expect(await dao.get('ui.language'), isNull);
      await dao.put('ui.language', 'russian');
      await dao.put('ui.language', 'english');
      expect(await dao.get('ui.language'), 'english');
      expect(await dao.all(), {'ui.language': 'english'});
      await dao.remove('ui.language');
      expect(await dao.get('ui.language'), isNull);
    });
  });

  test('внешние ключи включены', () async {
    final row = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(row.data.values.single, 1);
  });
}
