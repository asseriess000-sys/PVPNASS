import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/appearance_storage.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/studio_carousel.dart';
import 'package:pvpnass/features/home/theme_studio.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/ambient_clock.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';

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

  testWidgets('a live preview reverses its transitions without saving', (
    t,
  ) async {
    const capture = Key('review');
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    Future<void> frame(String id, int elapsed) async {
      await t.pump(Duration(milliseconds: elapsed));
      expect(t.takeException(), isNull, reason: id);
      // Оптическое сравнение выполняется отдельно. Часы оформления и
      // скорость на реальных устройствах отличаются от времени теста.
      if (const bool.fromEnvironment('PVPNASS_REVIEW_FRAMES')) {
        await expectLater(
          find.byKey(capture),
          matchesGoldenFile('../../build/design-review/$id.png'),
        );
      }
    }

    try {
      await db.settingsDao.put('ui.season', 'off');
      await db.settingsDao.put('ui.motion', 'on');
      await db.settingsDao.put('ui.glass', 'balanced');
      final snapshot = await AppearanceStorage.load(db);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            initialAppearanceProvider.overrideWithValue(snapshot),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(auraStyle),
            locale: const Locale('ru'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            initialRoute: '/studio',
            routes: {
              '/': (_) => const SizedBox.shrink(),
              '/studio': (_) => const RepaintBoundary(
                key: capture,
                child: DecorationActivity(child: ThemeStudio()),
              ),
            },
          ),
        ),
      );
      await t.pump();
      await frame('01-gallery', 430);
      final l = AppLocalizations.of(t.element(find.byType(ThemeStudio)));
      final sample = find.descendant(
        of: find.byKey(const Key('studio-carousel')),
        matching: find.byType(PowerEffect),
      );
      PowerEffect current() => t.widget<PowerEffect>(sample);
      final original = current().preview!['accent'];
      await t.tap(find.byKey(const Key('studio-next')));
      await t.pump();
      await frame('02-next-90ms', 90);
      expect(current().preview!['accent'], isNot(original));
      final carousel = find.byType(StudioCarousel);
      expect(
        find.descendant(of: carousel, matching: find.text(l.themeRose)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: carousel, matching: find.text(l.themePurple)),
        findsNothing,
      );
      await t.tap(find.byKey(const Key('studio-previous')));
      await t.pump();
      await frame('03-reverse-110ms', 110);
      await frame('04-gallery-restored', 350);
      expect(current().preview!['accent'], original);
      expect(current().phase, VpnPhase.disconnected);
      await t.tap(sample);
      await t.pump();
      await frame('05-preview-waiting', 170);
      expect(current().phase, VpnPhase.connecting);
      await t.tap(sample);
      await t.pump();
      await frame('06-preview-on', 350);
      expect(current().phase, VpnPhase.connected);
      await t.tap(sample);
      await t.pump();
      await frame('07-preview-off', 350);
      expect(current().phase, VpnPhase.disconnected);
      await t.tap(find.byTooltip(l.studioDay));
      await t.pump();
      await frame('08-preview-light', 400);
      t.view.physicalSize = const Size(1100, 720);
      await t.pump();
      await frame('09-wide', 450);
      expect(current().preview!['accent'], original);
      expect(await db.settingsDao.get(studioKey), isNull);
      expect(await db.settingsDao.get('ui.theme'), isNull);
    } finally {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(Duration.zero);
      await db.close();
    }
  });
}
