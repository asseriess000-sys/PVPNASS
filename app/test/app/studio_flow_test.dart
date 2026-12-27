import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/studio_catalog.dart';
import 'package:pvpnass/features/home/theme_studio.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';
import 'package:pvpnass/ui/widgets/power_sticker.dart';

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    test('theme names are unique in $locale', () async {
      final l = await AppLocalizations.delegate.load(locale);
      final catalog = StudioCatalog(l);
      final names = <String>{};
      for (final (label, _) in catalog.presets.values) {
        expect(names.add(label.trim().toLowerCase()), isTrue, reason: label);
      }
      expect(names, hasLength(77));
    });
  }
  testWidgets('inactive controls hide without discarding studio choices', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(700, 1500);
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    try {
      await db.settingsDao.put('ui.motion', 'off');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            studioProvider.overrideWithValue({
              ...auraStyle,
              'blur': 'off',
              'transparency': '57',
              'statusColor': '31D687',
              'timer': 'off',
              'traffic': 'off',
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(auraStyle),
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ThemeStudio(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l = AppLocalizations.of(tester.element(find.byType(ThemeStudio)));
      Future<void> tap(Finder item) async {
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        await tester.tap(item);
        await tester.pumpAndSettle();
      }

      Future<void> tab(int index) =>
          tap(find.byKey(ValueKey('theme-tab-$index')));
      Map<String, String> draft() =>
          tester.widget<PowerEffect>(find.byType(PowerEffect).first).preview!;
      await tab(2);
      expect(find.text(l.studioBlur), findsOneWidget);
      expect(find.text(l.studioOpacity), findsNothing);
      await tap(find.text(l.themeClassic));
      expect(find.text(l.studioBlur), findsNothing);
      await tap(find.text(l.studioGlass));
      expect(draft()['blur'], 'off');
      await tap(find.text(l.studioBlur));
      expect(tester.widget<Slider>(find.byType(Slider)).value, 57);
      await tab(4);
      expect(find.text(l.studioTimer), findsNothing);
      await tap(find.text(l.displaySub));
      expect(find.text(l.displayTraffic), findsNothing);
      await tap(find.text(l.displaySub));
      expect(draft()['traffic'], 'off');
      await tap(find.text(l.flatLayout));
      expect(find.text(l.studioTimer), findsOneWidget);
      await tab(1);
      expect(find.text(l.studioStatus), findsNothing);
      await tab(4);
      await tap(find.text(l.auraStyle));
      expect(draft()['timer'], 'off');
      await tab(1);
      expect(find.text(l.studioStatus), findsOneWidget);
      expect(draft()['statusColor'], '31D687');
      expect(find.text(l.themeBlack), findsOneWidget);
      await tap(find.byTooltip(l.studioDay));
      expect(find.text(l.themeBlack), findsNothing);
      await tap(find.byTooltip(l.studioNight));
      expect(find.text(l.themeBlack), findsOneWidget);
      expect(draft()['black'], 'on');
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await db.close();
    }
  });
  testWidgets(
    'preview every built-in theme and power state before committing',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final db = AppDatabase(NativeDatabase.memory());
      try {
        await db.settingsDao.put('ui.motion', 'off');
        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              theme: AppTheme.dark(auraStyle),
              locale: const Locale('ru'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: const ThemeStudio(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final sample = find.byType(PowerEffect).first;
        PowerEffect current() => tester.widget<PowerEffect>(sample);
        Future<void> tapCard(String key) async {
          final tile = find.byKey(ValueKey(key));
          // На коротком экране первые строки кнопок тоже могут оказаться
          // за пределами области предварительной отрисовки.
          if (tile.evaluate().isEmpty) {
            await tester.scrollUntilVisible(
              tile,
              95,
              scrollable: find
                  .byWidgetPredicate(
                    (w) =>
                        w is Scrollable &&
                        w.axisDirection == AxisDirection.down,
                  )
                  .first,
            );
            await tester.pumpAndSettle();
          }
          await tester.ensureVisible(tile);
          await tester.pumpAndSettle();
          await tester.tap(tile);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: key);
        }

        // На телефоне при появлении клавиатуры образец переезжает в список.
        // Набирать запрос нужно без повторного касания после первой буквы.
        final search = find.byKey(const Key('studio-search'));
        for (final width in [390.0, 1086.0]) {
          tester.view.physicalSize = Size(width, 844);
          await tester.pumpAndSettle();
          final bounds = tester.getRect(search);
          for (final id in ['all', 'favorite', 'art', 'character', 'color']) {
            final area = tester.getRect(find.byKey(ValueKey('collection-$id')));
            expect(area.left, greaterThanOrEqualTo(bounds.left));
            expect(area.right, lessThanOrEqualTo(bounds.right));
          }
        }
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpAndSettle();
        final l = AppLocalizations.of(tester.element(search));
        await tapCard('collection-favorite');
        expect(find.text(l.studioFavEmpty), findsOneWidget);
        expect(find.text(l.noResults), findsNothing);
        await tapCard('collection-all');
        await tester.enterText(search, 'no-such-theme-123');
        await tester.pumpAndSettle();
        expect(find.text(l.studioNoMatches), findsOneWidget);
        expect(find.text(l.noResults), findsNothing);
        await tester.enterText(search, '');
        await tester.pumpAndSettle();
        await tester.tap(search);
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 340);
        await tester.pumpAndSettle();
        for (final query in ['а', 'ау', 'аура']) {
          expect(tester.testTextInput.isVisible, isTrue);
          tester.testTextInput.enterText(query);
          await tester.pumpAndSettle();
          expect(tester.widget<TextField>(search).controller!.text, query);
        }
        await tester.tap(
          find.descendant(
            of: search,
            matching: find.byIcon(Icons.close_rounded),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(search).controller!.text, isEmpty);
        FocusManager.instance.primaryFocus?.unfocus();
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        Set<String> mountedCards() => tester
            .widgetList<Material>(find.byType(Material))
            .map((w) => w.key)
            .whereType<ValueKey<String>>()
            .map((key) => key.value)
            .where((s) => RegExp('^(preset|pack|scene)-').hasMatch(s))
            .toSet();
        await tapCard('collection-character');
        expect(find.byKey(const Key('pack-cat')), findsOneWidget);
        expect(find.byKey(const Key('preset-1')), findsNothing);
        await tapCard('collection-art');
        expect(find.byKey(const Key('pack-cat')), findsNothing);
        await tapCard('collection-all');
        expect(mountedCards().length, lessThan(77));
        final keys = <String>{};
        final styles = <String>{};
        final exclusive = <String>{};
        while (true) {
          final next = mountedCards().difference(keys);
          if (next.isEmpty) break;
          final key = next.first;
          keys.add(key);
          await tapCard(key);
          final data = current().preview!;
          if (const {
            'alps',
            'holiday',
            'terminal',
            'esports',
            'kitten',
            'tawny',
            'dolphins',
          }.contains(data['background'])) {
            expect(exclusive.add(data['background']!), isTrue, reason: key);
          }
          expect(
            styles.add(
              [
                data['background'],
                data['power'],
                data['accent'],
                data['scheme'],
              ].join('/'),
            ),
            isTrue,
            reason: key,
          );
          expect(current().phase, VpnPhase.disconnected);
          expect(
            await ThemePackage.decode(await ThemePackage.encode(data)),
            data,
            reason: key,
          );
          if (key.startsWith('scene-')) {
            expect(data['background'], key.substring(6));
          }
        }
        expect(keys, hasLength(77));
        expect(exclusive, hasLength(7));
        await tapCard('theme-tab-3');
        for (final (id, state) in [
          ('on', VpnPhase.connected),
          ('busy', VpnPhase.connecting),
          ('off', VpnPhase.disconnected),
        ]) {
          await tapCard('preview-$id');
          expect(current().phase, state);
          expect(await db.settingsDao.get(studioKey), isNull);
        }
        final buttons = {
          'beams',
          'gem',
          'classic',
          'glass',
          'minimal',
          'solid',
          'aura',
          'bolt',
          'shield',
          ...stickerStyles,
        };
        expect(buttons, hasLength(26));
        for (final kind in buttons) {
          await tapCard(kind);
          expect(current().preview!['power'], kind);
          for (final state in [
            VpnPhase.connecting,
            VpnPhase.connected,
            VpnPhase.disconnected,
          ]) {
            await tester.tap(sample);
            await tester.pumpAndSettle();
            expect(current().phase, state, reason: kind);
            expect(tester.takeException(), isNull, reason: '$kind $state');
          }
        }
        expect(await db.settingsDao.get(studioKey), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
        await db.close();
      }
    },
  );
}
