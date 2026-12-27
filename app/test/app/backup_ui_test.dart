import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, kSecondaryMouseButton;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/backup/backup_cipher.dart';
import 'package:pvpnass/data/backup/backup_settings.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/features/home/studio_catalog.dart';
import 'package:pvpnass/features/home/welcome.dart';
import 'package:pvpnass/features/import/import_dialog.dart';
import 'package:pvpnass/features/settings/backup_files.dart';
import 'package:pvpnass/features/settings/backup_tile.dart';
import 'package:pvpnass/features/settings/settings_transfer_tile.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class _Files extends BackupFiles {
  int picks = 0;
  bool cancel = false;
  @override
  Future<Uint8List?> pick() async {
    picks++;
    return cancel
        ? null
        : (Uint8List(96)..setAll(0, [...'PVPNASS'.codeUnits, 1]));
  }

  @override
  Future<bool> save(Uint8List encrypted) => throw UnimplementedError();
}

void main() {
  test(
    'Every catalog theme and editor option survives portable validation',
    () async {
      final catalog = StudioCatalog(
        await AppLocalizations.delegate.load(const Locale('ru')),
      );
      const complete = {
        'background': 'mesh',
        'power': 'glass',
        'accent': '3aA588',
        'statusColor': 'CC00FF',
        'onColor': '001122',
        'clock': 'tech',
        'card': 'outline',
        'layout': 'aura',
        'radius': 'regular',
        'scheme': 'night',
        'buttonSize': 'large',
        'logo': 'on',
        'dynamic': 'on',
        'depth': 'off',
        'black': 'on',
        'status': 'on',
        'timer': 'off',
        'hint': 'on',
        'subscription': 'on',
        'traffic': 'on',
        'blur': 'off',
        'transparency': '33',
        'dimming': '64',
        'photoMotion': 'off',
        'photoX': '57',
        'photoY': '0',
        'photoZoom': '29',
        'gradientFrom': '142447',
        'gradientTo': '6789ab',
        'gradientAngle': '24',
        'gradientStrength': '76',
        'buttonMotion': 'on',
        'buttonArtSize': '70',
        'buttonFrame': 'free',
        'buttonBadge': 'off',
        'shortcuts': 'on',
        'quickItems': 'routes,filter,search',
        'folders': 'on',
      };
      expect(complete.keys.toSet(), ThemePackage.fields);
      final saved = {
        for (final entry in catalog.presets.entries)
          entry.key: jsonEncode(entry.value.$2),
      };
      final fields = {
        'ui.studio': jsonEncode(complete),
        'ui.themes': jsonEncode(saved),
        'ui.themeCycle': jsonEncode({
          'day': jsonEncode(complete),
          'night': jsonEncode(complete),
        }),
        'ui.buttons': jsonEncode({
          'one': jsonEncode({
            'buttonMotion': 'on',
            'buttonArtSize': '64',
            'power': 'cat',
          }),
        }),
      };
      expect(
        BackupSettings.map(
          fields,
          subscriptions: {},
          servers: {},
          selectorTargets: {},
          pictures: {},
        ),
        fields,
      );
      for (final invalid in [
        {'external': 'unexpected'},
        {'accent': 'invalid'},
        {'radius': '99999'},
        {'transparency': '101'},
        {'status': 'unknown'},
        {'buttonSize': 'file'},
      ]) {
        expect(
          () => BackupSettings.map(
            {'ui.studio': jsonEncode(invalid)},
            subscriptions: {},
            servers: {},
            selectorTargets: {},
            pictures: {},
          ),
          throwsA(BackupIssue.invalid),
        );
      }
    },
  );

  late AppDatabase db;
  late InMemorySecureStore secrets;
  late _Files files;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    secrets = InMemorySecureStore();
    files = _Files();
    addTearDown(db.close);
    await db.settingsDao.put('ui.glass', 'high');
    await db.settingsDao.put('ui.theme', 'light');
    await db.settingsDao.put('ui.language', 'russian');
  });

  Future<void> start(
    WidgetTester t, {
    Widget child = const SingleChildScrollView(child: SettingsTransferTile()),
    bool matte = false,
    bool desktop = false,
    bool small = false,
  }) async {
    final style = {...auraStyle, 'card': matte ? 'matte' : 'liquid'};
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = small
          ? const Size(320, 568)
          : desktop
          ? const Size(1024, 810)
          : const Size(390, 844);
    addTearDown(t.view.reset);
    final theme = matte ? AppTheme.light(style) : AppTheme.dark(style);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(secrets),
          backupFilesProvider.overrideWithValue(files),
          studioProvider.overrideWithValue(style),
          initialPreferencesProvider.overrideWithValue(
            const AppPreferences(
              language: LanguagePreference.russian,
              theme: ThemePreference.light,
            ),
          ),
        ],
        child: MaterialApp(
          theme: theme.copyWith(
            platform: desktop ? TargetPlatform.windows : TargetPlatform.android,
          ),
          locale: Locale(matte ? 'en' : 'ru'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, body) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(small ? 2 : 1)),
            child: body!,
          ),
          home: Scaffold(body: child),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, Finder target) async {
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    await t.tap(target);
    await t.pumpAndSettle();
  }

  Future<void> end(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
  }

  for (final matte in [false, true]) {
    testWidgets('Export warns without revealing hidden links, matte=$matte', (
      t,
    ) async {
      final key = SecretKeys.subscriptionUrl('hidden');
      const url = 'https://private.invalid/list';
      await secrets.write(key, url);
      final id = await db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(name: 'Example', urlSecretKey: key),
      );
      await db.settingsDao.put('provider.hideUrl.$id', 'on');
      await start(t, matte: matte);
      try {
        final l = AppLocalizations.of(t.element(find.byType(BackupTile)));
        final create = find.byKey(const ValueKey(BackupAction.create));
        await t.ensureVisible(create);
        await t.pumpAndSettle();
        await t.tap(create);
        await t.pump();
        await t.pump(const Duration(milliseconds: 350));
        // Защита окна включается до показа диалога, затем снимок и
        // кодирование выполняются в изолятах вне виртуального времени.
        for (
          var i = 0;
          i < 120 && find.text(l.backupHiddenUrls(1)).evaluate().isEmpty;
          i++
        ) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
          await t.pump(const Duration(milliseconds: 50));
        }
        expect(find.text(l.backupHiddenUrls(1)), findsOneWidget);
        expect(find.textContaining(url), findsNothing);
        await tap(t, find.byKey(const Key('backup-cancel')));
        expect(await db.settingsDao.get('provider.hideUrl.$id'), 'on');
      } finally {
        await end(t);
      }
    });

    testWidgets(
      'Password prompt and reset stay accessible on narrow screens, matte=$matte',
      (t) async {
        await start(t, matte: matte, small: true);
        try {
          final l = AppLocalizations.of(t.element(find.byType(BackupTile)));
          expect(find.text(l.prefsTransfer), findsOneWidget);
          final restore = find.byKey(const ValueKey(BackupAction.restore));
          await tap(t, restore);
          expect(files.picks, 1);
          final box = find.byType(SurfaceAlert);
          expect(box, findsOneWidget);
          expect(
            find.descendant(of: box, matching: find.byType(BackdropFilter)),
            matte ? findsNothing : findsOneWidget,
          );
          final field = find.byKey(const Key('backup-final'));
          expect(t.widget<TextField>(field).obscureText, isTrue);
          await t.ensureVisible(field);
          await t.enterText(field, 'too short');
          t.view.viewInsets = const FakeViewPadding(bottom: 260);
          await t.pumpAndSettle();
          await tap(t, find.byKey(const Key('backup-continue')));
          expect(find.text(l.backupBadPassword), findsOneWidget);
          t.view.resetViewInsets();
          await t.pumpAndSettle();
          await tap(t, find.byKey(const Key('backup-cancel')));
          expect(await db.settingsDao.get('ui.theme'), 'light');
          final reset = find.byKey(const ValueKey(BackupAction.reset));
          await tap(t, reset);
          expect(find.text(l.backupResetKeep), findsOneWidget);
          await tap(t, find.byKey(const Key('backup-cancel')));
          expect(await db.settingsDao.get('ui.theme'), 'light');
          await tap(t, reset);
          await tap(t, find.byKey(const Key('backup-continue')));
          expect(await db.settingsDao.get('ui.theme'), isNull);
          expect(await db.settingsDao.get('ui.language'), 'russian');
          final container = ProviderScope.containerOf(
            t.element(find.byType(BackupTile)),
            listen: false,
          );
          expect(
            container.read(appPreferencesProvider).theme,
            ThemePreference.dark,
          );
          expect(
            container.read(appPreferencesProvider).language,
            LanguagePreference.russian,
          );
          expect(t.takeException(), isNull);
        } finally {
          await end(t);
        }
      },
    );
  }

  for (final desktop in [false, true]) {
    testWidgets(
      'Empty welcome field offers recovery via context menu, desktop=$desktop',
      (t) async {
        files.cancel = true;
        await start(
          t,
          desktop: desktop,
          child: WelcomeScreen(onImport: (_, [text]) async {}),
        );
        try {
          final field = find.byKey(const Key('welcome-link'));
          final l = AppLocalizations.of(t.element(field));
          expect(find.text(l.backupShort), findsNothing);
          expect(find.byType(BackupTile), findsNothing);
          if (desktop) {
            await t.tap(
              field,
              kind: PointerDeviceKind.mouse,
              buttons: kSecondaryMouseButton,
            );
          } else {
            await t.longPress(field);
          }
          await t.pumpAndSettle();
          expect(find.text(l.backupShort), findsOneWidget);
          await tap(t, find.text(l.backupShort));
          expect(files.picks, 1);
          expect(field, findsOneWidget);
          expect(t.takeException(), isNull);
        } finally {
          await end(t);
        }
      },
    );
  }

  testWidgets('Restore is also available in the subscription confirmation', (
    t,
  ) async {
    files.cancel = true;
    await start(
      t,
      child: const ImportDialog(
        initial: 'https://test.invalid/list',
        subscriptionOnly: true,
      ),
    );
    try {
      await tap(t, find.byKey(const Key('backup-from-import')));
      expect(files.picks, 1);
      expect(find.byType(ImportDialog), findsOneWidget);
    } finally {
      await end(t);
    }
  });

  test(
    'Picker verifies a growing stream before asking for the password',
    () async {
      await expectLater(
        BackupFiles.readStream(Stream.value([0, 1])),
        throwsA(BackupIssue.invalid),
      );
      final part = Uint8List(1024 * 1024);
      await expectLater(
        BackupFiles.readStream(Stream.fromIterable(List.filled(33, part))),
        throwsA(BackupIssue.tooLarge),
      );
    },
  );
}
