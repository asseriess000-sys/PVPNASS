import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/updates/recovery.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/about_panel.dart';
import 'package:pvpnass/features/settings/app_commands.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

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
  const syntheticProfile =
      '{"routing":{"rules":[]},"outbounds":[{"protocol":"socks","settings":{"servers":[{"address":"example.invalid","port":443}]}}]}';
  Future<void> mutate(String change) async {
    final statement = db.update(db.serverNodes)
      ..where((n) => n.id.equals(first));
    switch (change) {
      case 'selection':
        final other = await insert('new', 'socks://other.invalid:1080#West');
        await db.settingsDao.put(key, other.toString());
      case 'routing':
        await db.settingsDao.put('vpn.useProfileRules', 'off');
      case 'link':
        await statement.write(
          const ServerNodesCompanion(
            rawSource: Value('socks://new.invalid:1080#West'),
          ),
        );
      case 'profile':
        await statement.write(
          const ServerNodesCompanion(providerJson: Value(syntheticProfile)),
        );
      case 'name':
        await statement.write(const ServerNodesCompanion(name: Value('East')));
      case 'tags':
        await statement.write(
          const ServerNodesCompanion(tags: Value('["LTE"]')),
        );
      case 'delete':
        await (db.delete(
          db.serverNodes,
        )..where((n) => n.id.equals(first))).go();
      case 'delay':
        await db.serverNodesDao.saveDelay(
          first,
          10,
          DateTime.utc(2026, 12, 27),
        );
      case 'stop':
        await messenger.handlePlatformMessage(
          'pvpnass/events',
          const StandardMethodCodec().encodeSuccessEnvelope({
            'phase': 'disconnected',
            'stopEpoch': 4,
            'eventSeq': 2,
            'sessionSeq': 6,
          }),
          (_) {},
        );
      case 'none':
        break;
    }
  }

  Future<ReleaseRecovery> plan({
    bool profile = false,
    bool eligible = false,
  }) async => await ReleaseRecovery.verify(db, {
    'operation': 'example',
    'installed': true,
    'active': true,
    'eligible': eligible,
    'profile': profile,
    'node': first,
    'beta': false,
    'fingerprint': await releaseFingerprint(db),
  });
  Future<void> view(WidgetTester t, {ReleaseRecovery? report}) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          vpnEngineProvider.overrideWithValue(engine),
          displayVersionProvider.overrideWithValue('1.0.9'),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          theme: ThemeData(platform: TargetPlatform.android),
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                key: const Key('target'),
                onPressed: () async {
                  if (report == null) {
                    await confirmCommand(context, ref, AppCommand.connect);
                  } else {
                    await showReleaseRecovery(context, cancellation: report);
                  }
                },
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      ),
    );
    await render(t);
    await t.tap(find.byKey(const Key('target')));
    await render(t);
    expect(find.byType(FilledButton), findsOneWidget);
  }

  for (final flow in ['command', 'installer']) {
    for (final mode in ['profile', 'application', 'change']) {
      testWidgets('Android $flow shows the approved route: $mode', (t) async {
        await t.runAsync(() async {
          await mutate('profile');
          if (mode == 'application') await mutate('routing');
        });
        final report = flow == 'installer'
            ? await t.runAsync(() => plan(profile: mode != 'application'))
            : null;
        try {
          await view(t, report: report);
          expect(find.text('West'), findsOneWidget);
          expect(
            find.text(
              mode == 'application' ? 'App routing' : 'Routing from JSON',
            ),
            findsOneWidget,
          );
          expect(find.textContaining('.invalid'), findsNothing);
          if (mode == 'change') await t.runAsync(() => mutate('routing'));
          await t.tap(find.byType(FilledButton));
          await render(t);
          if (mode == 'change') {
            expect(commands, isEmpty);
          } else {
            expect(commands.single['node'], first);
            expect(commands.single['profile'], mode != 'application');
          }
        } finally {
          await t.pumpWidget(const SizedBox.shrink());
          await t.pump(const Duration(seconds: 4));
        }
      });
    }

    for (final change in [
      'selection',
      'link',
      'profile',
      'name',
      'tags',
      'delete',
      'delay',
      'stop',
      'none',
    ]) {
      testWidgets('Android $flow confirmation after $change', (t) async {
        final report = flow == 'installer' ? await t.runAsync(plan) : null;
        try {
          await view(t, report: report);
          expect(find.text('West'), findsOneWidget);
          expect(find.text('Connection link'), findsOneWidget);
          await t.runAsync(() => mutate(change));
          await render(t);
          if (change == 'stop') expect(engine.stopEpoch, 4);
          await t.tap(find.byType(FilledButton));
          await render(t);
          if (change == 'none' || change == 'delay') {
            expect(commands, hasLength(1));
            expect(commands.single['node'], first);
            expect(commands.single['profile'], false);
          } else {
            expect(commands, isEmpty, reason: 'stale consent after $change');
          }
        } finally {
          await t.pumpWidget(const SizedBox.shrink());
          await t.pump(const Duration(seconds: 4));
        }
      });
    }
  }

  for (final wasProfile in [true, false]) {
    for (final currentProfile in [true, false]) {
      test(
        'Installer recovery previous profile=$wasProfile, saved mode=$currentProfile',
        () async {
          await db.settingsDao.put('vpn.autoConnect', 'on');
          await mutate('profile');
          if (!currentProfile) await mutate('routing');
          final offer = await plan(profile: wasProfile, eligible: true);
          expect(offer.automatic, wasProfile == currentProfile);
          expect(offer.node, wasProfile == currentProfile ? first : null);
        },
      );
    }
  }
}
