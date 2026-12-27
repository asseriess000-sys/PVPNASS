import 'dart:convert';

import 'package:country_flags/country_flags.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/db/daos/server_nodes_dao.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/fake_vpn_engine.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';
import 'package:pvpnass/domain/subscription/subscription_metadata.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/floating_navigation.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/node_details.dart';
import 'package:pvpnass/features/home/server_folders.dart';
import 'package:pvpnass/features/home/server_groups.dart';
import 'package:pvpnass/features/home/server_tile.dart';
import 'package:pvpnass/features/home/studio_catalog.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class _LocalInspection extends Fake implements SubscriptionInspection {
  @override
  final response = SubscriptionResponse(
    metadata: const SubscriptionMetadata(),
    parsed: SubscriptionParser.parse('socks://unit.invalid:1080'),
    viaLocalProxy: false,
  );
}

class _LocalRefresh implements SubscriptionRepository {
  @override
  Future<SubscriptionInspection> inspect(int id) async => _LocalInspection();
  final updated = <int>[];
  final attempts = <String>[];
  @override
  Future<RefreshResult> add(String url, {String? name}) async {
    attempts.add(url);
    if (attempts.length == 2) throw StateError('offline');
    return await refresh(1);
  }

  @override
  Future<RefreshResult> refresh(int id) async {
    updated.add(id);
    return RefreshResult(
      subscriptionId: id,
      sync: const NodeSyncResult(added: 0, updated: 0, removedIds: []),
      metadata: const SubscriptionMetadata(),
      viaLocalProxy: false,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late AppDatabase db;
  late int sub;
  const name = '🇪🇺 Auto';
  const json = '{"remarks":"Auto","routing":{"balancers":[{"tag":"auto"}]}}';
  const link = 'socks://example.invalid:1080';
  String pool(String id) => jsonEncode({
    'remarks': id,
    'observatory': {
      'subjectSelector': ['$id-'],
      'probeURL': 'https://fixture.invalid/health',
      'probeInterval': '1m',
    },
    'outbounds': [
      for (var i = 0; i < 4; i++)
        {
          'tag': '$id-$i',
          'protocol': 'socks',
          'settings': {
            'servers': [
              {'address': '$id-$i.invalid', 'port': 1080},
            ],
          },
        },
    ],
    'routing': {
      'balancers': [
        {
          'tag': 'auto',
          'selector': ['$id-'],
          'fallbackTag': '$id-0',
          'strategy': {'type': 'leastPing'},
        },
      ],
    },
  });

  Future<int> insert(
    String key,
    String raw, {
    int? source,
    String title = name,
    String kind = 'server',
  }) => db.serverNodesDao.insert(
    ServerNodesCompanion.insert(
      subscriptionId: Value(source),
      stableKey: key,
      name: title,
      protocol: 'socks',
      kind: Value(kind),
      address: 'example.invalid',
      port: 1080,
      rawSource: raw,
    ),
  );
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('ui.motion', 'off');
    sub = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(name: 'Test', urlSecretKey: 'fixture'),
    );
  });
  tearDown(() => db.close());

  testWidgets(
    'Android provider contact never displaces settings or opens on a single tap',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await insert('one', pool('A'), source: sub);
      await db.subscriptionsDao.patch(
        sub,
        const SubscriptionsCompanion(
          supportUrl: Value('https://support.invalid/private?sample=hidden'),
          webPageUrl: Value('https://account.invalid/personal#sensitive'),
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          ],
          child: const PvpnassApp(),
        ),
      );
      await tester.pumpAndSettle();
      try {
        for (final (icon, origin) in [
          (Icons.chat_bubble_outline_rounded, 'https://support.invalid'),
          (Icons.person_outline_rounded, 'https://account.invalid'),
        ]) {
          await tester.tap(find.byIcon(Icons.menu_rounded));
          await tester.pumpAndSettle();
          final item = find.byIcon(icon);
          final settings = find.text('Settings');
          expect(
            tester.getTopLeft(settings).dy,
            lessThan(tester.getTopLeft(item).dy),
          );
          await tester.ensureVisible(item);
          await tester.pumpAndSettle();
          await tester.tap(item);
          await tester.pumpAndSettle();
          expect(find.text(origin), findsOneWidget);
          expect(find.textContaining('hidden'), findsNothing);
          expect(find.textContaining('sensitive'), findsNothing);
          await tester.tap(find.byKey(const Key('provider-link-cancel')));
          await tester.pumpAndSettle();
          expect(find.text(origin), findsNothing);
        }
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
      }
    },
  );

  testWidgets(
    'inspection does not refresh, long press can switch between source and full JSON',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await insert('one', pool('A'), source: sub);
      final repo = _LocalRefresh();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            subscriptionRepositoryProvider.overrideWithValue(repo),
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          ],
          child: const PvpnassApp(),
        ),
      );
      await tester.pumpAndSettle();
      try {
        await tester.tap(find.byKey(const Key('server-picker')));
        await tester.pumpAndSettle();
        await tester.longPress(find.byType(ServerTile).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('View JSON'));
        await tester.pumpAndSettle();
        String shown() =>
            tester.widget<SelectableText>(find.byType(SelectableText)).data!;
        expect(jsonDecode(shown()), jsonDecode(pool('A')));
        expect(find.text('Original profile JSON'), findsOneWidget);
        await tester.tap(find.text('Configuration for Xray'));
        await tester.pumpAndSettle();
        expect(shown(), contains('"inbounds"'));
        expect(shown(), contains('"balancers"'));
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('back-home')));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.menu_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.manage_accounts_outlined));
        await tester.pumpAndSettle();
        final inspect = find.byKey(const Key('inspect-subscription'));
        await tester.ensureVisible(inspect);
        await tester.tap(inspect);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('On device • Servers 1 · JSON 1'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Panel response • Servers 1 · JSON 0'),
          findsOneWidget,
        );
        expect(find.textContaining('unit.invalid'), findsNothing);
        expect(repo.updated, isEmpty);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
      }
    },
  );

  testWidgets('all presets keep one menu and recolor an open subscription', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await insert('one', link, source: sub);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
        ],
        child: const PvpnassApp(),
      ),
    );
    try {
      await tester.pumpAndSettle();
      final menu = find.byIcon(Icons.menu_rounded);
      final context = tester.element(menu);
      final prefs = ProviderScope.containerOf(
        context,
        listen: false,
      ).read(appPreferencesProvider.notifier);
      await db.settingsDao.put('ui.glass', 'balanced');
      final presets = StudioCatalog(AppLocalizations.of(context)).presets;
      final identities = <(String?, String?, String?)>{};
      for (final (label, style) in presets.values) {
        expect(
          identities.add((
            style['accent'],
            style['power'],
            style['background'],
          )),
          isTrue,
          reason: label,
        );
        await db.settingsDao.put(studioKey, jsonEncode(style));
        await tester.pumpAndSettle();
        expect(menu, findsOneWidget, reason: label);
        expect(find.byIcon(Icons.tune), findsNothing, reason: label);
        expect(
          Theme.of(tester.element(menu)).colorScheme.secondary,
          AppTheme.dark(style).colorScheme.secondary,
          reason: label,
        );
      }
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.manage_accounts_outlined));
      await tester.pumpAndSettle();
      final refresh = find.byKey(const Key('subscription-refresh'));
      for (final light in [false, true]) {
        await prefs.setTheme(
          light ? ThemePreference.light : ThemePreference.dark,
        );
        for (final (label, style) in presets.values) {
          await db.settingsDao.put(studioKey, jsonEncode(style));
          await tester.pumpAndSettle();
          final c = (light ? AppTheme.light(style) : AppTheme.dark(style))
              .colorScheme;
          expect(
            find.descendant(
              of: find.byKey(const Key('subscription-details')),
              matching: find.byType(BackdropFilter),
            ),
            usesGlass(style) ? findsOneWidget : findsNothing,
            reason: label,
          );
          final button = tester.widget<FilledButton>(refresh).style!;
          expect(
            button.backgroundColor!.resolve({}),
            c.secondary,
            reason: label,
          );
          expect(
            button.foregroundColor!.resolve({}),
            c.onSecondary,
            reason: label,
          );
          final a = c.secondary.computeLuminance() + .05;
          final b = c.onSecondary.computeLuminance() + .05;
          expect(
            a > b ? a / b : b / a,
            greaterThanOrEqualTo(4.5),
            reason: label,
          );
          expect(find.byKey(const Key('close-subscription')), findsOneWidget);
        }
      }
      tester.view.physicalSize = const Size(320, 480);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      final advanced = find.text(
        AppLocalizations.of(tester.element(refresh)).advancedSettings,
      );
      await tester.ensureVisible(advanced);
      await tester.pumpAndSettle();
      await tester.tap(advanced);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final close = find.byKey(const Key('close-subscription'));
      await tester.ensureVisible(close);
      await tester.pumpAndSettle();
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(refresh, findsNothing);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    }
  });

  testWidgets(
    'compact menu, nested settings and server controls at 130 percent',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      final id = await insert('small', link, source: sub);
      await db.settingsDao.put(SubscriptionRepository.selectedNodeKey, '$id');
      await db.settingsDao.put('ui.font', '130');
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            ],
            child: const PvpnassApp(),
          ),
        );
        await tester.pumpAndSettle();
        Future<void> tap(Finder item) async {
          await tester.ensureVisible(item);
          await tester.pumpAndSettle();
          await tester.tap(item);
          await tester.pumpAndSettle();
        }

        expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
        expect(find.byIcon(Icons.tune), findsNothing);
        await tap(find.byKey(const Key('server-picker')));
        await tap(find.byIcon(Icons.swap_vert_rounded));
        await tap(find.byKey(const Key('apply-server-view')));
        await tap(find.byKey(const Key('back-home')));
        await tap(find.byIcon(Icons.menu_rounded));
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.settings_outlined), findsNothing);
        expect(find.byKey(const Key('server-picker')), findsOneWidget);
        await tap(find.byIcon(Icons.menu_rounded));
        expect(find.byIcon(Icons.speed_outlined), findsOneWidget);
        expect(find.byIcon(Icons.route_outlined), findsOneWidget);
        await tap(find.byIcon(Icons.dns_outlined));
        expect(find.byType(ExpansionTile), findsNothing);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tap(find.byIcon(Icons.menu_rounded));
        await tap(find.byIcon(Icons.settings_outlined));
        await tap(find.byIcon(Icons.power_settings_new));
        expect(find.byIcon(Icons.dns_outlined), findsNothing);
        expect(find.byIcon(Icons.route_outlined), findsNothing);
        expect(find.byIcon(Icons.speed_outlined), findsNothing);
        await tap(find.byType(BackButton));
        await tester.scrollUntilVisible(
          find.byIcon(Icons.palette_outlined),
          -120,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tap(find.byIcon(Icons.palette_outlined));
        await tap(find.byIcon(Icons.remove_rounded));
        expect(await db.settingsDao.get('ui.font'), '125');
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
      }
    },
  );

  testWidgets('favorites batch, density and selectors preserve selection', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final first = await insert('testA', link, source: sub, title: 'North');
    final second = await insert(
      'testB',
      'socks://south.invalid:1080',
      source: sub,
      title: 'South',
    );
    await db.settingsDao.put(SubscriptionRepository.selectedNodeKey, '$first');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.byKey(const Key('server-picker')));
    await tap(find.text('Favorites'));
    await tap(find.byKey(const Key('add-favorites')));
    await tap(find.byType(ServerTile).last);
    await tap(find.text('OK'));
    expect((await db.serverNodesDao.byId(second))!.isFavorite, isTrue);
    expect(
      await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
      '$first',
    );
    await tap(find.byIcon(Icons.swap_vert_rounded));
    await tap(find.text('Compact'));
    await tap(find.widgetWithText(FilterChip, 'Favorites'));
    await tap(find.byKey(const Key('order-folders')));
    await tap(find.byIcon(Icons.arrow_upward_rounded).at(2));
    await tap(find.byKey(const Key('apply-server-view')));
    expect(await db.settingsDao.get('ui.listDensity'), 'compact');
    expect(await db.settingsDao.get('ui.hiddenTabs'), '1');
    expect(await db.settingsDao.get('ui.tabOrder'), startsWith('0,2,1'));
    expect(find.text('Favorites'), findsNothing);
    expect(find.byType(ServerTile), findsNWidgets(2));
    await tap(find.byKey(const Key('back-home')));
    await tap(find.byIcon(Icons.menu_rounded));
    expect(find.byIcon(Icons.alt_route_rounded), findsNothing);
    await tap(find.byIcon(Icons.route_outlined));
    await tap(find.byIcon(Icons.alt_route_rounded));
    await tap(find.byKey(const Key('new-selector')));
    await tap(find.text('Video'));
    await tap(find.byType(SurfaceDropdown<int>));
    await tap(
      find.ancestor(
        of: find.text('South'),
        matching: find.byType(CheckedPopupMenuItem<int>),
      ),
    );
    await tap(find.text('Save'));
    final stored = await db.settingsDao.get('vpn.siteSelectors');
    expect(stored, contains('youtube.com'));
    expect(stored, isNot(contains('socks://')));
    await tester.enterText(find.byType(TextField).last, 'music.youtube.com');
    await tap(find.text('Check'));
    expect(find.text('Video → South'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  test(
    'caption distinguishes provider JSON, link and transport security',
    () async {
      final id = await insert('test', link);
      final row = (await db.serverNodesDao.byId(id))!.copyWith(
        protocol: 'vless',
        network: const Value('raw'),
        security: const Value('reality'),
      );
      final l = await AppLocalizations.delegate.load(const Locale('ru'));
      expect(profileCaption(row, l, balanced: false), 'VLESS | TCP | REALITY');
      expect(
        profileCaption(
          row.copyWith(providerJson: const Value('{}')),
          l,
          balanced: false,
        ),
        'VLESS | TCP | REALITY | JSON',
      );
      expect(
        profileCaption(
          row.copyWith(rawSource: '{}', security: const Value('tls')),
          l,
          balanced: false,
        ),
        'VLESS | TCP | TLS | JSON',
      );
      expect(
        profileFields(
          row.copyWith(
            protocol: 'hysteria',
            network: const Value('hysteria'),
            security: const Value('tls'),
            rawSource: '{}',
          ),
        ),
        ['Hysteria2', 'TLS', 'JSON'],
      );
      expect(
        profileFields(
          row.copyWith(protocol: 'wireguard', security: const Value('none')),
        ),
        ['WIREGUARD'],
      );
    },
  );

  testWidgets('low desktop fits the server under a multiline announcement', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1086, 683);
    addTearDown(tester.view.reset);
    final server = await insert('one', link, title: 'North', source: sub);
    await db.settingsDao.put(SubscriptionRepository.selectedNodeKey, '$server');
    await db.subscriptionsDao.patch(
      sub,
      SubscriptionsCompanion(
        announce: const Value('Welcome\nSecond line\nThird line\nFourth line'),
        downloadBytes: const Value(46 << 30),
        totalBytes: const Value(0),
        neverExpires: const Value(true),
        refillAt: Value(DateTime(2099, 1, 5)),
      ),
    );
    final engine = FakeVpnEngine();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          vpnEngineProvider.overrideWithValue(engine),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
    final picker = find.byKey(const Key('server-picker'));
    final idle = tester.getBottomLeft(picker).dy;
    final ping = find.byKey(const Key('ping-current'));
    expect(
      find.descendant(of: ping, matching: find.byIcon(Icons.replay_rounded)),
      findsOneWidget,
    );
    final summary = find.ancestor(
      of: find.byIcon(Icons.expand_less),
      matching: find.byKey(ValueKey(sub)),
    );
    final gap = tester.getRect(summary).top - tester.getRect(ping).bottom;
    expect(gap, greaterThanOrEqualTo(10));
    engine.connect(server);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    final live = tester.getBottomLeft(picker).dy;
    await tester.pumpWidget(const SizedBox.shrink());
    engine.dispose();
    await tester.pump(Duration.zero);
    expect(idle, lessThanOrEqualTo(667));
    expect(live, lessThanOrEqualTo(667));
  });

  testWidgets('wide list can cancel or confirm an active server change', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1100, 800);
    addTearDown(tester.view.reset);
    final old = await insert('a', link, title: 'North', source: sub);
    final next = await insert('b', link, title: 'South', source: sub);
    const key = SubscriptionRepository.selectedNodeKey;
    await db.settingsDao.put(key, '$old');
    await db.settingsDao.put('vpn.confirmSwitch', 'on');
    final engine = FakeVpnEngine();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          vpnEngineProvider.overrideWithValue(engine),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
    engine.connect(old);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(engine.current.phase, VpnPhase.connected);
    await tester.tap(find.text('South'));
    await tester.pumpAndSettle();
    expect(find.byType(SurfaceAlert), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(SurfaceAlert),
        matching: find.byType(TextButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(engine.current.nodeId, old);
    expect(engine.current.phase, VpnPhase.connected);
    await tester.tap(find.text('South'));
    await tester.pumpAndSettle();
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
    final state = engine.current;
    final selected = await db.settingsDao.get(key);
    engine.disconnect();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    engine.dispose();
    await tester.pump(Duration.zero);
    expect(state.nodeId, next);
    expect(state.phase, VpnPhase.connected);
    expect(selected, '$next');
  });

  testWidgets(
    'phone shows the real stop and connects to the last tapped server',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final old = await insert('a', link, title: 'North', source: sub);
      await insert('b', link, title: 'South', source: sub);
      final last = await insert('c', link, title: 'East', source: sub);
      const key = SubscriptionRepository.selectedNodeKey;
      await db.settingsDao.put(key, '$old');
      final engine = FakeVpnEngine();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            vpnEngineProvider.overrideWithValue(engine),
          ],
          child: const PvpnassApp(),
        ),
      );
      await tester.pumpAndSettle();
      engine.connect(old);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      final picker = find.byKey(const Key('server-picker'));
      await tester.tap(picker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('South'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 35));
      expect(engine.current.phase, VpnPhase.disconnecting);
      await tester.tap(find.text('East'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 35));
      expect(find.textContaining('Waiting to switch servers'), findsOneWidget);
      expect(engine.current.nodeId, old);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 35));
      expect(engine.current.phase, VpnPhase.connecting);
      expect(engine.current.nodeId, last);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(engine.current.phase, VpnPhase.connected);
      expect(await db.settingsDao.get(key), '$last');
      expect(picker, findsOneWidget);
      expect(find.byType(ServerTile), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      engine.dispose();
      await tester.pump(Duration.zero);
    },
  );

  testWidgets('phone returns home after switching a paired active profile', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final direct = await insert('one', link, source: sub);
    final balanced = await insert('two', json, source: sub);
    const key = SubscriptionRepository.selectedNodeKey;
    await db.settingsDao.put(key, '$balanced');
    final engine = FakeVpnEngine();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          vpnEngineProvider.overrideWithValue(engine),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
    engine.connect(balanced);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    final picker = find.byKey(const Key('server-picker'));
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(ServerTile),
        matching: find.byIcon(Icons.expand_more),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckedPopupMenuItem<int>).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(engine.current.nodeId, direct);
    expect(engine.current.phase, VpnPhase.connected);
    expect(await db.settingsDao.get(key), '$direct');
    expect(picker, findsOneWidget);
    expect(find.byType(ServerTile), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    engine.dispose();
    await tester.pump(Duration.zero);
  });

  testWidgets(
    'phone folder, measured choice, favorite and persistent selection',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final first = await insert('a', link, title: 'LTE North', source: sub);
      await insert('b', link, title: 'South', source: sub);
      await insert('c', link, title: 'LTE East', source: sub);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          ],
          child: const PvpnassApp(),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.byKey(const Key('server-picker')));
      await tester.fling(find.byType(ServerTabs), const Offset(-140, 0), 1200);
      await tester.pumpAndSettle();
      expect(find.byType(ServerTile), findsNothing);
      await tap(find.byKey(const Key('folder-menu')));
      await tap(find.byType(CheckedPopupMenuItem<int>).at(3));
      expect(find.text('South'), findsNothing);
      expect(find.byType(ServerTile), findsNWidgets(2));
      await tap(find.byIcon(Icons.bolt_rounded));
      await tap(find.byKey(const Key('pick-best')));
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        '$first',
      );
      await tap(find.byKey(const Key('favorite-current')));
      expect((await db.serverNodesDao.byId(first))!.isFavorite, isTrue);
      await tap(find.byKey(const Key('server-picker')));
      await tap(find.byKey(const Key('new-folder')));
      await tester.enterText(find.byType(TextFormField), 'Work');
      await tap(find.byType(CheckboxListTile).first);
      await tap(find.text('Save'));
      expect(decodeFolders(await db.settingsDao.get(folderKey)), {
        'Work': {first},
      });
      expect(find.byType(ServerTile), findsOneWidget);
      await tap(find.byType(ServerTile).first);
      expect(find.byKey(const Key('server-picker')), findsOneWidget);
      await tap(find.byKey(const Key('server-picker')));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('server-picker')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'side menu confirms one removal and returns to welcome only after the last source',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final secrets = InMemorySecureStore();
      await secrets.write('fixture', 'first');
      await secrets.write('second', 'second');
      final second = await db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(name: 'Test', urlSecretKey: 'second'),
      );
      final current = await insert('current', link, source: sub);
      await insert('next', 'socks://second.invalid:1080', source: second);
      await db.settingsDao.put(
        SubscriptionRepository.selectedNodeKey,
        '$current',
      );
      final fake = FakeVpnEngine();
      addTearDown(fake.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            secureStoreProvider.overrideWithValue(secrets),
            vpnEngineProvider.overrideWithValue(fake),
          ],
          child: const PvpnassApp(),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      Future<void> open() async {
        await tap(find.byIcon(Icons.menu_rounded));
        expect(find.text('Subscriptions'), findsNothing);
        await tap(find.byKey(const Key('remove-subscription')));
      }

      final yes = find.byKey(const Key('confirm-remove-subscription'));
      await open();
      expect(
        find.text('Which subscription do you want to remove?'),
        findsOneWidget,
      );
      await tap(find.byKey(ValueKey('subscription-choice-$sub')));
      await tap(find.text('Keep'));
      expect(await db.subscriptionsDao.all(), hasLength(2));
      await open();
      await tap(find.byKey(ValueKey('subscription-choice-$second')));
      await tap(yes);
      expect(await db.subscriptionsDao.byId(second), isNull);
      expect(await secrets.contains('second'), isFalse);
      expect(await secrets.contains('fixture'), isTrue);
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        '$current',
      );
      expect(await db.serverNodesDao.bySubscription(second), isEmpty);
      fake.current = VpnSession(VpnPhase.connected, nodeId: current);
      await open();
      await tap(yes);
      expect(find.textContaining('Disconnect from'), findsOneWidget);
      expect(await db.subscriptionsDao.byId(sub), isNotNull);
      await tap(find.text('Keep'));
      fake.current = const VpnSession(VpnPhase.disconnected);
      await open();
      await tap(yes);
      expect(await db.subscriptionsDao.all(), isEmpty);
      expect(await secrets.contains('fixture'), isFalse);
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        isNull,
      );
      expect(find.text('Add a subscription'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets('phone tabs clear gestures, keyboard and final server', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 740)
      ..padding = const FakeViewPadding(bottom: 28);
    addTearDown(tester.view.reset);
    for (var i = 0; i < 12; i++) {
      await insert('s$i', '$link#$i', title: 'Server $i');
    }
    await db.settingsDao.put('ui.studio', '{"layout":"panels"}');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
    final bar = find.byType(FloatingNavigation);
    final tabs = find.descendant(of: bar, matching: find.byType(InkWell));
    expect(tabs, findsNWidgets(2));
    expect(find.text('Subscriptions'), findsNothing);
    expect(tester.getBottomLeft(tabs.first).dy, lessThan(740 - 28));
    expect(tester.getSize(tabs.first).height, greaterThanOrEqualTo(48));
    final button = find.byIcon(Icons.power_settings_new);
    final before = tester.getCenter(button);
    await tester.tap(find.byKey(const Key('server-picker')));
    await tester.pumpAndSettle();
    expect(button, findsNothing);
    final list = find.byType(CustomScrollView).first;
    await tester.drag(list, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.byType(ServerTile).last).dy,
      lessThan(tester.getTopLeft(bar).dy),
    );
    await tester.tap(find.byKey(const Key('back-home')));
    await tester.pumpAndSettle();
    expect(tester.getCenter(button), before);
    for (final i in [1, 0]) {
      await tester.tap(tabs.at(i));
      await tester.pumpAndSettle();
      expect(tester.widget<FloatingNavigation>(bar).selected, i);
    }
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(bar, findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets(
    'swipe and anchored profile menu keep the selected subscription pinned',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      for (var i = 0; i < 14; i++) {
        await insert('k$i', '$link#$i', title: 'Test $i', source: sub);
      }
      await db.settingsDao.put('ui.studio', '{"layout":"panels"}');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          ],
          child: const PvpnassApp(),
        ),
      );
      await tester.pumpAndSettle();
      final pos = tester.getCenter(find.text('Test'));
      await tester.tap(find.byKey(const Key('server-picker')));
      await tester.pumpAndSettle();
      final tile = find.byType(ServerTile).first;
      await tester.tap(find.byIcon(Icons.info_outline).first);
      await tester.pumpAndSettle();
      expect(find.byType(SurfaceAlert), findsNothing);
      await tester.tap(find.text('View JSON'));
      await tester.pumpAndSettle();
      final shown = tester
          .widget<SelectableText>(find.byType(SelectableText))
          .data;
      expect(shown, contains('"outbounds"'));
      expect(shown, contains('"inbounds"'));
      expect(shown, contains('"dns"'));
      expect(shown, contains('"routing"'));
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await tester.drag(tile, const Offset(190, 0));
      await tester.pumpAndSettle();
      expect(find.textContaining('ms'), findsWidgets);
      await tester.drag(tile, const Offset(-190, 0));
      await tester.pumpAndSettle();
      expect(find.byType(SurfaceAlert), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await db.serverNodesDao.bySubscription(sub), hasLength(14));
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('back-home')));
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('Test')), pos);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets('retry only submits the unfinished part of a batch', (
    tester,
  ) async {
    final repo = _LocalRefresh();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          subscriptionRepositoryProvider.overrideWithValue(repo),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_link_rounded));
    await tester.pumpAndSettle();
    const urls = [
      'https://first.invalid/a',
      'https://second.invalid/b',
      'https://third.invalid/c',
    ];
    final input = find.descendant(
      of: find.byType(SurfaceAlert),
      matching: find.byType(TextField),
    );
    expect(input, findsOneWidget);
    await tester.enterText(input, urls.join('\n'));
    for (final action in ['Preview', 'Add']) {
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
    }
    expect(find.text('Subscriptions to download: 2'), findsOneWidget);
    expect(tester.widget<TextField>(input).controller!.text, isEmpty);
    expect(find.text('first.invalid'), findsNothing);
    for (final url in urls.skip(1)) {
      expect(find.text(Uri.parse(url).host), findsOneWidget);
      expect(find.textContaining(url), findsNothing);
    }
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(repo.attempts, [urls.first, urls[1], ...urls.skip(1)]);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets(
    'large text, long names, announcement and unlimited plan at 380 px',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(380, 640);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final server = await insert(
        'test',
        link,
        source: sub,
        title: '🇪🇺 ${'Test' * 30}',
      );
      await db.settingsDao.put(
        SubscriptionRepository.selectedNodeKey,
        '$server',
      );
      await db.subscriptionsDao.patch(
        sub,
        SubscriptionsCompanion(
          name: Value('Premium' * 30),
          downloadBytes: const Value(28 << 30),
          totalBytes: const Value(0),
          supportUrl: const Value('https://support.invalid'),
          announce: Value('News ' * 100),
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            initialPreferencesProvider.overrideWithValue(
              const AppPreferences(language: LanguagePreference.russian),
            ),
          ],
          child: const PvpnassApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('server-picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('server-picker')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byType(ServerTile),
        200,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('back-home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.manage_accounts_outlined));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets('usage tracks quota, overage, unlimited and missing data', (
    tester,
  ) async {
    await db.settingsDao.put('ui.studio', '{"layout":"panels"}');
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(380, 640);
    addTearDown(tester.view.reset);
    await insert('one', link, source: sub);
    await db.settingsDao.put('subs.interval', '6');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          initialPreferencesProvider.overrideWithValue(
            const AppPreferences(
              language: LanguagePreference.english,
              theme: ThemePreference.light,
            ),
          ),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Auto · 6 h'), findsOneWidget);
    expect(find.byKey(const Key('traffic-meter')), findsNothing);
    Future<void> usage(int total) async {
      await db.subscriptionsDao.patch(
        sub,
        SubscriptionsCompanion(
          uploadBytes: const Value(1 << 30),
          downloadBytes: const Value(2 << 30),
          totalBytes: Value(total << 30),
        ),
      );
      await tester.pumpAndSettle();
    }

    double? fraction() => tester
        .widget<FractionallySizedBox>(find.byKey(const Key('traffic-fill')))
        .widthFactor;
    await db.subscriptionsDao.patch(
      sub,
      const SubscriptionsCompanion(
        downloadBytes: Value(29),
        totalBytes: Value(100),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('29%'), findsOneWidget);
    await usage(4);
    expect(fraction(), .75);
    expect(tester.getSize(find.byKey(const Key('traffic-fill'))).height, 4);
    expect(find.text('3 GiB / 4 GiB'), findsOneWidget);
    await tester.ensureVisible(find.byIcon(Icons.info_outline_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.info_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Remaining'), findsOneWidget);
    expect(find.text('1 GiB'), findsNWidgets(2));
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await usage(2);
    expect(fraction(), 1);
    expect(find.text('Traffic limit reached'), findsOneWidget);
    await usage(0);
    expect(find.byKey(const Key('traffic-fill')), findsNothing);
    expect(find.text('3 GiB / ∞'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets(
    'full JSON metadata caption appears in the Android list and search without changing names',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final raw = jsonEncode({
        'remarks': 'Profile',
        'meta': {'serverDescription': 'Evening video'},
        'outbounds': [
          {
            'protocol': 'socks',
            'settings': {'address': 'fixture.invalid', 'port': 1080},
          },
        ],
      });
      final id = await insert('one', raw, title: 'Profile', source: sub);
      await insert('two', link, title: 'Other', source: sub);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          ],
          child: const PvpnassApp(),
        ),
      );
      try {
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('server-picker')));
        await tester.pumpAndSettle();
        expect(find.text('Evening video'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('server-search')),
          'EVENING',
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widgetList<ServerTile>(find.byType(ServerTile))
              .map((tile) => tile.row.id),
          [id],
        );
        final saved = await db.serverNodesDao.byId(id);
        expect(saved?.rawSource, raw);
        expect(saved?.name, 'Profile');
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
      }
    },
  );

  testWidgets(
    'server descriptions are searchable and sort suggestions yield to explicit choices',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(1200, 900);
      addTearDown(tester.view.reset);
      final caption = base64Url.encode(utf8.encode('Streaming'));
      await insert(
        'one',
        '$link#Zulu?serverDescription=$caption',
        title: 'Zulu?serverDescription=$caption',
        source: sub,
      );
      await insert(
        'two',
        'socks://other.invalid:1080#Alpha',
        title: 'Alpha',
        source: sub,
      );
      await db.settingsDao.put(
        ServerSort.recommendation(sub),
        ServerSort.alphabet.value,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            initialPreferencesProvider.overrideWithValue(
              const AppPreferences(language: LanguagePreference.english),
            ),
          ],
          child: const PvpnassApp(),
        ),
      );
      await tester.pumpAndSettle();
      List<String> order() => tester
          .widgetList<ServerTile>(find.byType(ServerTile))
          .map((tile) => tile.row.stableKey)
          .toList();
      try {
        expect(order(), ['two', 'one']);
        expect(find.text('Streaming'), findsOneWidget);
        expect(find.textContaining(caption), findsNothing);
        await tester.enterText(
          find.byKey(const Key('server-search')),
          'STREAMING',
        );
        await tester.pumpAndSettle();
        expect(order(), ['one']);
        await tester.enterText(find.byKey(const Key('server-search')), '');
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.sort));
        await tester.pumpAndSettle();
        expect(find.text('Use the provider’s recommendation'), findsOneWidget);
        await tester.tap(find.byKey(const Key('apply-server-view')));
        await tester.pumpAndSettle();
        await db.settingsDao.put(ServerSort.key, ServerSort.provider.value);
        await tester.pumpAndSettle();
        expect(order(), ['one', 'two']);
        await db.settingsDao.put(
          ServerSort.forSubscription(sub),
          ServerSort.alphabet.value,
        );
        await tester.pumpAndSettle();
        expect(order(), ['two', 'one']);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
      }
    },
  );

  testWidgets('subscription ordering overrides and follows the general order', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1200, 900);
    addTearDown(tester.view.reset);
    final other = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(name: 'Second', urlSecretKey: 'second'),
    );
    await insert('one', link, title: 'North', source: sub);
    final zulu = await insert('two', link, title: 'Zulu', source: other);
    await insert('three', link, title: 'Alpha', source: other);
    await insert('manual', link, title: 'West');
    await db.serverNodesDao.setFavorite(zulu, favorite: true);
    await db.settingsDao.put('ui.sort', '1');
    final local = ServerSort.forSubscription(other);
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> filter(String name) async {
      await tap(find.byIcon(Icons.filter_list));
      await tap(find.widgetWithText(CheckedPopupMenuItem<int>, name));
    }

    Future<void> sort(String choice) async {
      await tap(find.byIcon(Icons.sort));
      await tap(find.byKey(ValueKey('server-sort-$choice')));
      await tap(find.byKey(const Key('apply-server-view')));
    }

    List<String> names() => tester
        .widgetList<ServerTile>(find.byType(ServerTile))
        .map((tile) => tile.row.name)
        .toList();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          initialPreferencesProvider.overrideWithValue(
            const AppPreferences(language: LanguagePreference.english),
          ),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
    await filter('Second');
    expect(names(), ['Alpha', 'Zulu']);
    await sort('0');
    expect(names(), ['Zulu', 'Alpha']);
    expect(await db.settingsDao.get(local), '0');
    expect(await db.settingsDao.get('ui.sort'), '1');
    await tap(find.text('Favorites'));
    expect(names(), ['Zulu']);
    await tap(find.text('All'));
    await filter('Manual');
    expect(names(), ['West']);
    await tap(find.byIcon(Icons.sort));
    expect(find.byKey(const Key('server-sort-inherit')), findsNothing);
    await tap(find.byKey(const Key('apply-server-view')));
    await filter('All');
    expect(names(), ['Alpha', 'North', 'West', 'Zulu']);
    await filter('Second');
    expect(names(), ['Zulu', 'Alpha']);
    await sort('inherit');
    expect(await db.settingsDao.get(local), isNull);
    expect(names(), ['Alpha', 'Zulu']);
    await db.settingsDao.put('ui.sort', '0');
    await tester.pumpAndSettle();
    expect(names(), ['Zulu', 'Alpha']);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('phone keeps one subscription order when leaving Fast', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(480, 900);
    addTearDown(tester.view.reset);
    await insert('one', link, title: 'Zulu', source: sub);
    await insert('two', link, title: 'Alpha', source: sub);
    final local = ServerSort.forSubscription(sub);
    await db.settingsDao.put(local, '1');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          initialPreferencesProvider.overrideWithValue(
            const AppPreferences(language: LanguagePreference.english),
          ),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.byKey(const Key('server-picker')));
    expect(
      tester.widget<ServerTile>(find.byType(ServerTile).first).row.name,
      'Alpha',
    );
    await tap(find.text('Fast'));
    await tap(find.byIcon(Icons.swap_vert_rounded));
    final latency = tester.widget<ListTile>(
      find.byKey(const Key('server-sort-2')),
    );
    expect(latency.enabled, isFalse);
    expect(latency.selected, isTrue);
    await tap(find.byKey(const Key('apply-server-view')));
    await tap(find.text('All'));
    expect(await db.settingsDao.get(local), '1');
    expect(
      tester.widget<ServerTile>(find.byType(ServerTile).first).row.name,
      'Alpha',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('desktop Aura refresh follows the list source filter', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1100, 720);
    addTearDown(tester.view.reset);
    final other = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(name: 'Second', urlSecretKey: 'second'),
    );
    final selected = await insert('one', link, title: 'North', source: sub);
    await insert('two', link, title: 'South', source: other);
    await insert('manual', link, title: 'West');
    await db.settingsDao.put(
      SubscriptionRepository.selectedNodeKey,
      '$selected',
    );
    final repo = _LocalRefresh();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          subscriptionRepositoryProvider.overrideWithValue(repo),
          initialPreferencesProvider.overrideWithValue(
            const AppPreferences(language: LanguagePreference.english),
          ),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> filter(String name) async {
      await tester.tap(find.byIcon(Icons.filter_list));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CheckedPopupMenuItem<int>, name));
      await tester.pumpAndSettle();
    }

    final refresh = find.byIcon(Icons.refresh_rounded);
    await tester.tap(refresh);
    await tester.pumpAndSettle();
    expect(repo.updated, [sub]);
    await filter('Second');
    await tester.tap(refresh);
    await tester.pumpAndSettle();
    expect(repo.updated, [sub, other]);
    await filter('Manual');
    expect(refresh, findsNothing);
    expect(find.byIcon(Icons.speed), findsOneWidget);
    expect(
      await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
      '$selected',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets(
    'refresh uses only the chosen subscription and tests both variants',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(1100, 720);
      addTearDown(tester.view.reset);
      await insert('one', link, source: sub);
      await insert('two', json, source: sub);
      final repo = _LocalRefresh();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            subscriptionRepositoryProvider.overrideWithValue(repo),
            initialPreferencesProvider.overrideWithValue(
              const AppPreferences(language: LanguagePreference.english),
            ),
          ],
          child: const PvpnassApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.refresh_rounded));
      await tester.pumpAndSettle();
      expect(repo.updated, [sub]);
      expect(find.text('Test latency'), findsNothing);
      expect(find.text('Refresh subscription'), findsNothing);
      final refresh = tester.getCenter(find.byIcon(Icons.refresh_rounded));
      final ping = tester.getCenter(find.byIcon(Icons.speed));
      expect(ping.dy, refresh.dy);
      expect(ping.dx - refresh.dx, inInclusiveRange(36, 52));
      expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
      final toast = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(toast.behavior, SnackBarBehavior.floating);
      expect(toast.backgroundColor, isNot(Colors.white));
      final other = await db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(name: 'Second', urlSecretKey: 'second'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.refresh_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Second'));
      await tester.pumpAndSettle();
      expect(repo.updated, [sub, other]);
      await tester.tap(find.byIcon(Icons.speed));
      await tester.pumpAndSettle();
      expect(find.text('Profiles responding · 2 of 2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  test(
    'shared link ignores names but respects source and parameters',
    () async {
      await insert('one', '$link#first', source: sub);
      await insert('one-json', json, source: sub);
      final pair = ServerGroup.collect(await db.serverNodesDao.watchAll().first)
          .single;
      await insert('manual', '$link#second', title: 'Other');
      await insert(
        'other',
        '$link?new=true#second',
        source: sub,
        title: 'Other',
      );
      expect(
        pair.sharesLink(await db.serverNodesDao.watchAll().first),
        isFalse,
      );
      await insert('same', '$link#third', source: sub, title: 'Third');
      expect(pair.sharesLink(await db.serverNodesDao.watchAll().first), isTrue);
    },
  );

  testWidgets('phone shows repeated link hint without overflowing the popup', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    await db.settingsDao.put('ui.font', '130');
    await insert('one', '$link#first', source: sub);
    await insert('one-json', json, source: sub);
    await insert('two', '$link#second', source: sub, title: 'Second');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('server-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.expand_more).first);
    await tester.pumpAndSettle();
    expect(
      find.textContaining(RegExp('Several servers|Одна ссылка')),
      findsOneWidget,
    );
    expect(find.byType(CheckedPopupMenuItem<int>), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  test(
    'first import keeps each balanced profile with its repeated link',
    () async {
      // Одинаковая ссылка может быть у разных пунктов. У каждого при этом
      // свой JSON, поэтому нельзя объединять пункты только по адресу.
      await insert('intro', '', source: sub, kind: 'section', title: 'Group');
      await insert('bad', 'unknown', source: sub, title: 'Unavailable');
      final firstLink = await insert('a', '$link#A', source: sub, title: 'A');
      final secondLink = await insert('b', '$link#B', source: sub, title: 'B');
      final poolB = await insert('auto-b', pool('b'), source: sub, title: 'B');
      final poolA = await insert('auto-a', pool('a'), source: sub, title: 'A');
      final rows = await db.serverNodesDao.bySubscription(sub);
      final pairs = ServerGroup.collect(rows).where((g) => g.balancer != null);
      expect(pairs.map((g) => (g.first.id, g.balancer!.id)), [
        (firstLink, poolA),
        (secondLink, poolB),
      ]);
      expect(pairs.every((g) => g.sharesLink(rows)), isTrue);
      expect(ServerGroup.firstUsable(rows), poolA);
      expect(ServerGroup.firstUsable(rows.reversed.toList()), poolB);
    },
  );

  test('first import falls back only to a usable variant', () async {
    await insert('section', '', source: sub, kind: 'section', title: 'Group');
    await insert('invalid', json, source: sub);
    expect(
      ServerGroup.firstUsable(await db.serverNodesDao.bySubscription(sub)),
      isNull,
    );
    final direct = await insert('link', link, source: sub);
    expect(
      ServerGroup.firstUsable(await db.serverNodesDao.bySubscription(sub)),
      direct,
    );
  });

  testWidgets('a silent link offers only its own JSON and waits for a tap', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 720);
    addTearDown(tester.view.reset);
    final direct = await insert('a', '$link#A', source: sub, title: 'A');
    await insert('b', '$link#B', source: sub, title: 'B');
    await insert('auto-b', pool('b'), source: sub, title: 'B');
    final balanced = await insert('auto-a', pool('a'), source: sub, title: 'A');
    const key = SubscriptionRepository.selectedNodeKey;
    await db.settingsDao.put(key, '$direct');
    final engine = FakeVpnEngine()
      ..current = VpnSession(
        VpnPhase.connected,
        nodeId: direct,
        waitingForReply: true,
      );
    addTearDown(engine.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          vpnEngineProvider.overrideWithValue(engine),
          initialPreferencesProvider.overrideWithValue(
            const AppPreferences(language: LanguagePreference.english),
          ),
        ],
        child: const PvpnassApp(),
      ),
    );
    await tester.pumpAndSettle();
    final action = find.byKey(const Key('try-balanced-profile'));
    expect(find.text('VPN on, waiting for a reply'), findsOneWidget);
    expect(action, findsOneWidget);
    expect(engine.current.nodeId, direct);
    await db.settingsDao.put('vpn.useProfileRules', 'off');
    await tester.pumpAndSettle();
    expect(action, findsNothing);
    await db.settingsDao.put('vpn.useProfileRules', 'on');
    await tester.pumpAndSettle();
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(engine.current.nodeId, balanced);
    expect(engine.current.phase, VpnPhase.connected);
    expect(await db.settingsDao.get(key), '$balanced');
    expect(action, findsNothing);
    expect(find.text('VPN on, waiting for a reply'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets(
    'a failed manual measurement can select JSON without starting VPN',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(1100, 720);
      addTearDown(tester.view.reset);
      final direct = await insert('a', link, source: sub);
      final balanced = await insert('pool', pool('a'), source: sub);
      const key = SubscriptionRepository.selectedNodeKey;
      await db.settingsDao.put(key, '$direct');
      final engine = FakeVpnEngine();
      addTearDown(engine.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            vpnEngineProvider.overrideWithValue(engine),
          ],
          child: const PvpnassApp(),
        ),
      );
      await tester.pumpAndSettle();
      final action = find.byKey(const Key('try-balanced-profile'));
      expect(action, findsNothing);
      await db.serverNodesDao.saveDelay(direct, null, DateTime.now());
      await tester.pumpAndSettle();
      expect(action, findsOneWidget);
      await db.serverNodesDao.saveDelay(direct, 32, DateTime.now());
      await tester.pumpAndSettle();
      expect(action, findsNothing);
      await db.serverNodesDao.saveDelay(direct, null, DateTime.now());
      await tester.pumpAndSettle();
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(await db.settingsDao.get(key), '$balanced');
      expect(engine.current.phase, VpnPhase.disconnected);
      expect(action, findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  test('paired variants are independent of provider order', () async {
    await insert('json', json, source: sub);
    await insert('link', link, source: sub);
    final pair = ServerGroup.collect(await db.serverNodesDao.watchAll().first)
        .single;
    expect(pair.first.rawSource, link);
    expect(pair.balancer?.rawSource, json);
  });

  test(
    'manual rows, other subscriptions and ambiguous profiles stay separate',
    () async {
      final other = await db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(name: 'Test', urlSecretKey: 'fixture2'),
      );
      await insert('one', link, source: sub);
      await insert('two', json, source: other);
      await insert('manual', json);
      Future<int> count() async =>
          ServerGroup.collect(await db.serverNodesDao.watchAll().first).length;
      expect(await count(), 3);
      await insert('three', json, source: sub);
      expect(await count(), 3);
      await insert('four', link, source: sub);
      expect(await count(), 5);
    },
  );

  testWidgets(
    'one tile, both options selectable, flags in sections, filters and deletion',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(1100, 720);
      addTearDown(tester.view.reset);
      final direct = await insert('one', link, source: sub);
      await insert(
        'section',
        '',
        source: sub,
        kind: 'section',
        title: '🇫🇲 ⬇️ Region ⬇️',
      );
      final balanced = await insert('two', json, source: sub);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            initialPreferencesProvider.overrideWithValue(
              const AppPreferences(language: LanguagePreference.english),
            ),
          ],
          child: const PvpnassApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ServerTile), findsOneWidget);
      expect(
        tester.widget<ServerTile>(find.byType(ServerTile)).row.id,
        balanced,
      );
      expect(
        TooltipVisibility.of(tester.element(find.byIcon(Icons.add))),
        isFalse,
      );
      expect(
        tester
            .widgetList<CountryFlag>(find.byType(CountryFlag))
            .map((flag) => flag.flagCode),
        ['eu', 'fm'],
      );
      final metadata = find.descendant(
        of: find.byType(ProfileLabels),
        matching: find.byType(Text),
      );
      final caption = tester.widget<Text>(metadata);
      expect(caption.semanticsLabel, 'SOCKS | JSON');
      final spans = (caption.textSpan! as TextSpan).children!;
      expect(spans.last.toPlainText(), 'JSON');
      expect(spans.last.style!.color, const Color(0xffffd653));
      await tester.tap(find.byIcon(Icons.expand_more));
      await tester.pumpAndSettle();
      expect(find.text('Auto | JSON'), findsOneWidget);
      await tester.tap(find.byType(CheckedPopupMenuItem<int>).last);
      await tester.pumpAndSettle();
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        '$balanced',
      );
      await tester.tap(find.byIcon(Icons.expand_more));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CheckedPopupMenuItem<int>).first);
      await tester.pumpAndSettle();
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        '$direct',
      );
      expect(tester.widget<Text>(metadata).semanticsLabel, 'SOCKS');
      await tester.tap(find.byIcon(Icons.star_border_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();
      expect(find.byType(ServerTile), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'none');
      await tester.pumpAndSettle();
      expect(find.byType(ServerTile), findsNothing);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.byType(ServerTile), findsOneWidget);
      await tester.ensureVisible(find.text('Fast'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fast'));
      await tester.pumpAndSettle();
      expect(find.byType(ServerTile), findsNothing);
      await tester.ensureVisible(find.text('All'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ServerTile)),
      );
      await container.read(subscriptionRepositoryProvider).remove(sub);
      await tester.pumpAndSettle();
      expect(find.byType(ServerTile), findsNothing);
      expect(find.text('Add a subscription'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );
}
