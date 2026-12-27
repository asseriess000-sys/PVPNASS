import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/features/subscriptions/fallback_editor.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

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

  for (final (language, matte, android) in [
    ('en', true, false),
    ('ru', false, false),
    ('en', false, true),
    ('ru', true, true),
  ]) {
    testWidgets(
      'fallback editor $language, matte $matte, Android $android, 320x568 at 200%',
      (t) async {
        const primary = 'https://panel.example.invalid/main.txt';
        const alt = 'https://panel.example.invalid/alternate.txt';
        const key = 'example';
        final db = AppDatabase(NativeDatabase.memory());
        await db.settingsDao.put('ui.motion', 'off');
        final id = await db.subscriptionsDao.insert(
          SubscriptionsCompanion.insert(name: 'Example', urlSecretKey: key),
        );
        final row = (await db.subscriptionsDao.byId(id))!;
        final secrets = InMemorySecureStore();
        await secrets.write(key, primary);
        final repository = SubscriptionRepository(
          db: db,
          secrets: secrets,
          client: SubscriptionClient(
            appVersion: '1.0.8',
            osName: android ? 'Android' : 'Windows',
            identity: () async => fail('No device requests allowed'),
            directAdapter: (_) => fail('No network requests allowed'),
          ),
        );
        t.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(320, 568);
        addTearDown(t.view.reset);
        final style = {...auraStyle, if (matte) 'card': 'matte'};
        Finder by(String id) => find.byKey(Key(id));
        Future<void> tap(Finder item) async {
          await t.ensureVisible(item);
          await t.pumpAndSettle();
          await t.tap(item);
          await t.pumpAndSettle();
        }

        Future<void> open() async {
          await tap(by('subscription-fallback'));
          expect(find.byType(PrivateDisplay), findsOneWidget);
          expect(find.byType(SurfaceAlert), findsOneWidget);
          expect(find.text('panel.example.invalid'), findsOneWidget);
          expect(find.textContaining('alternate.txt'), findsNothing);
          expect(find.textContaining('main.txt'), findsNothing);
        }

        Future<void> save() async {
          await tap(by('fallback-save'));
          await t.pump(const Duration(seconds: 6));
          await t.pumpAndSettle();
        }

        try {
          await t.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                studioProvider.overrideWithValue(style),
              ],
              child: MaterialApp(
                locale: Locale(language),
                theme: matte ? AppTheme.light(style) : AppTheme.dark(style),
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: const TextScaler.linear(2)),
                  child: child!,
                ),
                home: Scaffold(
                  body: ListView(
                    children: [
                      FallbackAddressTile(
                        source: row,
                        repository: repository,
                        enabled: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          await open();
          final ctx = t.element(find.byType(SurfaceAlert));
          final labels = AppLocalizations.of(ctx);
          final cancel = MaterialLocalizations.of(ctx).cancelButtonLabel;
          expect(find.text(labels.fallbackAutomatic), findsOneWidget);
          await tap(by('fallback-manual'));
          final field = by('fallback-input');
          final entry = t.widget<TextField>(field);
          expect(entry.obscureText, isTrue);
          expect(entry.enableSuggestions, isFalse);
          expect(entry.enableIMEPersonalizedLearning, isFalse);
          expect(entry.controller!.text, isEmpty);
          await t.enterText(
            field,
            android ? 'https://localhost/list' : 'https://another.invalid/list',
          );
          t.view.viewInsets = const FakeViewPadding(bottom: 206);
          await t.pumpAndSettle();
          await tap(by('fallback-save'));
          expect(
            find.text(
              android ? labels.fallbackAndroidInvalid : labels.fallbackInvalid,
            ),
            findsOneWidget,
          );
          expect(await secrets.contains(FallbackUrl.key(key)), isFalse);
          await t.ensureVisible(field);
          await t.enterText(field, alt);
          t.view.resetViewInsets();
          await t.pumpAndSettle();
          await save();
          expect(
            (await repository.fallbackStatus(row)).mode,
            FallbackMode.manual,
          );
          await open();
          expect(find.text(labels.fallbackPersonal), findsOneWidget);
          await tap(by('fallback-manual'));
          expect(t.widget<TextField>(field).controller!.text, isEmpty);
          await tap(find.text(cancel));
          expect(
            (await repository.fallbackStatus(row)).mode,
            FallbackMode.manual,
          );
          await open();
          await tap(by('fallback-disabled'));
          await save();
          expect(
            (await repository.fallbackStatus(row)).mode,
            FallbackMode.disabled,
          );
          await open();
          await tap(by('fallback-automatic'));
          await save();
          expect(
            (await repository.fallbackStatus(row)).mode,
            FallbackMode.automatic,
          );
          expect(await secrets.contains(FallbackUrl.key(key)), isFalse);
          expect(await secrets.read(key), primary);
          if (android) {
            await open();
            await tap(by('fallback-manual'));
            await t.enterText(
              field,
              'https://backup.example.invalid/hidden-path?key=private-value',
            );
            await tap(by('fallback-save'));
            expect(find.text(labels.fallbackApproveTitle), findsOneWidget);
            expect(find.text('backup.example.invalid'), findsOneWidget);
            // Под диалогом остаётся закрытое поле. Значение в контроллере
            // нужно для исправления ссылки в случае отмены.
            expect(t.widget<TextField>(field).obscureText, isTrue);
            final question = find.ancestor(
              of: by('fallback-approve'),
              matching: find.byType(SurfaceAlert),
            );
            expect(question, findsOneWidget);
            for (final sensitive in [
              'hidden-path',
              'private-value',
              'main.txt',
            ]) {
              expect(
                find.descendant(
                  of: question,
                  matching: find.textContaining(sensitive),
                ),
                findsNothing,
              );
            }
            await tap(by('fallback-decline'));
            expect(await secrets.contains(FallbackUrl.key(key)), isFalse);
            await tap(by('fallback-save'));
            await tap(by('fallback-approve'));
            await t.pump(const Duration(seconds: 6));
            await t.pumpAndSettle();
            expect(
              (await repository.fallbackStatus(row)).otherDomain,
              'backup.example.invalid',
            );
            await open();
            expect(find.text('backup.example.invalid'), findsOneWidget);
            expect(find.textContaining('hidden-path'), findsNothing);
            expect(find.textContaining('private-value'), findsNothing);
            await tap(by('fallback-disabled'));
            await save();
            expect((await repository.fallbackStatus(row)).otherDomain, isNull);
          }
          await secrets.write(key, 'http://panel.example.invalid/list');
          await tap(by('subscription-fallback'));
          expect(find.text(labels.fallbackUnavailable), findsOneWidget);
          expect(by('fallback-manual'), findsNothing);
          expect(by('fallback-save'), findsNothing);
          await tap(find.text(cancel));
          expect(t.takeException(), isNull);
        } finally {
          await t.pumpWidget(const SizedBox.shrink());
          await t.pump(Duration.zero);
          await db.close();
          await t.pump(Duration.zero);
        }
      },
    );
  }
}
