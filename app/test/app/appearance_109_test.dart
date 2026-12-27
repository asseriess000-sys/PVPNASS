import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart' show RenderBackdropFilter;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/appearance_storage.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/features/home/appearance_settings.dart';
import 'package:pvpnass/features/home/studio_catalog.dart';
import 'package:pvpnass/features/home/theme_studio.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/appearance_cycle.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/ambient_clock.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_card.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';

void main() {
  test('the loading logo uses the saved mode, pair and local schedule', () {
    const day = {'accent': '6AA5DE'};
    const night = {'accent': '224488'};
    final snapshot = {
      'ui.daySchedule': '480,1260',
      studioCycleKey: jsonEncode({
        'day': jsonEncode(day),
        'night': jsonEncode(night),
      }),
    };
    Color loading(ThemePreference mode, Brightness platform, int hour) =>
        AppTheme.loadingBackground(
          mode: mode,
          appearance: snapshot,
          platform: platform,
          now: DateTime(2026, 12, 27, hour),
        );
    final light = AppTheme.light(day).scaffoldBackgroundColor;
    final dark = AppTheme.dark(night).scaffoldBackgroundColor;
    expect(loading(ThemePreference.light, Brightness.dark, 0), light);
    expect(loading(ThemePreference.dark, Brightness.light, 12), dark);
    expect(loading(ThemePreference.system, Brightness.dark, 12), dark);
    expect(loading(ThemePreference.system, Brightness.light, 0), light);
    expect(loading(ThemePreference.scheduled, Brightness.dark, 8), light);
    expect(loading(ThemePreference.scheduled, Brightness.light, 21), dark);
    snapshot['ui.amoled'] = 'on';
    expect(loading(ThemePreference.dark, Brightness.light, 12), Colors.black);
    expect(loading(ThemePreference.light, Brightness.dark, 0), light);
  });

  test('readable controls with every palette and arbitrary accents', () async {
    final l = await AppLocalizations.delegate.load(const Locale('ru'));
    final catalog = StudioCatalog(l);
    final palettes = [
      for (final (_, style) in catalog.presets.values) style,
      for (final code in ['000000', 'FFFFFF', '666666', '22BB11'])
        {'accent': code, 'statusColor': code},
    ];
    for (final style in palettes) {
      for (final theme in [AppTheme.light(style), AppTheme.dark(style)]) {
        final s = theme.colorScheme;
        final status = studioStatusColor(style, s);
        for (final (fg, bg) in [
          (s.onPrimary, s.primary),
          (s.secondary, s.surface),
          (s.secondary, s.surfaceContainerHighest),
          (s.onSurface, s.surface),
          (s.onSurfaceVariant, s.surfaceContainerHighest),
          (s.error, s.surface),
          (s.onSecondary, s.secondary),
          (s.onSecondaryContainer, s.secondaryContainer),
          (s.onPrimaryContainer, s.primaryContainer),
          (
            status,
            Color.alphaBlend(
              status.withValues(alpha: .1),
              s.surfaceContainerHighest,
            ),
          ),
        ]) {
          final a = fg.computeLuminance();
          final b = bg.computeLuminance();
          expect(
            (max(a, b) + .05) / (min(a, b) + .05),
            greaterThanOrEqualTo(4.5),
            reason: '$style, ${theme.brightness}, $fg on $bg',
          );
        }
      }
    }
  });

  late AppDatabase db;
  void withDb(String name, WidgetTesterCallback check) {
    testWidgets(name, (t) async {
      db = AppDatabase(NativeDatabase.memory());
      try {
        await check(t);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(Duration.zero);
        await db.close();
      }
    });
  }

  Future<void> run(
    WidgetTester t, {
    Widget child = const AppearanceSettings(),
    ThemePreference mode = ThemePreference.system,
    Size size = const Size(540, 940),
    double scale = 1,
  }) async {
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(t.view.reset);
    await db.settingsDao.put('ui.theme', mode.name);
    await db.settingsDao.put('ui.motion', 'off');
    final snapshot = await AppearanceStorage.load(db);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          initialAppearanceProvider.overrideWithValue(snapshot),
          initialPreferencesProvider.overrideWithValue(
            AppPreferences(theme: mode),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(auraStyle),
          darkTheme: AppTheme.dark(auraStyle),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
          locale: const Locale('ru'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ListView(children: [child])),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  withDb('a saved palette keeps the chosen system brightness mode', (t) async {
    await run(t);
    await tap(t, find.byKey(const Key('open-studio')));
    final l = AppLocalizations.of(t.element(find.byType(ThemeStudio)));
    await t.enterText(find.byKey(const Key('studio-search')), l.scCloud);
    await t.pumpAndSettle();
    await tap(t, find.byKey(const ValueKey('pack-cloud')));
    await tap(t, find.text(l.saveAction));
    expect(
      studioValues(await db.settingsDao.get(studioKey))['accent'],
      '6AA5DE',
    );
    expect(await db.settingsDao.get('ui.theme'), 'system');
  });

  for (final (width, scale) in [(320.0, 1.8), (1086.0, 1.3)]) {
    withDb('help, schedule and preview at $width, $scale times text', (
      t,
    ) async {
      await run(t, size: Size(width, 720), scale: scale);
      final settings = find.byType(AppearanceSettings);
      final l = AppLocalizations.of(t.element(settings));
      final before = await db.settingsDao.all();
      Finder help(String title) => find.byWidgetPredicate(
        (w) => w is Icon && w.semanticLabel == l.optionHelpTitle(title),
        description: l.optionHelpTitle(title),
      );
      for (final title in [
        l.settingsLanguage,
        l.settingsTheme,
        l.themeStudio,
        l.reduceTransparency,
        l.resetAppearance,
      ]) {
        await tap(t, help(title));
        expect(find.byKey(const Key('option-help-surface')), findsOneWidget);
        await tap(t, find.byKey(const Key('option-help-close')));
        expect(await db.settingsDao.all(), before);
      }
      await tap(t, find.text(l.themeDayCycle));
      expect(await db.settingsDao.get('ui.theme'), 'scheduled');
      await tap(t, help(l.nightStartAt));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(await db.settingsDao.get('ui.daySchedule'), isNull);
      await tap(t, find.byKey(const Key('reduce-transparency')));
      expect(await db.settingsDao.get('ui.reduceTransparency'), 'on');
      await tap(t, find.byKey(const Key('open-studio')));
      expect(find.byType(BackdropFilter), findsNothing);
      final tab = find.byKey(const Key('theme-tab-0'));
      expect(t.widget<ChoiceChip>(tab).selected, isTrue);
      // Подложка Material не должна закрывать перемещаемое выделение.
      expect(Theme.of(t.element(tab)).canvasColor.a, 0);
      for (var i = 0; i < 6; i++) {
        expect(
          find.byKey(ValueKey('theme-tab-$i')).hitTestable(),
          findsOneWidget,
        );
      }
      await tap(t, find.byKey(const Key('studio-next')));
      expect(find.byType(BackdropFilter), findsNothing);
      await tap(t, find.text(l.saveAction));
      expect(await db.settingsDao.get('ui.theme'), 'scheduled');
      expect(await db.settingsDao.get(studioKey), isNotNull);
      await tap(t, find.byKey(const Key('open-studio')));
      final search = find.byKey(const Key('studio-search'));
      await tap(t, search);
      await t.enterText(search, l.scCloud);
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(t.widget<TextField>(search).controller!.text, isEmpty);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(settings, findsOneWidget);
    });
  }

  withDb(
    'Android scrolling cards share a blur and composite all paint inside it',
    (t) async {
      final group = BackdropGroup(
        child: Column(
          children: [
            for (var i = 0; i < 6; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: GlassCard(
                  quality: GlassQuality.high,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: SizedBox(height: 68, child: Text('Preview $i')),
                ),
              ),
          ],
        ),
      );
      await run(t, child: group);
      final filters = find.descendant(
        of: find.byType(GlassCard),
        matching: find.byType(BackdropFilter),
      );
      expect(filters, findsNWidgets(6));
      for (final element in filters.evaluate()) {
        final render = element.renderObject! as RenderBackdropFilter;
        expect(render.backdropKey, same(group.backdropKey));
        expect(
          (element.widget as BackdropFilter).filter,
          ui.ImageFilter.blur(sigmaX: PvBlur.card, sigmaY: PvBlur.card),
        );
      }
      // Вне общей группы не должно оставаться отдельной передней кромки.
      final rims = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.foregroundPainter != null,
      );
      final allPaint = find.descendant(
        of: find.byType(GlassCard),
        matching: rims,
      );
      expect(allPaint.evaluate().length, greaterThanOrEqualTo(6));
      expect(
        find.descendant(of: filters, matching: rims).evaluate(),
        containsAll(allPaint.evaluate()),
      );
    },
  );

  withDb('reduce transparency respects stored values on all layers', (t) async {
    final style = jsonEncode({...auraStyle, 'transparency': '61'});
    await db.settingsDao.put(studioKey, style);
    await db.settingsDao.put('ui.reduceTransparency', 'on');
    await run(
      t,
      child: const Column(
        children: [
          Frost(menu: true, child: SizedBox(height: 48)),
          GlassCard(child: SizedBox(height: 48)),
          Frost(child: SizedBox(height: 48)),
        ],
      ),
    );
    expect(find.byType(BackdropFilter), findsNothing);
    expect(await db.settingsDao.get(studioKey), style);
    await db.settingsDao.put('ui.reduceTransparency', 'off');
    await t.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNWidgets(3));
    expect(await db.settingsDao.get(studioKey), style);
  });

  withDb('the first frame reads an existing pair before Drift emits', (
    t,
  ) async {
    final style = jsonEncode({...auraStyle, 'accent': '6AA5DE'});
    await db.settingsDao.put(
      studioCycleKey,
      jsonEncode({'day': style, 'night': jsonEncode(auraStyle)}),
    );
    await db.settingsDao.put('ui.reduceTransparency', 'on');
    await db.settingsDao.put('ui.motion', 'off');
    await db.settingsDao.put('ui.font', '125');
    await db.settingsDao.put('ui.daySchedule', '300,1320');
    await db.settingsDao.put('vpn.mode', 'untouched');
    final snapshot = await AppearanceStorage.load(db);
    expect(snapshot.containsKey('vpn.mode'), isFalse);
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        initialPreferencesProvider.overrideWithValue(
          const AppPreferences(theme: ThemePreference.system),
        ),
        initialAppearanceProvider.overrideWithValue(snapshot),
      ],
    );
    try {
      t.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      expect(container.read(studioProvider)['accent'], '6AA5DE');
      expect(usesGlass(container.read(studioProvider)), isFalse);
      expect(container.read(motionAllowedProvider), isFalse);
      expect(container.read(appearanceValueProvider('ui.font')), '125');
      final states = <Map<String, String>>[];
      container.listen(studioProvider, (_, next) => states.add(next));
      t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await t.pump(Duration.zero);
      expect(container.read(studioProvider)['accent'], auraStyle['accent']);
      states.clear();
      await AppearanceStorage.reset(db);
      await t.pump(Duration.zero);
      await t.pumpAndSettle();
      expect(container.read(studioProvider), auraStyle);
      expect(states, everyElement(equals(auraStyle)));
      expect(container.read(appearanceValueProvider('ui.font')), isNull);
      expect(await db.settingsDao.get('vpn.mode'), 'untouched');
    } finally {
      container.dispose();
    }
  });

  withDb('reset is confirmed and leaves the library and rules intact', (
    t,
  ) async {
    final keep = {
      'ui.language': 'russian',
      'ui.themeFavorites': '{"preset-3":"on"}',
      savedThemesKey: jsonEncode({'example': jsonEncode(auraStyle)}),
      'ui.serverFolders': '{"local":[5]}',
      'vpn.mode': 'tun',
      'vpn.useProfileRules': 'on',
      'subs.interval': '6',
    };
    for (final item in keep.entries) {
      await db.settingsDao.put(item.key, item.value);
    }
    await db.settingsDao.put(studioKey, '{"accent":"123456"}');
    await db.settingsDao.put('ui.reduceTransparency', 'on');
    await db.settingsDao.put('ui.glass', 'low');
    await run(t);
    final reset = find.byKey(const Key('reset-appearance'));
    await tap(t, reset);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(await db.settingsDao.get('ui.glass'), 'low');
    await tap(t, reset);
    await tap(t, find.byKey(const Key('confirm-reset-appearance')));
    expect(await db.settingsDao.all(), keep);
    final container = ProviderScope.containerOf(
      t.element(reset),
      listen: false,
    );
    expect(container.read(appPreferencesProvider).theme, ThemePreference.dark);
    expect(container.read(studioProvider), auraStyle);
  });

  test('appearance reset rolls back on disk failure', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.settingsDao.put('ui.font', '110');
    await db.settingsDao.put(studioKey, jsonEncode(auraStyle));
    final before = await db.settingsDao.all();
    await db.customStatement('''
      CREATE TRIGGER reject_reset BEFORE DELETE ON app_settings
      WHEN OLD.key = 'ui.studio' BEGIN SELECT RAISE(ABORT, 'test'); END
    ''');
    await expectLater(AppearanceStorage.reset(db), throwsA(isA<Exception>()));
    expect(await db.settingsDao.all(), before);
  });

  withDb('a short drag cancels, arrows and swipes only change the draft', (
    t,
  ) async {
    await run(t);
    await tap(t, find.byKey(const Key('open-studio')));
    final preview = find.byKey(const Key('studio-carousel'));
    String? accent() => t
        .widget<PowerEffect>(find.byType(PowerEffect).first)
        .preview?['accent'];
    final initial = accent();
    await t.timedDrag(
      preview,
      const Offset(-25, 0),
      const Duration(milliseconds: 510),
    );
    await t.pumpAndSettle();
    expect(accent(), initial);
    await t.fling(preview, const Offset(-120, 0), 400);
    await t.pumpAndSettle();
    expect(accent(), isNot(initial));
    await tap(t, find.byKey(const Key('studio-previous')));
    expect(accent(), initial);
    await tap(t, find.byKey(const Key('studio-next')));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    final l = AppLocalizations.of(t.element(find.byType(ThemeStudio)));
    await tap(t, find.text(l.studioDiscard));
    expect(await db.settingsDao.get(studioKey), isNull);
    expect(await db.settingsDao.get('ui.theme'), 'system');
  });

  testWidgets('idle pauses decorations but keeps operation progress alive', (
    t,
  ) async {
    final decor = AmbientClock(
      const Duration(seconds: 3),
      const Duration(milliseconds: 50),
    );
    final progress = AmbientClock(
      const Duration(seconds: 3),
      const Duration(milliseconds: 50),
    );
    var effects = 0;
    var updates = 0;
    decor.animation.addListener(() => effects++);
    progress.animation.addListener(() => updates++);
    try {
      await t.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(),
          child: DecorationActivity(
            child: Builder(
              builder: (context) {
                decor.update(context, active: true);
                progress.update(context, active: true, keepProgress: true);
                return const ColoredBox(color: Colors.black);
              },
            ),
          ),
        ),
      );
      await t.pump(DecorationActivity.idleDelay);
      final previous = (effects, updates);
      await t.pump(const Duration(seconds: 1));
      expect(effects, previous.$1);
      expect(updates, greaterThan(previous.$2));
      await t.tapAt(const Offset(42, 42));
      await t.pump();
      await t.pump(const Duration(milliseconds: 250));
      expect(effects, greaterThan(previous.$1));
    } finally {
      await t.pumpWidget(const SizedBox.shrink());
      decor.dispose();
      progress.dispose();
    }
  });
}
