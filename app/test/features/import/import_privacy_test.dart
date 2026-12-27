import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/features/import/import_dialog.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

void main() {
  testWidgets('only Paste reads the clipboard and review conceals credentials', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = SubscriptionRepository(
      db: db,
      secrets: InMemorySecureStore(),
      client: SubscriptionClient(
        appVersion: 'test',
        identity: () async => fail('No HWID during import preview'),
        directAdapter: (_) => fail('No network during import preview'),
      ),
    );
    final messenger = tester.binding.defaultBinaryMessenger;
    var reads = 0;
    var paste =
        'https://one.invalid/secret-path\nhttps://two.invalid/secret-path';
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method != 'Clipboard.getData') return null;
      reads++;
      return {'text': paste};
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            subscriptionRepositoryProvider.overrideWithValue(repo),
            studioProvider.overrideWithValue(auraStyle),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            theme: AppTheme.light(auraStyle),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final ctx = tester.element(find.byType(Scaffold));
      final labels = AppLocalizations.of(ctx);
      showDialog<void>(context: ctx, builder: (_) => const ImportDialog());
      await tester.pumpAndSettle();
      expect(reads, 0);
      Future<void> tapPaste() async {
        final action = find.text(labels.pasteAction);
        await tester.ensureVisible(action);
        await tester.pumpAndSettle();
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(find.textContaining('secret-path'), findsNothing);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          isEmpty,
        );
      }

      await tapPaste();
      expect(reads, 1);
      expect(find.text(labels.linkCount(2)), findsOneWidget);
      expect(find.text('one.invalid'), findsOneWidget);
      expect(find.text('two.invalid'), findsOneWidget);
      expect(await db.subscriptionsDao.all(), isEmpty);
      paste =
          'trojan://secret-path@node.invalid:443#First\nunknown://unsupported';
      await tapPaste();
      expect(reads, 2);
      expect(find.text(labels.invalidEntries('2')), findsOneWidget);
      expect(find.text(labels.serverCount(1)), findsOneWidget);
      expect(await db.serverNodesDao.bySubscription(null), isEmpty);
      paste = '';
      await tapPaste();
      expect(find.text(labels.clipboardError), findsOneWidget);
      expect(find.text(labels.addAction), findsNothing);
      paste = 'https://@bad.invalid/secret-path';
      await tapPaste();
      expect(find.text(labels.addAction), findsNothing);
      expect(await db.subscriptionsDao.all(), isEmpty);
      paste =
          'trojan://secret-path@node.invalid:443#First\nunknown://unsupported';
      await tapPaste();
      await tester.tap(find.text(labels.addAction));
      await tester.pumpAndSettle();
      expect(find.text(labels.importAccepted(1, 1)), findsOneWidget);
      expect(find.textContaining('secret-path'), findsNothing);
      expect(await db.serverNodesDao.bySubscription(null), hasLength(1));
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await db.close();
    }
  });
}
