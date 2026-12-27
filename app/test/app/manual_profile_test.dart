import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/core/logging/app_logger.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/fake_vpn_engine.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/node_details.dart';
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
      'manual import and edits require review, secrets masked $locale 320 × 568 at 200%',
      (t) async {
        final db = AppDatabase(NativeDatabase.memory());
        await db.settingsDao.put('ui.motion', 'off');
        final engine = FakeVpnEngine();
        final sink = MemoryOutput();
        final logger = AppLogger.memory(sink);
        await logger.ready;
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
        const guard = MethodChannel('pvpnass/private-display');
        final calls = <bool>[];
        t.binding.defaultBinaryMessenger.setMockMethodCallHandler(guard, (
          call,
        ) async {
          expect(call.method, 'protect');
          calls.add(call.arguments as bool);
          return matte;
        });
        addTearDown(
          () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            guard,
            null,
          ),
        );
        final style = {...auraStyle, if (matte) 'card': 'matte'};
        final navigator = GlobalKey<NavigatorState>();
        late WidgetRef ref;
        Finder by(String key) => find.byKey(Key('manual-$key'));
        Future<void> tap(String key) async {
          final item = by(key);
          expect(item, findsOneWidget, reason: key);
          await t.pumpAndSettle();
          await t.ensureVisible(item);
          await t.pumpAndSettle();
          expect(item.hitTestable(), findsOneWidget, reason: key);
          await t.tap(item);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: key);
        }

        Future<void> input(String key, String text) async {
          final field = by('input-$key');
          await t.ensureVisible(field);
          await t.pumpAndSettle();
          await t.enterText(field, text);
          await t.pumpAndSettle();
        }

        Future<List<ServerNodeRow>> rows() =>
            db.serverNodesDao.bySubscription(null);
        const secret = 'test-value+/b@';
        try {
          await t.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                appLoggerProvider.overrideWithValue(logger),
                subscriptionRepositoryProvider.overrideWithValue(repo),
                vpnEngineProvider.overrideWithValue(engine),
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
                home: Consumer(
                  builder: (context, widgetRef, _) {
                    ref = widgetRef;
                    return const Scaffold();
                  },
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          final ctx = t.element(find.byType(Scaffold));
          final labels = AppLocalizations.of(ctx);

          showDialog<void>(
            context: ctx,
            builder: (_) => const ImportDialog(subscriptionOnly: true),
          );
          await t.pumpAndSettle();
          expect(by('create'), findsNothing);
          navigator.currentState!.pop();
          await t.pumpAndSettle();
          showDialog<void>(context: ctx, builder: (_) => const ImportDialog());
          await t.pumpAndSettle();
          await tap('create');
          expect(calls, [true]);
          expect(
            find.text(labels.privateDisplayUnavailable),
            matte ? findsNothing : findsOneWidget,
          );
          for (final p in ProxyProtocol.values) {
            if (p == ProxyProtocol.trojan) continue;
            await tap('protocol-${p.name}');
            expect(by('input-address'), findsOneWidget);
            expect(by('input-port'), findsOneWidget);
            await tap('review');
            expect(find.text(labels.wizardMissing), findsOneWidget);
            await tap('back');
          }
          await tap('protocol-trojan');
          await tap('review');
          expect(find.text(labels.wizardMissing), findsOneWidget);
          expect(await rows(), isEmpty);
          await input('name', 'Example');
          await input('address', 'proxy.example.invalid');
          await input('password', secret);
          final password = by('input-password');
          expect(t.widget<TextField>(password).obscureText, isTrue);
          await tap('visible-password');
          expect(t.widget<TextField>(password).obscureText, isFalse);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          await t.pump();
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await t.pumpAndSettle();
          expect(t.widget<TextField>(password).obscureText, isTrue);
          await tap('review');
          expect(find.text(labels.wizardReview), findsOneWidget);
          expect(find.textContaining(secret), findsNothing);
          expect(await rows(), isEmpty);
          await tap('back');
          expect(t.widget<TextField>(password).obscureText, isTrue);
          await tap('review');
          await tap('confirm');
          expect(find.byType(ImportDialog), findsNothing);
          expect(calls, [true, false]);
          final saved = (await rows()).single;
          final node = NodeRows.toNode(saved)! as LinkNode;
          expect(node.outbound.settings.credential == secret, isTrue);
          expect(await db.subscriptionsDao.all(), isEmpty);

          final editing = runNodeAction(ctx, ref, saved, NodeAction.edit);
          await t.pumpAndSettle();
          expect(t.widget<TextField>(password).obscureText, isTrue);
          await tap('source');
          expect(by('source-text'), findsNothing);
          await tap('source-reveal');
          expect(
            t.widget<TextField>(by('source-text')).controller!.text ==
                saved.rawSource,
            isTrue,
          );
          await tap('to-fields');
          await input('address', 'edited.example.invalid');
          await tap('review');
          expect((await rows()).single.address, 'proxy.example.invalid');
          await tap('confirm');
          await editing;
          final revised = (await rows()).single;
          expect(revised.id, saved.id);
          expect(revised.address, 'edited.example.invalid');

          final sub = await db.subscriptionsDao.insert(
            SubscriptionsCompanion.insert(
              name: 'Provider',
              urlSecretKey: 'fixture',
            ),
          );
          final original = jsonEncode({
            'remarks': 'Provider server',
            'dns': {
              'servers': ['localhost'],
            },
            'outbounds': [
              {
                'tag': 'proxy',
                'protocol': 'http',
                'settings': {
                  'address': 'server.invalid',
                  'port': 8080,
                  'user': 'user',
                  'pass': secret,
                },
              },
            ],
          });
          final id = await db.serverNodesDao.insert(
            ServerNodesCompanion.insert(
              subscriptionId: Value(sub),
              stableKey: 'fixture',
              name: 'Provider server',
              protocol: 'http',
              address: 'server.invalid',
              port: 8080,
              rawSource: original,
            ),
          );
          final provider = (await db.serverNodesDao.byId(id))!;
          final copying = runNodeAction(ctx, ref, provider, NodeAction.edit);
          await t.pumpAndSettle();
          expect(by('source-text'), findsNothing);
          expect(by('input-name'), findsNothing);
          await tap('source-reveal');
          await t.enterText(
            by('source-text'),
            'socks://first.invalid:1\nsocks://second.invalid:2',
          );
          await tap('review');
          expect(find.text(labels.wizardBadSource), findsOneWidget);
          expect((await rows()).length, 1);
          await tap('source-reveal');
          await t.enterText(
            by('source-text'),
            original.replaceFirst('Provider server', 'My server'),
          );
          await tap('review');
          expect(find.textContaining(secret), findsNothing);
          expect((await rows()).length, 1);
          await tap('confirm');
          await copying;
          expect((await rows()).last.name, 'My server');
          expect(
            (await db.serverNodesDao.byId(id))!.rawSource == original,
            isTrue,
          );
          expect(engine.current.phase, VpnPhase.disconnected);
          expect(calls, [true, false, true, false, true, false]);
          final log = sink.buffer.expand((e) => e.lines).join('\n');
          expect(log, isNot(contains('test-value')));
          expect(log, isNot(contains('server.invalid')));
          expect(log, isNot(contains('trojan://')));
          expect(t.takeException(), isNull);
        } finally {
          await t.pumpWidget(const SizedBox.shrink());
          await t.pump(Duration.zero);
          engine.dispose();
          await logger.close();
          await db.close();
          await t.pump(Duration.zero);
        }
      },
    );
  }
}
