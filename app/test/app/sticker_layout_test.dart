import 'dart:convert';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/themes/telegram_stickers.dart';
import 'package:pvpnass/features/home/sticker_picker.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

Future<Uint8List> _sample() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawPaint(Paint()..color = const Color(0xff37b1da));
  final picture = recorder.endRecording();
  final image = await picture.toImage(64, 64);
  try {
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    return png!.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
  } finally {
    image.dispose();
    picture.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('Inter');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/inter/Inter-$weight.ttf'));
    }
    await font.load();
  });

  late AppDatabase db;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('ui.motion', 'off');
  });
  tearDown(() => db.close());
  void check(String label, WidgetTesterCallback test) {
    testWidgets(label, (t) async {
      try {
        await test(t);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(Duration.zero);
      }
    });
  }

  for (final (width, height, scale, code) in [
    (390.0, 844.0, 1.0, 'ru'),
    (320.0, 568.0, 2.0, 'ru'),
    (320.0, 568.0, 2.0, 'en'),
  ]) {
    check('sticker grid keeps its origin and selected phase $code $scale', (
      t,
    ) async {
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(width, height);
      addTearDown(t.view.reset);
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final sample = await t.runAsync(_sample);
      final source = PublicStickerGateway(
        fetch: (_, limit) async {
          if (limit != PublicStickerGateway.metadataLimit) return sample!;
          return utf8.encode(
            jsonEncode({
              'name': 'Demo_set',
              'title': 'Demo',
              'stickers': [
                for (var i = 0; i < 48; i++)
                  {'fileId': 'item$i', 'thumbnailFileId': 'thumb$i'},
              ],
            }),
          );
        },
      );
      final locale = Locale(code);
      final l = await AppLocalizations.delegate.load(locale);
      const shell = Key('shell');
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            studioProvider.overrideWithValue(auraStyle),
          ],
          child: MaterialApp(
            locale: locale,
            theme: AppTheme.dark(auraStyle),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const SizedBox(key: shell),
          ),
        ),
      );
      final result = Navigator.of(t.element(find.byKey(shell))).push(
        MaterialPageRoute<Map<String, String>>(
          builder: (_) => StickerPicker(initial: 'Demo_set', gateway: source),
        ),
      );
      await t.pumpAndSettle();
      Finder key(String name) => find.byKey(Key('sticker-$name'));
      Future<void> tap(String name) async {
        await t.ensureVisible(key(name));
        await t.pumpAndSettle();
        await t.tap(key(name));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }

      await tap('load');
      expect(find.text(l.nativeStickerEmpty), findsOneWidget);
      expect(find.text(l.studioTelegramPick), findsOneWidget);
      expect(key('all'), findsNothing);
      await t.ensureVisible(key('item-0'));
      await t.pumpAndSettle();
      await t.tap(key('item-0'));
      // На коротком экране панель состояний прокручивается вместе с сеткой.
      // Возвращаемся к началу, пока декодируется выбранный стикер.
      final scroll = find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Scrollable),
      );
      t.state<ScrollableState>(scroll.first).position.jumpTo(0);
      await t.pump();
      for (var i = 0; i < 60 && key('all').evaluate().isEmpty; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)),
        );
        await t.pump(const Duration(milliseconds: 80));
      }
      expect(key('all'), findsOneWidget);
      await t.ensureVisible(key('phase-off'));
      await t.pumpAndSettle();
      Offset gridStart() => scale == 1
          ? t.getTopLeft(key('item-0'))
          : t.getBottomLeft(find.text(l.studioTelegramPick));
      final origin = gridStart();
      // ensureVisible выровнял бы каждый элемент по верхнему краю экрана,
      // сдвинув список в самом тесте при разной длине подписей.
      await t.tap(key('phase-busy'));
      await t.pumpAndSettle();
      expect(find.text(l.nativeStickerEmpty), findsOneWidget);
      expect(key('all'), findsNothing);
      expect(gridStart(), origin);
      await t.tap(key('phase-off'));
      await t.pumpAndSettle();
      expect(gridStart(), origin);
      expect(find.text(l.nativeStickerEmpty), findsNothing);
      await tap('all');
      await tap('phase-on');
      await tap('clear');
      await tap('phase-busy');
      await tap('save');
      final selected = (await result)!;
      expect(selected.keys, ['busy', 'off']);
      expect(selected.values.toSet(), hasLength(1));
    });
  }
}
