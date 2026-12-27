import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/domain/settings/season_calendar.dart';
import 'package:pvpnass/features/settings/season_calendar_tile.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/seasonal/season_preferences.dart';
import 'package:pvpnass/ui/seasonal/seasonal_sky.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final inter = FontLoader('Inter');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      inter.addFont(rootBundle.load('assets/fonts/inter/Inter-$weight.ttf'));
    }
    await inter.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  late AppDatabase db;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('ui.motion', 'off');
  });
  tearDown(() => db.close());
  Future<void> start(
    WidgetTester t, {
    bool light = false,
    bool large = false,
    bool desktop = false,
  }) async {
    debugDefaultTargetPlatformOverride = desktop
        ? TargetPlatform.windows
        : TargetPlatform.android;
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = desktop
          ? const Size(842, 1300)
          : large
          ? const Size(320, 568)
          : const Size(390, 844);
    addTearDown(t.view.reset);
    if (large) {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    }
    if (light) {
      await db.settingsDao.put(
        studioKey,
        jsonEncode({...auraStyle, 'card': 'classic'}),
      );
    }
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          calendarDateProvider.overrideWithValue(DateTime(2026, 12, 21)),
        ],
        child: RepaintBoundary(
          key: const Key('root'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: light ? AppTheme.light() : AppTheme.dark(),
            locale: Locale(large ? 'en' : 'ru'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(
              body: GlowBackground(child: Center(child: SeasonCalendarTile())),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, String key) async {
    final target = find.byKey(Key(key));
    if (target.evaluate().isEmpty) {
      await t.scrollUntilVisible(
        target,
        120,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 70,
      );
    }
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    await t.tap(target);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  void check(String name, WidgetTesterCallback test) {
    testWidgets(name, (t) async {
      try {
        await test(t);
      } finally {
        debugDefaultTargetPlatformOverride = null;
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(Duration.zero);
      }
    });
  }

  check(
    'Animated particles pause for scrolling, resize and switch between cold and warm seasons',
    (t) async {
      await db.settingsDao.put('ui.motion', 'on');
      await db.settingsDao.put('ui.seasonLevel', 'rich');
      await db.settingsDao.put(
        studioKey,
        jsonEncode({...auraStyle, 'background': 'flat'}),
      );
      t.view
        ..devicePixelRatio = 2
        ..physicalSize = const Size(720, 1600);
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            calendarDateProvider.overrideWithValue(DateTime(2026, 12, 21)),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: GlowBackground(
                child: ListView.builder(
                  itemCount: 80,
                  itemExtent: 48,
                  itemBuilder: (_, i) => Text('$i'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 80));
      final sky = find.byType(SeasonalSky);
      expect(t.widget<SeasonalSky>(sky).animated, isTrue);
      final gesture = await t.startGesture(const Offset(150, 490));
      await gesture.moveBy(const Offset(0, -90));
      await t.pump();
      await gesture.moveBy(const Offset(0, -90));
      await t.pump();
      await t.pump();
      expect(t.widget<SeasonalSky>(sky).animated, isFalse);
      await gesture.cancel();
      await t.pump(const Duration(milliseconds: 220));
      await t.pump();
      t.view.physicalSize = const Size(4800, 1600);
      await t.pump();
      for (final scene in [
        DecorScene.winter,
        DecorScene.oldNewYear,
        DecorScene.christmas,
        DecorScene.summer,
        DecorScene.newYear,
      ]) {
        await db.settingsDao.put('ui.season', scene.name);
        await t.pump();
        await t.pump(const Duration(milliseconds: 70));
        expect(t.widget<SeasonalSky>(sky).scene, scene);
        expect(t.widget<SeasonalSky>(sky).animated, isTrue);
        expect(t.takeException(), isNull);
      }
      await db.settingsDao.put('ui.motion', 'off');
      await t.pumpAndSettle();
      expect(t.widget<SeasonalSky>(sky).animated, isFalse);
    },
  );

  check(
    'Holiday editor, opt-out and calendar exceptions persist after reopening',
    (t) async {
      await start(t);
      final sky = find.byType(SeasonalSky);
      expect(t.widget<SeasonalSky>(sky).scene, DecorScene.newYear);
      expect(t.widget<SeasonalSky>(sky).animated, isFalse);
      await tap(t, 'season-open');
      await expectLater(
        find.byKey(const Key('root')),
        matchesGoldenFile('goldens/calendar-ru-390.png'),
      );
      await tap(t, 'season-customize');
      await tap(t, 'calendar-newYear');
      await tap(t, 'season-accept-skip');
      expect(t.widget<SeasonalSky>(sky).scene, DecorScene.winter);
      await tap(t, 'season-rich');
      await tap(t, 'season-save');
      expect(await db.settingsDao.get('ui.seasonSkip'), 'newYear');
      expect(t.widget<SeasonalSky>(sky).level, DecorLevel.rich);
      expect(t.widget<SeasonalSky>(sky).scene, DecorScene.winter);
      await tap(t, 'season-open');
      await tap(t, 'season-off');
      await tap(t, 'season-save');
      expect(sky, findsNothing);
      expect(await db.settingsDao.get('ui.season'), 'off');
      expect(await db.settingsDao.get('ui.motion'), 'off');
    },
  );

  check(
    'Desktop gallery previews all motifs on a matte light surface before saving',
    (t) async {
      await start(t, light: true, desktop: true);
      await tap(t, 'season-open');
      await tap(t, 'season-gallery');
      for (final item in DecorScene.values) {
        expect(find.byKey(Key('look-${item.name}')), findsOneWidget);
      }
      await expectLater(
        find.byKey(const Key('root')),
        matchesGoldenFile('goldens/calendar-gallery-ru-842.png'),
      );
      await tap(t, 'look-space');
      expect(await db.settingsDao.get('ui.season'), isNull);
      await tap(t, 'season-save');
      expect(await db.settingsDao.get('ui.season'), 'space');
      expect(
        t.widget<SeasonalSky>(find.byType(SeasonalSky)).scene,
        DecorScene.space,
      );
      await tap(t, 'season-open');
      await tap(t, 'season-auto');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(await db.settingsDao.get('ui.season'), 'space');
    },
  );

  check('Small phone with text at 200 percent can select the last occasion', (
    t,
  ) async {
    await start(t, light: true, large: true);
    await tap(t, 'season-open');
    await tap(t, 'season-gallery');
    await tap(t, 'look-mother');
    await tap(t, 'season-save');
    expect(await db.settingsDao.get('ui.season'), 'mother');
    await tap(t, 'season-open');
    await tap(t, 'season-auto');
    await tap(t, 'season-customize');
    await tap(t, 'calendar-mother');
    await tap(t, 'season-accept-skip');
    await tap(t, 'season-save');
    expect(await db.settingsDao.get('ui.seasonSkip'), 'mother');
  });
}
