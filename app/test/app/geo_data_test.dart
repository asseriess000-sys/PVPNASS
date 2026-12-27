import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app_updates.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/geo_data.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/features/settings/about_panel.dart';
import 'package:pvpnass/features/settings/geo_data_screen.dart';
import 'package:pvpnass/features/settings/selectors.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

void main() {
  late AppDatabase db;
  late int requests;
  Future<int> settle(WidgetTester t) => t.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5),
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    requests = 0;
    await db.settingsDao.put('ui.motion', 'off');
    await db.settingsDao.put('ui.season', 'off');
    await db.settingsDao.put('ui.glass', 'high');
  });
  Future<AppLocalizations> mount(
    WidgetTester t,
    Widget screen, {
    required bool matte,
  }) async {
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 568);
    addTearDown(t.view.reset);
    final locale = Locale(matte ? 'en' : 'ru');
    final l = await AppLocalizations.delegate.load(locale);
    final style = {...auraStyle, 'card': matte ? 'matte' : 'liquid'};
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          appVersionProvider.overrideWithValue('1.0.8'),
          appBuildProvider.overrideWithValue('17'),
          studioProvider.overrideWithValue(style),
          releasesProvider.overrideWithValue((_) async {
            requests++;
            return const [];
          }),
        ],
        child: MaterialApp(
          locale: locale,
          theme: matte ? AppTheme.light(style) : AppTheme.dark(style),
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
          home: screen,
        ),
      ),
    );
    await settle(t);
    return l;
  }

  Future<void> tap(WidgetTester t, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await t.scrollUntilVisible(
        finder,
        175,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await t.ensureVisible(finder);
    await settle(t);
    await t.tap(finder);
    await settle(t);
  }

  Future<void> key(WidgetTester t, String name) =>
      tap(t, find.byKey(ValueKey(name)));

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
  }

  const updates = MethodChannel('pvpnass/geo-updates');
  const newTag = '20261225223848';
  const oldTag = '20261221223848';
  const baseline = <String, Object?>{
    'selected': null,
    'previous': null,
    'pending': false,
    'fallback': false,
    'available': false,
    'days': 0,
    'compact': false,
  };
  void mockGeo(WidgetTester t, Future<Object?> Function(MethodCall) callback) {
    final messenger = t.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(updates, callback);
    addTearDown(() => messenger.setMockMethodCallHandler(updates, null));
  }

  testWidgets('Geo data rejects bad offers and supports cancellation', (
    t,
  ) async {
    final calls = <String>[];
    final slow = Completer<Map<String, Object?>>();
    var attempt = 0;
    mockGeo(t, (call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'status':
          return baseline;
        case 'check':
          if (attempt++ == 0) {
            return {
              ...baseline,
              'available': true,
              'tag': '../untrusted',
              'bytes': 15,
            };
          }
          if (attempt == 2) {
            throw PlatformException(
              code: 'incompatible',
              message: 'untrusted content',
            );
          }
          return await slow.future;
        case 'cancel':
          slow.completeError(PlatformException(code: 'cancel'));
          return true;
        default:
          fail('Unexpected change');
      }
    });
    final l = await mount(t, const GeoDataScreen(android: true), matte: false);
    try {
      await key(t, 'geo-updates');
      expect(calls, ['status']);
      await key(t, 'geo-online-check');
      expect(find.text(l.geoOnlineInvalid), findsOneWidget);
      expect(find.byKey(const Key('geo-online-install')), findsNothing);
      await key(t, 'geo-online-check');
      expect(find.text(l.geoOnlineIncompatible), findsOneWidget);
      expect(find.textContaining('untrusted'), findsNothing);
      await t.tap(find.byKey(const Key('geo-online-check')));
      await t.pump();
      final cancel = find.byKey(const Key('geo-online-cancel'));
      await t.ensureVisible(cancel);
      await t.pump();
      await t.tap(cancel);
      await settle(t);
      expect(find.text(l.geoOnlineCancelled), findsOneWidget);
      expect(calls, ['status', 'check', 'check', 'check', 'cancel']);
      expect(requests, 0);
      expect(t.takeException(), isNull);
    } finally {
      await close(t);
    }
  });

  for (final matte in [false, true]) {
    testWidgets(
      'Geo interval and User-Agent require a local choice, matte=$matte',
      (t) async {
        final calls = <MethodCall>[];
        var selected = 0;
        var compact = false;
        mockGeo(t, (call) async {
          calls.add(call);
          switch (call.method) {
            case 'agent':
              compact = call.arguments! as bool;
            case 'schedule':
              selected = call.arguments! as int;
            case 'status':
              break;
            default:
              fail('Unexpected network request');
          }
          return {
            ...baseline,
            'days': selected,
            'compact': compact,
            'result': 'network',
            'attempt': 1730000000000,
          };
        });
        final l = await mount(
          t,
          const GeoDataScreen(android: true),
          matte: matte,
        );
        try {
          await key(t, 'geo-updates');
          expect(calls.map((c) => c.method), ['status']);
          expect(find.text(l.geoScheduleOff), findsOneWidget);
          expect(find.text('PVPNASS/1 (android geodata)'), findsOneWidget);
          await key(t, 'geo-schedule');
          await t.binding.handlePopRoute();
          await settle(t);
          expect(calls, hasLength(1));
          await key(t, 'geo-schedule');
          await key(t, 'geo-days-7');
          expect(find.byType(SurfaceAlert), findsOneWidget);
          await key(t, 'geo-schedule-accept');
          expect(calls.last.arguments, 7);
          expect(find.text(l.geoScheduleWeek), findsOneWidget);
          await key(t, 'geo-agent');
          expect(calls.last.arguments, true);
          expect(find.text('PVPNASS/1'), findsOneWidget);
          expect(find.text(l.geoOnlineNetwork), findsOneWidget);
          await key(t, 'geo-schedule');
          await key(t, 'geo-days-0');
          expect(calls.last.arguments, 0);
          expect(find.text(l.geoScheduleOff), findsOneWidget);
          expect(calls.map((c) => c.method), [
            'status',
            'schedule',
            'agent',
            'schedule',
          ]);
          expect(requests, 0);
          expect(t.takeException(), isNull);
        } finally {
          await close(t);
        }
      },
    );
    testWidgets(
      'Geo pair stays manual, confirms changes and rolls back, matte=$matte',
      (t) async {
        final calls = <MethodCall>[];
        mockGeo(t, (call) async {
          calls.add(call);
          return switch (call.method) {
            'status' => {...baseline, 'selected': oldTag},
            'check' => {
              ...baseline,
              'selected': oldTag,
              'available': true,
              'tag': newTag,
              'bytes': 11223344,
            },
            'install' => {
              ...baseline,
              'selected': newTag,
              'previous': oldTag,
              'pending': true,
            },
            'restore' => {...baseline, 'selected': oldTag},
            'reset' => baseline,
            _ => fail('Unexpected action'),
          };
        });
        final l = await mount(
          t,
          const GeoDataScreen(android: true),
          matte: matte,
        );
        try {
          expect(calls, isEmpty);
          await key(t, 'geo-updates');
          expect(calls.map((c) => c.method), ['status']);
          await key(t, 'geo-online-check');
          expect(calls.last.method, 'check');
          expect(calls.last.arguments, isNull);
          await key(t, 'geo-online-install');
          expect(find.byType(SurfaceAlert), findsOneWidget);
          await t.binding.handlePopRoute();
          await settle(t);
          expect(calls, hasLength(2));
          for (final action in ['install', 'restore', 'reset']) {
            await key(t, 'geo-online-$action');
            expect(find.byType(SurfaceAlert), findsOneWidget);
            await key(t, 'geo-online-confirm');
            expect(calls.last.method, action);
            expect(calls.last.arguments, action == 'reset' ? oldTag : newTag);
            if (action == 'install') {
              expect(find.text(l.geoOnlinePending), findsOneWidget);
            }
            if (action == 'restore') {
              expect(find.text(l.geoOnlinePending), findsNothing);
            }
          }
          expect(calls, hasLength(5));
          expect(find.byKey(const Key('geo-online-reset')), findsNothing);
          expect(requests, 0);
          expect(t.takeException(), isNull);
        } finally {
          await close(t);
        }
      },
    );
    testWidgets(
      'manual verification can be cancelled and retried, updates stay manual, matte=$matte',
      (t) async {
        final streams = <StreamController<GeoReading>>[];
        final l = await mount(
          t,
          GeoDataScreen(
            android: true,
            check: () {
              // Как и у EventChannel, отмена завершается асинхронно.
              final next = StreamController<GeoReading>(
                onCancel: () => Future<void>.delayed(Duration.zero),
              );
              streams.add(next);
              return next.stream;
            },
          ),
          matte: matte,
        );
        try {
          expect(find.byType(Frost), findsWidgets);
          expect(find.byType(Card), findsNothing);
          expect(streams, isEmpty);
          await key(t, 'geo-verify');
          final files = GeoData.items(android: true);
          expect(streams, hasLength(1));
          streams.first.add(
            GeoReading(files.first, GeoHealth.reading, bytes: 1000),
          );
          await settle(t);
          expect(find.byType(LinearProgressIndicator), findsOneWidget);
          await key(t, 'geo-verify');
          expect(streams.first.hasListener, isFalse);
          expect(find.text(l.geoDataStopped), findsOneWidget);
          await t.pump(const Duration(milliseconds: 100));
          await key(t, 'geo-verify');
          expect(streams, hasLength(2));
          final stream = streams.last
            ..add(
              GeoReading(
                files[0],
                GeoHealth.valid,
                bytes: files[0].database.bytes,
                sha: files[0].database.sha,
              ),
            )
            ..add(GeoReading(files[1], GeoHealth.mismatch, bytes: 42))
            ..add(GeoReading(files[2], GeoHealth.pending))
            ..add(GeoReading(files[3], GeoHealth.pending));
          unawaited(stream.close());
          await settle(t);
          expect(find.text(l.geoDataComplete), findsOneWidget);
          expect(find.text(l.geoDataWarning), findsOneWidget);
          await tap(t, find.byKey(const PageStorageKey(('geoip.dat', false))));
          expect(find.text(l.geoDataExpected), findsOneWidget);
          expect(find.text(l.geoDataActual), findsOneWidget);
          await tap(t, find.text('geoip.dat').first);
          await key(t, 'geo-updates');
          expect(find.byType(UpdatePanel), findsOneWidget);
          expect(requests, 0);
          expect(t.takeException(), isNull);
        } finally {
          await close(t);
          for (final stream in streams) {
            if (!stream.isClosed) unawaited(stream.close());
          }
        }
      },
    );

    testWidgets(
      'browsing a real tag cannot silently change routing, matte=$matte',
      (t) async {
        final l = await mount(
          t,
          const Scaffold(body: GeoDataTile()),
          matte: matte,
        );
        try {
          await key(t, 'geo-data');
          expect(find.byType(GeoDataScreen), findsOneWidget);
          await key(t, 'geo-find');
          await t.enterText(find.byKey(const Key('geo-query')), '../unknown');
          await t.pumpAndSettle();
          expect(find.text(l.geoDataUnknown), findsOneWidget);
          await t.enterText(find.byKey(const Key('geo-query')), 'google@cn');
          await t.pumpAndSettle();
          await key(t, 'geo-filter-ip');
          expect(find.text(l.geoDataUnknown), findsOneWidget);
          await key(t, 'geo-filter-site');
          await key(t, 'geo-tag-geosite:google@cn');
          expect(find.byType(SurfaceAlert), findsOneWidget);
          expect(find.text(l.geoDataTagHint), findsOneWidget);
          expect(await db.settingsDao.get(SiteSelector.key), isNull);
          expect(requests, 0);
          expect(t.takeException(), isNull);
        } finally {
          await close(t);
        }
      },
    );

    testWidgets(
      'picker inserts a verified category, saving requires its own tap, matte=$matte',
      (t) async {
        final l = await mount(t, const SelectorScreen(), matte: matte);
        try {
          await key(t, 'new-selector');
          await key(t, 'selector-geo-tag');
          await t.enterText(
            find.byKey(const Key('geo-query')),
            'geolocation-!cn',
          );
          await t.pumpAndSettle();
          await key(t, 'geo-tag-geosite:geolocation-!cn');
          expect(await db.settingsDao.get(SiteSelector.key), isNull);
          await tap(t, find.text(l.saveAction));
          final group = SiteSelector.decode(
            await db.settingsDao.get(SiteSelector.key),
          ).single;
          expect(group.name, 'geosite:geolocation-!cn');
          expect(group.domains, ['geosite:geolocation-!cn']);
          expect(group.action, SelectorAction.primary);
          expect(requests, 0);
          expect(t.takeException(), isNull);
        } finally {
          await close(t);
        }
      },
    );
  }
}
