import 'dart:convert';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/themes/draft_pictures.dart';
import 'package:pvpnass/data/themes/telegram_stickers.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/sticker_picker.dart';
import 'package:pvpnass/features/home/studio_preview.dart';
import 'package:pvpnass/features/home/theme_studio.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/seasonal/seasonal_sky.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/appearance_cycle.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';

Future<Uint8List> _face(int id) async {
  const tones = [
    Color(0xff9a81ff),
    Color(0xff12cbaa),
    Color(0xffff9a41),
    Color(0xffff78ae),
    Color(0xff86d4ff),
    Color(0xffff695e),
    Color(0xff9461da),
    Color(0xfffbc73f),
  ];
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final tone = tones[id % tones.length];
  const rect = Rect.fromLTWH(12, 12, 104, 104);
  final brush = Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(tone, Colors.white, .44)!,
        tone,
        Color.lerp(tone, Colors.black, .15)!,
      ],
    ).createShader(rect);
  final radius = Radius.circular(id.isEven ? 33 : 52);
  canvas
    ..drawRRect(
      RRect.fromRectAndRadius(rect.inflate(3.2), radius),
      Paint()..color = Colors.white,
    )
    ..drawRRect(RRect.fromRectAndRadius(rect, radius), brush);
  final pen = Paint()
    ..color = const Color(0xff251a36)
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 6;
  for (final x in [45.0, 83.0]) {
    if (id % 3 == 0 || id % 3 == 1 && x > 55) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(x, 55), width: 16, height: 14),
        3.3,
        2.8,
        false,
        pen,
      );
    } else {
      canvas.drawLine(Offset(x, 46), Offset(x, 56), pen..strokeWidth = 9);
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x < 55 ? 33 : 95, 70),
        width: 17,
        height: 8,
      ),
      Paint()..color = const Color(0x99ff7584),
    );
  }
  pen.strokeWidth = 6;
  if (id % 4 == 0) {
    canvas.drawOval(const Rect.fromLTWH(56, 69, 16, 19), pen);
  } else {
    canvas.drawArc(
      Rect.fromCenter(
        center: const Offset(64, 69),
        width: 28 + (id % 5) * 3,
        height: id % 3 == 0 ? 32 : 22,
      ),
      .17,
      2.8,
      false,
      pen,
    );
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(128, 128);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return bytes!.buffer.asUint8List();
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
  late AppDatabase db;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('ui.motion', 'off');
    await db.settingsDao.put('ui.season', 'newYear');
  });
  tearDown(() => db.close());
  void check(String name, WidgetTesterCallback test) {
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

  Future<AppLocalizations> start(
    WidgetTester t, {
    bool desktop = false,
    bool large = false,
    bool light = false,
    Widget? home,
    Map<String, String>? style,
    DraftPictures? media,
  }) async {
    debugDefaultTargetPlatformOverride = desktop
        ? TargetPlatform.windows
        : TargetPlatform.android;
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = desktop
          ? const Size(842, 1080)
          : large
          ? const Size(320, 568)
          : const Size(390, 844);
    addTearDown(t.view.reset);
    if (large) {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    }
    final base = style ?? {...auraStyle, if (light) 'card': 'classic'};
    final locale = Locale(large ? 'en' : 'ru');
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          studioProvider.overrideWithValue(base),
          if (media != null) draftPicturesProvider.overrideWithValue(media),
        ],
        child: RepaintBoundary(
          key: const Key('root'),
          child: MaterialApp(
            theme: light ? AppTheme.light(base) : AppTheme.dark(base),
            debugShowCheckedModeBanner: false,
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  key: const Key('open'),
                  child: const Text('Open'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => home ?? const ThemeStudio(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('open')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    return await AppLocalizations.delegate.load(locale);
  }

  Future<void> tap(WidgetTester t, Finder target) async {
    if (target.evaluate().isEmpty) {
      await t.scrollUntilVisible(
        target,
        120,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
        maxScrolls: 70,
      );
    }
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    await t.tap(target);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  Future<void> key(WidgetTester t, String k) => tap(t, find.byKey(Key(k)));
  Future<void> waitForImages(WidgetTester t) async {
    bool ready() =>
        find.byIcon(Icons.more_horiz).evaluate().isEmpty &&
        t
            .widgetList<RawImage>(find.byType(RawImage))
            .every((image) => image.image != null);
    for (var i = 0; i < 100 && !ready(); i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump(const Duration(milliseconds: 20));
    }
    await t.pumpAndSettle();
    expect(ready(), isTrue);
  }

  Future<void> golden(String name) async {
    await expectLater(
      find.byKey(const Key('root')),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  Future<void> enter(WidgetTester t, String name, AppLocalizations l) async {
    await t.enterText(find.byType(TextFormField).last, name);
    await t.pumpAndSettle();
    await tap(t, find.text(l.saveAction).last);
  }

  Map<String, String> draft(WidgetTester t) =>
      t.widget<PowerEffect>(find.byType(PowerEffect).first).preview!;
  check(
    'Shared file goes to a single state, can be exported from memory and discarded without saving',
    (t) async {
      final l = await start(t);
      final context = t.element(find.byType(ThemeStudio));
      final container = ProviderScope.containerOf(context, listen: false);
      final memory = container.read(draftPicturesProvider);
      final target = container.read(stickerTargetProvider);
      final data = await t.runAsync(() => _face(6));
      if (!context.mounted) fail('Editor lost');
      final pick = chooseStickers(context, bytes: data);
      await t.pump();
      for (
        var i = 0;
        i < 60 && find.byKey(const Key('sticker-all')).evaluate().isEmpty;
        i++
      ) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const Key('sticker-all')), findsOneWidget);
      await key(t, 'sticker-phase-on');
      await key(t, 'sticker-save');
      final selection = (await pick)!;
      expect(selection.keys, ['on']);
      target.apply!(selection);
      await t.pumpAndSettle();
      final hash = selection['on']!;
      expect(memory.count, 1);
      expect(draft(t)['on'], hash);
      expect(draft(t)['off'], isNull);
      for (final (label, frame) in [
        (l.studioFrameTile, 'tile'),
        (l.studioFrameCircle, 'circle'),
        (l.studioFrameFree, 'free'),
        (l.studioFrameTheme, 'theme'),
      ]) {
        await tap(t, find.text(label).first);
        expect(draft(t)['buttonFrame'], frame);
        expect(draft(t)['on'], hash);
      }
      await key(t, 'studio-button-badge');
      expect(
        t.widget<SeasonPower>(find.byType(SeasonPower).first).visible,
        isFalse,
      );
      await tap(t, find.byTooltip(l.studioView));
      expect(
        t.widget<SeasonPower>(find.byType(SeasonPower).first).visible,
        isFalse,
      );
      await key(t, 'studio-demo-close');
      expect(
        t.widget<PowerEffect>(find.byType(PowerEffect).first).phase,
        VpnPhase.connected,
      );
      final exported = await ThemePackage.encode(draft(t), media: memory);
      final doc = jsonDecode(utf8.decode(exported)) as Map<String, Object?>;
      expect((doc['images']! as Map<String, Object?>).keys, ['on']);
      expect(await db.settingsDao.get(studioKey), isNull);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await tap(t, find.text(l.studioDiscard));
      expect(memory.count, 0);
      expect(await db.settingsDao.get(studioKey), isNull);
    },
  );
  for (final large in [false, true]) {
    check(
      'Editor, preview and state changes without VPN or saving, large=$large',
      (t) async {
        final l = await start(
          t,
          light: large,
          large: large,
          style: {
            ...auraStyle,
            'shortcuts': 'on',
            'folders': 'on',
            'power': 'cat',
            if (large) 'card': 'classic',
          },
        );
        await key(t, 'theme-tab-3');
        await key(t, 'preview-on');
        if (!large) await golden('studio-buttons-ru-390');
        await tap(t, find.byTooltip(l.studioView));
        final button = find.byKey(const Key('studio-demo-power'));
        expect(t.widget<PowerEffect>(button).phase, VpnPhase.connected);
        expect(find.text(l.studioDemoTip), findsOneWidget);
        expect(find.text(l.studioDemoPlan), findsOneWidget);
        expect(find.text(l.sampleName), findsOneWidget);
        expect(
          t
              .widgetList<Frost>(
                find.descendant(
                  of: find.byType(StudioHomePreview),
                  matching: find.byType(Frost),
                ),
              )
              .every((f) => f.previewStyle?['power'] == 'cat'),
          isTrue,
        );
        if (!large) {
          await waitForImages(t);
          await golden('studio-preview-ru-390');
        }
        await tap(t, button);
        expect(t.widget<PowerEffect>(button).phase, VpnPhase.disconnected);
        await key(t, 'studio-demo-close');
        expect(
          t.widget<PowerEffect>(find.byType(PowerEffect).first).phase,
          VpnPhase.disconnected,
        );
        expect(await db.settingsDao.get(studioKey), isNull);
        await key(t, 'theme-tab-5');
        await key(t, 'studio-mine-telegram');
        expect(find.byType(StickerPicker), findsOneWidget);
        expect(find.text(l.studioTelegramPrivacy), findsOneWidget);
        if (!large) await golden('studio-telegram-form-ru-390');
        await key(t, 'sticker-load');
        expect(find.text(l.studioTelegramLinkError), findsOneWidget);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(find.byType(ThemeStudio), findsOneWidget);
      },
    );
  }

  for (final large in [false, true]) {
    check(
      'Custom colours, hue gestures and a shared two-stop gradient, large=$large',
      (t) async {
        final l = await start(t, large: large, light: large);
        Future<void> revealPreview() async {
          if (!large) return;
          // На коротком экране образец прокручивается вместе с настройками.
          await t.scrollUntilVisible(
            find.byType(PowerEffect),
            -180,
            scrollable: find
                .byWidgetPredicate(
                  (w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                )
                .first,
          );
          await t.pumpAndSettle();
        }

        await key(t, 'theme-tab-1');
        await key(t, 'studio-color-accent');
        final field = find.byKey(const Key('studio-color-hex'));
        final plane = find.byKey(const Key('studio-color-plane'));
        await t.ensureVisible(plane);
        await t.pumpAndSettle();
        await t.drag(plane, const Offset(43, 27));
        await t.pumpAndSettle();
        expect(
          t.widget<TextField>(field).controller!.text,
          isNot(auraStyle['accent']),
        );
        if (!large) await golden('studio-color-ru-390');
        await key(t, 'studio-color-fine');
        expect(find.textContaining(l.studioColorLight), findsOneWidget);
        await t.enterText(field, '12x');
        await t.pumpAndSettle();
        expect(find.text(l.studioColorError), findsOneWidget);
        final button = find.byKey(const Key('studio-color-apply'));
        expect(t.widget<FilledButton>(button).onPressed, isNull);
        await t.enterText(field, '#22cCff');
        await t.pumpAndSettle();
        await key(t, 'studio-color-apply');
        await revealPreview();
        expect(draft(t)['accent'], '22CCFF');
        await key(t, 'studio-color-statusColor');
        await t.enterText(field, '339911');
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        await revealPreview();
        expect(draft(t).containsKey('statusColor'), isFalse);
        await key(t, 'theme-tab-2');
        await key(t, 'studio-gradient-start');
        await revealPreview();
        expect(draft(t)['background'], 'blend');
        await key(t, 'studio-color-gradientTo');
        await t.enterText(field, 'F515AC');
        await key(t, 'studio-color-apply');
        await key(t, 'studio-gradient-swap');
        await revealPreview();
        expect(draft(t)['gradientFrom'], 'F515AC');
        expect(draft(t)['gradientTo'], '22CCFF');
        final angle = find.byKey(const Key('studio-gradient-angle'));
        await tap(t, angle);
        await revealPreview();
        expect(int.parse(draft(t)['gradientAngle']!), inInclusiveRange(40, 60));
        if (!large) await golden('studio-gradient-ru-390');
        final style = draft(t);
        expect(
          await ThemePackage.decode(await ThemePackage.encode(style)),
          style,
        );
        expect(await db.settingsDao.get(studioKey), isNull);
      },
    );
  }
  check(
    'Zoom and position do not modify the source or produce a second wallpaper',
    (t) async {
      final media = DraftPictures();
      addTearDown(media.dispose);
      final bytes = (await t.runAsync(() => _face(3)))!;
      final picture = await media.stage(bytes);
      await start(
        t,
        style: {...auraStyle, 'background': 'photo', 'wallpaper': picture},
        media: media,
      );
      await key(t, 'theme-tab-2');
      await key(t, 'studio-photo-position');
      await key(t, 'studio-position-photoZoom');
      await t.ensureVisible(find.byKey(const Key('studio-position-drag')));
      await t.pumpAndSettle();
      await t.drag(
        find.byKey(const Key('studio-position-drag')),
        const Offset(-36, 48),
      );
      await t.pumpAndSettle();
      await key(t, 'studio-position-save');
      final current = draft(t);
      expect(current['wallpaper'], picture);
      expect(media.count, 1);
      expect(media[picture], same(bytes));
      expect(int.parse(current['photoZoom']!), greaterThan(30));
      expect(int.parse(current['photoX']!), greaterThan(50));
      expect(int.parse(current['photoY']!), lessThan(50));
      expect(await db.settingsDao.get(studioKey), isNull);
    },
  );
  check(
    'Personal button library can be restored and renamed independently of a named theme',
    (t) async {
      final l = await start(t, desktop: true);
      await key(t, 'theme-tab-3');
      await key(t, 'fox');
      await key(t, 'theme-tab-5');
      await key(t, 'studio-save-button');
      await enter(t, 'Fox', l);
      expect(
        studioValues(
          studioValues(await db.settingsDao.get(savedButtonsKey))['Fox'],
        )['power'],
        'fox',
      );
      expect(await db.settingsDao.get(studioKey), isNull);
      await key(t, 'studio-more-true-Fox');
      await tap(t, find.text(l.renameAction));
      await enter(t, 'Nord', l);
      expect(find.byKey(const Key('studio-entry-true-Fox')), findsNothing);
      await key(t, 'studio-more-true-Nord');
      await tap(t, find.text(l.studioCopy));
      await enter(t, 'Arctic', l);
      expect(
        studioValues(await db.settingsDao.get(savedButtonsKey)).keys,
        unorderedEquals(['Nord', 'Arctic']),
      );
      await key(t, 'theme-tab-3');
      await key(t, 'cat');
      expect(draft(t)['power'], 'cat');
      await key(t, 'theme-tab-5');
      await key(t, 'studio-entry-true-Arctic');
      expect(draft(t)['power'], 'fox');
      expect(draft(t)['background'], auraStyle['background']);
      await key(t, 'theme-tab-5');
      await key(t, 'studio-new-theme');
      await enter(t, 'North', l);
      expect(find.text(l.studioNameNotice('North')), findsOneWidget);
      expect(await db.settingsDao.get(savedThemesKey), isNull);
      await tap(t, find.text(l.saveAction));
      final saved = studioValues(await db.settingsDao.get(savedThemesKey));
      expect(studioValues(saved['North'])['power'], 'fox');
      expect(studioValues(await db.settingsDao.get(studioKey))['power'], 'fox');
    },
  );

  check(
    'Separate light and dark states, comparison slider and custom home controls persist',
    (t) async {
      final l = await start(t, desktop: true, light: true);
      await key(t, 'theme-tab-4');
      await key(t, 'studio-show-actions');
      await key(t, 'add-home-filter');
      await key(t, 'studio-show-folders');
      await key(t, 'studio-separate');
      expect(draft(t)['quickItems'], 'search,ping,routes,themes,filter');
      await key(t, 'theme-tab-3');
      await key(t, 'owl');
      await tap(t, find.byTooltip(l.studioNight));
      await key(t, 'cat');
      await key(t, 'theme-tab-4');
      final divider = find.byKey(const Key('studio-day-compare'));
      if (divider.evaluate().isEmpty) {
        await t.scrollUntilVisible(
          divider,
          180,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
      }
      await t.ensureVisible(divider);
      await t.pumpAndSettle();
      await t.drag(divider, const Offset(135, 0));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await golden('studio-pair-ru-842');
      await tap(t, find.text(l.saveAction));
      final cycle = studioValues(await db.settingsDao.get(studioCycleKey));
      final day = studioValues(cycle['day']);
      final night = studioValues(cycle['night']);
      expect(day['power'], 'owl');
      expect(day['scheme'], 'day');
      expect(night['power'], 'cat');
      expect(night['scheme'], 'night');
      expect(night['folders'], 'on');
      expect(day['quickItems'], 'search,ping,routes,themes,filter');
      expect(day['shortcuts'], 'on');
    },
  );
  check(
    'Pack load requires a tap and only visible thumbnails, selection can reuse one sticker in all states',
    (t) async {
      final samples = await t.runAsync(
        () => Future.wait([for (var i = 0; i < 8; i++) _face(i)]),
      );
      final requests = <Uri>[];
      final public = PublicStickerGateway(
        fetch: (uri, limit) async {
          requests.add(uri);
          if (limit == PublicStickerGateway.metadataLimit) {
            return utf8.encode(
              jsonEncode({
                'name': 'Demo_set',
                'title': 'Блики',
                'stickers': [
                  for (var i = 0; i < 120; i++)
                    {'fileId': 'item$i', 'thumbnailFileId': 'thumb$i'},
                ],
              }),
            );
          }
          final name = uri.pathSegments[3];
          final i = int.parse(name.replaceAll(RegExp('[^0-9]'), ''));
          return samples![i % 8];
        },
      );
      final l = await start(
        t,
        home: StickerPicker(
          initial: 'https://t.me/addstickers/Demo_set',
          gateway: public,
        ),
      );
      expect(requests, isEmpty);
      await key(t, 'sticker-load');
      expect(requests.first.path, '/api/telegram/stickers/Demo_set');
      expect(
        requests.every(
          (uri) => uri.host == PublicStickerGateway.host && !uri.hasQuery,
        ),
        isTrue,
      );
      expect(requests.any((u) => u.path.contains('/item')), isFalse);
      expect(find.text('Блики'), findsOneWidget);
      for (var i = 0; i < 80; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump(const Duration(milliseconds: 50));
        if (find.byIcon(Icons.more_horiz).evaluate().isEmpty &&
            find.byType(RawImage).evaluate().length >= 12) {
          break;
        }
      }
      await t.pumpAndSettle();
      expect(
        requests.where((u) => u.path.contains('/thumb')).length,
        inInclusiveRange(3, 60),
      );
      await key(t, 'sticker-phase-on');
      await t.tap(find.byKey(const Key('sticker-item-0')));
      for (
        var j = 0;
        j < 20 && find.byKey(const Key('sticker-all')).evaluate().isEmpty;
        j++
      ) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump(const Duration(milliseconds: 90));
      }
      expect(requests.where((u) => u.path.contains('/item')).length, 1);
      expect(find.byKey(const Key('sticker-all')), findsOneWidget);
      await key(t, 'sticker-all');
      await key(t, 'sticker-phase-busy');
      expect(find.byKey(const Key('sticker-all')), findsOneWidget);
      await key(t, 'sticker-item-0');
      expect(requests.where((u) => u.path.contains('/item')).length, 1);
      expect(find.byKey(const Key('sticker-save')), findsOneWidget);
      expect(find.text(l.studioTelegramChoose), findsOneWidget);
      await waitForImages(t);
      await golden('studio-stickers-ru-390');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(await db.settingsDao.get(studioKey), isNull);
      await expectLater(
        public.load('Demo_set'),
        throwsA(StickerError.cancelled),
      );
    },
  );
  check(
    'Gateway limit and errors remain visible, unrelated links never get sent',
    (t) async {
      var count = 0;
      final public = PublicStickerGateway(
        fetch: (uri, limit) async {
          count++;
          if (count == 1) return Uint8List(limit + 1);
          throw StickerError.busy;
        },
      );
      final l = await start(
        t,
        desktop: true,
        light: true,
        home: StickerPicker(
          initial: 'https://example.invalid/path',
          gateway: public,
        ),
      );
      await key(t, 'sticker-load');
      expect(find.text(l.studioTelegramLinkError), findsOneWidget);
      expect(count, 0);
      await t.enterText(
        find.byKey(const Key('sticker-url')),
        'https://t.me/addemoji/Demo',
      );
      await key(t, 'sticker-load');
      expect(find.text(l.studioTelegramOversize), findsOneWidget);
      await key(t, 'sticker-load');
      expect(find.text(l.studioTelegramRate), findsOneWidget);
      expect(count, 2);
    },
  );
}
