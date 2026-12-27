import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/windows/windows_vpn_engine.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/studio_catalog.dart';
import 'package:pvpnass/features/settings/about_panel.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';

class _PreviewEngine extends WindowsVpnEngine {
  _PreviewEngine(super.db, this.phone)
    : super(
        open: (_) async => fail('unexpected broker'),
        recover: () async => fail('unexpected recovery'),
      );
  final bool phone;
  @override
  String? get sessionMode => phone ? 'android' : null;
}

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

  for (final width in [390, 800, 1100]) {
    for (final language in [
      LanguagePreference.russian,
      LanguagePreference.english,
    ]) {
      testWidgets('welcome $width ${language.name}', (tester) async {
        debugDefaultTargetPlatformOverride = width == 390
            ? TargetPlatform.android
            : TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = Size(width.toDouble(), width == 390 ? 844 : 720);
        addTearDown(tester.view.reset);
        final db = AppDatabase(NativeDatabase.memory());
        await db.settingsDao.put('ui.season', 'off');
        await db.settingsDao.put('ui.motion', 'off');
        addTearDown(db.close);
        await tester.pumpWidget(const SizedBox(key: Key('preload')));
        final ctx = tester.element(find.byKey(const Key('preload')));
        await tester.runAsync(() async {
          await precacheImage(const AssetImage('assets/images/earth.jpg'), ctx);
          const logo = AssetImage('assets/images/logo.png');
          await precacheImage(ResizeImage.resizeIfNeeded(96, null, logo), ctx);
          await precacheImage(ResizeImage.resizeIfNeeded(48, null, logo), ctx);
        });
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              initialPreferencesProvider.overrideWithValue(
                AppPreferences(language: language),
              ),
            ],
            child: const PvpnassApp(),
          ),
        );
        await tester.pumpAndSettle();
        try {
          await expectLater(
            find.byType(Scaffold),
            matchesGoldenFile(
              'goldens/welcome-${language.languageCode}-$width.png',
            ),
          );
        } finally {
          debugDefaultTargetPlatformOverride = null;
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(Duration.zero);
        }
      });
      testWidgets('home $width ${language.name}', (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = Size(width.toDouble(), width == 390 ? 844 : 720);
        addTearDown(tester.view.reset);
        final db = AppDatabase(NativeDatabase.memory());
        await db.settingsDao.put('ui.season', 'off');
        await db.settingsDao.put('ui.motion', 'off');
        addTearDown(db.close);
        final sub = await db.subscriptionsDao.insert(
          SubscriptionsCompanion.insert(
            name: 'Nordic',
            urlSecretKey: 'sample',
            downloadBytes: const Value(52428800),
            uploadBytes: const Value(10485760),
            totalBytes: const Value(104857600),
            lastUpdatedAt: Value(DateTime(2026, 12, 12, 16, 20)),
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
        final events = StreamController<VpnSession>.broadcast();
        addTearDown(events.close);
        const placeholder = Key('preload');
        await tester.pumpWidget(const SizedBox(key: placeholder));
        final logoContext = tester.element(find.byKey(placeholder));
        await tester.runAsync(
          () => precacheImage(
            ResizeImage.resizeIfNeeded(
              48,
              null,
              const AssetImage('assets/images/logo.png'),
            ),
            logoContext,
          ),
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              sessionProvider.overrideWith((ref) => events.stream),
              appVersionProvider.overrideWithValue('1.0.8'),
              appBuildProvider.overrideWithValue('17'),
              coreBuildProvider.overrideWithValue('26.11.9 · 676eaf6'),
              // Метки платформы и показания подставные. Запуск ядра запрещён.
              vpnEngineProvider.overrideWithValue(
                _PreviewEngine(db, width == 390),
              ),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
              initialPreferencesProvider.overrideWithValue(
                AppPreferences(language: language),
              ),
            ],
            child: const RepaintBoundary(
              key: Key('app-frame'),
              child: PvpnassApp(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        try {
          await expectLater(
            find.byType(Scaffold),
            matchesGoldenFile(
              'goldens/home-${language.languageCode}-$width.png',
            ),
          );
          if (width == 390 && language == LanguagePreference.russian) {
            final before = await db.settingsDao.get(studioKey);
            final home = tester.element(find.byType(Scaffold));
            final berry = StudioCatalog(AppLocalizations.of(home))
                .presets['preset-0']!
                .$2;
            await db.settingsDao.put(studioKey, jsonEncode(berry));
            await tester.pumpAndSettle();
            expect(find.byKey(const Key('power-surface')), findsOneWidget);
            await expectLater(
              find.byType(Scaffold),
              matchesGoldenFile('goldens/home-berry-ru-390.png'),
            );
            await db.settingsDao.put('ui.inlineServers', 'on');
            await tester.pumpAndSettle();
            await expectLater(
              find.byType(Scaffold),
              matchesGoldenFile('goldens/home-servers-berry-ru-390.png'),
            );
            if (before == null) {
              await db.settingsDao.remove(studioKey);
            } else {
              await db.settingsDao.put(studioKey, before);
            }
            await tester.pumpAndSettle();
            await expectLater(
              find.byType(Scaffold),
              matchesGoldenFile('goldens/home-servers-ru-390.png'),
            );
            await db.settingsDao.remove('ui.inlineServers');
            await db.settingsDao.put('ui.season', 'newYear');
            await db.settingsDao.put('ui.seasonLevel', 'rich');
            await tester.pumpAndSettle();
            await expectLater(
              find.byType(Scaffold),
              matchesGoldenFile('goldens/home-new-year-ru-390.png'),
            );
            await db.settingsDao.put('ui.season', 'autumn');
            await db.settingsDao.put(
              studioKey,
              jsonEncode({
                ...auraStyle,
                'power': 'fox',
                'card': 'classic',
                'accent': 'FFA522',
                'shortcuts': 'on',
                'folders': 'on',
              }),
            );
            await tester.pumpAndSettle();
            await expectLater(
              find.byType(Scaffold),
              matchesGoldenFile('goldens/home-autumn-ru-390.png'),
            );
            await db.settingsDao.put('ui.season', 'off');
            await db.settingsDao.remove('ui.seasonLevel');
            if (before == null) {
              await db.settingsDao.remove(studioKey);
            } else {
              await db.settingsDao.put(studioKey, before);
            }
            await tester.pumpAndSettle();
            // Сравниваем с устройством при одинаковом количестве строк
            // в объявлении. Содержимое подписки владельца не используется.
            await db.subscriptionsDao.patch(
              sub,
              const SubscriptionsCompanion(
                announce: Value(
                  'Новости Nordic\nГорода Европы\nВыбор сервера\n\nНовые локации доступны\nв разделе серверов.',
                ),
              ),
            );
            tester.view
              ..physicalSize = const Size(1080, 2400)
              ..devicePixelRatio = 2.75
              ..padding = const FakeViewPadding(top: 106, bottom: 44);
            await tester.pumpAndSettle();
            final device = tester.element(find.byType(Scaffold));
            await tester.runAsync(
              () => precacheImage(
                ResizeImage.resizeIfNeeded(
                  132,
                  null,
                  const AssetImage('assets/images/logo.png'),
                ),
                device,
              ),
            );
            await tester.pumpAndSettle();
            Rect physical(Finder f) {
              final r = tester.getRect(f);
              return Rect.fromLTRB(
                r.left * 2.75,
                r.top * 2.75,
                r.right * 2.75,
                r.bottom * 2.75,
              );
            }

            final dial = physical(find.byKey(const Key('power-action')));
            final picker = physical(find.byKey(const Key('server-picker')));
            final heart = physical(find.byKey(const Key('favorite-current')));
            final clock = physical(find.text('00:00:00'));
            debugPrint(
              'Xiaomi UI  dial $dial  picker $picker  heart $heart  clock $clock',
            );
            expect(dial.center.dx, closeTo(540, 1));
            // Экран 1080 × 2400 после перехода к клавише 200 dp.
            expect(dial.center.dy, closeTo(985, 2));
            expect(clock.center.dy, closeTo(577, 2));
            expect(dial.width, closeTo(550, 1));
            expect(picker.left, closeTo(55, 1));
            expect(heart.right, closeTo(1014, 1));
            expect(heart.bottom, closeTo(1656, 1));
            // Теперь избранное и выбор профиля образуют одну строку.
            expect(heart.center.dy, closeTo(picker.center.dy, 1));
            expect(heart.width, greaterThanOrEqualTo(48 * 2.75));
            expect(picker.top, greaterThan(dial.bottom));
            // Сохраняем физическое разрешение. При стандартном снимке
            // Flutter округляет логическую ширину и сглаживает тонкий обод.
            final frame = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const Key('app-frame')),
            );
            final image = (await tester.runAsync(
              () => frame.toImage(pixelRatio: tester.view.devicePixelRatio),
            ))!;
            try {
              expect((image.width, image.height), (1080, 2400));
              await expectLater(
                image,
                matchesGoldenFile('goldens/aura-ru-xiaomi.png'),
              );
            } finally {
              image.dispose();
            }
            await db.subscriptionsDao.patch(
              sub,
              const SubscriptionsCompanion(
                announce: Value('Welcome to Nordic'),
              ),
            );
            tester.view
              ..devicePixelRatio = 1
              ..physicalSize = const Size(390, 844)
              ..resetPadding();
            await tester.pumpAndSettle();
          }
          if (width == 390) {
            await tester.tap(find.byKey(const Key('server-picker')));
            await tester.pumpAndSettle();
            await expectLater(
              find.byType(Scaffold),
              matchesGoldenFile(
                'goldens/servers-${language.languageCode}-$width.png',
              ),
            );
            await tester.tap(find.byKey(const Key('back-home')));
            await tester.pumpAndSettle();
          }
          if (width != 800) {
            final scope = ProviderScope.containerOf(
              tester.element(find.byType(Scaffold)),
            );
            final engine = scope.read(vpnEngineProvider) as WindowsVpnEngine;
            final selected = scope.read(selectedServerProvider).value;
            await db.settingsDao.put('ui.motion', 'off');
            engine.current = VpnSession(
              VpnPhase.connected,
              nodeId: selected,
              seconds: 2535,
              downloadKiB: 5188,
              uploadKiB: 1563,
            );
            await tester.pumpAndSettle();
            for (var i = 1; i <= 16; i++) {
              events.add(
                VpnSession(
                  VpnPhase.connected,
                  nodeId: selected,
                  seconds: 2519 + i,
                  downloadKiB: i == 16 ? 5188 : 2300 + i * i * 41 % 3500,
                  uploadKiB: i == 16 ? 1563 : 400 + i * 487 % 1100,
                ),
              );
              await tester.pump();
            }
            await tester.pumpAndSettle();
            expect(find.textContaining('00:42:15'), findsOneWidget);
            await expectLater(
              find.byType(Scaffold),
              matchesGoldenFile(
                'goldens/connected-${language.languageCode}-$width.png',
              ),
            );
            engine.current = const VpnSession(VpnPhase.disconnected);
            events.add(engine.current);
            await tester.pumpAndSettle();
          }
          await tester.tap(find.byIcon(Icons.menu_rounded));
          await tester.pumpAndSettle();
          if (width == 390) {
            await expectLater(
              find.byType(Scaffold),
              matchesGoldenFile(
                'goldens/menu-${language.languageCode}-$width.png',
              ),
            );
          }
          await tester.tap(find.byIcon(Icons.manage_accounts_outlined));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('subscription-details')), findsOneWidget);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/subscriptions-${language.languageCode}-$width.png',
            ),
          );
          if (width == 390 && language == LanguagePreference.russian) {
            final context = tester.element(
              find.byKey(const Key('subscription-details')),
            );
            final prefs = ProviderScope.containerOf(
              context,
              listen: false,
            ).read(appPreferencesProvider.notifier);
            final berry = StudioCatalog(AppLocalizations.of(context))
                .presets['preset-0']!
                .$2;
            await db.settingsDao.put(studioKey, jsonEncode(berry));
            await prefs.setTheme(ThemePreference.light);
            await tester.pumpAndSettle();
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('goldens/subscriptions-berry-light-390.png'),
            );
            await db.settingsDao.remove(studioKey);
            await prefs.setTheme(ThemePreference.dark);
            await tester.pumpAndSettle();
          }
          await tester.tap(find.byKey(const Key('close-subscription')));
          await tester.pumpAndSettle();
          if (width == 390) {
            await tester.tap(find.byIcon(Icons.menu_rounded));
            await tester.pumpAndSettle();
            final remove = find.byKey(const Key('remove-subscription'));
            await tester.ensureVisible(remove);
            await tester.pumpAndSettle();
            await tester.tap(remove);
            await tester.pumpAndSettle();
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile(
                'goldens/removal-${language.languageCode}-$width.png',
              ),
            );
            await tester.tap(
              find.text(
                language == LanguagePreference.russian ? 'Оставить' : 'Keep',
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.byIcon(Icons.menu_rounded));
            await tester.pumpAndSettle();
            await tester.ensureVisible(find.byIcon(Icons.settings_outlined));
            await tester.pumpAndSettle();
          }
          await tester.tap(find.byIcon(Icons.settings_outlined));
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(Scaffold),
            matchesGoldenFile(
              'goldens/settings-${language.languageCode}-$width.png',
            ),
          );
          if (width == 390) {
            await tester.tap(find.byIcon(Icons.palette_outlined));
            await tester.pumpAndSettle();
            await expectLater(
              find.byType(Scaffold),
              matchesGoldenFile(
                'goldens/interface-${language.languageCode}-$width.png',
              ),
            );
            await tester.tap(find.byKey(const Key('open-studio')));
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(const ValueKey('theme-tab-3')));
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(const ValueKey('preview-on')));
            await tester.pumpAndSettle();
            await expectLater(
              find.byType(Scaffold),
              matchesGoldenFile(
                'goldens/buttons-${language.languageCode}-$width.png',
              ),
            );
            await tester.binding.handlePopRoute();
            await tester.pumpAndSettle();
            await tester.tap(find.byType(BackButton));
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(const Key('settings-query')));
            await tester.pumpAndSettle();
          }
          await tester.enterText(find.byType(TextField), 'Xray');
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<EditableText>(find.byType(EditableText))
                .focusNode
                .hasFocus,
            isTrue,
          );
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          await tester.tap(find.byIcon(Icons.info_outline));
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(Scaffold),
            matchesGoldenFile(
              'goldens/about-${language.languageCode}-$width.png',
            ),
          );
          if (width == 390) {
            await tester.binding.handlePopRoute();
            await tester.pumpAndSettle();
            expect(find.text('Xray'), findsOneWidget);
          }
          await tester.tap(find.byIcon(Icons.close_rounded));
          await tester.pumpAndSettle();
          if (width == 390) {
            await tester.tap(find.byType(BackButton));
            await tester.pumpAndSettle();
            await tester.tap(find.byIcon(Icons.menu_rounded));
            await tester.pumpAndSettle();
          } else {
            final advanced = find.text(
              language == LanguagePreference.russian
                  ? 'Дополнительно'
                  : 'Advanced',
            );
            await tester.ensureVisible(advanced);
            await tester.pumpAndSettle();
            await tester.tap(advanced);
            await tester.pumpAndSettle();
            await tester.ensureVisible(find.byIcon(Icons.speed_outlined));
            await tester.pumpAndSettle();
          }
          await tester.tap(find.byIcon(Icons.speed_outlined));
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(Scaffold),
            matchesGoldenFile(
              'goldens/ping-${language.languageCode}-$width.png',
            ),
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(Duration.zero);
        }
      });
    }
  }
}
