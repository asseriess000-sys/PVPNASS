import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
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
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/fake_vpn_engine.dart';
import 'package:pvpnass/domain/subscription/subscription_metadata.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

import '../support/android_ui_fakes.dart';

class _Panel extends Fake implements SubscriptionClient {
  @override
  String get osName => 'Android';

  bool includeNord = true;
  int? rulePort;

  String get content {
    final port = rulePort;
    if (port == null) {
      return [
        'socks://fixture.invalid:1080#Atlas',
        if (includeNord) 'socks://other.invalid:1081#Nord',
      ].join('\n');
    }
    return jsonEncode([
      for (final (name, host, block) in [
        ('Atlas', 'fixture.invalid', 23),
        if (includeNord) ('Nord', 'other.invalid', port),
      ])
        {
          'remarks': name,
          'outbounds': [
            {
              'tag': 'proxy',
              'protocol': 'socks',
              'settings': {
                'servers': [
                  {'address': host, 'port': 1080},
                ],
              },
            },
            {'tag': 'deny', 'protocol': 'blackhole'},
          ],
          'routing': {
            'rules': [
              {
                'type': 'field',
                'port': block.toString(),
                'outboundTag': 'deny',
              },
            ],
          },
        },
    ]);
  }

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
    parsed: SubscriptionParser.parse(content),
    viaLocalProxy: false,
  );
}

class _LiveVpn extends RecordingAndroidVpnEngine {
  @override
  int get stopEpoch => 3;
  @override
  Future<VpnError?> validateSwitch(int nodeId) async => null;
  @override
  Future<VpnError?> switchWhileConnected(
    int id,
    int epoch, {
    required bool restore,
  }) async {
    opens.add(id);
    current = VpnSession(VpnPhase.connected, nodeId: id);
    return null;
  }
}

enum _Change {
  removed,
  rules,
  link,
  json,
  heading,
  favoriteAndPing,
  demo,
  unsupported,
}

void main() {
  for (final (live, ask, change) in [
    for (final change in _Change.values) (false, false, change),
    (true, false, _Change.rules),
    (true, true, _Change.rules),
    (true, true, _Change.removed),
    (true, true, _Change.favoriteAndPing),
  ]) {
    final mode = live ? 'live' : 'offline';
    testWidgets(
      'Android $mode selection checks the displayed profile / ${change.name} ask=$ask',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(390, 844);
        addTearDown(tester.view.reset);
        final db = AppDatabase(NativeDatabase.memory());
        final messenger = tester.binding.defaultBinaryMessenger
          ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
            if (call.method == 'vpnProtection') {
              return {'alwaysOn': false, 'lockdown': false};
            }
            return null;
          });
        addTearDown(
          () => messenger.setMockMethodCallHandler(
            AndroidVpnEngine.channel,
            null,
          ),
        );
        final engine = live ? _LiveVpn() : FakeVpnEngine();
        final panel = _Panel();
        if (change == _Change.rules) panel.rulePort = 1080;
        final secrets = InMemorySecureStore();
        final repo = SubscriptionRepository(
          db: db,
          secrets: secrets,
          canReplaceNodes: (ids) async => !ids.contains(engine.current.nodeId),
          client: panel,
        );
        try {
          final source = await repo.add('https://one.invalid/source.txt');
          final nodes = db.serverNodesDao;
          final id = source.subscriptionId;
          final rows = await nodes.bySubscription(id);
          final old = rows.first;
          final other = rows.last;
          expect(old.id, isNot(other.id));
          const key = SubscriptionRepository.selectedNodeKey;
          await db.settingsDao.put(key, old.id.toString());
          await db.settingsDao.put('vpn.confirmSwitch', ask ? 'on' : 'off');
          if (engine is _LiveVpn) {
            engine.current = VpnSession(VpnPhase.connected, nodeId: old.id);
          }
          Future<void> changeTarget(ServerNodesCompanion values) async {
            final update = db.update(db.serverNodes)
              ..where((n) => n.id.equals(other.id));
            expect(await update.write(values), 1);
          }

          if (change == _Change.demo) {
            await changeTarget(
              const ServerNodesCompanion(
                address: Value('demo.invalid'),
                rawSource: Value('socks://demo.invalid:1081#Nord'),
              ),
            );
          }
          if (change == _Change.unsupported) {
            await changeTarget(
              const ServerNodesCompanion(
                protocol: Value('unknown'),
                rawSource: Value('unknown://other.invalid:1081#Nord'),
              ),
            );
          }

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
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('server-picker')));
          await tester.pumpAndSettle();
          final stale = find.text('Nord');
          expect(stale, findsOneWidget);
          final l = AppLocalizations.of(tester.element(stale));
          final accept = find.widgetWithText(FilledButton, l.swapNow);
          if (ask) {
            await tester.tap(stale);
            await tester.pumpAndSettle();
            expect(accept, findsOneWidget);
          }
          switch (change) {
            case _Change.removed:
              panel.includeNord = false;
              await repo.refresh(id);
              expect(await nodes.byId(other.id), isNull);
            case _Change.rules:
              panel.rulePort = 1081;
              await repo.refresh(id);
              final updated = await nodes.byId(other.id);
              expect(updated, isNotNull);
              expect(updated!.rawSource, isNot(other.rawSource));
            case _Change.link:
              await changeTarget(
                const ServerNodesCompanion(
                  rawSource: Value('socks://replacement.invalid:1081#Nord'),
                ),
              );
            case _Change.json:
              await changeTarget(
                const ServerNodesCompanion(
                  providerJson: Value('{"routing":{"rules":[]}}'),
                ),
              );
            case _Change.heading:
              await changeTarget(
                const ServerNodesCompanion(kind: Value('header')),
              );
            case _Change.favoriteAndPing:
              await nodes.setFavorite(other.id, favorite: true);
              await nodes.saveDelay(other.id, 23, DateTime.now());
            case _Change.demo:
            case _Change.unsupported:
              break;
          }

          if (ask) {
            // Список успел обновиться под диалогом подтверждения.
            await tester.pumpAndSettle();
            await tester.tap(accept);
          } else {
            // Обновление завершено, но телефон ещё показывает прошлый кадр.
            await tester.tap(stale);
          }
          await tester.pumpAndSettle();
          final staleProfile = const {
            _Change.removed,
            _Change.rules,
            _Change.link,
            _Change.json,
            _Change.heading,
          }.contains(change);
          expect(
            await db.settingsDao.get(key),
            (staleProfile ? old.id : other.id).toString(),
          );
          if (engine is _LiveVpn) {
            expect(engine.current.phase, VpnPhase.connected);
            expect(engine.current.nodeId, staleProfile ? old.id : other.id);
            expect(engine.opens, staleProfile ? isEmpty : [other.id]);
            expect(engine.stops, 0);
          } else {
            expect(engine.current.phase, VpnPhase.disconnected);
          }
          expect(
            find.text(l.serverListChanged),
            staleProfile ? findsOneWidget : findsNothing,
          );
          expect(
            find.byKey(const Key('server-picker')),
            staleProfile ? findsNothing : findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          if (engine is FakeVpnEngine) engine.dispose();
          await tester.pump(Duration.zero);
          await db.close();
        }
      },
    );
  }
}
