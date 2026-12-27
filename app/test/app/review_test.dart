import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/features/home/server_folders.dart';
import 'package:pvpnass/features/home/server_tile.dart';
import 'package:pvpnass/features/settings/log_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';

void main() {
  late AppDatabase db;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('ui.motion', 'off');
  });
  tearDown(() => db.close());
  Future<void> start(WidgetTester t, {bool ru = false, int count = 2}) async {
    final sid = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(
        name: 'North — Example',
        urlSecretKey: 'example',
        announce: const Value(
          'First\nSecond\nThird\nFourth\nFifth\nSixth\nSeventh',
        ),
        totalBytes: const Value(10485760),
        downloadBytes: const Value(5242880),
        neverExpires: const Value(true),
      ),
    );
    await db.transaction(() async {
      for (var i = 0; i < count; i++) {
        await db.serverNodesDao.insert(
          ServerNodesCompanion.insert(
            subscriptionId: Value(sid),
            stableKey: 'id$i',
            name: '🇪🇺 LTE · Fast route $i — Long name with several words',
            protocol: 'socks',
            address: 'a$i.invalid',
            port: 1080,
            rawSource: 'socks://a$i.invalid:1080',
          ),
        );
      }
    });
    await db.settingsDao.put(SubscriptionRepository.selectedNodeKey, '1');
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          initialPreferencesProvider.overrideWithValue(
            AppPreferences(
              language: ru
                  ? LanguagePreference.russian
                  : LanguagePreference.english,
            ),
          ),
        ],
        child: const PvpnassApp(),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<void> end(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
  }

  testWidgets(
    'phone row measures only itself, undo works after favorite disappears',
    (t) async {
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      await start(t);
      try {
        await tap(t, find.byKey(const Key('favorite-current')));
        expect((await db.serverNodesDao.byId(1))!.isFavorite, isTrue);
        await tap(t, find.text('Undo'));
        expect((await db.serverNodesDao.byId(1))!.isFavorite, isFalse);
        await tap(t, find.byKey(const Key('server-picker')));
        await tap(t, find.byKey(const ValueKey('ping-node-2')));
        final tiles = t
            .widgetList<ServerTile>(find.byType(ServerTile))
            .toList();
        expect(tiles.first.delay, isNull);
        expect(tiles.last.delay, isNotNull);
        expect(
          await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
          '1',
        );
        await tap(
          t,
          find.descendant(
            of: find.byType(ServerTile).last,
            matching: find.byIcon(Icons.favorite_rounded),
          ),
        );
        await tap(t, find.text('Favorites'));
        expect(find.byType(ServerTile), findsOneWidget);
        await tap(t, find.byIcon(Icons.favorite_rounded));
        expect(find.byType(ServerTile), findsNothing);
        await tap(t, find.text('Undo'));
        expect(find.byType(ServerTile), findsOneWidget);
        expect(t.widget<ServerTile>(find.byType(ServerTile)).row.id, 2);
      } finally {
        await end(t);
      }
    },
  );
  testWidgets(
    'search focus and server folder edits from Settings persist across views',
    (t) async {
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      await start(t);
      try {
        await tap(t, find.byIcon(Icons.menu_rounded));
        await tap(t, find.byIcon(Icons.settings_outlined));
        await tap(t, find.byKey(const Key('settings-query')));
        for (final q in ['f', 'fo', 'fol', 'folder']) {
          t.testTextInput.enterText(q);
          await t.pumpAndSettle();
          expect(
            t
                .widget<EditableText>(find.byType(EditableText))
                .focusNode
                .hasFocus,
            isTrue,
          );
        }
        await tap(t, find.byIcon(Icons.palette_outlined));
        await tap(t, find.byKey(const Key('settings-folders')));
        await tap(t, find.widgetWithText(FilterChip, 'Favorites'));
        await tap(t, find.byKey(const Key('apply-server-view')));
        expect(await db.settingsDao.get('ui.hiddenTabs'), '1');
        await tap(t, find.byType(BackButton));
        expect(find.text('folder'), findsOneWidget);
        await tap(t, find.byType(BackButton));
        await tap(t, find.byKey(const Key('server-picker')));
        expect(find.text('Favorites'), findsNothing);
      } finally {
        await end(t);
      }
    },
  );
  testWidgets('view and rename a middle folder without moving it', (t) async {
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    await db.settingsDao.put(
      folderKey,
      '{"First":[1],"Middle":[2],"Last":[1]}',
    );
    await start(t);
    try {
      await tap(t, find.byKey(const Key('server-picker')));
      await tap(t, find.byKey(const Key('folder-menu')));
      await tap(t, find.widgetWithText(CheckedPopupMenuItem<int>, 'Middle'));
      await tap(t, find.byIcon(Icons.edit_outlined));
      await t.enterText(find.byType(TextFormField), 'Renamed');
      await tap(t, find.text('Save'));
      final folders = decodeFolders(await db.settingsDao.get(folderKey));
      expect(folders.keys, ['First', 'Renamed', 'Last']);
      expect(t.widget<ServerTile>(find.byType(ServerTile)).row.id, 2);
    } finally {
      await end(t);
    }
  });

  for (final (w, h, scale) in [
    (320, 568, 2.0),
    (390, 844, 1.3),
    (680, 480, 1.0),
    (900, 540, 2.0),
    (1280, 720, 1.0),
  ]) {
    testWidgets('RU navigation and long captions ${w}x$h $scale', (t) async {
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(w.toDouble(), h.toDouble());
      addTearDown(t.view.reset);
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await start(t, ru: true);
      try {
        expect(t.takeException(), isNull);
        if (w < 680) await tap(t, find.byKey(const Key('server-picker')));
        if (w >= 680 && w < 900) {
          await tap(t, find.byIcon(Icons.search));
        }
        await tap(t, find.byKey(const Key('server-search')));
        await t.enterText(find.byKey(const Key('server-search')), 'route 1');
        await t.pumpAndSettle();
        expect(find.byType(ServerTile), findsOneWidget);
        await tap(
          t,
          find.byIcon(w < 680 ? Icons.swap_vert_rounded : Icons.sort),
        );
        await tap(t, find.byKey(const Key('apply-server-view')));
        if (w < 680) await tap(t, find.byKey(const Key('back-home')));
        if (w < 680) await tap(t, find.byIcon(Icons.menu_rounded));
        await tap(t, find.byIcon(Icons.settings_outlined));
        expect(t.takeException(), isNull);
      } finally {
        await end(t);
      }
    });
  }

  testWidgets('1000 servers, filter by name, clear and reach last row', (
    t,
  ) async {
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1100, 720);
    addTearDown(t.view.reset);
    await start(t, count: 1000);
    try {
      final search = find.byKey(const Key('server-search'));
      await t.enterText(search, 'route 999');
      await t.pumpAndSettle();
      expect(t.widget<ServerTile>(find.byType(ServerTile)).row.id, 1000);
      await tap(t, find.byIcon(Icons.close));
      await t.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -150000),
      );
      await t.pumpAndSettle();
      expect(t.widget<ServerTile>(find.byType(ServerTile).last).row.id, 1000);
    } finally {
      await end(t);
    }
  });

  testWidgets(
    'filtered log preview can be cancelled and copies only reviewed lines',
    (t) async {
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 640);
      addTearDown(t.view.reset);
      String? copied;
      String? saved;
      const picker = MethodChannel('miguelruivo.flutter.plugins.filepicker');
      final messenger = t.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        })
        ..setMockMethodCallHandler(picker, (call) async {
          expect(call.method, 'save');
          final args = call.arguments as Map;
          expect(args['fileName'], 'pvpnass.log');
          saved = utf8.decode(args['bytes'] as List<int>);
          return 'pvpnass.log';
        });
      addTearDown(() {
        messenger
          ..setMockMethodCallHandler(SystemChannels.platform, null)
          ..setMockMethodCallHandler(picker, null);
      });
      await t.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.dark(),
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: LogView(
              readEntries: () async => [
                '2026-01-02T03:04:05.001 INFO  Ready',
                '2026-01-02T03:04:05.005 ERROR Failed https://sample.invalid/private 192.0.2.3 [2001:db8::1]',
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      try {
        await t.enterText(find.byType(TextField), 'not-in-log');
        await t.pumpAndSettle();
        expect(find.text('No matching log entries'), findsOneWidget);
        for (final id in ['copy-logs', 'export-logs']) {
          expect(t.widget<IconButton>(find.byKey(Key(id))).onPressed, isNull);
        }
        await t.enterText(find.byType(TextField), 'failed');
        await t.pumpAndSettle();
        await tap(t, find.byKey(const Key('export-logs')));
        expect(find.text('Log preview'), findsOneWidget);
        await tap(t, find.byType(BackButton));
        expect(copied, isNull);
        expect(saved, isNull);
        await tap(t, find.byKey(const Key('copy-logs')));
        expect(copied, isNull);
        final shown = t
            .widget<SelectableText>(find.byType(SelectableText))
            .data!;
        expect(shown, '2026-01-02T03:04:05.005 ERROR Failed *** *** [***]');
        await tap(t, find.byKey(const Key('confirm-report')));
        expect(copied, shown);
        await tap(t, find.byKey(const Key('export-logs')));
        expect(saved, isNull);
        await tap(t, find.byKey(const Key('confirm-report')));
        expect(saved, shown);
      } finally {
        await end(t);
      }
    },
  );
}
