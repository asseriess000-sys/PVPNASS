import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app.dart';
import 'package:pvpnass/app/subscription_refresh.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/core/logging/app_logger.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/settings_repository.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/windows/windows_vpn_engine.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/features/home/floating_navigation.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class _MeasureSpy extends WindowsVpnEngine {
  _MeasureSpy(super.db)
    : super(
        open: (_) async => fail('unexpected broker'),
        recover: () async => fail('unexpected recovery'),
      );
  final pending = <Completer<int?>>[];
  @override
  Future<int?> measure(ServerNodeRow row) {
    final result = Completer<int?>();
    pending.add(result);
    return result.future;
  }
}

class _RefreshSpy implements SubscriptionRepository {
  final calls = <Duration?>[];
  final recoveries = <bool>[];

  @override
  void cancelAutomatic() {}

  @override
  Future<List<int>> refreshDue({
    Duration? userInterval,
    bool Function()? canRefresh,
    bool recoverProfiles = false,
  }) async {
    recoveries.add(recoverProfiles);
    calls.add(userInterval);
    return [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('ui.motion', 'off');
  });
  tearDown(() => db.close());

  testWidgets(
    'aura moves without changing the route, reduced motion stops it',
    (tester) async {
      await db.settingsDao.put('ui.glass', 'balanced');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: const MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: GlowBackground(
              child: Center(
                child: Frost(child: SizedBox.square(dimension: 80)),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final background = find.byType(StudioBackground);
      expect(tester.widget<StudioBackground>(background).animated, isFalse);
      expect(find.byType(BackdropFilter), findsOneWidget);
      await db.settingsDao.put('ui.motion', 'on');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.widget<StudioBackground>(background).animated, isTrue);
      final layer = tester.renderObject<RenderRepaintBoundary>(
        find
            .descendant(of: background, matching: find.byType(RepaintBoundary))
            .first,
      );
      int paints() =>
          layer.debugAsymmetricPaintCount + layer.debugSymmetricPaintCount;
      final before = paints();
      await tester.pump(const Duration(milliseconds: 50));
      expect(paints(), greaterThan(before));
      expect(tester.binding.transientCallbackCount, 0);
      await db.settingsDao.put('ui.glass', 'low');
      await tester.pumpAndSettle();
      expect(tester.widget<StudioBackground>(background).animated, isFalse);
      expect(find.byType(BackdropFilter), findsNothing);
      final stopped = paints();
      await tester.pump(const Duration(milliseconds: 100));
      expect(paints(), stopped);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets('scheduled refresh follows interval, pause and disposal', (
    tester,
  ) async {
    final spy = _RefreshSpy();
    final scope = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        appLoggerProvider.overrideWithValue(AppLogger.memory(MemoryOutput())),
        subscriptionRepositoryProvider.overrideWithValue(spy),
        subscriptionClockProvider.overrideWithValue(tester.binding.clock.now),
      ],
    );
    await db.settingsDao.put('subs.interval', '6');
    final id = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(
        name: 'Local',
        urlSecretKey: 'fixture',
        lastUpdatedAt: Value(tester.binding.clock.now()),
      ),
    );
    final listener = scope.listen(subscriptionRefreshProvider, (_, _) {});
    await tester.pump();
    expect(spy.calls, [const Duration(hours: 6)]);
    final engine = scope.read(vpnEngineProvider)..connect(1);
    await tester.pump(const Duration(minutes: 5));
    expect(spy.calls, hasLength(1));
    engine.disconnect();
    await db.settingsDao.put('subs.interval', 'off');
    await tester.pump(const Duration(minutes: 5));
    expect(spy.calls, hasLength(1));
    await db.subscriptionsDao.patch(
      id,
      SubscriptionsCompanion(
        lastUpdatedAt: Value(
          tester.binding.clock.now().subtract(
            const Duration(hours: 11, minutes: 58),
          ),
        ),
      ),
    );
    await db.settingsDao.put('subs.interval', 'auto');
    await tester.pump();
    await tester.pump(const Duration(minutes: 1));
    expect(spy.calls, hasLength(1));
    await tester.pump(const Duration(minutes: 1));
    expect(spy.calls, [const Duration(hours: 6), null]);
    expect(spy.recoveries, [true, false]);
    listener.close();
    scope.dispose();
    await tester.pump(const Duration(minutes: 5));
    expect(spy.calls, hasLength(2));
  });

  Future<void> seed() async {
    await db.serverNodesDao.insert(
      ServerNodesCompanion.insert(
        name: 'Test server',
        stableKey: 'existing',
        address: 'test.invalid',
        port: 1080,
        protocol: 'socks',
        rawSource: 'socks://test.invalid:1080',
      ),
    );
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    AppPreferences prefs = const AppPreferences(),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appLoggerProvider.overrideWithValue(AppLogger.memory(MemoryOutput())),
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          initialPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> unmountApp(WidgetTester tester) async {
    // Drift закрывает запросы отписавшегося экрана таймером следующего такта.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  }

  testWidgets('a private subscription draft survives a desktop resize', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1060, 740);
    addTearDown(tester.view.reset);
    try {
      await pumpApp(tester);
      final field = find.byKey(const Key('welcome-link'));
      const sample = 'https://provider.invalid/example';
      await tester.enterText(field, sample);
      await tester.pumpAndSettle();
      for (final width in [390.0, 950.0]) {
        tester.view.physicalSize = Size(width, 660);
        await tester.pumpAndSettle();
        final input = tester.widget<TextField>(field);
        expect(input.obscureText, isTrue);
        expect(input.controller!.text, sample);
        expect(find.byIcon(Icons.settings_outlined), findsNothing);
        expect(tester.takeException(), isNull);
      }
      expect(await db.select(db.serverNodes).get(), isEmpty);
    } finally {
      await unmountApp(tester);
    }
  });

  for (final width in [320, 390, 680, 850, 900, 1200]) {
    testWidgets(
      'welcome at $width hides tools, menus and navigation until import',
      (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = Size(width.toDouble(), width == 320 ? 480 : 780);
        addTearDown(tester.view.reset);
        if (width == 320) {
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        }
        await db.settingsDao.put('ui.glass', 'balanced');
        await pumpApp(tester);
        for (final icon in [
          Icons.menu_rounded,
          Icons.settings_outlined,
          Icons.tune,
          Icons.home_outlined,
          Icons.folder_open_outlined,
          Icons.system_update_alt_rounded,
        ]) {
          expect(find.byIcon(icon), findsNothing);
        }
        expect(find.byType(Drawer, skipOffstage: false), findsNothing);
        expect(find.byIcon(Icons.qr_code_scanner_rounded), findsOneWidget);
        expect(find.text('Continue'), findsNothing);
        await tester.tap(find.byIcon(Icons.language_rounded));
        await tester.pumpAndSettle();
        expect(find.byType(BackdropFilter), findsNWidgets(2));
        for (final style in [
          '{"card":"minimal"}',
          '{"card":"classic"}',
          '{"card":"outline"}',
          '{"blur":"off"}',
          '{"transparency":"0"}',
        ]) {
          await db.settingsDao.put('ui.studio', style);
          await tester.pumpAndSettle();
          expect(find.byType(BackdropFilter), findsNothing, reason: style);
        }
        await db.settingsDao.put('ui.studio', '{"card":"liquid"}');
        await tester.pumpAndSettle();
        expect(find.byType(BackdropFilter), findsNWidgets(2));
        await db.settingsDao.put('ui.glass', 'low');
        await tester.pumpAndSettle();
        expect(find.byType(BackdropFilter), findsNothing);
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        await unmountApp(tester);
      },
    );
  }

  testWidgets('the time chooser uses the current surface, including matte', (
    tester,
  ) async {
    await seed();
    await db.settingsDao.put('ui.glass', 'balanced');
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      final item = find.text(label);
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    await tap('Day and night');
    await tap('Light from');
    final filter = find.descendant(
      of: find.byType(SurfaceDialog),
      matching: find.byType(BackdropFilter),
    );
    expect(filter, findsOneWidget);
    await db.settingsDao.put('ui.studio', '{"card":"minimal"}');
    await tester.pumpAndSettle();
    expect(filter, findsNothing);
    await tap('Save');
    expect(find.byType(SurfaceDialog), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('stop cancels queued checks, with only two already in flight', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1100, 720);
    addTearDown(tester.view.reset);
    for (var i = 0; i < 6; i++) {
      await db.serverNodesDao.insert(
        ServerNodesCompanion.insert(
          name: 'Test $i',
          stableKey: 'n$i',
          address: 'test.invalid',
          port: 1080,
          protocol: 'socks',
          rawSource: 'socks://test.invalid:1080',
        ),
      );
    }
    final engine = _MeasureSpy(db);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          vpnEngineProvider.overrideWithValue(engine),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.speed));
    await tester.pump();
    expect(engine.pending, hasLength(2));
    await tester.tap(find.byIcon(Icons.stop_circle_outlined));
    for (final task in engine.pending) {
      task.complete(42);
    }
    await tester.pumpAndSettle();
    expect(engine.pending, hasLength(2));
    expect(find.byIcon(Icons.speed), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('settings search surfaces version info without private data', (
    tester,
  ) async {
    await seed();
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'XRAY');
    await tester.pumpAndSettle();
    expect(find.text('Server latency'), findsNothing);
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.text('asseriess000@gmail.com'), findsOneWidget);
    expect(find.text('StatsService · gRPC'), findsOneWidget);
    expect(find.text('Windows helper protocol'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'nonexistent');
    await tester.pumpAndSettle();
    expect(find.text('About'), findsNothing);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Advanced'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Server latency');
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(ExpansionTile, 'Server latency'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('invalid edits stay visible and defaults can be restored', (
    tester,
  ) async {
    await seed();
    try {
      await pumpApp(tester);
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'SOCKS');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      final list = find
          .ancestor(of: find.text('0'), matching: find.byType(ListView))
          .first;
      final bottom = tester
          .widget<ListView>(list)
          .padding!
          .resolve(TextDirection.ltr)
          .bottom;
      final navigation = find.byType(FloatingNavigation);
      expect(bottom, greaterThan(tester.getSize(navigation).height));
      await Scrollable.ensureVisible(
        tester.element(find.text('0')),
        alignment: .5,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.text('0')).dy,
        lessThan(tester.getTopLeft(navigation).dy),
      );
      await tester.tap(find.text('0'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '70000');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsOneWidget);
      expect(await db.settingsDao.get('vpn.port'), isNull);
      await tester.tap(find.text('Use default'));
      await tester.pumpAndSettle();
      expect(find.text('70000'), findsNothing);
      await tester.enterText(find.byType(TextFormField), '1080');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(await db.settingsDao.get('vpn.port'), '1080');
    } finally {
      await unmountApp(tester);
    }
  });

  testWidgets('ping defaults to Keepalive, changes persist', (tester) async {
    await seed();
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Advanced'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Server latency'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Server latency'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Keepalive'))
          .selected,
      isTrue,
    );
    for (final (label, key, expected) in [
      ('HEAD', 'ping.method', 'HEAD'),
      ('Apple', 'ping.service', 'apple'),
      ('Double', 'ping.mode', 'double'),
      ('Default', 'ping.mode', 'fresh'),
      ('5', 'ping.samples', '5'),
      ('20 s', 'ping.timeout', '20'),
    ]) {
      await Scrollable.ensureVisible(
        tester.element(find.text(label)),
        alignment: .5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(await db.settingsDao.get(key), expected);
    }
    await unmountApp(tester);
  });

  testWidgets('routing and automatic updates can be controlled independently', (
    tester,
  ) async {
    await seed();
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    for (final (section, setting, key) in [
      ('Routing', 'Use rules from JSON', 'vpn.useProfileRules'),
      ('Subscription updates', 'Manual only', 'subs.interval'),
    ]) {
      final search = find.byKey(const Key('settings-search'));
      await tester.scrollUntilVisible(
        search,
        -250,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.enterText(search, setting.toLowerCase());
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(section),
        150,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(section));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(setting));
      await tester.pumpAndSettle();
      await tester.tap(find.text(setting));
      await tester.pumpAndSettle();
      expect(await db.settingsDao.get(key), 'off');
    }
    await unmountApp(tester);
  });

  testWidgets('язык системы английский → интерфейс на английском', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await pumpApp(tester);
    expect(find.text('Add a subscription'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('язык системы русский → интерфейс на русском', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('ru', 'RU')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await pumpApp(tester);
    expect(find.text('Добавить подписку'), findsOneWidget);
    expect(find.text('Прокси клиент'), findsNothing);
    expect(
      find.text('Вставьте ссылку от провайдера или используйте QR-код.'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('переключение RU ↔ EN меняет текст и сохраняется в базе', (
    tester,
  ) async {
    await pumpApp(
      tester,
      prefs: const AppPreferences(language: LanguagePreference.russian),
    );
    expect(find.text('Добавить подписку'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.language_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Add a subscription'), findsOneWidget);
    expect(find.text('Добавить подписку'), findsNothing);
    expect(await db.settingsDao.get(SettingsRepository.languageKey), 'english');

    await tester.tap(find.byIcon(Icons.language_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Русский'));
    await tester.pumpAndSettle();
    expect(find.text('Добавить подписку'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('тёмная тема по умолчанию, переключается на светлую', (
    tester,
  ) async {
    await seed();
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    BuildContext ctx() => tester.element(find.text('Appearance'));
    expect(Theme.of(ctx()).brightness, Brightness.dark);
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Light'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(Theme.of(ctx()).brightness, Brightness.light);
    expect(await db.settingsDao.get(SettingsRepository.themeKey), 'light');
    await unmountApp(tester);
  });

  testWidgets('a late clipboard result cannot replace a typed phone link', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final messenger = tester.binding.defaultBinaryMessenger;
    final pending = Completer<Map<String, String>>();
    var requests = 0;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method != 'Clipboard.getData') return null;
      requests++;
      return await pending.future;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    try {
      await pumpApp(tester);
      expect(requests, 0);
      await tester.tap(find.text('Paste'));
      await tester.pump();
      expect(requests, 1);
      final link = find.byKey(const Key('welcome-link'));
      const sample = 'https://chosen.invalid/test';
      await tester.enterText(link, sample);
      tester.view.viewInsets = const FakeViewPadding(bottom: 345);
      await tester.pump();
      pending.complete({'text': 'https://ignored.invalid/test'});
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(link).controller!.text, sample);
      expect(tester.widget<TextField>(link).obscureText, isTrue);
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('chosen.invalid'), findsOneWidget);
      expect(find.textContaining('ignored.invalid'), findsNothing);
      expect(await db.subscriptionsDao.all(), isEmpty);
      expect(tester.takeException(), isNull);
    } finally {
      if (!pending.isCompleted) pending.complete({'text': ''});
      await unmountApp(tester);
    }
  });

  testWidgets(
    'welcome reads only on paste, previews and saves only on confirmation',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final messenger = tester.binding.defaultBinaryMessenger;
      var requests = 0;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') {
          requests++;
          return {'text': 'https://panel.invalid/secret-path'};
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await pumpApp(tester);
      expect(requests, 0);
      final link = find.byKey(const Key('welcome-link'));
      expect(tester.widget<TextField>(link).obscureText, isTrue);
      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();
      expect(requests, 1);
      expect(await db.serverNodesDao.bySubscription(null), isEmpty);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Subscriptions to download: 1'), findsOneWidget);
      expect(find.text('panel.invalid'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SurfaceAlert),
          matching: find.textContaining('secret-path'),
        ),
        findsNothing,
      );
      expect(find.text('Open file'), findsNothing);
      expect(find.text('Import servers'), findsNothing);
      expect(await db.subscriptionsDao.all(), isEmpty);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(link, findsOneWidget);
      await unmountApp(tester);
    },
  );

  testWidgets('offline import, selection and simulated connection', (
    tester,
  ) async {
    await seed();
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_link_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try a sample'));
    await tester.pumpAndSettle();
    expect(find.text('Servers found: 1'), findsOneWidget);
    expect(await db.serverNodesDao.bySubscription(null), hasLength(1));
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Demo server'),
      150,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await Scrollable.ensureVisible(
      tester.element(find.text('Demo server')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demo server'));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.byType(PowerEffect)),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<PowerEffect>(find.byType(PowerEffect)).label,
      'Connect',
    );
    await tester.tap(find.byType(PowerEffect));
    await tester.pump();
    await tester.pump();
    expect(find.text('Connecting…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Connected'), findsOneWidget);
    expect(
      tester.widget<PowerEffect>(find.byType(PowerEffect)).label,
      'Disconnect',
    );
    await tester.tap(find.byType(PowerEffect));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Disconnected'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets(
    'narrow window and double text size keep import and settings usable',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(380, 640);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(
        tester,
        prefs: const AppPreferences(language: LanguagePreference.russian),
      );
      expect(find.text('Импорт серверов'), findsNothing);
      expect(find.byIcon(Icons.settings_outlined), findsNothing);
      await tester.enterText(
        find.byKey(const Key('welcome-link')),
        'https://panel.invalid/s',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Продолжить'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Продолжить'));
      await tester.pumpAndSettle();
      expect(find.text('panel.invalid'), findsOneWidget);
      Navigator.of(tester.element(find.text('panel.invalid'))).pop();
      await tester.pumpAndSettle();
      await seed();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-query')));
      await tester.pumpAndSettle();
      for (final keyword in [
        'почта',
        'анимации',
        'серверы DNS',
        'тайм',
        'SOCKS',
      ]) {
        await tester.enterText(find.byType(TextField), keyword);
        await tester.pumpAndSettle();
        if (find.byType(ExpansionTile).evaluate().length == 1) {
          await tester.tap(find.byType(ExpansionTile));
          await tester.pumpAndSettle();
        }
      }
      await unmountApp(tester);
    },
  );

  testWidgets('studio changes only after Save and menu opens DNS', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await seed();
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    final studio = find.byKey(const Key('open-studio'));
    await tester.ensureVisible(studio);
    await tester.pumpAndSettle();
    await tester.tap(studio);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('preset-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('preset-1')));
    await tester.pumpAndSettle();
    expect(await db.settingsDao.get('ui.studio'), isNull);
    for (final i in [1, 2, 3, 4, 5, 0]) {
      final chip = find.byKey(ValueKey('theme-tab-$i'));
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
    }
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(await db.settingsDao.get('ui.studio'), contains('orbit'));
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.dns_outlined));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('IPv4 only'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('IPv4 only'));
    await tester.pumpAndSettle();
    expect(await db.settingsDao.get('dns.query'), 'useIpv4');
    await unmountApp(tester);
  });

  testWidgets('persist glass quality and reduced motion', (tester) async {
    await seed();
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Appearance'),
      160,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('Low')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Low'));
    await tester.pumpAndSettle();
    expect(await db.settingsDao.get('ui.glass'), 'low');
    await db.settingsDao.put('ui.motion', 'on');
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('Animations')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Animations'));
    await tester.pumpAndSettle();
    expect(await db.settingsDao.get('ui.motion'), 'off');
    await unmountApp(tester);
  });

  test('выбор языка по языку системы', () {
    const supported = [Locale('en'), Locale('ru')];
    expect(
      resolveLocale(const Locale('ru', 'RU'), supported),
      const Locale('ru'),
    );
    expect(resolveLocale(const Locale('uk'), supported), const Locale('ru'));
    expect(resolveLocale(const Locale('de'), supported), const Locale('en'));
    expect(resolveLocale(null, supported), const Locale('en'));
  });
}
