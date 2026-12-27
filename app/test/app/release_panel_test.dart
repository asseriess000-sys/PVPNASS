import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app_updates.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/updates/installer.dart';
import 'package:pvpnass/data/updates/recovery.dart';
import 'package:pvpnass/data/updates/releases.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/about_panel.dart';
import 'package:pvpnass/features/settings/release_panel.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

class _RecoveryEngine implements ManagedSwitchEngine {
  @override
  int stopEpoch = 3;
  final calls = <(int, int)>[];

  @override
  VpnSession get current => const VpnSession(VpnPhase.disconnected);
  @override
  Stream<VpnSession> get changes => const Stream.empty();
  @override
  void connectForSwitch(int nodeId, int stopEpoch) =>
      calls.add((nodeId, stopEpoch));
  @override
  void connect(int nodeId) => fail('Missing stop epoch');
  @override
  void disconnect() => fail('Unexpected stop');
  @override
  void disconnectForSwitch() => fail('Unexpected switch');
  @override
  Future<VpnError?> validateSwitch(int nodeId) => fail('Unexpected switch');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late String notes;
  setUpAll(() async {
    notes = await rootBundle.loadString(
      'assets/releases/1.0.6.md',
      cache: false,
    );
    final font = FontLoader('Inter');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/inter/Inter-$weight.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  Future<void> start(
    WidgetTester tester,
    Size size, {
    String language = 'ru',
    bool busy = false,
    bool light = false,
    bool installed = false,
    String installedVersion = '1.0.6',
    int? progress,
    String? error,
    bool stalePackage = false,
    String? body,
    int? bytes,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    final asset = ReleaseAsset(
      ReleaseVersion.parse('1.0.6')!,
      'PVPNASS-1.0.6-android-arm64-v8a.apk',
      'a' * 64,
      Uri.https('example.invalid', '/file'),
      notes: body ?? notes,
      size: bytes,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          studioProvider.overrideWithValue(auraStyle),
          glassQualityProvider.overrideWithBuild(
            (_, _) => GlassQuality.balanced,
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(language),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: (light ? AppTheme.light() : AppTheme.dark()).copyWith(
            platform: size.width < 600
                ? TargetPlatform.android
                : TargetPlatform.windows,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => installed
                      ? showWhatsNew(context, installedVersion)
                      : showDialog<void>(
                          context: context,
                          builder: (ctx) => ReleasePanel(
                            asset: asset,
                            current: '1.0.5',
                            notes: asset.notes,
                            onClose: () => Navigator.pop(ctx),
                            onInstall: () => fail('unexpected install'),
                            onDownload: () => fail('unexpected browser'),
                            busy: busy,
                            progress: progress,
                            stalePackage: stalePackage,
                            error: stalePackage
                                ? AppLocalizations.of(ctx).releaseChannelChanged
                                : error,
                          ),
                        ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // У каждой проверки своя зона тестовых часов. Future из кэша
    // предыдущего теста может завершиться уже после pumpAndSettle.
    if (installed) rootBundle.evict('assets/releases/$installedVersion.md');
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  for (final language in ['ru', 'en']) {
    testWidgets('changed Android asset closes before reselection ($language)', (
      tester,
    ) async {
      await start(
        tester,
        const Size(360, 740),
        language: language,
        bytes: 61427870,
        stalePackage: true,
      );
      final ctx = tester.element(find.byType(ReleasePanel));
      final l = AppLocalizations.of(ctx);
      expect(find.text(l.releaseChannelChanged), findsOneWidget);
      expect(find.text(l.releaseAndroidRetry), findsNothing);
      await tester.ensureVisible(find.text(l.releaseDetails));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.releaseDetails).hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(SelectableText), findsNWidgets(2));
      expect(find.text(l.updateDownload), findsNothing);
      await tester.tap(
        find.text(MaterialLocalizations.of(ctx).closeButtonLabel),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ReleasePanel), findsNothing);
    });
  }
  for (final choice in ['later', 'stop', 'confirm']) {
    testWidgets(
      'cancelled installer accepts only a manual reconnect ($choice)',
      (tester) async {
        const channel = MethodChannel('pvpnass/vpn');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        final platform = <String>[];
        messenger.setMockMethodCallHandler(channel, (call) async {
          platform.add(call.method);
          return {'phase': 'disconnected', 'sessionSeq': 91, 'stopEpoch': 3};
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        final engine = _RecoveryEngine();
        final (db, node, offer) = (await tester.runAsync(() async {
          final database = AppDatabase(NativeDatabase.memory());
          final id = await database.serverNodesDao.insert(
            ServerNodesCompanion.insert(
              stableKey: 'server',
              name: 'Server',
              protocol: 'socks',
              address: 'example.invalid',
              port: 1080,
              rawSource: 'socks://example.invalid:1080',
            ),
          );
          await database.settingsDao.put('vpn.selectedNodeId', id.toString());
          final offer = await ReleaseRecovery.cancelledInstaller(database, {
            'node': id,
            'active': true,
            'beta': false,
            'fingerprint': await releaseFingerprint(database),
            'sessionSeq': 91,
            'stopEpoch': 3,
          });
          return (database, id, offer!);
        }))!;
        addTearDown(db.close);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              studioProvider.overrideWithValue(auraStyle),
              glassQualityProvider.overrideWithBuild(
                (_, _) => GlassQuality.balanced,
              ),
              vpnEngineProvider.overrideWithValue(engine),
              appDatabaseProvider.overrideWithValue(db),
              appVersionProvider.overrideWithValue('1.0.9'),
              appBuildProvider.overrideWithValue('2018'),
            ],
            child: MaterialApp(
              locale: const Locale('ru'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              theme: AppTheme.dark().copyWith(platform: TargetPlatform.android),
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () =>
                        showReleaseRecovery(context, cancellation: offer),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Установка отменена'), findsOneWidget);
        expect(engine.calls, isEmpty);
        if (choice == 'stop') engine.stopEpoch++;
        await tester.tap(
          find.text(choice == 'later' ? 'Позже' : 'Подключиться снова'),
        );
        await tester.pumpAndSettle();
        expect(engine.calls, choice == 'confirm' ? [(node, 3)] : isEmpty);
        expect(platform, everyElement('state'));
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets(
    'update details include the channel, actual size and retry action',
    (tester) async {
      await start(
        tester,
        const Size(360, 640),
        bytes: 43500000,
        error: 'retry',
      );
      expect(find.text('Стабильная версия · 43,5 МБ'), findsOneWidget);
      expect(find.text('Проверить и повторить').hitTestable(), findsOneWidget);
    },
  );

  testWidgets(
    'preview toggle is off by default, persists and immediately invalidates an offer',
    (tester) async {
      final db = (await tester.runAsync(() async {
        final database = AppDatabase(NativeDatabase.memory());
        await database.settingsDao.put('updates.auto', 'off');
        return database;
      }))!;
      addTearDown(db.close);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 680);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final file = 'PVPNASS-1.0.9-beta.10-$platformAsset';
      Future<void> startSettings() async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              studioProvider.overrideWithValue(auraStyle),
              glassQualityProvider.overrideWithBuild(
                (_, _) => GlassQuality.balanced,
              ),
              appDatabaseProvider.overrideWithValue(db),
              appVersionProvider.overrideWithValue('1.0.9'),
              appBuildProvider.overrideWithValue('2019'),
              releasesProvider.overrideWithValue(
                (_) async => [
                  {
                    'tag_name': 'v1.0.9-beta.10',
                    'draft': false,
                    'prerelease': true,
                    'assets': [
                      {
                        'name': file,
                        'size': 36500000,
                        'state': 'uploaded',
                        'digest': 'sha256:${"f" * 64}',
                        'browser_download_url':
                            'https://github.com/$releaseRepo/releases/download/v1.0.9-beta.10/$file',
                      },
                    ],
                  },
                ],
              ),
            ],
            child: MaterialApp(
              locale: const Locale('ru'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              theme: AppTheme.dark().copyWith(platform: TargetPlatform.android),
              home: const Scaffold(
                body: SingleChildScrollView(child: UpdatePanel()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await startSettings();
      final beta = find.byKey(const Key('updates.beta'));
      expect(tester.widget<SwitchListTile>(beta).value, false);
      expect(find.text('Получать бета-версии'), findsOneWidget);
      expect(find.textContaining('1.0.9-beta.2'), findsOneWidget);
      expect(find.text('Проверить обновления'), findsOneWidget);
      expect(find.byType(OptionHelpButton), findsNWidgets(2));
      await tester.ensureVisible(beta);
      await tester.pumpAndSettle();
      await tester.tap(beta);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(beta).value, true);
      expect(find.textContaining('1.0.9-beta.10'), findsOneWidget);
      expect(find.textContaining('36,5 МБ'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await startSettings();
      expect(tester.widget<SwitchListTile>(beta).value, true);
      await tester.ensureVisible(beta);
      await tester.pumpAndSettle();
      await tester.tap(beta);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(beta).value, false);
      expect(find.textContaining('1.0.9-beta.10'), findsNothing);
      expect(
        find.textContaining('следующей подходящей стабильной'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  for (final (label, check, warning) in <(String, InstallPrompt, String)>[
    (
      'active',
      (active: true, access: true, lockdown: false, proxy: false),
      'трафик может идти напрямую',
    ),
    (
      'lockdown',
      (active: true, access: false, lockdown: true, proxy: false),
      'блокировка трафика без VPN',
    ),
    (
      'proxy',
      (active: true, access: false, lockdown: false, proxy: true),
      'прокси может остановиться',
    ),
    (
      'inactive',
      (active: false, access: false, lockdown: false, proxy: false),
      'останется выключенным',
    ),
  ]) {
    testWidgets('confirmation describes $label and lets the user defer', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 520);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.75;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await start(tester, const Size(320, 520));
      final context = tester.element(find.byType(ReleasePanel));
      final answer = confirmInstallRelease(context, check);
      await tester.pumpAndSettle();
      expect(find.textContaining(warning), findsOneWidget);
      expect(
        find.textContaining('разрешите установку'),
        check.access ? findsOneWidget : findsNothing,
      );
      final later = find.byKey(const Key('release-later'));
      await tester.ensureVisible(later);
      await tester.pumpAndSettle();
      await tester.tap(later);
      await tester.pumpAndSettle();
      expect(await answer, false);
    });
  }

  for (final width in [390, 1100]) {
    testWidgets('update $width keeps controls in view while scrolling', (
      tester,
    ) async {
      final phone = width == 390;
      await start(
        tester,
        Size(width.toDouble(), phone ? 844 : 720),
        language: phone ? 'ru' : 'en',
        light: !phone,
        bytes: 43500000,
      );
      final button = find.text(
        phone ? 'Скачать обновление' : 'Update to v1.0.6',
      );
      expect(
        find.text(
          phone ? 'Стабильная версия · 43,5 МБ' : 'Stable release · 43.5 MB',
        ),
        findsOneWidget,
      );
      expect(button.hitTestable(), findsOneWidget);
      expect(find.text('v1.0.5'), findsOneWidget);
      expect(find.text('v1.0.6'), findsOneWidget);
      expect(find.text(phone ? 'Новое' : 'New'), findsOneWidget);
      expect(find.text(phone ? 'New' : 'Новое'), findsNothing);
      final before = tester.getCenter(button);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/update-${phone ? "ru" : "en"}-$width.png'),
      );
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -800),
      );
      await tester.pumpAndSettle();
      expect(tester.getCenter(button), before);
      // Число строк в описании выпуска меняется. На узком экране
      // после одного свайпа раздел может ещё быть под кнопкой установки.
      final details = find.text(
        phone ? 'Файл и проверка' : 'File and verification',
      );
      await tester.ensureVisible(details);
      await tester.pumpAndSettle();
      expect(details.hitTestable(), findsOneWidget);
      expect(tester.getCenter(button), before);
      await tester.tap(details);
      await tester.pumpAndSettle();
      expect(find.textContaining('SHA-256', findRichText: true), findsWidgets);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(ReleasePanel), findsNothing);
    });
  }

  testWidgets('current notes are available offline without an install button', (
    tester,
  ) async {
    await start(tester, const Size(390, 844), installed: true);
    expect(find.text('Что нового'), findsOneWidget);
    expect(find.text('Улучшения'), findsOneWidget);
    expect(find.text('Исправления'), findsOneWidget);
    expect(find.text('v1.0.6'), findsOneWidget);
    expect(find.text('Обновить до v1.0.6'), findsNothing);
  });
  for (final language in ['ru', 'en']) {
    testWidgets(
      'bundled 1.0.8 notes match the selected language in $language',
      (tester) async {
        await start(
          tester,
          const Size(390, 844),
          installed: true,
          installedVersion: '1.0.8',
          language: language,
        );
        expect(find.text('v1.0.8'), findsOneWidget);
        expect(
          find.textContaining('Резервная копия', findRichText: true),
          language == 'ru' ? findsOneWidget : findsNothing,
        );
        expect(
          find.textContaining('Encrypted backup', findRichText: true),
          language == 'en' ? findsOneWidget : findsNothing,
        );
        expect(
          find.text(
            language == 'ru' ? 'Обновить до v1.0.8' : 'Update to v1.0.8',
          ),
          findsNothing,
        );
      },
    );

    testWidgets('bundled 1.0.7 notes open offline in $language', (
      tester,
    ) async {
      await start(
        tester,
        const Size(390, 844),
        installed: true,
        installedVersion: '1.0.7',
        language: language,
      );
      final russian = language == 'ru';
      final local = russian
          ? 'Просмотр конфигурации Xray'
          : 'Xray configuration preview';
      final other = russian
          ? 'Xray configuration preview'
          : 'Просмотр конфигурации Xray';
      expect(find.text('v1.0.7'), findsOneWidget);
      expect(find.textContaining(local, findRichText: true), findsOneWidget);
      expect(find.textContaining(other, findRichText: true), findsNothing);
      expect(find.textContaining('UTF-16', findRichText: true), findsOneWidget);
      expect(find.text(russian ? 'Улучшения' : 'Improvements'), findsOneWidget);
      expect(find.text(russian ? 'Исправления' : 'Fixes'), findsOneWidget);
      expect(
        find.text(russian ? 'Обновить до v1.0.7' : 'Update to v1.0.7'),
        findsNothing,
      );
    });
  }

  testWidgets('progress and cancel remain available on a short screen', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await start(tester, const Size(320, 480), busy: true, progress: 43);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      .43,
    );
    expect(find.textContaining('43%'), findsOneWidget);
    await tester.ensureVisible(find.byType(TextButton).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextButton).last);
    await tester.pumpAndSettle();
    expect(find.byType(ReleasePanel), findsNothing);
  });
  testWidgets('legacy release in landscape shows the hint, error and retry', (
    tester,
  ) async {
    await start(tester, const Size(640, 320), body: '', error: 'retry');
    expect(find.textContaining('SHA-256'), findsOneWidget);
    expect(find.text('retry'), findsOneWidget);
    final button = find.text('Обновить до v1.0.6');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(button.hitTestable(), findsOneWidget);
  });
}
