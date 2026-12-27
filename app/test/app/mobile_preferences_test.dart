import 'dart:async';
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
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/latency_indicator.dart';
import 'package:pvpnass/features/home/node_details.dart';
import 'package:pvpnass/features/home/server_tile.dart';
import 'package:pvpnass/features/home/studio_carousel.dart';
import 'package:pvpnass/features/home/studio_catalog.dart';
import 'package:pvpnass/features/home/theme_studio.dart';
import 'package:pvpnass/features/settings/app_commands.dart';
import 'package:pvpnass/features/settings/proxy_credentials.dart';
import 'package:pvpnass/features/settings/settings_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/ambient_clock.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';

import '../data/xray/config_builder_golden_test.dart' as fixtures;
import '../support/android_ui_fakes.dart';

class _InlineSwitchEngine extends RecordingAndroidVpnEngine {
  final updates = StreamController<VpnSession>.broadcast();
  final switched = <int>[];

  @override
  Stream<VpnSession> get changes => updates.stream;
  @override
  Future<VpnError?> validateSwitch(int nodeId) async => null;
  @override
  Future<VpnError?> switchWhileConnected(
    int id,
    int epoch, {
    required bool restore,
    Future<bool> Function()? stillSelected,
  }) async {
    if (stillSelected == null || !await stillSelected()) {
      return VpnError.selectionChanged;
    }
    switched.add(id);
    current = VpnSession(VpnPhase.connected, nodeId: id);
    updates.add(current);
    return null;
  }
}

void main() {
  late AppDatabase db;
  late InMemorySecureStore secrets;
  late RecordingAndroidVpnEngine engine;
  late int first;
  late int sub;
  late List<MethodCall> requests;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    secrets = InMemorySecureStore();
    engine = RecordingAndroidVpnEngine();
    requests = [];
    await db.settingsDao.put('ui.motion', 'off');
    sub = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(
        name: 'Sample',
        urlSecretKey: 'fixture-sub',
      ),
    );
    for (var i = 1; i <= 27; i++) {
      final host = 'row$i.example.invalid';
      final id = await db.serverNodesDao.insert(
        ServerNodesCompanion.insert(
          subscriptionId: Value(sub),
          stableKey: host,
          name: 'Amsterdam $i',
          protocol: 'socks',
          address: host,
          port: 1080,
          rawSource: 'socks://$host:1080',
          lastDelayMs: Value(8 + i * 12),
        ),
      );
      if (i == 1) {
        first = id;
        await db.settingsDao.put(
          SubscriptionRepository.selectedNodeKey,
          '$first',
        );
      }
    }
  });
  tearDown(() => db.close());

  void mobileTest(String name, WidgetTesterCallback test) {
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

  Future<void> start(
    WidgetTester t, {
    Size size = const Size(390, 844),
    bool large = false,
    Widget? home,
    int checkResult = 42,
    ThemePreference theme = ThemePreference.dark,
    LanguagePreference language = LanguagePreference.russian,
    SubscriptionRepository? subscriptions,
  }) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(t.view.reset);
    if (large) {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    }
    const prefs = MethodChannel('pvpnass/preferences');
    final messenger = t.binding.defaultBinaryMessenger;
    for (final channel in [
      AndroidVpnEngine.channel,
      prefs,
      const MethodChannel('pvpnass/private-display'),
    ]) {
      messenger.setMockMethodCallHandler(channel, (call) async {
        requests.add(call);
        return switch (call.method) {
          'icon' => 0,
          'setIcon' => call.arguments,
          'refreshed' => true,
          'autoMtu' => 1392,
          'coreStats' => {'memoryMiB': 35},
          'checkActive' => checkResult,
          'protect' => true,
          'vpnSettings' => true,
          'openBackground' => 'app',
          _ => null,
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    }
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          if (subscriptions != null)
            subscriptionRepositoryProvider.overrideWithValue(subscriptions),
          vpnEngineProvider.overrideWithValue(engine),
          secureStoreProvider.overrideWithValue(secrets),
          initialPreferencesProvider.overrideWithValue(
            AppPreferences(language: language, theme: theme),
          ),
        ],
        child: home == null
            ? const PvpnassApp()
            : MaterialApp(
                theme: theme == ThemePreference.dark
                    ? AppTheme.dark()
                    : AppTheme.light(),
                locale: Locale(language.languageCode ?? 'ru'),
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(body: GlowBackground(child: home)),
              ),
      ),
    );
    await t.pumpAndSettle();
  }

  const oldBerry = {
    'accent': 'CF123F',
    'background': 'waves',
    'power': 'classic',
    'layout': 'panels',
  };
  const berry = {
    'accent': 'CF123F',
    'background': 'waves',
    'black': 'on',
    'layout': 'aura',
    'power': 'aura',
  };

  mobileTest('Android Berry uses the same home as Aura after upgrade', (
    t,
  ) async {
    final old = jsonEncode(oldBerry);
    await db.settingsDao.put(studioKey, old);
    await start(t);
    final power = find.byKey(const Key('power-surface'));
    final picker = find.byKey(const Key('server-picker'));
    final context = t.element(find.byType(PowerEffect));
    final scope = ProviderScope.containerOf(context, listen: false);
    final l = AppLocalizations.of(context);
    final preset = StudioCatalog(l).presets['preset-0']!;
    expect(preset.$1, l.themeRed);
    expect(preset.$2, berry);
    expect(scope.read(studioProvider), berry);
    expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
    expect(power, findsOneWidget);
    expect(picker, findsOneWidget);
    final layout = (t.getRect(power), t.getRect(picker));
    expect(await db.settingsDao.get(studioKey), old);
    await db.settingsDao.put(studioKey, jsonEncode(auraStyle));
    await t.pumpAndSettle();
    expect((t.getRect(power), t.getRect(picker)), layout);
    await db.settingsDao.put(studioKey, jsonEncode(preset.$2));
    await t.pumpAndSettle();
    expect((t.getRect(power), t.getRect(picker)), layout);
    for (final custom in [
      {...oldBerry, 'card': 'matte'},
      {...oldBerry, 'background': 'orbit'},
      {...berry, 'layout': 'panels'},
    ]) {
      await db.settingsDao.put(studioKey, jsonEncode(custom));
      await t.pumpAndSettle();
      expect(scope.read(studioProvider), custom);
      expect(scope.read(auraProvider), isFalse);
    }
    expect(engine.opens, isEmpty);
    expect(engine.stops, 0);
  });

  mobileTest('Android Berry preserves day and night, including a custom half', (
    t,
  ) async {
    final cycle = jsonEncode({
      'day': jsonEncode({...oldBerry, 'scheme': 'day'}),
      'night': jsonEncode({...oldBerry, 'scheme': 'night', 'card': 'matte'}),
    });
    await db.settingsDao.put('ui.themeCycle', cycle);
    await start(t, theme: ThemePreference.light);
    final scope = ProviderScope.containerOf(
      t.element(find.byType(PowerEffect)),
      listen: false,
    );
    expect(scope.read(studioProvider), {...berry, 'scheme': 'day'});
    await scope
        .read(appPreferencesProvider.notifier)
        .setTheme(ThemePreference.dark);
    await t.pumpAndSettle();
    expect(scope.read(studioProvider), {
      ...oldBerry,
      'scheme': 'night',
      'card': 'matte',
    });
    expect(await db.settingsDao.get('ui.themeCycle'), cycle);
  });

  Future<void> tapStudio(WidgetTester t, Finder item) async {
    if (item.evaluate().isEmpty) {
      await t.scrollUntilVisible(
        item,
        120,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
        maxScrolls: 60,
      );
    }
    await t.ensureVisible(item);
    await t.pumpAndSettle();
    await t.tap(item);
    await t.pumpAndSettle();
  }

  for (final language in [
    LanguagePreference.russian,
    LanguagePreference.english,
  ]) {
    for (final paired in [false, true]) {
      mobileTest(
        'Android Berry rebuilt manually stays custom / ${language.name} paired=$paired',
        (t) async {
          if (paired) {
            await db.settingsDao.put(
              'ui.themeCycle',
              jsonEncode({
                'day': jsonEncode({...auraStyle, 'scheme': 'day'}),
                'night': jsonEncode({...auraStyle, 'scheme': 'night'}),
              }),
            );
          }
          await start(t, language: language);
          final context = t.element(find.byType(PowerEffect));
          final scope = ProviderScope.containerOf(context, listen: false);
          final l = AppLocalizations.of(context);
          Navigator.of(context).push<void>(
            MaterialPageRoute<void>(builder: (_) => const ThemeStudio()),
          );
          await t.pumpAndSettle();
          await tapStudio(t, find.byKey(const Key('preset-3')));
          await tapStudio(t, find.byKey(const Key('theme-tab-1')));
          await tapStudio(
            t,
            find
                .byWidgetPredicate(
                  (w) => w is Icon && w.semanticLabel == l.themeRed,
                )
                .first,
          );
          await tapStudio(t, find.byKey(const Key('theme-tab-4')));
          await tapStudio(t, find.text(l.flatLayout));
          final draft = t
              .widget<PowerEffect>(find.byType(PowerEffect).first)
              .preview!;
          for (final entry in oldBerry.entries) {
            expect(draft, containsPair(entry.key, entry.value));
          }
          await tapStudio(t, find.text(l.saveAction).first);
          final saved = scope.read(studioProvider);
          for (final entry in oldBerry.entries) {
            expect(saved, containsPair(entry.key, entry.value));
          }
          expect(studioValues(await db.settingsDao.get(studioKey)), saved);
          if (paired) {
            final pair = studioValues(
              await db.settingsDao.get('ui.themeCycle'),
            );
            expect(studioValues(pair['night']), saved);
            expect(studioValues(pair['day']), {...auraStyle, 'scheme': 'day'});
          }
          expect(scope.read(auraProvider), isFalse);
          expect(engine.opens, isEmpty);
          expect(engine.stops, 0);
        },
      );
    }
    mobileTest('Android Berry distinguishes manual panels / ${language.name}', (
      t,
    ) async {
      await db.settingsDao.put(studioKey, jsonEncode(berry));
      await start(t, language: language);
      final context = t.element(find.byType(PowerEffect));
      final scope = ProviderScope.containerOf(context, listen: false);
      final l = AppLocalizations.of(context);
      final navigator = Navigator.of(context);
      Future<void> open() async {
        navigator.push<void>(
          MaterialPageRoute<void>(builder: (_) => const ThemeStudio()),
        );
        await t.pumpAndSettle();
      }

      Future<void> tap(Finder item) => tapStudio(t, item);

      String title() =>
          t.widget<StudioCarousel>(find.byType(StudioCarousel)).name;
      await open();
      expect(title(), l.themeRed);
      await tap(find.byKey(const Key('theme-tab-4')));
      await tap(find.text(l.flatLayout));
      await tap(find.text(l.saveAction).first);
      expect(scope.read(studioProvider), {...berry, 'layout': 'panels'});
      await open();
      expect(title(), l.appearanceThemeDraft);
      await tap(find.byKey(const Key('preset-0')));
      expect(title(), l.themeRed);
      await tap(find.text(l.saveAction).first);
      expect(studioValues(await db.settingsDao.get(studioKey)), berry);
      expect(scope.read(auraProvider), isTrue);
      expect(engine.opens, isEmpty);
      expect(engine.stops, 0);
    });
  }

  mobileTest('Android motion continues without touch until backgrounded', (
    t,
  ) async {
    await db.settingsDao.put('ui.motion', 'on');
    await db.settingsDao.put('ui.glass', 'balanced');
    await db.settingsDao.put(studioKey, jsonEncode(berry));
    await start(t);
    final scene = find.byType(StudioBackground).first;
    bool playing() => DecorationActivity.activeOf(t.element(scene));
    final paint = find.descendant(
      of: scene,
      matching: find.byType(CustomPaint),
    );
    CustomPainter waves() => t
        .widgetList<CustomPaint>(paint)
        .map((item) => item.painter)
        .whereType<CustomPainter>()
        .first;
    var ticks = 0;
    void countFrame() => ticks++;
    final contour = waves()..addListener(countFrame);
    try {
      await t.pump(const Duration(seconds: 6));
      await t.pump();
      expect(playing(), isTrue);
      final start = ticks;
      await t.pump(const Duration(seconds: 30));
      await t.pump();
      expect(ticks, greaterThan(start));
      expect(playing(), isTrue);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump();
      final paused = ticks;
      await t.pump(const Duration(seconds: 12));
      expect(ticks, paused);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      await t.pump(const Duration(seconds: 8));
      await t.pump(const Duration(milliseconds: 150));
      expect(playing(), isTrue);
      expect(ticks, greaterThan(paused));
      await db.settingsDao.put('ui.motion', 'off');
      await t.pumpAndSettle();
      expect(playing(), isFalse);
      final stopped = ticks;
      await t.pump(const Duration(seconds: 7));
      expect(ticks, stopped);
      expect(engine.opens, isEmpty);
    } finally {
      contour.removeListener(countFrame);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }
  });

  for (final (language, theme) in [
    (LanguagePreference.russian, ThemePreference.dark),
    (LanguagePreference.english, ThemePreference.light),
  ]) {
    mobileTest(
      'Android home keeps the JSON session in every preset / ${language.name}',
      (t) async {
        final item = SubscriptionParser.parse(
          jsonEncode([fixtures.xrayJson('Atlas')]),
        ).nodes.single;
        final id = await db.serverNodesDao.insert(
          NodeRows.toRow(item, subscriptionId: sub),
        );
        final routing = AndroidProfile.build(item.node, {})['routing'];
        expect(jsonEncode(routing), contains('geosite:private'));
        engine.current = VpnSession(VpnPhase.connected, nodeId: id);
        await start(t, language: language, theme: theme);
        final l = AppLocalizations.of(t.element(find.byType(PowerEffect)));
        expect(l.localeName, language.languageCode);
        final scope = ProviderScope.containerOf(
          t.element(find.byType(PowerEffect)),
          listen: false,
        );
        final presets = StudioCatalog(l).presets;
        for (final (label, style) in presets.values) {
          await db.settingsDao.put(studioKey, jsonEncode(style));
          await t.pumpAndSettle();
          expect(scope.read(studioProvider), style, reason: label);
          expect(
            find.textContaining(l.routeProfile),
            findsNothing,
            reason: label,
          );
          expect(
            find.textContaining(l.androidMode),
            findsNothing,
            reason: label,
          );
          expect(find.text(l.statusOn), findsWidgets, reason: label);
          expect(find.text('Atlas'), findsWidgets, reason: label);
          expect(
            find.byKey(const Key('server-picker')),
            findsWidgets,
            reason: label,
          );
          expect(find.byType(PowerEffect), findsOneWidget, reason: label);
          expect(t.takeException(), isNull, reason: label);
        }
        expect(presets.length, greaterThanOrEqualTo(77));
        expect(await db.settingsDao.get('vpn.useProfileRules'), isNull);
        final row = (await db.serverNodesDao.byId(id))!;
        expect(row.rawSource, item.node.rawSource);
        final config = AndroidProfile.build(
          NodeRows.toNode(row)!,
          await db.settingsDao.all(),
        );
        expect(config['routing'], routing);
        expect(engine.opens, isEmpty);
        expect(engine.measured, isEmpty);
        expect(engine.stops, 0);
      },
    );
  }

  for (final mode in ['vpn', AndroidProxy.combined, 'proxy']) {
    mobileTest('Android switch guidance matches the current mode / $mode', (
      t,
    ) async {
      final l = await AppLocalizations.delegate.load(const Locale('ru'));
      await db.settingsDao.put(AndroidProxy.modeKey, mode);
      await start(t, home: SettingsView(initialSection: l.connectionSettings));
      expect(find.text(l.swapHint), findsNothing);
      expect(
        find.text(l.linuxSwitchHint),
        mode == 'proxy' ? findsNothing : findsOneWidget,
      );
      expect(
        find.text(l.proxySwap),
        mode == 'vpn' ? findsNothing : findsOneWidget,
      );
      final tips = find
          .byType(OptionHelpButton)
          .evaluate()
          .map((e) => (e.widget as OptionHelpButton).message);
      expect(tips, isNot(contains(l.tipConfirmSwitch)));
      if (mode != 'proxy') {
        expect(tips, contains(l.linuxConfirmSwitch));
        expect(tips, contains(l.linuxRestoreSwitch));
      }
      expect(engine.opens, isEmpty);
      expect(engine.stops, 0);
    });
  }
  mobileTest(
    'phone action and picker stay put while the engine changes state',
    (t) async {
      final events = StreamController<VpnSession>.broadcast();
      addTearDown(events.close);
      engine.events = events.stream;
      await start(t);
      final button = find.byKey(const Key('power-action'));
      final picker = find.byKey(const Key('server-picker'));
      final powerY = t.getCenter(button).dy;
      final pickerY = t.getCenter(picker).dy;
      for (final phase in [
        VpnPhase.connecting,
        VpnPhase.connected,
        VpnPhase.disconnecting,
        VpnPhase.disconnected,
      ]) {
        engine.current = VpnSession(phase, nodeId: first);
        events.add(engine.current);
        await t.pumpAndSettle();
        expect(t.getCenter(button).dy, closeTo(powerY, 1), reason: phase.name);
        expect(t.getCenter(picker).dy, closeTo(pickerY, 1), reason: phase.name);
        expect(
          find.text('Подключено'),
          phase == VpnPhase.connected ? findsOneWidget : findsNothing,
        );
      }
      expect(engine.opens, isEmpty);
      expect(engine.measured, isEmpty);
    },
  );

  mobileTest('Android search locates geodata and session switches', (t) async {
    final l = await AppLocalizations.delegate.load(const Locale('ru'));
    await start(t, home: const SettingsView());
    final input = find.byKey(const Key('settings-search'));
    if (input.evaluate().isEmpty) {
      await t.tap(find.byKey(const Key('settings-query')));
      await t.pumpAndSettle();
    }
    final before = await db.settingsDao.all();
    for (final query in [
      l.backgroundWifiTitle,
      l.reserveTitle,
      l.reserveWifi,
      l.reserveRecovery,
    ]) {
      await t.enterText(input, query);
      await t.pumpAndSettle();
      expect(find.text(l.settingsSystemTitle), findsOneWidget, reason: query);
    }
    for (final query in [l.geoSchedule, l.geoAgent, l.geoOnlineTitle]) {
      await t.enterText(input, query);
      await t.pumpAndSettle();
      expect(find.text(l.advancedSettings), findsOneWidget, reason: query);
    }
    await t.tap(find.text(l.advancedSettings));
    await t.pumpAndSettle();
    expect(find.text(l.geoDataTitle), findsOneWidget);
    expect(await db.settingsDao.all(), before);
    expect(engine.opens, isEmpty);
    expect(engine.measured, isEmpty);
  });
  mobileTest('phone system section names background work before opening it', (
    t,
  ) async {
    final l = await AppLocalizations.delegate.load(const Locale('ru'));
    await start(t, home: const SettingsView());
    expect(find.textContaining(l.backgroundWorkTitle), findsOneWidget);
    await t.tap(find.text(l.settingsSystemTitle));
    await t.pumpAndSettle();
    expect(find.text(l.backgroundWorkTitle), findsOneWidget);
    expect(engine.opens, isEmpty);
  });

  mobileTest(
    'two sources without a quota or expiry open their own details and keep failed refresh instructions visible',
    (t) async {
      final l = await AppLocalizations.delegate.load(const Locale('ru'));
      final other = await db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(
          name: 'Atlas',
          urlSecretKey: 'fixture-atlas',
        ),
      );
      final berlin = await db.serverNodesDao.insert(
        ServerNodesCompanion.insert(
          subscriptionId: Value(other),
          stableKey: 'berlin',
          name: 'Berlin',
          protocol: 'socks',
          address: 'berlin.invalid',
          port: 1080,
          rawSource: 'socks://berlin.invalid:1080',
        ),
      );
      final repo = RejectedRefreshRepository();
      for (final (source, id, name) in [
        (other, berlin, 'Atlas'),
        (sub, first, 'Sample'),
      ]) {
        engine.current = VpnSession(VpnPhase.connected, nodeId: id);
        await start(t, subscriptions: repo);
        final title = find.text(l.sourceName(name));
        expect(title, findsOneWidget);
        await t.tap(title);
        await t.pumpAndSettle();
        final details = find.byKey(const Key('subscription-details'));
        expect(details, findsOneWidget);
        expect(
          find.descendant(of: details, matching: find.textContaining(name)),
          findsWidgets,
        );
        expect(find.text(l.chooseSub), findsNothing);
        expect(repo.attempts, isEmpty);
        final refresh = find.byKey(const Key('subscription-refresh'));
        await t.ensureVisible(refresh);
        await t.pumpAndSettle();
        await t.tap(refresh);
        await t.pumpAndSettle();
        expect(repo.attempts, [source]);
        for (final line in [
          l.failSubUnknownFormatTitle,
          l.failSubUnknownFormatAction,
        ]) {
          expect(
            find.descendant(of: details, matching: find.text(line)),
            findsOneWidget,
          );
        }
        await t.tap(find.byKey(const Key('close-subscription')));
        await t.pumpAndSettle();
        expect(engine.current.nodeId, id);
        expect((await db.serverNodesDao.byId(id))!.subscriptionId, source);
        expect(t.takeException(), isNull);
        repo.attempts.clear();
        await t.pumpWidget(const SizedBox.shrink());
        await t.pumpAndSettle();
      }
      expect(engine.opens, isEmpty);
      expect(engine.measured, isEmpty);
      expect(engine.stops, 0);
    },
  );
  mobileTest('refresh failure separates the cause from the next action', (
    t,
  ) async {
    final l = await AppLocalizations.delegate.load(const Locale('ru'));
    final repo = RejectedRefreshRepository();
    await start(t, subscriptions: repo);
    await t.tap(find.byKey(const Key('server-picker')));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.refresh_rounded));
    await t.pumpAndSettle();
    final cause = find.text(l.failSubUnknownFormatTitle);
    final action = find.text(l.failSubUnknownFormatAction);
    expect(cause, findsOneWidget);
    expect(action, findsOneWidget);
    expect(t.getRect(cause).bottom, lessThan(t.getRect(action).top));
    expect(t.getRect(action).bottom, lessThan(844));
    expect(repo.attempts, [sub]);
    expect(engine.opens, isEmpty);
    expect(engine.measured, isEmpty);
  });
  for (final language in [
    LanguagePreference.russian,
    LanguagePreference.english,
  ]) {
    mobileTest(
      'every visible phone setting opens its own help without a write / ${language.name}',
      (t) async {
        final l = await AppLocalizations.delegate.load(
          Locale(language.languageCode!),
        );
        final large = language == LanguagePreference.english;
        var checks = 0;
        final lengthy = <String>[];
        for (final section in [
          l.connectionSettings,
          l.appearance,
          l.settingsSystemTitle,
          l.pingSettings,
          l.routingSettings,
          l.dnsSettings,
          l.updateSettings,
          l.appUpdates,
          l.advancedSettings,
        ]) {
          await start(
            t,
            home: SettingsView(initialSection: section),
            language: language,
            large: large,
            size: large ? const Size(320, 568) : const Size(390, 844),
            theme: large ? ThemePreference.light : ThemePreference.dark,
          );
          final before = await db.settingsDao.all();
          final controls = find.byType(OptionHelpButton);
          final count = controls.evaluate().length;
          expect(count, isPositive, reason: section);
          final switches = find.byType(Switch);
          for (var index = 0; index < switches.evaluate().length; index++) {
            final container = find.ancestor(
              of: switches.at(index),
              matching: find.byType(OptionHelp),
            );
            expect(
              container,
              findsOneWidget,
              reason: '$section / switch $index',
            );
            expect(
              find.descendant(of: container, matching: controls),
              findsOneWidget,
              reason: '$section / switch $index',
            );
          }
          for (var index = 0; index < count; index++) {
            final button = controls.at(index);
            await t.ensureVisible(button);
            await t.pumpAndSettle();
            final option = t.widget<OptionHelpButton>(button);
            final reason = '$section / ${option.title}';
            expect(option.message.trim(), isNotEmpty, reason: reason);
            expect(option.message, isNot(option.title), reason: reason);
            final sentences = RegExp(r'[.!?](?=\s|$)')
                .allMatches(option.message);
            if (sentences.length > 2) lengthy.add(reason);
            await t.tap(button);
            await t.pumpAndSettle();
            final surface = find.byKey(const Key('option-help-surface'));
            expect(
              find.descendant(of: surface, matching: find.text(option.message)),
              findsOneWidget,
              reason: reason,
            );
            await t.tap(find.byKey(const Key('option-help-close')));
            await t.pumpAndSettle();
            expect(surface, findsNothing, reason: reason);
            expect(t.takeException(), isNull, reason: reason);
            checks++;
          }
          expect(await db.settingsDao.all(), before, reason: section);
          await t.pumpWidget(const SizedBox.shrink());
          await t.pumpAndSettle();
        }
        expect(checks, greaterThanOrEqualTo(98));
        debugPrint(
          'Android ${language.name} • $checks help buttons across nine sections',
        );
        expect(lengthy, isEmpty, reason: 'One or two sentences per option');
        expect(engine.opens, isEmpty);
        expect(engine.measured, isEmpty);
        expect(engine.stops, 0);
      },
    );
  }
  mobileTest(
    'independent option help never changes behavior, saved values survive reopening',
    (t) async {
      final l = await AppLocalizations.delegate.load(const Locale('ru'));
      final page = SettingsView(initialSection: l.connectionSettings);
      await start(t, home: page, large: true, size: const Size(320, 568));
      for (final title in [
        l.connectionMode,
        l.autoConnect,
        l.startChoice,
        l.swapAsk,
      ]) {
        final help = find.byWidgetPredicate(
          (w) => w is OptionHelpButton && w.title == title,
        );
        expect(help, findsOneWidget, reason: title);
        await t.ensureVisible(help);
        await t.pumpAndSettle();
        expect(find.bySemanticsLabel(l.optionHelpTitle(title)), findsOneWidget);
        await t.tap(help);
        await t.pumpAndSettle();
        final surface = find.byKey(const Key('option-help-surface'));
        expect(
          find.descendant(of: surface, matching: find.text(title)),
          findsOneWidget,
        );
        await t.tap(find.byKey(const Key('option-help-close')));
        await t.pumpAndSettle();
        expect(engine.opens, isEmpty);
      }
      expect(await db.settingsDao.get('vpn.autoConnect'), isNull);
      expect(await db.settingsDao.get('vpn.startChoice'), isNull);
      expect(await db.settingsDao.get('vpn.confirmSwitch'), isNull);
      expect(await db.settingsDao.get(AndroidProxy.modeKey), isNull);
      final option = find.text(l.autoConnect);
      await t.ensureVisible(option);
      await t.pumpAndSettle();
      await t.tap(option);
      await t.pumpAndSettle();
      expect(await db.settingsDao.get('vpn.autoConnect'), 'on');
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      await start(t, home: page);
      await t.ensureVisible(option);
      await t.pumpAndSettle();
      await t.tap(option);
      await t.pumpAndSettle();
      expect(await db.settingsDao.get('vpn.autoConnect'), 'off');
      expect(engine.opens, isEmpty);
      expect(t.takeException(), isNull);
    },
  );
  for (final panels in [false, true]) {
    mobileTest(
      'unconfirmed Android stop offers system recovery without opening another session, panels=$panels',
      (t) async {
        await db.settingsDao.put(
          studioKey,
          jsonEncode({...auraStyle, if (panels) 'layout': 'panels'}),
        );
        engine.current = VpnSession(
          VpnPhase.error,
          nodeId: first,
          error: VpnError.cleanupFailed,
        );
        await start(t);
        final power = find.byType(PowerEffect);
        final l = AppLocalizations.of(t.element(power));
        expect(find.text(l.androidCleanupFailed), findsOneWidget);
        expect(t.widget<PowerEffect>(power).label, l.connectionFix);
        final fix = find.byKey(const Key('connection-retry'));
        for (final item in [power, fix]) {
          await t.ensureVisible(item);
          await t.pumpAndSettle();
          await t.tap(item);
          await t.pumpAndSettle();
        }
        expect(
          requests.where(
            (call) =>
                call.method == 'openBackground' && call.arguments == 'app',
          ),
          hasLength(2),
        );
        expect(engine.opens, isEmpty);
        expect(engine.stops, 0);
        expect(t.takeException(), isNull);
      },
    );
    for (final size in [const Size(390, 844), const Size(1100, 770)]) {
      mobileTest(
        'home keeps the actual session without OS or routing badges, panels=$panels $size',
        (t) async {
          await db.settingsDao.put(
            studioKey,
            jsonEncode({...auraStyle, if (panels) 'layout': 'panels'}),
          );
          await db.settingsDao.put('vpn.useProfileRules', 'on');
          final rowId = await db.serverNodesDao.insert(
            ServerNodesCompanion.insert(
              subscriptionId: Value(sub),
              stableKey: 'with-json',
              name: 'JSON profile',
              protocol: 'socks',
              address: 'profile.invalid',
              port: 1080,
              rawSource: 'socks://profile.invalid:1080',
              providerJson: const Value('{"routing":{"rules":[]}}'),
            ),
          );
          engine.current = VpnSession(VpnPhase.connected, nodeId: rowId);
          await start(t, size: size);
          final l = AppLocalizations.of(t.element(find.byType(PowerEffect)));
          expect(find.textContaining(l.routeProfile), findsNothing);
          expect(find.textContaining(l.androidMode), findsNothing);
          expect(find.text(l.statusOn), findsWidgets);
          expect(find.byKey(const Key('server-picker')), findsWidgets);
          expect(find.text('JSON profile'), findsWidgets);
          expect(await db.settingsDao.get('vpn.useProfileRules'), 'on');
          expect(
            (await db.serverNodesDao.byId(rowId))!.providerJson,
            '{"routing":{"rules":[]}}',
          );
          expect(engine.opens, isEmpty);
          expect(engine.stops, 0);
          expect(engine.measured, isEmpty);
        },
      );
    }
    mobileTest(
      'profile repair only opens the server which failed, panels=$panels',
      (t) async {
        await db.settingsDao.put(
          studioKey,
          jsonEncode({...auraStyle, if (panels) 'layout': 'panels'}),
        );
        engine.current = VpnSession(
          VpnPhase.error,
          error: VpnError.unsupportedProfile,
          nodeId: first,
        );
        await start(t);
        final action = find.byKey(const Key('connection-retry'));
        final l = AppLocalizations.of(t.element(action));
        expect(find.text(l.tunProfileUnsupported), findsOneWidget);
        expect(find.text(l.connectionFix), findsOneWidget);
        await t.ensureVisible(action);
        await t.pumpAndSettle();
        await t.tap(action);
        await t.pumpAndSettle();
        final cancel = find.byKey(const Key('manual-cancel'));
        expect(cancel, findsOneWidget);
        await t.tap(cancel);
        await t.pumpAndSettle();
        expect(engine.opens, isEmpty);
        expect(
          (await db.serverNodesDao.byId(first))!.address,
          'row1.example.invalid',
        );

        // При выборе другого сервера служба ещё хранит ошибку прежнего.
        await db.settingsDao.put(
          SubscriptionRepository.selectedNodeKey,
          '${first + 1}',
        );
        await t.pumpAndSettle();
        expect(find.text(l.connectionFix), findsNothing);
        expect(find.text(l.tunProfileUnsupported), findsNothing);
        expect(find.text(l.androidPreviousUnsupported), findsOneWidget);
        expect(find.text(l.connectionRetry), findsOneWidget);
        await t.ensureVisible(action);
        await t.pumpAndSettle();
        await t.tap(action);
        await t.pumpAndSettle();
        expect(cancel, findsNothing);
        expect(engine.opens, [first + 1]);
        expect(t.takeException(), isNull);
      },
    );
    mobileTest(
      'failed session offers an explicit retry and waits for the engine, panels=$panels',
      (t) async {
        await db.settingsDao.put(
          studioKey,
          jsonEncode({...auraStyle, if (panels) 'layout': 'panels'}),
        );
        engine.current = VpnSession(
          VpnPhase.error,
          error: VpnError.connectionFailed,
          nodeId: first,
        );
        await start(t);
        final retry = find.byKey(const Key('connection-retry'));
        expect(retry, findsOneWidget);
        await t.ensureVisible(retry);
        await t.pumpAndSettle();
        await t.tap(retry);
        await t.pumpAndSettle();
        expect(engine.opens, [first]);
        expect(find.text('Подключено'), findsNothing);
      },
    );
  }
  mobileTest(
    'empty saved source offers subscription import without starting a session',
    (t) async {
      await db.serverNodesDao.replaceForSubscription(sub, const []);
      await start(t);
      final action = find.byKey(const Key('empty-add-subscription'));
      expect(
        find.widgetWithText(FilledButton, 'Добавить подписку'),
        findsOneWidget,
      );
      expect(find.byType(PowerEffect), findsNothing);
      await t.tap(action);
      await t.pumpAndSettle();
      expect(find.byType(TextField), findsWidgets);
      expect(engine.opens, isEmpty);
      expect(engine.measured, isEmpty);
      expect(t.takeException(), isNull);
    },
  );
  mobileTest('desktop keyboard search and Escape never start a connection', (
    t,
  ) async {
    await start(t, size: const Size(1100, 740));
    final field = find.byKey(const Key('server-search'));
    expect(t.widget<TextField>(field).focusNode!.hasFocus, isFalse);
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyF);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await t.pumpAndSettle();
    expect(t.widget<TextField>(field).focusNode!.hasFocus, isTrue);
    await t.enterText(field, 'Amsterdam 27');
    await t.pumpAndSettle();
    expect(find.text('Amsterdam 2'), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(t.widget<TextField>(field).focusNode!.hasFocus, isFalse);
    expect(t.widget<TextField>(field).controller!.text, isEmpty);
    expect(find.text('Amsterdam 2'), findsWidgets);
    expect(engine.opens, isEmpty);
    expect(engine.measured, isEmpty);
    expect(t.takeException(), isNull);
  });
  mobileTest(
    'recent Android server results explain live switching before choosing',
    (t) async {
      await db.serverNodesDao.saveDelay(first + 1, 21, DateTime.now());
      engine.current = VpnSession(VpnPhase.connected, nodeId: first);
      await start(t);
      await t.tap(find.byKey(const Key('server-picker')));
      await t.pumpAndSettle();
      final fast = find.descendant(
        of: find.byType(ServerTabs),
        matching: find.byKey(const ValueKey(2)),
      );
      await t.ensureVisible(fast.last);
      await t.pumpAndSettle();
      await t.tap(fast.last);
      await t.pumpAndSettle();
      final best = find.byKey(const Key('pick-best'));
      final l = AppLocalizations.of(t.element(best));
      expect(find.text(l.pickRecentHint), findsNothing);
      expect(
        find.descendant(
          of: best,
          matching: find.textContaining(l.linuxSwitchHint),
        ),
        findsOneWidget,
      );
      expect(engine.opens, isEmpty);
      expect(engine.stops, 0);
      expect(engine.measured, isEmpty);
    },
  );
  mobileTest(
    'profile summary restores the same visible row without selecting a new one',
    (t) async {
      await start(t);
      await t.tap(find.byKey(const Key('server-picker')));
      await t.pumpAndSettle();
      final list = find.byKey(const PageStorageKey('server-list'));
      await t.drag(list, const Offset(0, -710));
      await t.pumpAndSettle();
      final row = (await db.serverNodesDao.bySubscription(sub))
          .firstWhere((s) => s.name == 'Amsterdam 14');
      final detail = find.byKey(ValueKey('profile-details-${row.id}'));
      await t.ensureVisible(detail);
      await t.pumpAndSettle();
      final position = t.getCenter(detail);
      await t.tap(detail);
      await t.pumpAndSettle();
      final panel = find.byKey(const Key('profile-overview'));
      expect(
        find.descendant(of: panel, matching: find.text(row.name)),
        findsOneWidget,
      );
      expect(find.textContaining(row.rawSource), findsNothing);
      await t.tap(find.byKey(const Key('close-profile-overview')));
      await t.pumpAndSettle();
      expect(t.getCenter(detail), position);
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        '$first',
      );
      expect(engine.opens, isEmpty);
      expect(engine.measured, isEmpty);
      expect(t.takeException(), isNull);
    },
  );
  mobileTest(
    'search restores the prior server list position after filtering and resizing',
    (t) async {
      await start(t);
      await t.tap(find.byKey(const Key('server-picker')));
      await t.pumpAndSettle();
      final list = find.byKey(const PageStorageKey('server-list'));
      final field = find.byKey(const Key('server-search'));
      final search = find.byKey(const Key('focus-server-search'));
      final scroll = find
          .descendant(of: list, matching: find.byType(Scrollable))
          .first;
      double offset() => t.state<ScrollableState>(scroll).position.pixels;
      await t.drag(list, const Offset(0, -430));
      await t.pumpAndSettle();
      final startOffset = offset();
      expect(startOffset, greaterThan(250));
      await t.tap(search);
      await t.pumpAndSettle();
      expect(t.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      t.view.viewInsets = const FakeViewPadding(bottom: 360);
      await t.pumpAndSettle();
      expect(t.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      await t.enterText(field, 'Amsterdam 26');
      await t.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Amsterdam 26'), findsOneWidget);
      expect(
        find
            .byWidgetPredicate((w) => w is Text && w.data == 'Amsterdam 26')
            .hitTestable(),
        findsOneWidget,
      );
      await t.tap(find.byKey(const Key('clear-server-search')));
      await t.pumpAndSettle();
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      expect(offset(), closeTo(startOffset, .5));
      expect(engine.opens, isEmpty);
      expect(engine.measured, isEmpty);
      expect(t.takeException(), isNull);
    },
  );
  for (final inline in [false, true]) {
    mobileTest(
      'Quick shelf uses the saved order and opens a focused search, inline=$inline',
      (t) async {
        await db.settingsDao.put(
          studioKey,
          jsonEncode({
            ...auraStyle,
            'shortcuts': 'on',
            'folders': 'on',
            'quickItems': 'themes,search,filter',
          }),
        );
        if (inline) await db.settingsDao.put('ui.inlineServers', 'on');
        await start(t);
        final themes = find.byKey(const Key('home-action-themes'));
        final search = find.byKey(const Key('home-action-search'));
        final filter = find.byKey(const Key('home-action-filter'));
        expect(t.getCenter(themes).dx, lessThan(t.getCenter(search).dx));
        expect(t.getCenter(search).dx, lessThan(t.getCenter(filter).dx));
        expect(find.byKey(const Key('home-action-ping')), findsNothing);
        expect(
          find.byKey(const Key('home-quick-folders')),
          inline ? findsNothing : findsOneWidget,
        );
        await t.ensureVisible(themes);
        await t.pumpAndSettle();
        await t.tap(themes);
        await t.pumpAndSettle();
        expect(find.byType(ThemeStudio), findsOneWidget);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        await t.ensureVisible(search);
        await t.pumpAndSettle();
        await t.tap(search);
        await t.pumpAndSettle();
        final field = find.byKey(const Key('server-search'));
        expect(field, findsOneWidget);
        expect(t.widget<TextField>(field).focusNode!.hasFocus, isTrue);
        await t.enterText(field, 'Amsterdam 19');
        await t.pumpAndSettle();
        expect(find.text('Amsterdam 19'), findsWidgets);
        expect(engine.opens, isEmpty);
        expect(engine.measured, isEmpty);
      },
    );
  }
  mobileTest('Opening a custom folder shows only its members, no live pings', (
    t,
  ) async {
    await db.settingsDao.put(
      studioKey,
      jsonEncode({...auraStyle, 'folders': 'on'}),
    );
    await db.settingsDao.put(
      'ui.serverFolders',
      jsonEncode({
        'Nord': [first + 3],
      }),
    );
    await start(t);
    final menu = find.byKey(const Key('folder-menu'));
    await t.ensureVisible(menu);
    await t.pumpAndSettle();
    await t.tap(menu);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(CheckedPopupMenuItem<int>, 'Nord'));
    await t.pumpAndSettle();
    final list = find.byKey(const PageStorageKey('server-list'));
    expect(list, findsOneWidget);
    expect(
      find.descendant(of: list, matching: find.text('Amsterdam 4')),
      findsWidgets,
    );
    expect(
      find.descendant(of: list, matching: find.text('Amsterdam 2')),
      findsNothing,
    );
    expect(engine.opens, isEmpty);
    expect(engine.measured, isEmpty);
  });
  mobileTest(
    'inline Android shows eight full rows and choosing a flag selects directly',
    (t) async {
      await db.settingsDao.put('ui.inlineServers', 'on');
      await start(t);
      final list = find.byKey(const PageStorageKey('server-list'));
      final view = t.getRect(list);
      final whole = find.byType(ServerTile).evaluate().where((item) {
        final rect = t.getRect(find.byElementPredicate((e) => e == item));
        return rect.top >= view.top && rect.bottom <= view.bottom;
      });
      expect(whole.length, greaterThanOrEqualTo(8));
      final row = find.widgetWithText(ServerTile, 'Amsterdam 6');
      await t.tapAt(t.getTopLeft(row) + Offset(24, t.getSize(row).height / 2));
      await t.pumpAndSettle();
      expect(t.widget<ServerTile>(row).selected, isTrue);
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        '${first + 5}',
      );
      expect(find.byKey(const Key('inline-current')), findsOneWidget);
      expect(find.byKey(const Key('back-home')), findsNothing);
      expect(engine.opens, isEmpty);
      expect(engine.measured, isEmpty);
    },
  );
  mobileTest(
    'inline Android folds sources independently and search reveals collapsed matches',
    (t) async {
      final other = await db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(
          name: 'Second',
          urlSecretKey: 'fixture-2',
        ),
      );
      final otherId = await db.serverNodesDao.insert(
        ServerNodesCompanion.insert(
          subscriptionId: Value(other),
          stableKey: 'second-server',
          name: 'Berlin',
          protocol: 'socks',
          address: 'berlin.invalid',
          port: 1080,
          rawSource: 'socks://berlin.invalid:1080',
        ),
      );
      await db.settingsDao.put('ui.inlineServers', 'on');
      await start(t);
      final head = find.byKey(ValueKey('inline-source-$sub'));
      await t.tap(head);
      await t.pumpAndSettle();
      expect(find.widgetWithText(ServerTile, 'Amsterdam 1'), findsNothing);
      expect(find.widgetWithText(ServerTile, 'Berlin'), findsOneWidget);
      await t.tap(find.text('Berlin'));
      await t.pumpAndSettle();
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        '$otherId',
      );
      await t.tap(find.byKey(const Key('inline-search')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('server-search')), 'Amsterdam 23');
      await t.pumpAndSettle();
      expect(find.widgetWithText(ServerTile, 'Amsterdam 23'), findsOneWidget);
      await t.tap(find.byKey(const Key('clear-server-search')));
      await t.pumpAndSettle();
      expect(find.widgetWithText(ServerTile, 'Amsterdam 1'), findsNothing);
      await t.tap(head);
      await t.pumpAndSettle();
      expect(find.widgetWithText(ServerTile, 'Amsterdam 1'), findsOneWidget);
      expect(engine.measured, isEmpty);
      expect(engine.opens, isEmpty);
    },
  );
  mobileTest(
    'inline Android opens the JSON variant from search without losing the list',
    (t) async {
      await db.settingsDao.put('ui.inlineServers', 'on');
      final paired = await db.serverNodesDao.insert(
        ServerNodesCompanion.insert(
          subscriptionId: Value(sub),
          stableKey: 'auto-json',
          name: 'Amsterdam 3',
          protocol: 'socks',
          address: 'example.invalid',
          port: 1080,
          rawSource: '{"routing":{"balancers":[{"tag":"auto"}]}}',
        ),
      );
      await start(t);
      await t.tap(find.byKey(const Key('inline-search')));
      await t.pumpAndSettle();
      final search = find.byKey(const Key('server-search'));
      await t.enterText(search, 'JSON');
      await t.pumpAndSettle();
      final tile = find.byType(ServerTile);
      expect(tile, findsOneWidget);
      expect(t.widget<ServerTile>(tile).row.id, paired);
      await t.tap(tile);
      await t.pumpAndSettle();
      expect(t.widget<TextField>(search).focusNode!.hasFocus, isFalse);
      expect(find.byKey(ValueKey('inline-selected-$paired')), findsOneWidget);
      await t.tap(find.byKey(const Key('inline-search')));
      await t.pumpAndSettle();
      expect(find.byKey(ValueKey('inline-selected-$paired')), findsOneWidget);
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        '$paired',
      );
      expect(engine.opens, isEmpty);
      expect(engine.measured, isEmpty);
    },
  );
  mobileTest(
    'inline Android with active VPN keeps the selected server on cancelled switch',
    (t) async {
      await db.settingsDao.put('ui.inlineServers', 'on');
      await db.settingsDao.put('vpn.confirmSwitch', 'on');
      final live = _InlineSwitchEngine();
      addTearDown(live.updates.close);
      engine = live..current = VpnSession(VpnPhase.connected, nodeId: first);
      await start(t);
      final l = AppLocalizations.of(t.element(find.byType(PowerEffect)));
      final power = t.getCenter(find.byType(PowerEffect));
      final source = find.byKey(ValueKey('inline-source-$sub'));
      final anchor = t.getTopLeft(source);
      final list = find.byKey(const PageStorageKey('server-list'));
      await t.drag(list, const Offset(0, -340));
      await t.pumpAndSettle();
      expect(t.getTopLeft(source), anchor);
      expect(t.getCenter(find.byType(PowerEffect)), power);
      final row = find.widgetWithText(ServerTile, 'Amsterdam 10');
      expect(row.hitTestable(), findsOneWidget);
      await t.tap(row);
      await t.pumpAndSettle();
      expect(find.text(l.swapNow), findsWidgets);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        '$first',
      );
      expect(engine.current.nodeId, first);
      expect(engine.opens, isEmpty);
      expect(engine.measured, isEmpty);
      expect(engine.stops, 0);
      await t.tap(source);
      await t.pumpAndSettle();
      expect(find.byType(ServerTile), findsNothing);
      await t.tap(source);
      await t.pumpAndSettle();
      expect(find.byKey(ValueKey('inline-selected-$first')), findsOneWidget);
      expect(live.switched, isEmpty);
      await db.settingsDao.put('vpn.confirmSwitch', 'off');
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(ServerTile, 'Amsterdam 3'));
      await t.pumpAndSettle();
      expect(live.switched, [first + 2]);
      expect(live.stops, 0);
      expect(live.opens, isEmpty);
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        '${first + 2}',
      );
      expect(
        find.byKey(ValueKey('inline-selected-${first + 2}')),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    },
  );
  mobileTest('inline Android actions only target the displayed subscription', (
    t,
  ) async {
    final repo = RejectedRefreshRepository();
    final other = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(
        name: 'Short',
        urlSecretKey: 'fixture-other',
      ),
    );
    final otherId = await db.serverNodesDao.insert(
      ServerNodesCompanion.insert(
        subscriptionId: Value(other),
        stableKey: 'short',
        name: 'Berlin',
        protocol: 'socks',
        address: 'berlin.invalid',
        port: 1080,
        rawSource: 'socks://berlin.invalid:1080',
      ),
    );
    await db.settingsDao.put('ui.inlineServers', 'on');
    await start(t, subscriptions: repo);
    await t.tap(find.byKey(ValueKey('inline-source-$sub')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(ValueKey('inline-details-$other')));
    await t.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('subscription-details')),
        matching: find.textContaining('Short'),
      ),
      findsWidgets,
    );
    await t.tap(find.byKey(const Key('close-subscription')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(ValueKey('inline-ping-$other')));
    await t.pumpAndSettle();
    expect(engine.measured, [otherId]);
    await t.tap(find.byKey(ValueKey('inline-refresh-$other')));
    await t.pumpAndSettle();
    expect(repo.attempts, [other]);
    expect(engine.current.nodeId, isNull);
    expect(
      await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
      '$first',
    );
    expect(engine.opens, isEmpty);
    expect(engine.stops, 0);
    expect(t.takeException(), isNull);
  });
  mobileTest(
    'inline Android keeps very long names and announcements scrollable at double scale',
    (t) async {
      await db.settingsDao.put('ui.inlineServers', 'on');
      await db.settingsDao.put('ui.listDensity', 'large');
      await db.subscriptionsDao.patch(
        sub,
        SubscriptionsCompanion(
          name: Value('Провайдер с длинным названием ' * 6),
          announce: Value('Важное объявление от провайдера ' * 36),
          downloadBytes: const Value(9876543210),
          totalBytes: const Value(12345678912),
          expiresAt: Value(DateTime(2099, 1, 15)),
        ),
      );
      await db.serverNodesDao.replaceForSubscription(sub, [
        ServerNodesCompanion.insert(
          subscriptionId: Value(sub),
          stableKey: 'tall',
          name: '🇵🇱 Длинное название профиля с резервным выходом ' * 2,
          protocol: 'vless',
          network: const Value('xhttp'),
          security: const Value('reality'),
          providerJson: const Value('{}'),
          address: 'example.invalid',
          port: 443,
          rawSource: '{}',
        ),
      ]);
      await start(
        t,
        large: true,
        size: const Size(320, 568),
        theme: ThemePreference.light,
      );
      final list = find.byKey(const PageStorageKey('server-list'));
      final line = find.textContaining('Важное объявление');
      await t.ensureVisible(line);
      await t.pumpAndSettle();
      await t.tap(line);
      await t.pumpAndSettle();
      expect(t.getSize(line).height, greaterThan(568));
      await t.drag(list, const Offset(0, -520));
      await t.pumpAndSettle();
      expect(find.byType(PowerEffect), findsOneWidget);
      expect(t.takeException(), isNull);
      expect(engine.opens, isEmpty);
      expect(engine.measured, isEmpty);
    },
  );
  mobileTest(
    'inline power stays reachable in short Android split screen windows',
    (t) async {
      await db.settingsDao.put('ui.inlineServers', 'on');
      await db.settingsDao.put('ui.unpinPower', 'off');
      engine.current = VpnSession(VpnPhase.connected, nodeId: first);
      await start(t, size: const Size(440, 220));
      final power = find.byType(PowerEffect);
      expect(power, findsOneWidget);
      await t.ensureVisible(power);
      await t.pumpAndSettle();
      await t.tap(power);
      await t.pumpAndSettle();
      expect(engine.stops, 1);
      expect(engine.opens, isEmpty);
      expect(await db.settingsDao.get('ui.unpinPower'), 'off');
      expect(t.takeException(), isNull);
    },
  );
  for (final panel in [false, true]) {
    for (final large in [false, true]) {
      mobileTest(
        'inline servers keep power pinned and can scroll together, panels=$panel large=$large',
        (t) async {
          final base = {
            ...auraStyle,
            if (panel) 'layout': 'panels',
            if (panel) 'card': 'classic',
          };
          await db.settingsDao.put(studioKey, jsonEncode(base));
          await db.settingsDao.put('ui.season', 'newYear');
          for (final key in [
            'ui.inlineServers',
            'ui.compactPower',
            'ui.amoled',
            'ui.dynamicAccent',
          ]) {
            await db.settingsDao.put(key, 'on');
          }
          await db.settingsDao.put('ping.display', 'both');
          await start(
            t,
            large: large,
            size: large ? const Size(320, 568) : const Size(390, 844),
            theme: panel ? ThemePreference.light : ThemePreference.dark,
          );
          final power = find.byType(PowerEffect);
          final list = find.byKey(const PageStorageKey('server-list'));
          expect(power, findsOneWidget);
          expect(list, findsOneWidget);
          final location = t.getCenter(power);
          await t.drag(list, const Offset(0, -325));
          await t.pumpAndSettle();
          expect(t.getCenter(power), location);
          expect(t.takeException(), isNull);
          final container = ProviderScope.containerOf(
            t.element(list),
            listen: false,
          );
          expect(container.read(savedStudioProvider), base);
          expect(
            container.read(studioProvider)['accent'],
            isNot(base['accent']),
          );
          await db.settingsDao.put('ui.unpinPower', 'on');
          await t.pumpAndSettle();
          expect(find.descendant(of: list, matching: power), findsOneWidget);
          for (final mode in ['dot', 'bars', 'both', 'time']) {
            await db.settingsDao.put('ping.display', mode);
            await t.pumpAndSettle();
            expect(t.takeException(), isNull);
          }
          await t.drag(list, const Offset(0, -720));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          expect(engine.opens, isEmpty);
          expect(engine.measured, isEmpty);
          expect(await db.settingsDao.get(studioKey), jsonEncode(base));
        },
      );
    }
  }
  mobileTest(
    'new settings apply to the generated profile and passwords stay out of JSON preview',
    (t) async {
      final l = await AppLocalizations.delegate.load(const Locale('ru'));
      await start(t, home: SettingsView(initialSection: l.connectionSettings));
      expect(find.byKey(const Key('connection-mode-strip')), findsOneWidget);
      await t.tap(find.text(l.combinedMode));
      await t.pumpAndSettle();
      expect(await db.settingsDao.get(AndroidProxy.modeKey), 'combined');
      expect(find.byType(ProxyCredentials), findsOneWidget);
      final manual = find.text(l.manualAccess);
      await t.ensureVisible(manual);
      await t.pumpAndSettle();
      await t.tap(manual);
      await t.pumpAndSettle();
      expect(
        requests.where((c) => c.method == 'protect').last.arguments,
        isTrue,
      );
      await t.tap(find.byKey(const Key('generate-proxy-credentials')));
      await t.pump();
      await t.tap(find.text(l.saveAction));
      await t.pumpAndSettle();
      final account = await AndroidProxy.credentials(secrets);
      expect(
        requests.where((c) => c.method == 'protect').last.arguments,
        isFalse,
      );
      expect(await db.settingsDao.get(AndroidProxy.authKey), 'on');
      expect(
        jsonEncode(await db.settingsDao.all()),
        isNot(contains(account.password)),
      );
      final profile = await previewConfig(
        db,
        fixtures.jsonNode(),
        android: true,
      );
      expect(jsonEncode(profile), isNot(contains(account.password)));
      expect(jsonEncode(profile), contains('preview'));
      expect(
        requests.where((c) => c.method == 'clearProfile').length,
        greaterThanOrEqualTo(2),
      );
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      await start(t, home: SettingsView(initialSection: l.advancedSettings));
      expect(
        find.byWidgetPredicate(
          (w) => w is OptionHelpButton && w.title == l.mobileMtu,
        ),
        findsOneWidget,
      );
      await t.ensureVisible(find.text(l.dynamicMtu));
      await t.pumpAndSettle();
      await t.tap(find.text(l.dynamicMtu));
      await t.pumpAndSettle();
      expect(await db.settingsDao.get('android.mtu'), 'auto');
      expect(
        jsonEncode(await previewConfig(db, fixtures.jsonNode(), android: true)),
        contains('"mtu":1392'),
      );
    },
  );

  mobileTest(
    'A status link displays the local session without server details, transfers or switches',
    (t) async {
      final l = await AppLocalizations.delegate.load(const Locale('ru'));
      engine.current = VpnSession(
        VpnPhase.connected,
        nodeId: first,
        seconds: 3661,
      );
      await start(
        t,
        large: true,
        size: const Size(320, 568),
        home: Consumer(
          builder: (context, ref, _) => TextButton(
            onPressed: () => confirmCommand(context, ref, AppCommand.status),
            child: const Text('Run test'),
          ),
        ),
      );
      await t.tap(find.text('Run test'));
      await t.pumpAndSettle();
      expect(find.text(l.commandsStatusLocal), findsOneWidget);
      expect(find.text(l.statusOn), findsOneWidget);
      expect(find.text('01:01:01'), findsOneWidget);
      expect(find.textContaining('Amsterdam'), findsNothing);
      expect(engine.opens, isEmpty);
      expect(engine.stops, 0);
      expect(engine.measured, isEmpty);
      expect(requests.where((c) => c.method == 'checkActive'), isEmpty);
      expect(t.takeException(), isNull);
    },
  );
  mobileTest(
    'a normal link never connects without approval and guards a stale selection',
    (t) async {
      final l = await AppLocalizations.delegate.load(const Locale('ru'));
      await start(
        t,
        home: Consumer(
          builder: (context, ref, _) => TextButton(
            onPressed: () => confirmCommand(context, ref, AppCommand.connect),
            child: const Text('Run test'),
          ),
        ),
      );
      Future<void> open() async {
        await t.tap(find.text('Run test'));
        await t.pumpAndSettle();
        expect(find.text('Amsterdam 1'), findsOneWidget);
        expect(engine.opens, isEmpty);
      }

      await open();
      Navigator.of(t.element(find.text(l.selApply))).pop(false);
      await t.pumpAndSettle();
      expect(engine.opens, isEmpty);
      await open();
      await db.settingsDao.put(
        SubscriptionRepository.selectedNodeKey,
        '${first + 1}',
      );
      await t.pumpAndSettle();
      await t.tap(find.text(l.selApply));
      await t.pumpAndSettle();
      expect(engine.opens, isEmpty);
      await db.settingsDao.put(
        SubscriptionRepository.selectedNodeKey,
        '$first',
      );
      await t.pumpAndSettle();
      await open();
      await t.tap(find.text(l.selApply));
      await t.pumpAndSettle();
      expect(engine.opens, [first]);
      expect(engine.stops, 0);
    },
  );

  mobileTest(
    'per-source startup and refresh preferences are independent and coalesced',
    (t) async {
      final other = await db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(name: 'Other', urlSecretKey: 'second'),
      );
      final second = await db.serverNodesDao.insert(
        ServerNodesCompanion.insert(
          subscriptionId: Value(other),
          stableKey: 'two',
          name: 'Other server',
          protocol: 'socks',
          address: 'other.example.invalid',
          port: 1080,
          rawSource: 'socks://other.example.invalid:1080',
        ),
      );
      await db.settingsDao.put('subs.notify', 'on');
      await db.settingsDao.put('subs.pingRefresh', 'on');
      await db.settingsDao.put(
        ProviderOptions.key(sub),
        ProviderOptions.encode({
          'subs.notify': 'off',
          'subs.pingRefresh': 'off',
          'subs.pingStart': 'off',
          'ui.hiddenHome': 'on',
          'ping.display': 'dot',
        }),
      );
      await db.settingsDao.put(
        ProviderOptions.key(other),
        ProviderOptions.encode({'subs.pingStart': 'on'}),
      );
      await db.settingsDao.put('ui.inlineServers', 'on');
      await start(t);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(find.text('Other server'), findsWidgets);
      expect(find.text('Amsterdam 2'), findsNothing);
      final scope = ProviderScope.containerOf(
        t.element(find.byType(PowerEffect)),
        listen: false,
      );
      scope.read(subscriptionEventsProvider)
        ..add(sub)
        ..add(0);
      await t.pump(const Duration(milliseconds: 800));
      await t.pumpAndSettle();
      expect(engine.measured, [second]);
      expect(requests.where((c) => c.method == 'refreshed'), isEmpty);
      await db.settingsDao.remove(ProviderOptions.key(sub));
      await t.pumpAndSettle();
      expect(find.text('Amsterdam 2'), findsWidgets);
      expect(engine.opens, isEmpty);
    },
  );
  for (final (language, large) in [
    (LanguagePreference.russian, false),
    (LanguagePreference.russian, true),
    (LanguagePreference.english, true),
  ]) {
    for (final result in [-2, -3, -4, -5, -6, -7, -8, -1]) {
      mobileTest(
        'Active check explains native failure $result and never retries on its own / ${language.name} large=$large',
        (t) async {
          engine.current = VpnSession(
            VpnPhase.connected,
            nodeId: first,
            seconds: 10,
          );
          await start(
            t,
            checkResult: result,
            language: language,
            large: large,
            size: const Size(320, 640),
          );
          final button = find.byKey(const Key('check-active'));
          final details = find.byKey(const Key('active-check-details'));
          final l = AppLocalizations.of(t.element(button));
          await t.ensureVisible(button);
          await t.pumpAndSettle();
          await t.tap(button);
          await t.pumpAndSettle();
          final message = switch (result) {
            -2 => l.activeCheckDirect,
            -3 => l.activeCheckBlocked,
            -4 => l.activeCheckTimeout,
            -5 => l.activeCheckInactive,
            -6 => l.activeCheckInvalid,
            -7 => l.activeCheckLimit,
            -8 => l.activeCheckNoReply,
            _ => l.activeCheckFailed,
          };
          expect(details.hitTestable(), findsOneWidget);
          expect(button.hitTestable(), findsOneWidget);
          expect(t.getSemantics(button).label, contains(l.activeCheckAgain));
          expect(t.getSemantics(details).label, contains(message));
          expect(find.text(message), findsNothing);
          final caption = t.widget<Text>(
            find.descendant(of: details, matching: find.byType(Text)),
          );
          final summary = caption.data ?? '';
          expect(summary, isNotEmpty);
          expect(summary.length, lessThan(message.length));
          expect(caption.maxLines, isNull);
          expect(caption.overflow, isNot(TextOverflow.ellipsis));
          expect(summary, isNot(contains('…')));
          await t.tap(details);
          await t.pumpAndSettle();
          expect(find.text(message), findsOneWidget);
          expect(find.text(l.activeCheckCollapse), findsOneWidget);
          expect(t.getSemantics(details).label, contains(message));
          expect(button.hitTestable(), findsOneWidget);
          final explanation = find.text(message);
          final viewport = Scrollable.of(
            t.element(details),
            axis: Axis.vertical,
          ).position.viewportDimension;
          final cardHeight =
              t.getSize(explanation).height + t.getSize(details).height;
          if (cardHeight > viewport) {
            // С тестовым шрифтом Ahem самый длинный ответ в масштабе
            // 200% выше всей области прокрутки. Проверяем оба края.
            expect(t.getTopLeft(details).dy, greaterThanOrEqualTo(0));
            await t.drag(explanation, const Offset(0, -180));
            await t.pumpAndSettle();
          }
          expect(
            t.getBottomRight(explanation).dy,
            lessThanOrEqualTo(t.view.physicalSize.height),
            reason: 'The last line of the explanation must be reachable',
          );
          await t.ensureVisible(details);
          await t.pumpAndSettle();
          expect(button.hitTestable(), findsOneWidget);
          await t.tap(details);
          await t.pumpAndSettle();
          expect(find.text(message), findsNothing);
          await t.pump(const Duration(seconds: 11));
          expect(
            requests.where((c) => c.method == 'checkActive'),
            hasLength(1),
          );
          expect(engine.opens, isEmpty);
          expect(engine.measured, isEmpty);
        },
      );
    }
  }
  for (final panels in [true, false]) {
    mobileTest(
      'Active check is explicit, limited to current profile and honors both visibility settings, panels=$panels',
      (t) async {
        final l = await AppLocalizations.delegate.load(const Locale('ru'));
        if (panels) {
          await db.settingsDao.put(
            studioKey,
            jsonEncode({...auraStyle, 'layout': 'panels', 'card': 'classic'}),
          );
        }
        engine.current = VpnSession(
          VpnPhase.connected,
          nodeId: first,
          seconds: 10,
        );
        await db.settingsDao.put('ui.showSpeed', 'off');
        await db.settingsDao.put('ping.service', 'apple');
        await db.settingsDao.put('ping.timeout', '7');
        await start(t);
        final button = find.byKey(const Key('check-active'));
        final attempts = requests.where((c) => c.method == 'checkActive');
        expect(button, findsOneWidget);
        expect(attempts, isEmpty);
        await t.ensureVisible(button);
        await t.pumpAndSettle();
        await t.tap(button);
        await t.pumpAndSettle();
        expect(attempts.single.arguments, {
          'node': first,
          'service': 'apple',
          'timeout': 7,
        });
        expect(find.text(l.activeChecked(42)), findsOneWidget);
        expect(engine.measured, isEmpty);
        expect(engine.opens, isEmpty);
        expect((await db.serverNodesDao.byId(first))?.lastDelayMs, 20);
        await db.settingsDao.put(SubscriptionHeaders.hideCheckKey(sub), 'on');
        await t.pumpAndSettle();
        expect(button, findsNothing);
        await db.settingsDao.put(SubscriptionHeaders.hideCheckKey(sub), 'off');
        await t.pumpAndSettle();
        expect(button, findsOneWidget);
        await db.settingsDao.put('ui.showCheck', 'off');
        await t.pumpAndSettle();
        expect(button, findsNothing);
        expect(attempts, hasLength(1));
      },
    );
    for (final managed in [false, true]) {
      mobileTest(
        'Android blocked traffic still allows a safe stop, managed=$managed panels=$panels',
        (t) async {
          final l = await AppLocalizations.delegate.load(const Locale('ru'));
          await db.settingsDao.put(
            studioKey,
            jsonEncode({
              ...auraStyle,
              'status': 'off',
              if (panels) 'layout': 'panels',
              if (panels) 'card': 'classic',
            }),
          );
          engine.current = VpnSession(
            VpnPhase.connecting,
            nodeId: first,
            alwaysOn: managed,
            error: VpnError.trafficBlocked,
          );
          await start(t);
          final warning = find.text(l.linuxBlocked);
          expect(warning, findsOneWidget);
          expect(
            t.widget<Text>(warning).style?.color,
            Theme.of(t.element(warning)).colorScheme.error,
          );
          expect(find.text(l.statusOn), findsNothing);
          final power = find.byType(PowerEffect);
          await t.ensureVisible(power);
          await t.pumpAndSettle();
          await t.tap(power);
          await t.pumpAndSettle();
          expect(engine.stops, managed ? 0 : 1);
          expect(
            requests.where((c) => c.method == 'vpnSettings'),
            hasLength(managed ? 1 : 0),
          );
          expect(engine.opens, isEmpty);
          expect(t.takeException(), isNull);
        },
      );
    }
    mobileTest(
      'Android always-on opens system controls instead of disconnecting, panels=$panels',
      (t) async {
        final l = await AppLocalizations.delegate.load(const Locale('ru'));
        if (panels) {
          await db.settingsDao.put(
            studioKey,
            jsonEncode({...auraStyle, 'layout': 'panels', 'card': 'classic'}),
          );
        }
        engine.current = VpnSession(
          VpnPhase.connected,
          nodeId: first,
          alwaysOn: true,
          seconds: 10,
        );
        await db.settingsDao.put('ui.showSpeed', 'off');
        await start(t);
        final power = find.byType(PowerEffect);
        expect(t.widget<PowerEffect>(power).label, l.sysVpn);
        await t.ensureVisible(power);
        await t.pumpAndSettle();
        await t.tap(power);
        await t.pumpAndSettle();
        expect(engine.stops, 0);
        expect(requests.where((c) => c.method == 'vpnSettings'), hasLength(1));
        expect(find.text(l.alwaysOpen), findsOneWidget);
      },
    );
  }

  mobileTest(
    'an opted-in successful refresh notifies once and measures through the mock phone',
    (t) async {
      await db.settingsDao.put('subs.pingRefresh', 'on');
      await db.settingsDao.put('subs.notify', 'on');
      await start(t);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      final element = t.element(find.byType(PowerEffect));
      final container = ProviderScope.containerOf(element, listen: false);
      final events = container.read(subscriptionEventsProvider)
        ..add(sub)
        ..add(sub);
      await t.pump();
      await t.pump(const Duration(milliseconds: 800));
      await t.pumpAndSettle();
      expect(events.pending, isEmpty);
      expect(requests.where((c) => c.method == 'refreshed'), hasLength(1));
      expect(engine.measured.toSet(), hasLength(27));
      expect(engine.measured, hasLength(27));
      expect(find.byType(LatencyIndicator), findsWidgets);
      expect(engine.opens, isEmpty);
    },
  );
}
