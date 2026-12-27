import 'package:drift/native.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/settings_repository.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/settings/selectors.dart';
import 'package:pvpnass/features/settings/settings_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';

class _Degraded extends QualityController {
  @override
  GlassQuality build() => GlassQuality.low;
}

void main() {
  late AppDatabase db;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('ui.motion', 'off');
  });
  tearDown(() => db.close());
  Future<void> end(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
  }

  testWidgets(
    'automatic low quality stops both the backdrop and the power pulse',
    (t) async {
      await db.settingsDao.put('ui.glass', 'auto');
      await db.settingsDao.put('ui.motion', 'on');
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            glassQualityProvider.overrideWith(_Degraded.new),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(auraStyle),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const GlowBackground(
              child: Center(
                child: PowerEffect(
                  label: 'Test',
                  phase: VpnPhase.connected,
                  onPressed: null,
                ),
              ),
            ),
          ),
        ),
      );
      try {
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        expect(
          t.widget<StudioBackground>(find.byType(StudioBackground)).animated,
          isFalse,
        );
        final switcher = find.descendant(
          of: find.byType(PowerEffect),
          matching: find.byType(TweenAnimationBuilder<double>),
        );
        // The rim and its waiting reflection have independent transitions.
        // Automatic low quality must stop both, including the inner painter.
        final transitions = t.widgetList<TweenAnimationBuilder<double>>(
          switcher,
        );
        expect(transitions, hasLength(2));
        expect(
          transitions.map((animation) => animation.duration),
          everyElement(Duration.zero),
        );
        expect(t.binding.transientCallbackCount, 0);
        expect(await db.settingsDao.get('ui.glass'), 'auto');
      } finally {
        await end(t);
      }
    },
  );

  testWidgets('reduced motion is global and theme survives reopening', (
    t,
  ) async {
    Future<void> open() async {
      final prefs = await SettingsRepository(db.settingsDao).load();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            initialPreferencesProvider.overrideWithValue(prefs),
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          ],
          child: const PvpnassApp(),
        ),
      );
      await t.pumpAndSettle();
    }

    await open();
    final welcome = find.byIcon(Icons.language_rounded);
    final context = t.element(welcome);
    expect(MediaQuery.disableAnimationsOf(context), isTrue);
    expect(
      t.widget<MaterialApp>(find.byType(MaterialApp)).themeAnimationDuration,
      Duration.zero,
    );
    await ProviderScope.containerOf(
      context,
      listen: false,
    ).read(appPreferencesProvider.notifier).setTheme(ThemePreference.light);
    await t.pumpAndSettle();
    expect(Theme.of(t.element(welcome)).brightness, Brightness.light);
    await end(t);
    await open();
    expect(Theme.of(t.element(welcome)).brightness, Brightness.light);
    await db.settingsDao.put('ui.motion', 'on');
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(MediaQuery.disableAnimationsOf(t.element(welcome)), isFalse);
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpAndSettle();
    expect(MediaQuery.disableAnimationsOf(t.element(welcome)), isTrue);
    await end(t);
  });

  testWidgets('a route preview belongs only to the tested address', (t) async {
    final id = await db.serverNodesDao.insert(
      ServerNodesCompanion.insert(
        stableKey: 'example',
        name: 'Selected',
        address: 'test.invalid',
        port: 1080,
        protocol: 'socks',
        rawSource: 'socks://test.invalid:1080',
      ),
    );
    await db.settingsDao.put(
      SiteSelector.key,
      SiteSelector.encode([SiteSelector.parse('Demo', id, 'example.org')]),
    );
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(680, 1040);
    addTearDown(t.view.reset);
    try {
      await t.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light(auraStyle),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const SelectorScreen(),
          ),
        ),
      );
      await t.pumpAndSettle();
      final field = find.byType(TextField);
      final l = AppLocalizations.of(t.element(field));
      await t.enterText(field, 'mail.example.org');
      await t.tap(find.text(l.selCheck));
      await t.pumpAndSettle();
      expect(find.text('Demo → Selected'), findsOneWidget);
      await t.enterText(field, 'other.invalid');
      await t.pumpAndSettle();
      expect(find.text('Demo → Selected'), findsNothing);
      await t.tap(find.text(l.selCheck));
      await t.pumpAndSettle();
      expect(find.text(l.selNone), findsOneWidget);
    } finally {
      await end(t);
    }
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('all shared settings fit a narrow screen at 200% in $locale', (
      t,
    ) async {
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 480)
        ..padding = const FakeViewPadding(top: 26, bottom: 30);
      addTearDown(t.view.reset);
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final l = await AppLocalizations.delegate.load(locale);
      for (final title in [
        l.appearance,
        l.connectionSettings,
        l.pingSettings,
        l.routingSettings,
        l.dnsSettings,
        l.updateSettings,
        l.appUpdates,
        l.advancedSettings,
        l.aboutApp,
      ]) {
        await t.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              initialPreferencesProvider.overrideWithValue(
                const AppPreferences(theme: ThemePreference.scheduled),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light(auraStyle),
              locale: locale,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SafeArea(
                  child: SettingsView(initialSection: title, onBack: () {}),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.byType(BackButton), findsOneWidget, reason: title);
        if (title == l.routingSettings) {
          final label = t.renderObject<RenderParagraph>(
            find.text(l.bypassRoute),
          );
          expect(label.softWrap, isTrue);
          expect(label.didExceedMaxLines, isFalse);
        }
        expect(t.takeException(), isNull, reason: title);
        await end(t);
      }
    });
  }
}
