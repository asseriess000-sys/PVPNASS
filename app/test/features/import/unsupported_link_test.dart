import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/subscription/unsupported_link.dart';
import 'package:pvpnass/features/common/failure_text.dart';
import 'package:pvpnass/features/import/import_dialog.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

const _unsupported =
    'TUIC://private@login.invalid:443\n'
    'ssr://private\n'
    'hysteria://host.invalid:443?auth=private\n'
    'tuic://private@other.invalid:443\n'
    'private-scheme://hidden';
const _compatible = 'hy2://private@test.invalid:443#Trial';

void main() {
  test('only known unsupported schemes carry a fixed name and Hysteria 2 remains distinct', () {
    for (final (scheme, kind) in [
      ('ssr', UnsupportedLink.ssr),
      ('TUIC', UnsupportedLink.tuic),
      ('Hysteria', UnsupportedLink.hysteria1),
    ]) {
      final result = ImportService.analyze(
        '$scheme://fixture.invalid:443',
      ) as ImportFailure;
      expect(result.code, ImportFailureCode.unsupportedLink);
      expect(result.unsupported, {kind});
      expect(result.toString(), isNot(contains('fixture')));
    }
    for (final input in [
      _unsupported,
      base64.encode(utf8.encode(_unsupported)),
    ]) {
      final result = ImportService.analyze(input) as ImportFailure;
      expect(result.unsupported, UnsupportedLink.values.toSet());
      expect(result.unsupported.clear, throwsUnsupportedError);
    }
    for (final scheme in ['hy2', 'hysteria2']) {
      final result = ImportService.analyze(
        '$scheme://fixture@server.invalid:443',
      ) as ImportNodes;
      expect(result.parsed.nodes, hasLength(1));
      expect(result.parsed.failures, isEmpty);
    }
    for (final scheme in [
      'hy2',
      'hysteria2',
      'hysteria2+realm',
      'tuic-v5',
      'ssrsecret',
    ]) {
      final result = ImportService.analyze('$scheme://') as ImportFailure;
      expect(result.unsupported, isEmpty);
    }
  });

  for (final locale in [const Locale('ru'), const Locale('en')]) {
    testWidgets(
      'No raw values in Android protocol warnings, single and mixed ($locale)',
      (t) async {
        final db = AppDatabase(NativeDatabase.memory());
        final repo = SubscriptionRepository(
          db: db,
          secrets: InMemorySecureStore(),
          client: SubscriptionClient(
            appVersion: 'test',
            osName: 'Android',
            identity: () async => fail('No HWID during review'),
            directAdapter: (_) => fail('No HTTP during review'),
          ),
        );
        t.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(320, 568);
        addTearDown(t.view.reset);
        try {
          await t.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                subscriptionRepositoryProvider.overrideWithValue(repo),
                studioProvider.overrideWithValue(auraStyle),
              ],
              child: MaterialApp(
                locale: locale,
                theme: AppTheme.light(auraStyle)
                    .copyWith(platform: TargetPlatform.android),
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                home: const Scaffold(),
              ),
            ),
          );
          await t.pumpAndSettle();
          final ctx = t.element(find.byType(Scaffold));
          final labels = AppLocalizations.of(ctx);
          final known = UnsupportedLink.values.toSet();
          final message = unsupportedLinkText(
            labels,
            known,
            platform: TargetPlatform.android,
          )!;
          expect(message, contains('SSR, TUIC, Hysteria 1'));
          expect(message, contains(labels.importUnsupportedHysteria));
          expect(
            unsupportedLinkText(
              labels,
              known,
              platform: TargetPlatform.windows,
            ),
            isNull,
          );
          final error = SubscriptionFailure(
            SubscriptionFailureCode.damagedRefresh,
            positions: const [3],
            unsupported: known,
          );
          final feedback = subscriptionFailureText(labels, error);
          expect(feedback.title, labels.damagedRefresh);
          expect(feedback.action, contains(labels.invalidEntries('3')));
          expect(feedback.action, contains(message));
          Future<void> open(String text) async {
            showDialog<void>(
              context: ctx,
              builder: (_) => ImportDialog(initial: text),
            );
            await t.pumpAndSettle();
            expect(
              t.widget<TextField>(find.byType(TextField)).controller?.text,
              isEmpty,
            );
            expect(find.textContaining('private'), findsNothing);
            expect(find.textContaining('invalid:'), findsNothing);
            expect(await db.serverNodesDao.bySubscription(null), isEmpty);
          }

          await open('ssr://private');
          expect(
            find.textContaining(labels.importUnsupportedSchemes('SSR')),
            findsOneWidget,
          );
          expect(find.text(labels.addAction), findsNothing);
          Navigator.pop(ctx);
          await t.pumpAndSettle();
          await open('$_compatible\n$_unsupported');
          expect(find.text(message), findsOneWidget);
          expect(find.text(labels.serverCount(1)), findsOneWidget);
          expect(
            find.text(labels.invalidEntries('2, 3, 4, 5, 6')),
            findsOneWidget,
          );
          final add = find.text(labels.addAction);
          await t.ensureVisible(add);
          await t.pumpAndSettle();
          await t.tap(add);
          await t.pumpAndSettle();
          expect(find.text(message), findsWidgets);
          expect(find.text(labels.importAccepted(1, 5)), findsOneWidget);
          expect(find.textContaining('private'), findsNothing);
          expect(await db.serverNodesDao.bySubscription(null), hasLength(1));
        } finally {
          await t.pumpWidget(const SizedBox.shrink());
          await t.pumpAndSettle();
          await db.close();
        }
      },
    );
  }
}
