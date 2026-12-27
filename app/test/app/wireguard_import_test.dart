import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/features/import/import_dialog.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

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
  for (final (locale, matte) in [('en', true), ('ru', false)]) {
    testWidgets(
      'WireGuard preview waits for consent and conceals keys $locale',
      (t) async {
        final db = AppDatabase(NativeDatabase.memory());
        await db.settingsDao.put('ui.motion', 'off');
        final repo = SubscriptionRepository(
          db: db,
          secrets: InMemorySecureStore(),
          client: SubscriptionClient(
            appVersion: '1.0.8',
            identity: () async => fail('No identity'),
            directAdapter: (_) => fail('No requests'),
          ),
        );
        t.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(320, 568);
        addTearDown(t.view.reset);
        final style = {...auraStyle, if (matte) 'card': 'matte'};
        final navigator = GlobalKey<NavigatorState>();
        final source =
            '''
[Interface]
PrivateKey=${base64.encode(List.filled(32, 1))}
Address=192.0.2.2/32
DNS=192.0.2.53
[Peer]
PublicKey=${base64.encode(List.filled(32, 2))}
Endpoint=peer.example.invalid:51820
AllowedIPs=192.0.2.0/24
''';
        try {
          await t.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                subscriptionRepositoryProvider.overrideWithValue(repo),
                studioProvider.overrideWithValue(style),
              ],
              child: MaterialApp(
                navigatorKey: navigator,
                locale: Locale(locale),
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
                home: const Scaffold(),
              ),
            ),
          );
          await t.pumpAndSettle();
          final ctx = t.element(find.byType(Scaffold));
          final labels = AppLocalizations.of(ctx);
          for (final valid in [false, true]) {
            showDialog<void>(
              context: ctx,
              builder: (_) => ImportDialog(
                source: ImportSource.file,
                initial: valid ? source : '$source\nPostUp=unsupported',
              ),
            );
            await t.pumpAndSettle();
            expect(
              find.text(
                valid ? labels.wireguardPreview : labels.wireguardInvalid,
              ),
              findsOneWidget,
            );
            expect(
              t.widget<TextField>(find.byType(TextField)).controller!.text,
              isEmpty,
            );
            expect(await db.serverNodesDao.bySubscription(null), isEmpty);
            if (!valid) {
              expect(find.text(labels.addAction), findsNothing);
              navigator.currentState!.pop();
            } else {
              final add = find.text(labels.addAction);
              await t.ensureVisible(add);
              await t.pumpAndSettle();
              await t.tap(add);
            }
            await t.pumpAndSettle();
            expect(find.byType(ImportDialog), findsNothing);
            expect(t.takeException(), isNull);
          }
          final row = (await db.serverNodesDao.bySubscription(null)).single;
          final node = NodeRows.toNode(row)! as LinkNode;
          final settings = node.outbound.settings as WireguardSettings;
          expect(settings.allowedIPs, ['192.0.2.0/24']);
          expect(settings.dns, ['192.0.2.53']);
          expect(await db.subscriptionsDao.all(), isEmpty);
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
