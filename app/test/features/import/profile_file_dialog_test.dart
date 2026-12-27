import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/features/subscriptions/provider_share.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

class _Store extends InMemorySecureStore {
  int reads = 0;
  @override
  Future<String?> read(String key) async {
    reads++;
    return await super.read(key);
  }
}

class _Android extends SubscriptionShare {
  @override
  bool get canSaveProfiles => true;

  @override
  Future<void> share(String link) async => fail('No public link');
}

void main() {
  for (final hidden in [false, true]) {
    testWidgets(
      'Android profile files require a separate confirmation, hide-url $hidden',
      (t) async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final store = _Store();
        final repo = SubscriptionRepository(
          db: db,
          secrets: store,
          client: SubscriptionClient(
            appVersion: 'test',
            identity: () async => fail('No network'),
          ),
        );
        const key = 'pvpnass.sub.demo.url';
        await store.write(key, 'https://panel.invalid/secret');
        final id = await db.subscriptionsDao.insert(
          SubscriptionsCompanion.insert(
            name: 'panel.invalid',
            urlSecretKey: key,
          ),
        );
        final row = (await db.subscriptionsDao.byId(id))!;
        if (hidden) {
          await db.settingsDao.put(SubscriptionHeaders.hideUrlKey(id), 'on');
        }
        await db.serverNodesDao.insert(
          NodeRows.toRow(
            SubscriptionParser.parse('socks://first.invalid:1200#Original')
                .nodes
                .single,
            subscriptionId: id,
          ),
        );
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        t.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(320, 568);
        addTearDown(t.view.reset);
        final locale = Locale(hidden ? 'ru' : 'en');
        final l = await AppLocalizations.delegate.load(locale);
        final style = {...auraStyle, 'card': hidden ? 'matte' : 'liquid'};
        await t.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(store),
              studioProvider.overrideWithValue(style),
            ],
            child: MaterialApp(
              locale: locale,
              theme: AppTheme.dark(style),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, body) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.4)),
                child: body!,
              ),
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: TextButton(
                    key: const Key('start'),
                    onPressed: () =>
                        shareSubscription(ctx, row, repo, sharing: _Android()),
                    child: const Text('Start'),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        Future<void> tap(String key) async {
          final finder = find.byKey(Key(key));
          await t.ensureVisible(finder);
          await t.pumpAndSettle();
          await t.tap(finder);
          await t.pumpAndSettle();
        }

        await tap('start');
        if (hidden) {
          expect(find.byKey(const Key('provider-share-send')), findsNothing);
        }
        await tap('provider-share-profiles');
        expect(find.text(l.profileFileSummary(1, 0)), findsOneWidget);
        expect(find.textContaining('invalid'), findsNothing);
        expect(store.reads, 0);
        await tap('profiles-confirm');
        expect(find.text(l.backupBadPassword), findsOneWidget);
        final password = find.byKey(const Key('profiles-password'));
        await t.enterText(password, 'synthetic sample password');
        await tap('profiles-confirm');
        expect(find.text(l.backupMismatch), findsOneWidget);
        expect(t.widget<TextField>(password).obscureText, isTrue);
        const [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ].forEach(t.binding.handleAppLifecycleStateChanged);
        await t.pumpAndSettle();
        expect(t.widget<TextField>(password).controller!.text, isEmpty);
        await tap('profiles-cancel');
        expect(store.reads, 0);
        expect(await db.serverNodesDao.bySubscription(id), hasLength(1));
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(Duration.zero);
      },
    );
  }
}
