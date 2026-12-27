import 'dart:async';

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
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

import '../support/android_ui_fakes.dart';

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

  testWidgets('Android user journey keeps context in every transition', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.settingsDao.put('ui.season', 'off');
    await db.settingsDao.put('ui.motion', 'on');
    await db.settingsDao.put('ui.glass', 'low');
    final events = StreamController<VpnSession>.broadcast();
    addTearDown(events.close);
    final engine = RecordingAndroidVpnEngine()..events = events.stream;
    final repository = RejectedRefreshRepository();
    final messenger = tester.binding.defaultBinaryMessenger;
    var checks = 0;
    for (final channel in [
      AndroidVpnEngine.channel,
      const MethodChannel('pvpnass/preferences'),
      const MethodChannel('pvpnass/private-display'),
    ]) {
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => switch (call.method) {
          'checkActive' => ++checks == 1 ? -8 : 47,
          'icon' => 0,
          'protect' => true,
          _ => null,
        },
      );
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    }
    const capture = Key('app-frame');
    final frame = find.byKey(capture);
    final l = await AppLocalizations.delegate.load(const Locale('ru'));
    Future<void> start() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            appVersionProvider.overrideWithValue('1.0.9-beta.1'),
            appBuildProvider.overrideWithValue('18'),
            vpnEngineProvider.overrideWithValue(engine),
            subscriptionRepositoryProvider.overrideWithValue(repository),
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            initialPreferencesProvider.overrideWithValue(
              const AppPreferences(language: LanguagePreference.russian),
            ),
          ],
          child: const RepaintBoundary(key: capture, child: PvpnassApp()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));
    }

    Future<void> snap(String name, [int delta = 0]) async {
      await tester.pump(Duration(milliseconds: delta));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: name);
      // Снимаем только локальные тестовые записи. Обычный прогон проверяет
      // переходы и положение элементов без сохранения файлов.
      if (const bool.fromEnvironment('PVPNASS_REVIEW_FRAMES')) {
        await expectLater(
          frame,
          matchesGoldenFile('../../build/android-review/$name.png'),
        );
      }
    }

    Future<void> step(Finder target, String name) async {
      if (target.hitTestable().evaluate().isEmpty) {
        await tester.ensureVisible(target);
      }
      await tester.pump(const Duration(milliseconds: 320));
      await tester.tap(target);
      await snap('${name}_00');
      await snap('${name}_09', 90);
      await snap('${name}_38', 290);
    }

    try {
      const placeholder = Key('preload');
      await tester.pumpWidget(const SizedBox(key: placeholder));
      final logoContext = tester.element(find.byKey(placeholder));
      await tester.runAsync(() async {
        const logo = AssetImage('assets/images/logo.png');
        await precacheImage(
          const AssetImage('assets/images/earth.jpg'),
          logoContext,
        );
        for (final size in [48, 96]) {
          await precacheImage(
            ResizeImage.resizeIfNeeded(size, null, logo),
            logoContext,
          );
        }
      });
      await start();
      await snap('00_a_welcome', 200);
      expect(find.byIcon(Icons.menu_rounded), findsNothing);
      final input = find.byKey(const Key('welcome-link'));
      await tester.enterText(input, 'https://nordic.invalid/test');
      await snap('00_b_draft', 280);
      expect(tester.widget<TextField>(input).obscureText, isTrue);
      await step(find.text(l.welcomeContinue), '00_c_import');
      expect(find.text('nordic.invalid'), findsOneWidget);
      expect(await db.subscriptionsDao.all(), isEmpty);
      expect(repository.attempts, isEmpty);
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 420));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      // Вторая часть начинается с заранее сохранённой синтетической подписки.
      final sub = await db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(
          name: 'Nordic',
          urlSecretKey: 'sample',
          downloadBytes: const Value(52428800),
          uploadBytes: const Value(10485760),
          totalBytes: const Value(104857600),
          lastUpdatedAt: Value(DateTime(2026, 12, 27, 16, 20)),
          updateIntervalHours: const Value(1),
          announce: const Value('Welcome to Nordic'),
          supportUrl: const Value('https://support.invalid'),
          expiresAt: Value(DateTime(2099, 1, 15)),
        ),
      );
      for (final (index, name) in [
        '🇪🇺 Auto',
        '🇫🇮 Helsinki',
        '🇳🇱 Amsterdam',
        '🇵🇱 Warsaw',
        '🇪🇪 Tallinn',
        '🇩🇪 Frankfurt',
        '🇸🇪 Stockholm',
        '🇫🇷 Paris',
      ].indexed) {
        final host = '${name.split(' ').last.toLowerCase()}.invalid';
        final transport = switch (index) {
          1 => 'raw',
          2 => 'hysteria',
          3 => 'xhttp',
          4 => 'grpc',
          _ => null,
        };
        final id = await db.serverNodesDao.insert(
          ServerNodesCompanion.insert(
            subscriptionId: Value(sub),
            stableKey: name,
            name: name,
            protocol: transport == null
                ? 'socks'
                : index == 2
                ? 'hysteria'
                : 'vless',
            network: Value(transport),
            security: Value(
              transport == null
                  ? null
                  : index == 1
                  ? 'reality'
                  : 'tls',
            ),
            providerJson: Value(transport == null ? null : '{}'),
            lastDelayMs: Value(index < 5 ? 24 + index * 6 : null),
            isFavorite: Value(index == 1),
            address: host,
            port: 1080,
            rawSource: 'socks://$host:1080#${Uri.encodeComponent(name)}',
          ),
        );
        if (name.endsWith('Helsinki')) {
          await db.settingsDao.put(
            SubscriptionRepository.selectedNodeKey,
            id.toString(),
          );
        }
      }
      await db.serverNodesDao.insert(
        ServerNodesCompanion.insert(
          subscriptionId: Value(sub),
          stableKey: 'auto-json',
          name: '🇪🇺 Auto',
          protocol: 'socks',
          address: 'example.invalid',
          port: 1080,
          rawSource: '{"routing":{"balancers":[{"tag":"auto"}]}}',
        ),
      );

      await start();
      await snap('01_home', 200);
      final scope = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold)),
      );
      final id = scope.read(selectedServerProvider).value;
      expect(id, isNotNull);
      final power = find.byKey(const Key('power-action'));
      final center = tester.getCenter(power);
      for (final (phase, section) in [
        (VpnPhase.connecting, '02_start'),
        (VpnPhase.connected, '03_online'),
        (VpnPhase.disconnecting, '04_stop'),
        (VpnPhase.disconnected, '05_offline'),
      ]) {
        engine.current = VpnSession(phase, nodeId: id);
        events.add(engine.current);
        await tester.pump();
        await snap('${section}_00');
        await snap('${section}_09', 90);
        await snap('${section}_38', 290);
        expect(tester.getCenter(power).dy, closeTo(center.dy, 1));
        expect(
          find.text(l.statusOn),
          phase == VpnPhase.connected ? findsOneWidget : findsNothing,
        );
        if (phase == VpnPhase.connected) {
          // Первый ответ не сдвигает кнопку и выбор сервера. Полная
          // причина раскрывается отдельно по явному нажатию.
          final initial = tester.view.physicalSize;
          tester.view.physicalSize = const Size(320, 640);
          await tester.pumpAndSettle();
          final check = find.byKey(const Key('check-active'));
          final details = find.byKey(const Key('active-check-details'));
          final picker = find.byKey(const Key('server-picker'));
          final centerY = tester.getCenter(power).dy;
          final nameY = tester.getCenter(picker).dy;
          await tester.tap(check);
          await tester.pumpAndSettle();
          await snap('03a_failure');
          expect(details.hitTestable(), findsOneWidget);
          expect(checks, 1);
          expect(tester.getCenter(power).dy, closeTo(centerY, 1));
          expect(tester.getCenter(picker).dy, closeTo(nameY, 1));
          await tester.tap(details);
          await tester.pumpAndSettle();
          await snap('03b_details');
          expect(
            tester.widget<Text>(find.text(l.activeCheckNoReply)).maxLines,
            isNull,
          );
          expect(checks, 1);
          await tester.tap(details);
          await tester.pumpAndSettle();
          await tester.tap(check);
          await tester.pumpAndSettle();
          await snap('03c_success');
          expect(checks, 2);
          expect(details, findsNothing);
          expect(find.text(l.activeChecked(47)), findsOneWidget);
          tester.view.physicalSize = initial;
          await tester.pumpAndSettle();
        }
      }
      await step(find.byKey(const Key('server-picker')), '06_picker');
      await step(find.byKey(const Key('focus-server-search')), '07_search');
      tester.view.viewInsets = const FakeViewPadding(bottom: 270);
      await tester.pump(const Duration(milliseconds: 320));
      final search = find.byKey(const Key('server-search'));
      await tester.enterText(search, 'Helsinki');
      await snap('08_filter', 350);
      expect(tester.widget<TextField>(search).focusNode!.hasFocus, isTrue);
      expect(find.text('Warsaw'), findsNothing);
      await step(find.byKey(const Key('clear-server-search')), '09_clear');
      tester.view.resetViewInsets();
      await tester.pump(const Duration(milliseconds: 320));
      final detail = find.byKey(ValueKey('profile-details-$id'));
      final position = tester.getCenter(detail);
      await step(detail, '10_details');
      expect(find.byKey(const Key('profile-overview')), findsOneWidget);
      await step(find.byKey(const Key('close-profile-overview')), '11_return');
      expect(tester.getCenter(detail), position);
      await tester.tap(find.byIcon(Icons.refresh_rounded));
      await tester.pump();
      await snap('11_warning', 420);
      expect(
        find.text(l.failSubUnknownFormatTitle).hitTestable(),
        findsOneWidget,
      );
      expect(
        find.text(l.failSubUnknownFormatAction).hitTestable(),
        findsOneWidget,
      );
      expect(repository.attempts, [sub]);
      await tester.pump(const Duration(seconds: 8));
      await tester.pump(const Duration(milliseconds: 360));
      await step(find.byKey(const Key('back-home')), '12_back');
      await db.subscriptionsDao.patch(
        sub,
        const SubscriptionsCompanion(
          announce: Value(null),
          totalBytes: Value(null),
          uploadBytes: Value(null),
          downloadBytes: Value(null),
          expiresAt: Value(null),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      await snap('12_source', 400);
      await step(find.text(l.sourceName('Nordic')), '12_subscription');
      final refresh = find.byKey(const Key('subscription-refresh'));
      expect(refresh, findsOneWidget);
      await tester.tap(refresh);
      await tester.pump();
      await snap('12_warning', 400);
      expect(
        find.text(l.failSubUnknownFormatTitle).hitTestable(),
        findsOneWidget,
      );
      expect(repository.attempts, [sub, sub]);
      await tester.tap(find.byKey(const Key('close-subscription')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));
      await step(find.byIcon(Icons.menu_rounded), '13_menu');
      await step(find.byIcon(Icons.settings_outlined), '14_settings');
      await step(find.text(l.connectionSettings), '14a_connection');
      await step(find.text(l.combinedMode), '14b_combined');
      expect(
        await db.settingsDao.get(AndroidProxy.modeKey),
        AndroidProxy.combined,
      );
      await step(find.text(l.androidMode), '14c_vpn');
      expect(await db.settingsDao.get(AndroidProxy.modeKey), 'vpn');
      await step(find.byType(BackButton), '14d_return');
      await step(find.byIcon(Icons.palette_outlined), '15_appearance');
      final help = find.byType(OptionHelpButton).first;
      final before = await db.settingsDao.all();
      await step(help, '16_help');
      expect(find.byKey(const Key('option-help-surface')), findsOneWidget);
      await step(find.byKey(const Key('option-help-close')), '17_close');
      expect(await db.settingsDao.all(), before);
      expect(engine.opens, isEmpty);
      expect(engine.measured, isEmpty);
      expect(engine.stops, 0);
    } finally {
      debugDefaultTargetPlatformOverride = null;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    }
  });
}
