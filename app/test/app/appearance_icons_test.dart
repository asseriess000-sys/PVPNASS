import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/features/settings/app_icon.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

void main() {
  const channel = MethodChannel('pvpnass/preferences');

  late AppDatabase db;
  late int icon;
  late List<int> writes;
  Completer<int>? read;

  void withLauncher(String name, WidgetTesterCallback check) {
    testWidgets(name, (t) async {
      icon = 0;
      writes = [];
      read = null;
      db = AppDatabase(NativeDatabase.memory());
      final messenger = t.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'icon') return (await read?.future) ?? icon;
          if (call.method == 'setIcon') {
            icon = call.arguments as int;
            writes.add(icon);
            return icon;
          }
          throw MissingPluginException();
        });
      t.view
        ..physicalSize = const Size(320, 800)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      try {
        await check(t);
      } finally {
        messenger.setMockMethodCallHandler(channel, null);
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(Duration.zero);
        await db.close();
      }
    });
  }

  Future<AppLocalizations> showPicker(
    WidgetTester t,
    String lang, [
    double scale = 1.5,
  ]) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.dark(auraStyle)
              .copyWith(platform: TargetPlatform.android),
          locale: Locale(lang),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: const Scaffold(
            body: SingleChildScrollView(child: LauncherIconPicker()),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    return AppLocalizations.of(t.element(find.byType(LauncherIconPicker)));
  }

  List<int> selected(WidgetTester t) => [
    for (final (index, chip)
        in t.widgetList<ChoiceChip>(find.byType(ChoiceChip)).indexed)
      if (chip.selected) index,
  ];

  for (final (lang, scale) in [
    ('en', 1.0),
    ('ru', 1.3),
    ('ru', 1.5),
    ('en', 1.5),
  ]) {
    withLauncher('launcher options and help at 320 dp ($lang × $scale)', (
      t,
    ) async {
      final l = await showPicker(t, lang, scale);
      expect(selected(t), [0]);
      final label = l.optionHelpTitle(l.styleIcon);
      await t.tap(
        find.byWidgetPredicate((w) => w is Icon && w.semanticLabel == label),
      );
      await t.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(l.styleIconNote),
        ),
        findsOneWidget,
      );
      expect(writes, isEmpty);
      Navigator.of(t.element(find.byType(BottomSheet))).pop();
      await t.pumpAndSettle();

      final labels = [l.styleIconBase, l.styleIconAurora, l.styleIconMint];
      for (final next in [1, 2, 0, 2]) {
        await t.tap(find.text(labels[next]));
        await t.pumpAndSettle();
        expect(selected(t), [next]);
      }
      await t.pumpWidget(const SizedBox.shrink());
      await showPicker(t, lang, scale);
      expect(selected(t), [2]);
      expect(writes, [1, 2, 0, 2]);
      expect(t.takeException(), isNull);
    });
  }

  withLauncher('the two shield previews match Android launcher colours', (
    t,
  ) async {
    await showPicker(t, 'ru');
    final avatars = t
        .widgetList<ChoiceChip>(find.byType(ChoiceChip))
        .skip(1)
        .map((chip) => chip.avatar!)
        .toList();
    expect(avatars, hasLength(2));
    await t.pumpWidget(
      MaterialApp(
        home: Row(
          children: [
            for (final (index, avatar) in avatars.indexed)
              RepaintBoundary(
                key: ValueKey(index),
                child: SizedBox.square(dimension: 108, child: avatar),
              ),
          ],
        ),
      ),
    );
    // Координаты внутри вектора в res/drawable/icon_{aurora,mint}.xml.
    for (final (index, dark, accent, mark) in [
      (0, 0x211739ff, 0xae90ffff, 0xf8f3ffff),
      (1, 0x092d2bff, 0x5ae8c1ff, 0xedfffaff),
    ]) {
      final boundary = t.renderObject<RenderRepaintBoundary>(
        find.byKey(ValueKey(index)),
      );
      final pixels = await t.runAsync(() async {
        final image = await boundary.toImage();
        try {
          return await image.toByteData();
        } finally {
          image.dispose();
        }
      });
      int at(int x, int y) => pixels!.getUint32((y * 108 + x) * 4);
      expect(at(12, 54), dark);
      expect(at(24, 42), accent);
      expect(at(51, 40), mark);
      expect(at(55, 48), dark);
      expect(at(57, 69), accent);
    }
  });

  withLauncher('initial launcher read cannot undo a new selection', (t) async {
    final initial = read = Completer<int>();
    final l = await showPicker(t, 'ru');
    await t.tap(find.text(l.styleIconMint));
    await t.pumpAndSettle();
    expect(writes, isEmpty);
    initial.complete(0);
    await t.pumpAndSettle();
    expect(selected(t), [0]);
    await t.tap(find.text(l.styleIconMint));
    await t.pumpAndSettle();
    expect(writes, [2]);
    expect(selected(t), [2]);
  });
}
