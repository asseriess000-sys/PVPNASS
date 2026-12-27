import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/fake_vpn_engine.dart';
import 'package:pvpnass/data/vpn/session_engine.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/automatic_choice.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/latency_indicator.dart';
import 'package:pvpnass/features/home/server_groups.dart';
import 'package:pvpnass/features/home/server_tile.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class _Probes extends FakeVpnEngine implements SessionEngine {
  _Probes(this.db);
  final AppDatabase db;
  final measured = <int>[];
  final results = <int, int>{};
  Completer<void>? wait;
  @override
  String? sessionMode;
  @override
  bool? get profileRules => null;
  @override
  void cancelMeasurements() {}
  @override
  Future<int?> measure(ServerNodeRow row) async {
    measured.add(row.id);
    await wait?.future;
    final ms = results[row.id];
    await db.serverNodesDao.saveMeasuredDelay(row, ms, DateTime.now());
    return ms;
  }
}

void main() {
  late AppDatabase db;
  late _Probes engine;
  late int sub;
  const selected = SubscriptionRepository.selectedNodeKey;
  const link = 'socks://fixture.invalid:1080';
  final pick = find.byKey(const Key('auto-pick-server'));
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('ui.motion', 'off');
    engine = _Probes(db);
    sub = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(name: 'First', urlSecretKey: 'fixture'),
    );
  });
  tearDown(() => db.close());
  Future<int> insert(String name, {int? source, String raw = link}) =>
      db.serverNodesDao.insert(
        ServerNodesCompanion.insert(
          subscriptionId: Value(source ?? sub),
          stableKey: '$name-$raw',
          name: name,
          protocol: 'socks',
          address: 'fixture.invalid',
          port: 1080,
          rawSource: raw,
        ),
      );

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester, {
    bool phone = false,
    Size? viewport,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize =
          viewport ?? (phone ? const Size(390, 844) : const Size(1120, 800));
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          vpnEngineProvider.overrideWith((ref) {
            // Таймер статистики должен остановиться при закрытии дерева,
            // до проверки незавершённых таймеров самим Flutter.
            ref.onDispose(engine.dispose);
            return engine;
          }),
          initialPreferencesProvider.overrideWithValue(
            const AppPreferences(language: LanguagePreference.english),
          ),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
    if (phone) await tap(tester, find.byKey(const Key('server-picker')));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  }

  testWidgets('the fastest tab and shortcut exclude stale and failed results', (
    tester,
  ) async {
    final old = await insert('Expired');
    final slow = await insert('Reachable');
    final failed = await insert('Failed');
    await insert('Untested');
    await db.settingsDao.put(selected, '$slow');
    await db.settingsDao.put('ping.display', 'check');
    final now = DateTime.now();
    final stale = now.subtract(const Duration(minutes: 6));
    await db.serverNodesDao.saveDelay(old, 1, stale);
    await db.serverNodesDao.saveDelay(slow, 480, now);
    await db.serverNodesDao.saveDelay(failed, null, now);
    await open(tester);
    try {
      final fast = find.descendant(
        of: find.byType(ServerTabs),
        matching: find.byKey(const ValueKey(2)),
      );
      await tap(tester, fast.last);
      final best = find.byKey(const Key('pick-best'));
      expect(
        tester
            .widgetList<ServerTile>(find.byType(ServerTile))
            .map((tile) => tile.row.id),
        [slow],
      );
      expect(
        find.descendant(of: best, matching: find.byIcon(Icons.check_rounded)),
        findsOneWidget,
      );
      await db.serverNodesDao.saveDelay(slow, 480, stale);
      await tester.pumpAndSettle();
      expect(find.byType(ServerTile), findsNothing);
      expect(
        find.descendant(of: best, matching: find.byType(LatencyIndicator)),
        findsNothing,
      );
      expect(engine.measured, isEmpty);
      expect(await db.settingsDao.get(selected), '$slow');
    } finally {
      await close(tester);
    }
  });

  testWidgets(
    'Android keeps the paired JSON ahead of a faster favourite link',
    (tester) async {
      final other = await insert('Active');
      final fallback = await insert('Same name');
      final profile = await insert(
        'Same name',
        raw: '{"routing":{"balancers":[{"tag":"fixture"}]}}',
      );
      await db.settingsDao.put(selected, '$other');
      await db.serverNodesDao.setFavorite(fallback, favorite: true);
      final now = DateTime.now();
      await db.serverNodesDao.saveDelay(fallback, 1, now);
      await db.serverNodesDao.saveDelay(profile, 310, now);
      await open(tester, phone: true);
      try {
        int displayed() => tester
            .widgetList<ServerTile>(find.byType(ServerTile))
            .singleWhere((tile) => tile.row.name == 'Same name')
            .row
            .id;
        expect(displayed(), profile);
        final fast = find.descendant(
          of: find.byType(ServerTabs),
          matching: find.byKey(const ValueKey(2)),
        );
        await tap(tester, fast.last);
        expect(displayed(), profile);
        await db.settingsDao.put(selected, '$fallback');
        await tester.pumpAndSettle();
        expect(displayed(), fallback);
        await db.settingsDao.put(selected, '$other');
        await db.settingsDao.put('vpn.useProfileRules', 'off');
        await tester.pumpAndSettle();
        expect(displayed(), fallback);
        expect((await db.serverNodesDao.byId(fallback))!.isFavorite, isTrue);
        expect(engine.measured, isEmpty);
        expect(engine.current.phase, VpnPhase.disconnected);
      } finally {
        await close(tester);
      }
    },
  );

  testWidgets(
    'current card separates checking, a slow answer and a subsequent failure',
    (tester) async {
      final node = await insert('Current');
      await db.settingsDao.put(selected, '$node');
      await db.settingsDao.put('ping.display', 'check');
      await db.settingsDao.put('ping.showTime', 'on');
      await open(tester);
      final current = find.byKey(const Key('ping-current'));
      Finder icon(IconData glyph) =>
          find.descendant(of: current, matching: find.byIcon(glyph));
      try {
        expect(icon(Icons.priority_high_rounded), findsNothing);
        engine.results[node] = 480;
        engine.wait = Completer<void>();
        await tester.tap(current);
        await tester.pump();
        expect(icon(Icons.hourglass_top_rounded), findsOneWidget);
        expect(icon(Icons.check_rounded), findsNothing);
        engine.wait!.complete();
        await tester.pumpAndSettle();
        expect(icon(Icons.check_rounded), findsOneWidget);
        final measured = (await db.serverNodesDao.byId(node))!.lastDelayAt;
        expect(measured, isNotNull);
        final sample = LatencySample(480, measured);
        expect(
          find.descendant(of: current, matching: find.text(sample.clock())),
          findsOneWidget,
        );
        await tester.longPress(icon(Icons.check_rounded));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(sample.clock(seconds: true), findRichText: true),
          findsOneWidget,
        );
        expect(engine.measured, [node]);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        engine.results.clear();
        await tap(tester, current);
        expect(icon(Icons.priority_high_rounded), findsOneWidget);
        expect(engine.measured, [node, node]);
        expect(engine.current.phase, VpnPhase.disconnected);
      } finally {
        if (engine.wait?.isCompleted == false) engine.wait!.complete();
        await close(tester);
      }
    },
  );

  testWidgets(
    'long press on a phone ping still opens the server menu with exact time',
    (tester) async {
      final node = await insert('Current');
      await db.settingsDao.put(selected, '$node');
      await db.settingsDao.put('ping.display', 'check');
      final now = DateTime.now();
      await db.serverNodesDao.saveDelay(node, 480, now);
      await open(tester, phone: true);
      try {
        final glyph = find.descendant(
          of: find.byType(ServerTile),
          matching: find.byIcon(Icons.check_rounded),
        );
        await tester.longPress(glyph);
        await tester.pumpAndSettle();
        final message = find.textContaining(
          LatencySample(480, now).clock(seconds: true),
        );
        expect(message, findsOneWidget);
        expect(tester.widget<Text>(message).data, contains('480'));
        expect(find.text('View JSON'), findsOneWidget);
        expect(engine.measured, isEmpty);
        expect(tester.takeException(), isNull);
      } finally {
        await close(tester);
      }
    },
  );

  for (final matte in [false, true]) {
    testWidgets(
      'a large clock and the filter fit a narrow screen, matte=$matte',
      (tester) async {
        final node = await insert('Selected');
        await db.settingsDao.put(selected, '$node');
        await db.settingsDao.put('ping.display', 'check');
        await db.settingsDao.put('ping.showTime', 'on');
        await db.settingsDao.put('ui.glass', matte ? 'low' : 'high');
        if (matte) {
          await db.settingsDao.put(
            'ui.studio',
            '{"layout":"panels","card":"classic"}',
          );
        }
        final now = DateTime.now();
        await db.serverNodesDao.saveDelay(node, 480, now);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await open(tester, viewport: const Size(320, 568));
        try {
          final button = find.byKey(const Key('ping-current'));
          expect(
            find.descendant(
              of: button,
              matching: find.byIcon(Icons.check_rounded),
            ),
            findsOneWidget,
          );
          final stamp = find.text(LatencySample(480, now).clock());
          expect(find.descendant(of: button, matching: stamp), findsOneWidget);
          await tap(tester, find.byKey(const Key('server-picker')));
          for (final style in ['dot', 'bars', 'both', 'time', 'check']) {
            await db.settingsDao.put('ping.display', style);
            await tester.pumpAndSettle();
            expect(
              find.descendant(of: find.byType(ServerTile), matching: stamp),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          }
          await tap(tester, find.byKey(const Key('latency-filter')));
          await tap(tester, find.byKey(const Key('latency-filter-reachable')));
          await tap(tester, find.byKey(const Key('clear-latency-filter')));
          expect(find.byKey(const Key('latency-filter-active')), findsNothing);
          expect(engine.measured, isEmpty);
          expect(tester.takeException(), isNull);
        } finally {
          await close(tester);
        }
      },
    );
  }

  for (final phone in [true, false]) {
    testWidgets(
      'result filter intersects search and variants without changing favorite or selection, phone=$phone',
      (tester) async {
        final selectedLink = await insert('EU One');
        final json = await insert(
          'EU One',
          raw: '{"routing":{"balancers":[{"tag":"fixture"}]}}',
        );
        final old = await insert('EU Two');
        final unknown = await insert('EU Three');
        final skip = await insert('Elsewhere');
        await db.settingsDao.put(selected, '$selectedLink');
        await db.serverNodesDao.setFavorite(selectedLink, favorite: true);
        final now = DateTime.now();
        await db.serverNodesDao.saveDelay(selectedLink, null, now);
        await db.serverNodesDao.saveDelay(json, 480, now);
        await db.serverNodesDao.saveDelay(
          old,
          3,
          now.subtract(const Duration(minutes: 6)),
        );
        await db.serverNodesDao.saveDelay(skip, 8, now);
        if (phone) {
          tester.platformDispatcher.textScaleFactorTestValue = 1.6;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        }
        await open(tester, phone: phone);
        try {
          final search = find.byKey(const Key('server-search'));
          await tester.enterText(search, 'EU');
          await tester.pumpAndSettle();
          final tile = find.byType(ServerTile);
          for (final (mode, id) in [
            ('reachable', json),
            ('failed', selectedLink),
            ('stale', old),
            ('empty', unknown),
          ]) {
            await tap(tester, find.byKey(const Key('latency-filter')));
            await tap(tester, find.byKey(ValueKey('latency-filter-$mode')));
            expect(tile, findsOneWidget, reason: mode);
            final row = tester.widget<ServerTile>(tile);
            expect(row.row.id, id);
            expect(row.group.balancer, isNull);
            expect(row.group.balancedOnly, id == json);
            expect(row.selected, id == selectedLink);
            expect(engine.measured, isEmpty);
            expect(await db.settingsDao.get(selected), '$selectedLink');
          }
          await tap(tester, find.byKey(const Key('clear-latency-filter')));
          expect(find.byKey(const Key('latency-filter-active')), findsNothing);
          expect(tester.widget<TextField>(search).controller!.text, 'EU');
          expect(
            tester.widgetList<ServerTile>(tile).map((w) => w.row.id),
            unorderedEquals([selectedLink, old, unknown]),
          );
          final first = tester
              .widgetList<ServerTile>(tile)
              .firstWhere((w) => w.row.id == selectedLink);
          expect(first.group.balancer?.id, json);
          expect(first.row.isFavorite, isTrue);
          expect((await db.serverNodesDao.byId(json))!.isFavorite, isFalse);
          expect(engine.measured, isEmpty);
          expect(engine.current.phase, VpnPhase.disconnected);
          expect(tester.takeException(), isNull);
        } finally {
          await close(tester);
        }
      },
    );
  }

  testWidgets('explicit choice probes only the filtered compatible rows', (
    tester,
  ) async {
    final other = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(name: 'Second', urlSecretKey: 'other'),
    );
    final old = await insert('EU West');
    final winner = await insert('EU East');
    await insert('EU Broken', raw: 'invalid');
    await insert('Asia');
    await insert('EU South', source: other);
    await db.settingsDao.put(selected, '$old');
    engine.results.addAll({old: 90, winner: 31});
    await open(tester);
    await tap(tester, find.byIcon(Icons.filter_list));
    await tap(tester, find.widgetWithText(CheckedPopupMenuItem<int>, 'First'));
    await tester.enterText(find.byKey(const Key('server-search')), 'EU');
    await tester.pumpAndSettle();
    await tap(tester, find.byIcon(Icons.sort));
    expect(engine.measured, isEmpty);
    await tap(tester, pick);
    expect(engine.measured, unorderedEquals([old, winner]));
    expect(await db.settingsDao.get(selected), '$winner');
    expect(engine.current.phase, VpnPhase.disconnected);
    await close(tester);
  });

  testWidgets('phone failed measurements keep the previous choice', (
    tester,
  ) async {
    final old = await insert('West');
    final next = await insert('East');
    await db.settingsDao.put(selected, '$old');
    await db.serverNodesDao.saveDelay(next, 1, DateTime.now());
    await open(tester, phone: true);
    await tap(tester, find.byIcon(Icons.swap_vert_rounded));
    await tap(tester, pick);
    expect(engine.measured, unorderedEquals([old, next]));
    expect(await db.settingsDao.get(selected), '$old');
    expect(find.textContaining('No measurements.'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a cancelled series cannot select its late winner', (
    tester,
  ) async {
    final old = await insert('West');
    final next = await insert('East');
    await db.settingsDao.put(selected, '$old');
    engine.results[next] = 4;
    engine.wait = Completer<void>();
    await open(tester);
    await tap(tester, find.byIcon(Icons.sort));
    await tester.tap(pick);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byIcon(Icons.stop_circle_outlined));
    engine.wait!.complete();
    await tester.pumpAndSettle();
    expect(await db.settingsDao.get(selected), '$old');
    await close(tester);
  });

  for (final mode in ['tun', 'proxyOnly']) {
    testWidgets(
      'connected choice uses recent results only and asks before switching ($mode)',
      (tester) async {
        engine.sessionMode = mode;
        final old = await insert('West');
        final next = await insert('East');
        await db.settingsDao.put(selected, '$old');
        await db.settingsDao.put('vpn.confirmSwitch', 'on');
        await db.serverNodesDao.saveDelay(
          old,
          1,
          DateTime.now().subtract(const Duration(minutes: 6)),
        );
        engine.current = VpnSession(VpnPhase.connected, nodeId: old);
        await open(tester);
        await tap(tester, find.byIcon(Icons.sort));
        if (mode == 'proxyOnly') {
          expect(find.textContaining('The VPN is on'), findsNothing);
        }
        await tap(tester, pick);
        expect(find.textContaining('No recent results.'), findsOneWidget);
        expect(engine.measured, isEmpty);
        await db.serverNodesDao.saveDelay(next, 19, DateTime.now());
        await tester.pumpAndSettle();
        await tap(tester, find.byIcon(Icons.sort));
        await tap(tester, pick);
        expect(find.byType(SurfaceAlert), findsOneWidget);
        expect(
          find.text(
            'Switching servers stops Wi-Fi proxy sharing. An automatically generated password will change.',
          ),
          mode == 'proxyOnly' ? findsOneWidget : findsNothing,
        );
        expect(engine.current.nodeId, old);
        await tester.tap(
          find.descendant(
            of: find.byType(SurfaceAlert),
            matching: find.byType(FilledButton),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(engine.measured, isEmpty);
        expect(engine.current.nodeId, next);
        expect(await db.settingsDao.get(selected), '$next');
        await close(tester);
      },
    );
  }

  for (final jsonFirst in [false, true]) {
    test('same name and two JSON profiles, JSON first=$jsonFirst', () async {
      Future<int> profile(String tag) => insert(
        'West',
        raw: jsonEncode({
          'outbounds': [
            {
              'protocol': 'socks',
              'tag': tag,
              'settings': {'address': '$tag.invalid', 'port': 1080},
            },
          ],
          'routing': {
            'balancers': [
              {
                'tag': 'all',
                'selector': [tag],
              },
            ],
            'rules': [
              {'network': 'tcp,udp', 'balancerTag': 'all'},
            ],
          },
        }),
      );
      final a = jsonFirst ? await profile('a') : null;
      final id = await insert('West');
      final expected = a ?? await profile('a');
      await profile('b');
      final rows = await db.serverNodesDao.bySubscription(sub);
      final group = ServerGroup.collect(rows);
      expect(group, hasLength(3));
      expect(group.every((g) => g.balancer == null), isTrue);
      final plain = rows.firstWhere((r) => r.id == id);
      const android = AutomaticChoice(
        current: null,
        preferJson: true,
        protectPairs: true,
      );
      List<ServerNodeRow> candidates(AutomaticChoice choice) => [
        for (final g in group) ?choice.candidate(g, g.variants.toList()),
      ];
      expect(candidates(android).map((r) => r.id), isNot(contains(id)));
      expect(
        android.best(candidates(android), (r) => r.id == id ? 1 : 50)?.id,
        expected,
      );
      expect(ServerGroup.firstUsable(rows, protectPairs: true), expected);
      expect(ServerGroup.firstUsable(rows), rows.first.id);
      final otherSource = plain.copyWith(subscriptionId: Value(sub + 1));
      expect(
        ServerGroup.firstUsable([
          otherSource,
          ...rows.where((r) => r.id != id),
        ], protectPairs: true),
        id,
      );
      expect(
        candidates(
          AutomaticChoice(current: plain, preferJson: true, protectPairs: true),
        ),
        contains(plain),
      );
      expect(
        candidates(
          const AutomaticChoice(
            current: null,
            preferJson: false,
            protectPairs: true,
          ),
        ),
        contains(plain),
      );
    });
  }

  test('paired variants, routing source, ties and future dates', () async {
    final id = await insert('West');
    final json = jsonEncode({
      'outbounds': [
        {
          'protocol': 'socks',
          'tag': 'one',
          'settings': {'address': 'fixture.invalid', 'port': 1080},
        },
      ],
      'routing': {
        'balancers': [
          {
            'tag': 'all',
            'selector': ['one'],
          },
        ],
      },
    });
    final variant = await insert('West', raw: json);
    final plain = (await db.serverNodesDao.byId(id))!;
    final balanced = (await db.serverNodesDao.byId(variant))!;
    final pair = ServerGroup(plain, balanced);
    const fresh = AutomaticChoice(
      current: null,
      preferJson: true,
      protectPairs: true,
    );
    final star = plain.copyWith(isFavorite: true);
    expect(fresh.candidate(pair, [star, balanced]), balanced);
    expect(fresh.candidate(pair, [star]), isNull);
    final activeLink = AutomaticChoice(
      current: plain,
      preferJson: true,
      protectPairs: true,
    );
    expect(activeLink.candidate(pair, [plain, balanced]), plain);
    final links = AutomaticChoice(current: plain, preferJson: true);
    final panel = AutomaticChoice(current: balanced, preferJson: true);
    expect(links.candidate(pair, [balanced, plain]), plain);
    expect(panel.candidate(pair, [plain, balanced]), balanced);
    expect(panel.candidate(pair, [plain]), isNull);
    expect(links.candidate(ServerGroup(balanced), [balanced]), isNull);
    expect(links.best([plain.copyWith(id: 99), plain], (_) => 40), plain);
    final now = DateTime.now();
    expect(
      AutomaticChoice.recent(now.add(const Duration(seconds: 1)), now),
      isFalse,
    );
    expect(AutomaticChoice.recent(null, now), isFalse);
  });
}
