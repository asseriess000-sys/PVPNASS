import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/features/settings/selectors.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

void main() {
  testWidgets('built-in destinations work without individual server links', (
    t,
  ) async {
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 950);
    addTearDown(t.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    try {
      await db.settingsDao.put('ui.motion', 'off');
      await t.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.dark(),
            locale: const Locale('ru'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const SelectorScreen(),
          ),
        ),
      );
      await t.pumpAndSettle();
      final l = AppLocalizations.of(t.element(find.byType(SelectorScreen)));
      Future<void> tap(Finder item) async {
        await t.ensureVisible(item);
        await t.pumpAndSettle();
        await t.tap(item);
        await t.pumpAndSettle();
      }

      await tap(find.byKey(const Key('new-selector')));
      await tap(find.text(l.selVideo));
      final menu = find.byType(SurfaceDropdown<SelectorAction>);
      Finder option(String title) => find.ancestor(
        of: find.text(title),
        matching: find.byType(CheckedPopupMenuItem<SelectorAction>),
      );
      expect(find.text(l.selPrimary), findsOneWidget);
      await tap(menu);
      expect(find.text(l.selServer), findsNothing);
      await tap(option(l.selDirect));
      expect(find.text(l.selDirectHint), findsOneWidget);
      await tap(find.text(l.saveAction));
      Future<SiteSelector> saved() async =>
          SiteSelector.decode(await db.settingsDao.get(SiteSelector.key))
              .single;
      expect((await saved()).action, SelectorAction.direct);
      await t.enterText(find.byType(TextField), 'music.youtube.com');
      await tap(find.text(l.selCheck));
      expect(find.text('${l.selVideo} → ${l.selDirect}'), findsOneWidget);
      await tap(find.byType(SwitchListTile));
      expect((await saved()).enabled, isFalse);
      await tap(find.byType(SwitchListTile));
      expect((await saved()).enabled, isTrue);
      await tap(find.byIcon(Icons.edit_outlined));
      await tap(menu);
      await tap(option(l.selBlock));
      expect(find.text(l.selDirectHint), findsNothing);
      await tap(find.text(l.saveAction));
      expect((await saved()).action, SelectorAction.block);
      await tap(find.text(l.selCheck));
      expect(find.text('${l.selVideo} → ${l.selBlock}'), findsOneWidget);
    } finally {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(Duration.zero);
      await db.close();
    }
  });
}
