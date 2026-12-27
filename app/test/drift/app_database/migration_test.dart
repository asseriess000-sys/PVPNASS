// Тест миграций базы: создан командой `dart run drift_dev make-migrations`,
// проверка сохранности данных дописана вручную.
import 'package:drift/drift.dart' hide isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  // Проверка сохранности данных: у пользователя версии 0.1 (схема 1) уже
  // есть подписка и сервер — после обновления они должны остаться как были,
  // а новые колонки получить значения по умолчанию.
  test('миграция 1 → 2 сохраняет подписки и серверы', () async {
    const oldSubscription = v1.SubscriptionsData(
      id: 1,
      name: 'Моя подписка',
      urlSecretKey: 'pvpnass.sub.fixture.url',
      updateIntervalHours: 2,
      lastUpdatedAt: '2026-11-19T10:00:00.000',
      totalBytes: 0,
      neverExpires: 1,
      supportUrl: 'https://t.me/example_support',
      hwidEnabled: 1,
      sortOrder: 0,
      createdAt: '2026-11-19T09:00:00.000',
    );
    const oldNode = v1.ServerNodesData(
      id: 7,
      subscriptionId: 1,
      stableKey: 'n1:fixture',
      name: 'NL',
      protocol: 'vless',
      address: 'nl1.example.com',
      port: 443,
      rawSource: 'vless://fixture',
      tags: '[]',
      sortOrder: 3,
      isFavorite: 1,
      lastDelayMs: 120,
    );

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch
          ..insert(oldDb.subscriptions, oldSubscription)
          ..insert(oldDb.serverNodes, oldNode);
      },
      validateItems: (newDb) async {
        final sub = (await newDb.select(newDb.subscriptions).get()).single;
        expect(sub.name, 'Моя подписка');
        expect(sub.urlSecretKey, 'pvpnass.sub.fixture.url');
        expect(sub.updateIntervalHours, 2);
        expect(
          sub.nameIsCustom,
          0,
          reason: 'новая колонка — по умолчанию false',
        );
        expect(sub.lastAttemptAt, isNull);
        expect(sub.refillAt, isNull);
        final node = (await newDb.select(newDb.serverNodes).get()).single;
        expect(node.kind, 'server', reason: 'старые записи — это серверы');
        expect(node.isFavorite, 1, reason: 'избранное не потерялось');
        expect(node.sortOrder, 3);
        expect(node.lastDelayMs, 120);
      },
    );
  });
}
