import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/features/home/automatic_choice.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/latency_indicator.dart';
import 'package:pvpnass/features/home/server_groups.dart';
import 'package:pvpnass/features/home/server_tile.dart';
import 'package:pvpnass/features/settings/settings_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

import '../support/android_ui_fakes.dart';

class _MarkedEngine extends RecordingAndroidVpnEngine {
  @override
  bool isHttpEstimate(ServerNodeRow row) => row.id == 1;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const events = MethodChannel('pvpnass/events');
  late AppDatabase db;
  late AndroidVpnEngine engine;
  late SubscriptionRow source;
  late ServerNodeRow first;
  late ServerNodeRow second;
  late List<Map<Object?, Object?>> requests;
  late Future<int?> Function() respond;
  Future<ServerNodeRow> refresh(ServerNodeRow row) async =>
      (await db.serverNodesDao.byId(row.id))!;
  Future<void> perSource(String? method) async {
    await ProviderOptions.save(
      db,
      source,
      previous: await db.settingsDao.get(ProviderOptions.key(source.id)),
      overrides: {ProbeSettings.method: ?method},
      invalidateProfile: () async {},
    );
  }

  group('Android engine', () {
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      requests = [];
      respond = () async => 330;
      messenger
        ..setMockMethodCallHandler(events, (call) async => null)
        ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
          switch (call.method) {
            case 'device':
              return <String, String>{};
            case 'state':
              return {'phase': 'disconnected'};
            case 'measure':
              requests.add(call.arguments as Map<Object?, Object?>);
              return await respond();
            case 'cancel':
            case 'retain':
            case 'clearProfile':
              return null;
            default:
              fail('unexpected native call ${call.method}');
          }
        });
      Future<ServerNodeRow> insert(String name) async {
        final id = await db.subscriptionsDao.insert(
          SubscriptionsCompanion.insert(
            name: name,
            urlSecretKey: 'synthetic.$name',
          ),
        );
        final node = await db.serverNodesDao.insert(
          ServerNodesCompanion.insert(
            subscriptionId: Value(id),
            stableKey: name,
            name: name,
            protocol: 'socks',
            address: '$name.invalid',
            port: 1080,
            rawSource: 'socks://$name.invalid:1080',
          ),
        );
        return (await db.serverNodesDao.byId(node))!;
      }

      first = await insert('first');
      second = await insert('second');
      source = (await db.subscriptionsDao.byId(first.subscriptionId!))!;
      engine = await AndroidVpnEngine.create(db);
    });
    tearDown(() async {
      await engine.dispose();
      await db.close();
      messenger
        ..setMockMethodCallHandler(AndroidVpnEngine.channel, null)
        ..setMockMethodCallHandler(events, null);
    });
    test('per-provider estimate is GET. The raw time drives cache and fastest choice', () async {
      final before = await ProbeSettings.read(db);
      expect(before.method, 'GET');
      expect(before.mode, 'keepAlive');
      expect(await engine.measure(first), 330);
      final old = await refresh(first);
      expect(engine.isHttpEstimate(old), isFalse);
      await perSource(ProbeSettings.httpEstimate);
      expect((await refresh(first)).lastDelayMs, isNull);
      expect(engine.isHttpEstimate(old), isFalse);
      expect(
        await ProbeSettings.read(db, subscriptionId: first.subscriptionId),
        before,
      );
      expect(await engine.measure(first), 330);
      final estimated = await refresh(first);
      expect(estimated.lastDelayMs, 330);
      expect(engine.isHttpEstimate(estimated), isTrue);
      expect(
        engine.isHttpEstimate(
          estimated.copyWith(lastDelayMs: const Value(329)),
        ),
        isFalse,
      );
      expect(
        engine.isHttpEstimate(
          estimated.copyWith(subscriptionId: Value(second.subscriptionId)),
        ),
        isFalse,
      );
      expect(
        engine.isHttpEstimate(
          estimated.copyWith(
            lastDelayAt: Value(
              estimated.lastDelayAt!.subtract(const Duration(minutes: 10)),
            ),
          ),
        ),
        isFalse,
      );
      respond = () async => 150;
      expect(await engine.measure(second), 150);
      final exact = await refresh(second);
      expect(engine.isHttpEstimate(exact), isFalse);
      expect(requests.map((r) => r['method']), ['GET', 'GET', 'GET']);
      for (final key in ['service', 'mode', 'samples', 'timeout']) {
        expect(requests.first[key], requests[1][key]);
      }
      const automatic = AutomaticChoice(current: null, preferJson: false);
      expect(
        automatic.best([estimated, exact], (row) => row.lastDelayMs)?.id,
        second.id,
      );
      await perSource('HEAD');
      expect(engine.isHttpEstimate(estimated), isFalse);
      expect((await refresh(second)).lastDelayMs, 150);
      expect(await engine.measure(first), 150);
      expect(requests.last['method'], 'HEAD');
      expect(engine.isHttpEstimate(await refresh(first)), isFalse);
    });
    test('plain GET overrides global estimate. Restart and failed attempts never fake a result', () async {
      await ProbeSettings.save(
        db,
        ProbeSettings.method,
        ProbeSettings.httpEstimate,
      );
      await perSource('GET');
      await engine.measure(first);
      await engine.measure(second);
      expect(engine.isHttpEstimate(await refresh(first)), isFalse);
      expect(engine.isHttpEstimate(await refresh(second)), isTrue);
      await engine.dispose();
      engine = await AndroidVpnEngine.create(db);
      expect(engine.isHttpEstimate(await refresh(second)), isFalse);
      expect((await refresh(second)).lastDelayMs, 330);
      await perSource(null);
      await engine.measure(first);
      expect(engine.isHttpEstimate(await refresh(first)), isTrue);
      respond = () async => null;
      expect(await engine.measure(first), isNull);
      final failed = await refresh(first);
      expect(failed.lastDelayAt, isNotNull);
      expect(failed.lastDelayMs, isNull);
      expect(engine.isHttpEstimate(failed), isFalse);
    });
    test(
      'an in-flight GET cannot cross method changes, including away and back',
      () async {
        for (final change in [0, 1, 2]) {
          await perSource(ProbeSettings.httpEstimate);
          final started = Completer<void>();
          final waiting = Completer<int>();
          respond = () {
            started.complete();
            return waiting.future;
          };
          final pending = engine.measure(first);
          await started.future;
          if (change == 0) {
            await perSource('GET');
            await perSource(ProbeSettings.httpEstimate);
          } else if (change == 1) {
            // A concurrent direct edit changes the mode, even though its wire
            // method is still GET and no cache generation was bumped.
            await db.settingsDao.put(
              ProviderOptions.key(source.id),
              ProviderOptions.encode({ProbeSettings.method: 'GET'}),
            );
          } else {
            engine.cancelMeasurements();
          }
          waiting.complete(330);
          expect(await pending, isNull);
          final untouched = await refresh(first);
          expect(untouched.lastDelayAt, isNull);
          expect(engine.isHttpEstimate(untouched), isFalse);
        }
      },
    );
  });
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets(
      'Android fifth method, approximate number and exact accessible duration in $locale',
      (t) async {
        db = AppDatabase(NativeDatabase.memory());
        final recording = _MarkedEngine();
        final l = await AppLocalizations.delegate.load(locale);
        t.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(320, 568);
        addTearDown(t.view.reset);
        Future<void> mount(Widget body, {bool android = true}) async {
          await t.pumpWidget(
            ProviderScope(
              key: ValueKey(android),
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                if (android) vpnEngineProvider.overrideWithValue(recording),
                subscriptionRepositoryProvider.overrideWithValue(
                  RejectedRefreshRepository(),
                ),
              ],
              child: MaterialApp(
                locale: locale,
                theme: AppTheme.light(auraStyle),
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: const TextScaler.linear(1.6)),
                  child: child!,
                ),
                home: Scaffold(body: body),
              ),
            ),
          );
          await t.pumpAndSettle();
        }

        try {
          final page = SettingsView(
            initialSection: l.pingSettings,
            onBack: () {},
          );
          await mount(page, android: false);
          expect(find.text(l.methodHttpEstimate), findsNothing);
          await mount(page);
          final target = find.text(l.methodHttpEstimate);
          await Scrollable.ensureVisible(t.element(target), alignment: .45);
          await t.pumpAndSettle();
          await t.tap(target);
          await t.pumpAndSettle();
          expect(
            await db.settingsDao.get(ProbeSettings.method),
            ProbeSettings.httpEstimate,
          );
          expect(recording.measured, isEmpty);
          expect(find.text(l.pingEstimateHint), findsOneWidget);
          final at = DateTime.now();
          await mount(
            Column(
              children: [
                for (final mode in ProbeSettings.displays)
                  LatencyIndicator(
                    330,
                    lastDelayAt: at,
                    estimated: true,
                    preview: mode,
                  ),
                LatencyIndicator(330, lastDelayAt: at),
                const LatencyIndicator(330, estimated: true),
                LatencyIndicator(
                  330,
                  lastDelayAt: at.subtract(const Duration(minutes: 6)),
                  estimated: true,
                ),
                LatencyIndicator(null, lastDelayAt: at, estimated: true),
                LatencyIndicator(1, lastDelayAt: at, estimated: true),
              ],
            ),
          );
          final label = l.pingEstimateValue(100);
          expect(label, startsWith('≈'));
          expect(find.text(label), findsNWidgets(2));
          expect(find.text(l.pingEstimateValue(1)), findsOneWidget);
          expect(find.text(l.delayValue(330)), findsNWidgets(2));
          final details = l.pingEstimateDetails(label, l.delayValue(330));
          expect(
            find.bySemanticsLabel(RegExp(RegExp.escape(details))),
            findsNWidgets(5),
          );
          expect(find.byIcon(Icons.circle_rounded), findsOneWidget);
          expect(t.takeException(), isNull);
          ServerNodeRow sample(int id) => ServerNodeRow(
            id: id,
            subscriptionId: id,
            name: 'Test $id',
            stableKey: 'synthetic-$id',
            protocol: 'socks',
            address: 'test.invalid',
            port: 1080,
            rawSource: 'socks://test.invalid:1080',
            kind: 'server',
            tags: '[]',
            sortOrder: 0,
            isFavorite: false,
            lastDelayMs: 330,
            lastDelayAt: at,
          );
          await mount(
            Column(
              children: [
                for (final row in [sample(1), sample(2)])
                  ServerTile(
                    row: row,
                    group: ServerGroup(row),
                    selected: false,
                    active: false,
                    delay: row.lastDelayMs,
                    measure: null,
                  ),
              ],
            ),
          );
          expect(find.text(label), findsOneWidget);
          expect(find.text(l.delayValue(330)), findsOneWidget);
          await t.longPress(find.byType(ServerTile).first);
          await t.pumpAndSettle();
          expect(find.textContaining(details), findsOneWidget);
          expect(recording.measured, isEmpty);
          expect(t.takeException(), isNull);
        } finally {
          await t.pumpWidget(const SizedBox.shrink());
          await t.pump(Duration.zero);
          await db.close();
        }
      },
    );
  }
}
