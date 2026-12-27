import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late AndroidVpnEngine engine;
  late List<Map<Object?, Object?>> commands;
  late TestDefaultBinaryMessenger messenger;
  const events = MethodChannel('pvpnass/events');
  late int sub;
  Future<int> insert(String key, String raw) => db.serverNodesDao.insert(
    ServerNodesCompanion.insert(
      subscriptionId: Value(sub),
      stableKey: key,
      name: 'West',
      protocol: 'socks',
      address: 'fixture.invalid',
      port: 1080,
      rawSource: raw,
    ),
  );
  late int first;
  const key = SubscriptionRepository.selectedNodeKey;
  Future<void> render(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (i == 1 || i == 6) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
      }
    }
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    commands = <Map<Object?, Object?>>[];

    messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(events, (call) async => null)
          ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
            switch (call.method) {
              case 'device':
                return {'id': 'fixture'};
              case 'state':
                return {'phase': 'disconnected', 'stopEpoch': 3, 'eventSeq': 1};
              case 'autoMtu':
                return 1430;
              case 'connect':
                commands.add(call.arguments as Map<Object?, Object?>);
            }
            return null;
          });
    await db.settingsDao.put('ui.motion', 'off');
    sub = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(name: 'Source', urlSecretKey: 'fixture'),
    );
    first = await insert('link', 'socks://fixture.invalid:1080#West');

    await db.settingsDao.put(key, first.toString());
    engine = await AndroidVpnEngine.create(db);
  });
  tearDown(() async {
    await engine.dispose();
    await db.close();
    messenger
      ..setMockMethodCallHandler(events, null)
      ..setMockMethodCallHandler(AndroidVpnEngine.channel, null);
  });
  for (final mode in ['old frame', 'reused id', 'new frame', 'manual link']) {
    testWidgets('Android power button after a new JSON arrives ($mode)', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
              vpnEngineProvider.overrideWithValue(engine),
            ],
            child: const PvpnassApp(),
          ),
        );
        await render(tester);
        final power = find.byKey(const Key('power-action'));
        expect(power, findsOneWidget);
        final id = await tester.runAsync(
          () => db.transaction(() async {
            if (mode == 'reused id') {
              final row = (await db.serverNodesDao.byId(first))!;
              await db
                  .update(db.serverNodes)
                  .replace(
                    row.copyWith(
                      rawSource: 'socks://changed.invalid:1080#West',
                      address: 'changed.invalid',
                    ),
                  );
              return first;
            }
            final profile = await insert(
              'json',
              jsonEncode({
                'remarks': 'West',
                'outbounds': [
                  {
                    'tag': 'proxy',
                    'protocol': 'socks',
                    'settings': {'address': 'west.invalid', 'port': 1080},
                  },
                ],
                'routing': {
                  'balancers': [
                    {
                      'tag': 'pool',
                      'selector': ['proxy'],
                    },
                  ],
                  'rules': [
                    {'network': 'tcp,udp', 'balancerTag': 'pool'},
                  ],
                },
              }),
            );
            if (mode != 'manual link') {
              await db.settingsDao.put(key, profile.toString());
            }
            return profile;
          }),
        );
        final stale = mode == 'old frame' || mode == 'reused id';
        if (!stale) await render(tester);
        await tester.tap(power);
        await tester.pump();
        await render(tester);
        if (stale) {
          expect(commands, isEmpty);
          expect(
            await tester.runAsync(() => db.settingsDao.get(key)),
            id.toString(),
          );
          await tester.tap(power);
          await render(tester);
          expect(commands.single['node'], id);
        } else {
          expect(commands, hasLength(1));
          expect(commands.single['node'], mode == 'manual link' ? first : id);
          expect(commands.single['profile'], mode != 'manual link');
        }
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 4));
      }
    });
  }
}
