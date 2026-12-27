import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/fake_vpn_engine.dart';
import 'package:pvpnass/domain/subscription/subscription_metadata.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

class _Panel extends Fake implements SubscriptionClient {
  @override
  String get osName => 'Android';

  int port = 1080;
  @override
  SubscriptionClient withTimeout(
    Duration? timeout, {
    bool addressCheck = false,
  }) => this;

  @override
  Future<SubscriptionResponse> fetch(
    String url, {
    bool sendHwid = true,
    String? userAgentOverride,
    CancelToken? cancelToken,
    String? fallbackUrl,
    ConfirmedFallback? crossOrigin,
    String? ifNoneMatch,
    Future<bool> Function()? mayFallback,
  }) async => SubscriptionResponse(
    metadata: const SubscriptionMetadata(),
    parsed: SubscriptionParser.parse('socks://fixture.invalid:$port#Atlas'),
    viaLocalProxy: false,
  );
}

void main() {
  testWidgets('phone refresh cannot disconnect an active server', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    final engine = FakeVpnEngine();
    final panel = _Panel();
    final secrets = InMemorySecureStore();
    final repo = SubscriptionRepository(
      db: db,
      secrets: secrets,
      canReplaceNodes: (ids) async => !ids.contains(engine.current.nodeId),
      client: panel,
    );
    final source = await repo.add('https://one.invalid/source.txt');
    final nodes = db.serverNodesDao;
    final id = source.subscriptionId;
    final old = (await nodes.bySubscription(id)).single;
    const key = SubscriptionRepository.selectedNodeKey;
    await db.settingsDao.put(key, old.id.toString());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(secrets),
          vpnEngineProvider.overrideWithValue(engine),
          subscriptionRepositoryProvider.overrideWithValue(repo),
        ],
        child: const PvpnassApp(),
      ),
    );
    try {
      await tester.pumpAndSettle();
      engine.connect(old.id);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(engine.current.phase, VpnPhase.connected);
      await tester.tap(find.byKey(const Key('server-picker')));
      await tester.pumpAndSettle();
      final refresh = find.byIcon(Icons.refresh_rounded);
      final l = AppLocalizations.of(tester.element(refresh));
      panel.port = 1081;
      await tester.tap(refresh);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(l.failSubActiveTitle), findsOneWidget);
      expect(engine.current.phase, VpnPhase.connected);
      expect(engine.current.nodeId, old.id);
      expect(await db.settingsDao.get(key), old.id.toString());
      expect(await nodes.bySubscription(id), [old]);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      engine.dispose();
      await tester.pump(Duration.zero);
      await db.close();
    }
  });
}
