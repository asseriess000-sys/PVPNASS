import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/features/settings/settings_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';

import '../data/xray/config_builder_golden_test.dart' as fixtures;

void main() {
  testWidgets(
    'Fragment and Mux can be turned off but not enabled on a JSON profile',
    (t) async {
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(480, 1050);
      addTearDown(t.view.reset);
      final db = AppDatabase(NativeDatabase.memory());
      try {
        await db.settingsDao.put('ui.motion', 'off');
        final link = fixtures.cases()['vless-raw-tls-fragment']!.$1();
        Future<int> add(String key, String raw) => db.serverNodesDao.insert(
          ServerNodesCompanion.insert(
            stableKey: key,
            name: key,
            address: 'tls.example.com',
            port: 443,
            protocol: 'vless',
            rawSource: raw,
          ),
        );
        final first = await add('simple', link.rawSource);
        final second = await add('profile', fixtures.jsonNode().rawSource);
        await db.settingsDao.put(
          SubscriptionRepository.selectedNodeKey,
          '$first',
        );
        const locale = Locale('en');
        final l = await AppLocalizations.delegate.load(locale);
        await t.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              theme: AppTheme.dark(),
              locale: locale,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SettingsView(
                  initialSection: l.advancedSettings,
                  onBack: () {},
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        Future<void> toggleBoth(String expected) async {
          for (final (label, key) in [
            (l.fragmentLabel, 'vpn.fragment'),
            (l.muxLabel, 'vpn.mux'),
          ]) {
            final item = find.text(label);
            await t.ensureVisible(item);
            await t.pumpAndSettle();
            await t.tap(item);
            await t.pumpAndSettle();
            expect(await db.settingsDao.get(key), expected);
          }
        }

        await toggleBoth('on');
        await db.settingsDao.put(
          SubscriptionRepository.selectedNodeKey,
          '$second',
        );
        await t.pumpAndSettle();
        expect(find.textContaining(l.linkOptionsSaved), findsOneWidget);
        await toggleBoth('off');
        expect(find.text(l.fragmentLabel), findsNothing);
        expect(find.text(l.muxLabel), findsNothing);
        expect(find.text(l.linkOptionsProfile), findsOneWidget);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(Duration.zero);
        await db.close();
      }
    },
  );
}
