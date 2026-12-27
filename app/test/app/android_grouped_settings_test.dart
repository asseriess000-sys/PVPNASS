import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/appearance_settings.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';

import '../support/android_ui_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('Inter');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/inter/Inter-$weight.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  late AppDatabase db;
  late RecordingAndroidVpnEngine engine;
  late List<MethodCall> requests;
  const frame = Key('settings-frame');
  Finder by(String key) => find.byKey(Key(key));
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    engine = RecordingAndroidVpnEngine();
    requests = [];
    await db.settingsDao.put('ui.motion', 'off');
    await db.settingsDao.put('ui.season', 'off');
    await db.settingsDao.put('ui.glass', 'high');
    final source = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(name: 'Atlas', urlSecretKey: 'fixture'),
    );
    await db.serverNodesDao.insert(
      ServerNodesCompanion.insert(
        subscriptionId: Value(source),
        stableKey: 'atlas',
        name: 'Atlas',
        protocol: 'socks',
        address: 'atlas.invalid',
        port: 1080,
        rawSource: 'socks://atlas.invalid:1080',
      ),
    );
  });
  tearDown(() => db.close());

  Future<void> tap(WidgetTester t, Finder target) async {
    if (target.hitTestable().evaluate().isEmpty) {
      await Scrollable.ensureVisible(t.element(target), alignment: .45);
      await t.pumpAndSettle();
    }
    await t.tap(target);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  Future<AppLocalizations> start(
    WidgetTester t, {
    bool light = false,
    bool large = false,
    bool matte = false,
    bool panels = false,
  }) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = large ? const Size(320, 568) : const Size(390, 844);
    addTearDown(t.view.reset);
    if (large) {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    }
    if (matte) await db.settingsDao.put('ui.reduceTransparency', 'on');
    if (panels) {
      await db.settingsDao.put(
        studioKey,
        jsonEncode({...auraStyle, 'layout': 'panels'}),
      );
    }
    final messenger = t.binding.defaultBinaryMessenger;
    for (final channel in [
      AndroidVpnEngine.channel,
      const MethodChannel('pvpnass/preferences'),
      const MethodChannel('pvpnass/private-display'),
    ]) {
      messenger.setMockMethodCallHandler(channel, (call) async {
        requests.add(call);
        return switch (call.method) {
          'icon' => 0,
          'setIcon' => call.arguments,
          'protect' => true,
          _ => null,
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    }
    final language = light
        ? LanguagePreference.english
        : LanguagePreference.russian;
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          appVersionProvider.overrideWithValue('1.0.9-beta.1'),
          appBuildProvider.overrideWithValue('18'),
          vpnEngineProvider.overrideWithValue(engine),
          subscriptionRepositoryProvider.overrideWithValue(
            RejectedRefreshRepository(),
          ),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          initialPreferencesProvider.overrideWithValue(
            AppPreferences(
              language: language,
              theme: light ? ThemePreference.light : ThemePreference.dark,
            ),
          ),
        ],
        child: const RepaintBoundary(key: frame, child: PvpnassApp()),
      ),
    );
    await t.pumpAndSettle();
    if (!panels) await tap(t, find.byIcon(Icons.menu_rounded));
    await tap(t, find.byIcon(Icons.settings_outlined));
    final context = t.element(find.byKey(frame));
    await t.runAsync(
      () => precacheImage(
        ResizeImage.resizeIfNeeded(
          72,
          null,
          const AssetImage('assets/images/logo.png'),
        ),
        context,
      ),
    );
    await t.pump();
    return await AppLocalizations.delegate.load(Locale(language.languageCode!));
  }

  Future<void> finish(WidgetTester t) async {
    debugDefaultTargetPlatformOverride = null;
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
    expect(engine.opens, isEmpty);
    expect(engine.measured, isEmpty);
    expect(engine.stops, 0);
  }

  Future<void> capture(WidgetTester t, String name) async {
    expect(t.takeException(), isNull, reason: name);
    if (const bool.fromEnvironment('PVPNASS_SETTINGS_REVIEW')) {
      await expectLater(
        find.byKey(frame),
        matchesGoldenFile('../../build/android-settings-review/$name.png'),
      );
    }
  }

  for (final (name, light, large, matte) in [
    ('dark', false, false, false),
    ('light', true, false, false),
    ('matte', false, false, true),
    ('large', false, true, true),
  ]) {
    testWidgets('Android grouped settings / $name', (t) async {
      try {
        final l = await start(t, light: light, large: large, matte: matte);
        expect(t.getTopLeft(find.byType(BackButton)).dx, 16);
        await capture(t, '${name}_index');
        if (large) {
          for (final title in [
            l.settingsTab,
            l.connectionSettings,
            l.appearance,
            l.settingsSystemTitle,
          ]) {
            expect(
              t.getSize(find.text(title)).height,
              lessThan(50),
              reason: title,
            );
          }
        }
        await tap(t, find.text(l.appearance));
        expect(t.getTopLeft(find.byType(BackButton)).dx, 16);
        await capture(t, '${name}_appearance');
        final selected = by(light ? 'appearance-light' : 'appearance-dark');
        expect(
          t.getSemantics(selected),
          isSemantics(
            hasTapAction: true,
            isSelected: true,
            isInMutuallyExclusiveGroup: true,
          ),
        );
        if (!large) {
          await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(t, meetsGuideline(androidTapTargetGuideline));
          await expectLater(t, meetsGuideline(textContrastGuideline));
        }
        await tap(t, find.byType(BackButton));
        expect(find.textContaining(l.backgroundWorkTitle), findsOneWidget);
        expect(by('settings-search'), findsOneWidget);
        if (!large) {
          final panels = [for (var i = 0; i < 3; i++) by('settings-group-$i')];
          final labels = [
            [l.connectionSettings, l.appearance, l.settingsSystemTitle],
            [l.updateSettings, l.appUpdates],
            [l.advancedSettings, l.aboutApp],
          ];
          for (final (index, panel) in panels.indexed) {
            expect(panel, findsOneWidget);
            expect(
              find.descendant(of: panel, matching: find.byType(Frost)),
              findsOneWidget,
            );
            final dividers = find.descendant(
              of: panel,
              matching: find.byType(Divider),
            );
            expect(dividers, findsNWidgets(labels[index].length - 1));
            for (final title in labels[index]) {
              final label = find.descendant(
                of: panel,
                matching: find.text(title),
              );
              expect(label, findsOneWidget);
              final item = find
                  .ancestor(of: label, matching: find.byType(InkWell))
                  .first;
              expect(t.getSize(item).height, greaterThanOrEqualTo(48));
              expect(
                t.getSemantics(item),
                isSemantics(hasTapAction: true, isButton: true),
              );
            }
          }
          final blurred = find.descendant(
            of: panels.first,
            matching: find.byType(BackdropFilter),
          );
          expect(blurred, matte ? findsNothing : findsOneWidget);
          await expectLater(t, meetsGuideline(androidTapTargetGuideline));
          await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(t, meetsGuideline(textContrastGuideline));
        }
      } finally {
        await finish(t);
      }
    });
  }

  testWidgets('Android panel layout keeps the section when language changes', (
    t,
  ) async {
    try {
      final l = await start(t, panels: true);
      expect(by('settings-group-0'), findsOneWidget);
      await capture(t, 'panel_index');
      await tap(t, find.text(l.appearance));
      await tap(t, find.text(l.languageEnglish));
      expect(await db.settingsDao.get('ui.language'), 'english');
      final en = await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(en.appearance), findsOneWidget);
      expect(by('theme-selector'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(by('settings-group-0'), findsOneWidget);
      expect(find.text(en.settingsSystemTitle), findsOneWidget);
    } finally {
      await finish(t);
    }
  });

  testWidgets('Android returns to the previous settings row at 200%', (
    t,
  ) async {
    try {
      final l = await start(t, large: true);
      final advanced = find.text(l.advancedSettings);
      await t.scrollUntilVisible(
        advanced,
        150,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await t.pumpAndSettle();
      final original = t.getCenter(advanced);
      await capture(t, 'large_more');
      expect(t.getSize(advanced).height, lessThan(50));
      await tap(t, advanced);
      await capture(t, 'large_detail');
      expect(t.getSize(advanced).height, lessThan(50));
      expect(
        t.getSize(find.text(l.routingSettings)).height,
        lessThan(50),
        reason: 'A single-word network heading needs the entire row at 200%',
      );
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(t.getCenter(advanced).dy, closeTo(original.dy, 1));
      expect(advanced.hitTestable(), findsOneWidget);
    } finally {
      await finish(t);
    }
  });

  testWidgets(
    'Android keeps the language control visible at double text size',
    (t) async {
      try {
        final l = await start(t, large: true);
        await tap(t, find.text(l.appearance));
        final english = find.text(l.languageEnglish);
        await Scrollable.ensureVisible(t.element(english), alignment: .5);
        await t.pumpAndSettle();
        expect(english.hitTestable(), findsOneWidget);
        await tap(t, english);
        expect(await db.settingsDao.get('ui.language'), 'english');
        expect(english.hitTestable(), findsOneWidget);
        await capture(t, 'large_language');
        final en = await AppLocalizations.delegate.load(const Locale('en'));
        final title = find.text(en.reduceTransparency);
        expect(t.getSize(title).height, lessThan(90));
        final control = by('reduce-transparency');
        expect(
          t.getSemantics(control),
          isSemantics(hasTapAction: true, isToggled: false),
        );
        await tap(t, title);
        expect(await db.settingsDao.get('ui.reduceTransparency'), 'on');
        expect(
          t.getSemantics(control),
          isSemantics(hasTapAction: true, isToggled: true),
        );
        await tap(
          t,
          find.descendant(of: control, matching: find.byType(Switch)),
        );
        expect(await db.settingsDao.get('ui.reduceTransparency'), 'off');
        await Scrollable.ensureVisible(t.element(control), alignment: .1);
        await t.pumpAndSettle();
        await capture(t, 'large_switches');
      } finally {
        await finish(t);
      }
    },
  );

  testWidgets('Android search keeps focus, query and keyboard navigation', (
    t,
  ) async {
    try {
      final l = await start(t);
      final before = await db.settingsDao.all();
      await tap(t, by('settings-query'));
      t.view.viewInsets = const FakeViewPadding(bottom: 286);
      await t.pumpAndSettle();
      final field = by('settings-search');
      final editable = find.descendant(
        of: field,
        matching: find.byType(EditableText),
      );
      for (final query in ['D', 'DN', 'DNS']) {
        t.testTextInput.enterText(query);
        await t.pumpAndSettle();
        expect(t.widget<EditableText>(editable).focusNode.hasFocus, isTrue);
      }
      expect(t.getBottomLeft(field).dy, lessThan(844 - 286));
      expect(find.text([l.directDns, l.vpnDns].join(' · ')), findsOneWidget);
      await capture(t, 'dark_search');
      t.view.resetViewInsets();
      await tap(t, find.text(l.dnsSettings));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(t.widget<TextField>(field).controller!.text, 'DNS');
      await t.enterText(field, 'unknown.invalid');
      await t.pumpAndSettle();
      expect(find.text(l.settingNone), findsOneWidget);
      await tap(
        t,
        find.descendant(of: field, matching: find.byIcon(Icons.close_rounded)),
      );
      expect(t.widget<TextField>(field).controller!.text, isEmpty);
      expect(find.text(l.appearance), findsOneWidget);
      for (final query in [l.themeAccent, l.largerText, l.styleIconMint]) {
        await t.enterText(field, query);
        await t.pumpAndSettle();
        expect(find.text(l.appearance), findsOneWidget, reason: query);
      }
      expect(await db.settingsDao.all(), before);
    } finally {
      await finish(t);
    }
  });

  testWidgets('Android appearance explains and applies color, font and icon', (
    t,
  ) async {
    try {
      final l = await start(t);
      double helpEdge(String title) => t
          .getCenter(
            find.byWidgetPredicate(
              (w) => w is OptionHelpButton && w.title == title,
            ),
          )
          .dx;
      await tap(t, find.text(l.appearance));
      final edge = helpEdge(l.settingsTheme);
      for (final option in [
        l.settingsLanguage,
        l.styleAmoled,
        l.styleDynamic,
        l.styleIcon,
        l.scalePercent(100),
        l.stylePower,
        l.qualityLabel,
      ]) {
        expect(helpEdge(option), closeTo(edge, 1), reason: option);
      }
      Future<void> explain(String title, String body) async {
        final before = await db.settingsDao.all();
        await tap(
          t,
          find.byWidgetPredicate(
            (w) => w is OptionHelpButton && w.title == title,
          ),
        );
        expect(
          find.descendant(
            of: by('option-help-surface'),
            matching: find.text(body),
          ),
          findsOneWidget,
        );
        await tap(t, by('option-help-close'));
        expect(await db.settingsDao.all(), before);
      }

      await explain(l.settingsTheme, l.appearanceBrightnessHelp);
      Focus.of(t.element(find.text(l.themeLight))).requestFocus();
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(await db.settingsDao.get('ui.theme'), 'light');
      await tap(t, find.text(l.themeDayCycle));
      expect(find.text(l.dayStartAt), findsOneWidget);
      expect(find.text(l.nightStartAt), findsOneWidget);
      expect(helpEdge(l.dayStartAt), closeTo(edge, 1));
      await capture(t, 'dark_schedule');
      await tap(t, find.text(l.themeDark));
      await explain(l.themeStudio, l.appearanceStudioHelp);
      await tap(t, by('open-studio'));
      await tap(t, by('theme-tab-1'));
      await explain(l.themeAccent, l.appearanceAccentHelp);
      await tap(t, by('studio-color-accent'));
      await t.enterText(by('studio-color-hex'), '#22cCff');
      await t.pumpAndSettle();
      await tap(t, by('studio-color-apply'));
      expect(
        t
            .widget<PowerEffect>(find.byType(PowerEffect).first)
            .preview!['accent'],
        '22CCFF',
      );
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await tap(t, find.text(l.studioDiscard));
      expect(await db.settingsDao.get('ui.studio'), isNull);
      await tap(t, by('open-studio'));
      await tap(t, by('theme-tab-1'));
      await tap(
        t,
        find.byWidgetPredicate(
          (w) => w is Icon && w.semanticLabel == l.themeBlue,
        ),
      );
      await tap(t, find.text(l.saveAction));
      final scope = ProviderScope.containerOf(
        t.element(by('open-studio')),
        listen: false,
      );
      final saved = colorCode(studioColors[1]);
      expect(
        studioValues(await db.settingsDao.get(studioKey))['accent'],
        saved,
      );
      expect(scope.read(studioProvider)['accent'], saved);
      await explain(l.styleDynamic, l.tipWallpaper);
      await tap(t, find.text(l.styleDynamic));
      expect(await db.settingsDao.get('ui.dynamicAccent'), 'on');
      expect(
        scope.read(studioProvider)['accent'],
        colorCode(Color(int.parse(engine.device['accent']!))),
      );
      expect(
        studioValues(await db.settingsDao.get(studioKey))['accent'],
        saved,
      );
      await explain(l.styleIcon, l.styleIconNote);
      await tap(t, find.widgetWithText(ChoiceChip, l.styleIconMint));
      expect(
        requests.where((m) => m.method == 'setIcon').map((m) => m.arguments),
        [2],
      );
      expect(
        t
            .widget<ChoiceChip>(
              find.widgetWithText(ChoiceChip, l.styleIconMint),
            )
            .selected,
        isTrue,
      );
      await capture(t, 'dark_icon');
      await explain(l.scalePercent(100), l.appearanceSizeHelp);
      await tap(
        t,
        find.descendant(
          of: find.byType(FontScale),
          matching: find.byIcon(Icons.add_rounded),
        ),
      );
      expect(await db.settingsDao.get('ui.font'), '105');
      expect(
        MediaQuery.textScalerOf(t.element(find.byType(FontScale))).scale(16),
        closeTo(16.8, .001),
      );
      await capture(t, 'dark_font');
      await explain(l.resetAppearance, l.resetAppearanceConfirm);
      await tap(t, by('reset-appearance'));
      expect(by('confirm-reset-appearance'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(await db.settingsDao.get('ui.font'), '105');
      await capture(t, 'dark_effects');
      await tap(t, find.byType(BackButton));
      await tap(t, find.text(l.connectionSettings));
      expect(helpEdge(l.connectionMode), closeTo(helpEdge(l.autoConnect), 1));
      await capture(t, 'dark_connection');
    } finally {
      await finish(t);
    }
  });
}
