import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/features/home/connection_card.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';

import '../support/android_ui_fakes.dart';

void main() {
  testWidgets(
    'Unchanged Android panels reuse content and forward current callbacks',
    (t) async {
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final version = ValueNotifier(1);
      addTearDown(version.dispose);
      final engine = RecordingAndroidVpnEngine();
      final actions = <String>[];
      const row = ServerNodeRow(
        id: 7,
        name: 'Nordic',
        stableKey: 'fixture',
        kind: 'server',
        protocol: 'socks',
        address: 'fixture.invalid',
        port: 1080,
        rawSource: 'private fixture',
        tags: '[]',
        sortOrder: 0,
        isFavorite: false,
      );
      final picker = find.byKey(const Key('server-picker'));
      final ping = find.byKey(const Key('ping-current'));
      try {
        await t.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              vpnEngineProvider.overrideWithValue(engine),
              studioProvider.overrideWithValue(auraStyle),
            ],
            child: MaterialApp(
              theme: ThemeData(platform: TargetPlatform.android),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ValueListenableBuilder<int>(
                  valueListenable: version,
                  builder: (context, v, _) => SingleChildScrollView(
                    child: ConnectionCard(
                      actions: const SizedBox.shrink(),
                      openServers: () => actions.add('picker $v'),
                      pingCurrent: v == 3 ? null : () => actions.add('ping $v'),
                      node: v >= 4
                          ? row.copyWith(name: 'Baltic', isFavorite: true)
                          : row,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final initial = t.widget<InkWell>(picker);
        version.value = 2;
        await t.pumpAndSettle();
        expect(t.widget<InkWell>(picker), same(initial));
        await t.tap(picker);
        await t.tap(ping);
        await t.pumpAndSettle();
        expect(actions, ['picker 2', 'ping 2']);
        version.value = 3;
        await t.pumpAndSettle();
        expect(t.widget<TextButton>(ping).onPressed, isNull);
        expect(t.widget<InkWell>(picker), isNot(same(initial)));
        version.value = 4;
        await t.pumpAndSettle();
        expect(find.text('Baltic', findRichText: true), findsOneWidget);
        expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
        await t.tap(ping);
        await t.pumpAndSettle();
        expect(actions.last, 'ping 4');
        expect(engine.opens, isEmpty);
        expect(engine.measured, isEmpty);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(const Duration(seconds: 4));
      }
    },
  );
}
