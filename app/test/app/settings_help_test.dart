import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/android_help_answers.dart';
import 'package:pvpnass/features/settings/settings_help.dart';
import 'package:pvpnass/features/settings/settings_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

class _Desktop implements VpnEngine {
  @override
  VpnSession get current => const VpnSession(VpnPhase.disconnected);
  @override
  Stream<VpnSession> get changes => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      fail('Unexpected service call');
}

class _Phone extends _Desktop implements AndroidVpnEngine {
  @override
  Map<String, String> get device => const {'sdk': '35'};
}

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
  final visits = <String>[];
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('ui.motion', 'off');
    visits.clear();
  });
  tearDown(() => db.close());

  Finder by(String id) => find.byKey(Key(id));
  Future<void> tap(WidgetTester t, Finder item) async {
    await t.ensureVisible(item);
    await t.pumpAndSettle();
    await t.tap(item);
    await t.pumpAndSettle();
  }

  Future<void> search(WidgetTester t, String words) async {
    final query = by('help-search');
    if (query.evaluate().isEmpty && by('help-return').evaluate().isNotEmpty) {
      await tap(t, by('help-return'));
    }
    await t.ensureVisible(query);
    await t.pumpAndSettle();
    await t.enterText(query, words);
    await t.pumpAndSettle();
  }

  Future<AppLocalizations> start(
    WidgetTester t, {
    required bool android,
    required bool light,
    String lang = 'ru',
    Size size = const Size(390, 844),
    double scale = 1,
    bool realSettings = false,
  }) async {
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(t.view.reset);
    final style = {...auraStyle, if (light) 'card': 'matte'};
    int? page;
    final settings = android
        ? StatefulBuilder(
            builder: (context, update) => SettingsView(
              page: page,
              onPage: (p) => update(() => page = p),
              onBack: () => update(() => page = null),
            ),
          )
        : const SettingsView();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          initialPreferencesProvider.overrideWithValue(const AppPreferences()),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          studioProvider.overrideWithValue(style),
          vpnEngineProvider.overrideWithValue(android ? _Phone() : _Desktop()),
        ],
        child: MaterialApp(
          locale: Locale(lang),
          theme: light ? AppTheme.light(style) : AppTheme.dark(style),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: realSettings
                ? settings
                : SingleChildScrollView(
                    child: SettingsHelpTile(
                      openSection: (context, title) {
                        expect(context.mounted, isTrue);
                        expect(ModalRoute.of(context)!.isCurrent, isTrue);
                        visits.add(title);
                      },
                    ),
                  ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final l = AppLocalizations.of(t.element(find.byType(Scaffold).first));
    if (realSettings) {
      if (android) await tap(t, by('settings-query'));
      await t.enterText(by('settings-search'), 'FAQ');
      await t.pumpAndSettle();
      await tap(t, find.text(l.aboutApp));
    }
    await tap(t, by('settings-help'));
    return l;
  }

  Future<void> stop(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
  }

  for (final (android, lang, size, scale) in [
    (true, 'ru', const Size(320, 568), 2.0),
    (true, 'en', const Size(390, 844), 1.0),
    (false, 'en', const Size(1024, 728), 1.0),
  ]) {
    final locale = android ? '$lang on Android' : lang;
    testWidgets('SettingsView search opens FAQ and real sections in $locale', (
      t,
    ) async {
      final messenger = t.binding.defaultBinaryMessenger;
      for (final channel in [
        AndroidVpnEngine.channel,
        const MethodChannel('pvpnass/preferences'),
      ]) {
        messenger.setMockMethodCallHandler(channel, (call) async {
          return switch (call.method) {
            'icon' => 0,
            'autoMtu' => 1392,
            'coreStats' => {'memoryMiB': 35},
            _ => null,
          };
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      }
      try {
        final l = await start(
          t,
          android: android,
          light: !android,
          lang: lang,
          size: size,
          scale: scale,
          realSettings: true,
        );
        for (final (id, query, target) in [
          ('switch', l.helpSwitchQuestion, l.connectionSettings),
          ('dns', l.helpDnsQuestion, l.dnsSettings),
          ('priority', l.helpPriorityQuestion, l.routingSettings),
          ('tests', l.helpTestsQuestion, l.pingSettings),
          ('identity', l.helpIdentityQuestion, l.updateSettings),
          ('fallback', l.helpFallbackQuestion, l.updateSettings),
          ('filter', l.helpFilterQuestion, l.appearance),
          ('seasons', l.helpSeasonsQuestion, l.appearance),
          ('backup', l.helpBackupQuestion, l.advancedSettings),
          if (android) ('tile', l.helpTileQuestion, l.settingsSystemTitle),
          ('release', l.helpReleaseQuestion, l.appUpdates),
          ('stats', l.helpStatsQuestion, l.aboutApp),
        ]) {
          await search(t, query);
          await tap(t, by('help-question-$id'));
          expect(by('help-answer-$id'), findsOneWidget);
          if (android && id == 'switch') {
            expect(find.text(l.helpSwitchAnswer), findsNothing);
            expect(find.text(l.androidSwitchFaq), findsOneWidget);
          }
          await tap(t, by('help-open-$id'));
          expect(find.byType(SettingsView), findsOneWidget);
          expect(by('help-search'), findsNothing);
          if (target == l.aboutApp) {
            expect(by('settings-help'), findsOneWidget);
            break;
          }
          final view = t.widget<SettingsView>(find.byType(SettingsView));
          if (android) {
            // На Android при смене языка заголовок берётся по номеру
            // раздела. Проверяем и маршрут, и видимый заголовок.
            final sections = [
              l.connectionSettings,
              l.pingSettings,
              l.routingSettings,
              l.dnsSettings,
              l.updateSettings,
              l.appearance,
              l.settingsSystemTitle,
              l.advancedSettings,
              l.appUpdates,
              l.aboutApp,
            ];
            expect(view.page, sections.indexOf(target), reason: id);
            expect(find.text(target).hitTestable(), findsWidgets, reason: id);
          } else {
            expect(view.initialSection, target, reason: id);
            expect(find.text(target), findsWidgets, reason: id);
          }
          if (id == 'seasons') expect(find.text(l.decorTitle), findsWidgets);
          await tap(t, find.byType(BackButton));
          await tap(t, by('settings-help'));
        }
      } finally {
        await stop(t);
      }
    });
  }

  testWidgets('Windows FAQ searches answer text, closes and routes back once', (
    t,
  ) async {
    final l = await start(
      t,
      android: false,
      light: true,
      lang: 'en',
      size: const Size(1000, 740),
    );
    try {
      expect(find.text(l.helpDesktopModesQuestion), findsOneWidget);
      expect(find.text(l.helpPhoneModesQuestion), findsNothing);
      await search(t, 'TaSkEr');
      expect(find.text(l.helpNoResults), findsOneWidget);
      await tap(t, by('help-clear'));
      expect(by('help-question-start'), findsOneWidget);
      await search(t, ' ICMP   proxy ');
      expect(find.text(l.helpCount(1)), findsOneWidget);
      await tap(t, by('help-question-ping'));
      expect(find.text(l.helpPingAnswer), findsOneWidget);
      await tap(t, by('help-question-ping'));
      expect(find.text(l.helpPingAnswer), findsNothing);
      await search(t, 'TUN service');
      await tap(t, by('help-question-tun'));
      await tap(t, by('help-open-tun'));
      expect(visits, [l.connectionSettings]);
      expect(by('settings-help'), findsOneWidget);
    } finally {
      await stop(t);
    }
  });

  test('local answers tolerate inflection but do not guess from one word', () {
    for (final (text, answer) in [
      ('Как мне включить ВПН?', 'start'),
      ('Поменять страну можно?', 'switch'),
      ('После блокировки экрана связь обрывается', 'screen'),
      ('VPN работает, а в браузере ничего не грузится', 'noReply'),
      ('Как отключить автоматический пинг?', 'autoTest'),
      ('Где посмотреть исходный JSON?', 'json'),
      ('Как перенести подписку на новый телефон?', 'backup'),
      ('How do I route only certain apps through the VPN?', 'apps'),
      ('How do I switch country?', 'switch'),
      ('Why is the internet not working?', 'noReply'),
      ('Where do I change my DNS server?', 'dns'),
      ('How to add a quick settings tile?', 'tile'),
      ('Where can I export the logs?', 'logs'),
      ('How can I restore a missing folder?', 'folders'),
      ('Can I check for app updates?', 'release'),
    ]) {
      expect(AndroidHelpAnswers.find(text), {answer}, reason: text);
    }
    for (final text in [
      'VPN',
      'zzz',
      'Какой прогноз на завтра?',
      'renew https://example.invalid/s',
      'login=alice',
      'a' * 301,
    ]) {
      expect(AndroidHelpAnswers.find(text), isEmpty, reason: text);
    }
    expect(AndroidHelpAnswers.find('How to switch a server and change DNS?'), {
      'dns',
      'switch',
    });
  });

  for (final lang in ['ru', 'en']) {
    testWidgets(
      'Android answers locally and opens settings only on tap $lang',
      (t) async {
        final ru = lang == 'ru';
        final l = await start(
          t,
          android: true,
          light: !ru,
          lang: lang,
          size: const Size(320, 568),
          scale: 1.5,
        );
        try {
          final before = await db.settingsDao.all();
          await search(
            t,
            ru ? 'Как поменять страну?' : 'How do I switch country?',
          );
          await t.testTextInput.receiveAction(TextInputAction.search);
          await t.pumpAndSettle();
          expect(find.text(l.androidHelpAnswer), findsOneWidget);
          expect(find.text(l.androidSwitchFaq), findsOneWidget);
          expect(find.text(l.helpSwitchAnswer), findsNothing);
          expect(visits, isEmpty);
          await search(
            t,
            ru
                ? 'Как сменить сервер и изменить DNS?'
                : 'How to switch a server and change DNS?',
          );
          await tap(t, by('help-ask'));
          expect(find.text(l.androidHelpClarify), findsOneWidget);
          expect(find.text(l.androidSwitchFaq), findsNothing);
          await tap(t, by('help-question-dns'));
          expect(find.text(l.helpDnsAnswer), findsOneWidget);
          expect(await db.settingsDao.all(), before);
          expect(visits, isEmpty);
          await tap(t, by('help-open-dns'));
          expect(visits, [l.dnsSettings]);
        } finally {
          await stop(t);
        }
      },
    );
  }

  testWidgets(
    'Android FAQ handles Cyrillic spellings and returns the System title',
    (t) async {
      final l = await start(t, android: true, light: false);
      try {
        expect(find.text(l.helpPhoneModesQuestion), findsOneWidget);
        expect(find.text(l.helpDesktopModesQuestion), findsNothing);
        await search(t, '  ИСКЛЮЧЕННЫЕ маршруты ');
        await tap(t, by('help-question-lan'));
        expect(find.text(l.helpLanAnswer), findsOneWidget);
        await search(t, 'Tasker');
        await tap(t, by('help-question-tasker'));
        await tap(t, by('help-open-tasker'));
        expect(visits, [l.settingsSystemTitle]);
      } finally {
        await stop(t);
      }
    },
  );

  testWidgets(
    'back to About preserves context and never opens a settings category',
    (t) async {
      final l = await start(t, android: false, light: false);
      try {
        await search(t, l.helpStatsQuestion);
        await tap(t, by('help-question-stats'));
        await tap(t, by('help-open-stats'));
        expect(visits, isEmpty);
        await tap(t, by('settings-help'));
        await tap(t, find.byType(BackButton));
        expect(visits, isEmpty);
      } finally {
        await stop(t);
      }
    },
  );

  testWidgets(
    'shortcuts dispatch localized sections after the FAQ has closed',
    (t) async {
      // Упрощённая графика отключает бесконечное движение сцены. При этом
      // сохраняются переходы экрана и анимация при раскрытии вопроса.
      await db.settingsDao.put('ui.glass', 'low');
      await db.settingsDao.put('ui.motion', 'on');
      final l = await start(t, android: true, light: true);
      try {
        for (final (id, query, target) in [
          ('switch', l.helpSwitchQuestion, l.connectionSettings),
          ('dns', l.helpDnsQuestion, l.dnsSettings),
          ('priority', l.helpPriorityQuestion, l.routingSettings),
          ('tests', l.helpTestsQuestion, l.pingSettings),
          ('identity', l.helpIdentityQuestion, l.updateSettings),
          ('seasons', l.helpSeasonsQuestion, l.appearance),
          ('memory', l.helpMemoryQuestion, l.advancedSettings),
          ('tile', l.helpTileQuestion, l.settingsSystemTitle),
        ]) {
          await search(t, query);
          await tap(t, by('help-question-$id'));
          expect(by('help-answer-$id'), findsOneWidget);
          await tap(t, by('help-open-$id'));
          expect(visits.last, target);
          if (target != l.settingsSystemTitle) {
            await tap(t, by('settings-help'));
          }
        }
        expect(visits.toSet(), hasLength(8));
        expect(visits, hasLength(8));
      } finally {
        await stop(t);
      }
    },
  );

  for (final (lang, light) in [('en', true), ('ru', false)]) {
    testWidgets('small FAQ, keyboard and large type, $lang, matte=$light', (
      t,
    ) async {
      final l = await start(
        t,
        android: true,
        light: light,
        lang: lang,
        size: const Size(320, 568),
        scale: 2,
      );
      try {
        await t.drag(find.byType(CustomScrollView), const Offset(0, -780));
        await t.pumpAndSettle();
        await tap(t, by('help-return'));
        expect(by('help-search').hitTestable(), findsOneWidget);
        t.view.viewInsets = const FakeViewPadding(bottom: 270);
        await t.pumpAndSettle();
        await search(t, 'zzzzzzz');
        expect(find.text(l.helpNoResults), findsOneWidget);
        await tap(t, by('help-clear'));
        t.view.resetViewInsets();
        await t.pumpAndSettle();
        expect(by('help-search').hitTestable(), findsOneWidget);
        await search(t, l.helpBackupQuestion);
        await tap(t, by('help-question-backup'));
        expect(find.text(l.helpBackupAnswer), findsOneWidget);
        await tap(t, by('help-open-backup'));
        expect(visits, [l.advancedSettings]);
        expect(t.takeException(), isNull);
      } finally {
        await stop(t);
      }
    });
  }
}
