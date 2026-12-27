import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/android_switch_plan.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  late AppDatabase db;
  late AndroidVpnEngine engine;
  late ServerNodeRow source;
  late ServerNodeRow target;
  late AndroidReserveAnchor anchor;
  late DateTime expires;
  String? failure;
  var checkReply = 'unknown';
  Completer<String>? checking;
  Future<ServerNodeRow> server(
    int sub,
    String key, {
    String? name,
    String? raw,
  }) async {
    final id = await db.serverNodesDao.insert(
      ServerNodesCompanion.insert(
        subscriptionId: Value(sub),
        stableKey: key,
        name: name ?? key,
        protocol: 'socks',
        address: '$key.invalid',
        port: 1080,
        rawSource: raw ?? 'socks://$key.invalid:1080',
      ),
    );
    return (await db.serverNodesDao.byId(id))!;
  }

  String jsonProfile(String key) => jsonEncode({
    'outbounds': [
      {
        'protocol': 'socks',
        'tag': 'branch',
        'settings': {'address': '$key.invalid', 'port': 1080},
      },
    ],
    'routing': {
      'balancers': [
        {
          'tag': 'group',
          'selector': ['branch'],
        },
      ],
      'rules': [
        {'type': 'field', 'network': 'tcp,udp', 'balancerTag': 'group'},
      ],
    },
  });

  Future<List<ServerNodeRow>> pairedRows() async {
    final sub = source.subscriptionId!;
    await (db.update(db.serverNodes)..where((t) => t.id.equals(source.id)))
        .write(ServerNodesCompanion(rawSource: Value(jsonProfile('running'))));
    source = (await db.serverNodesDao.byId(source.id))!;
    engine.profileRules = true;
    final fallback = target;
    target = await server(
      sub,
      'full',
      name: 'second',
      raw: jsonProfile('full'),
    );
    return [
      source,
      await server(sub, 'source-link', name: 'first'),
      fallback,
      target,
      await server(sub, 'standalone'),
      await server(sub, 'broken', name: 'hidden', raw: '{malformed'),
      await server(sub, 'stripped', name: 'hidden'),
      await server(sub, 'label', name: 'mobile'),
      (await server(
        sub,
        'mobile-profile',
        name: 'mobile',
        raw: jsonProfile('mobile'),
      )).copyWith(tags: '["only Mobile"]'),
    ];
  }

  Future<int> subscription(String key) => db.subscriptionsDao.insert(
    SubscriptionsCompanion.insert(
      name: key,
      urlSecretKey: key,
      expiresAt: Value(expires),
    ),
  );
  setUp(() async {
    expires = DateTime.now().add(const Duration(days: 1));
    db = AppDatabase(NativeDatabase.memory());
    final sub = await subscription('fixture');
    source = await server(sub, 'first');
    target = await server(sub, 'second');
    anchor = (source: source.id, session: 8, epoch: 5, revision: 3);
    failure = null;
    checkReply = 'unknown';
    checking = null;
    calls.clear();
    messenger
      ..setMockMethodCallHandler(
        const MethodChannel('pvpnass/events'),
        (call) async => null,
      )
      ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'device':
            return {'id': 'fixture'};
          case 'state':
            return {
              'phase': 'connected',
              'node': source.id,
              'eventSeq': 9,
              'sessionSeq': 8,
              'stopEpoch': 5,
            };
          case 'retain':
          case 'cancel': // dispose() останавливает измерения.
            return null;
          case 'reserveCheck':
            return checking?.future ?? checkReply;
          case 'cancelReserveCheck':
            if (checking?.isCompleted == false) checking!.complete('cancelled');
            return null;
          case 'armSessionSwitch':
            return failure;
          case 'cancelSessionSwitch':
            return call.arguments == 4;
          default:
            fail('Unexpected command ${call.method}');
        }
      });
    engine = await AndroidVpnEngine.create(db);
  });
  tearDown(() async {
    await engine.dispose();
    await db.close();
    messenger
      ..setMockMethodCallHandler(AndroidVpnEngine.channel, null)
      ..setMockMethodCallHandler(const MethodChannel('pvpnass/events'), null);
  });

  Future<VpnError?> arm({
    int minutes = 3,
    bool recover = false,
    bool preferJson = true,
    ServerNodeRow? shown,
    AndroidReserveAnchor? session,
  }) => engine.armSessionSwitch(
    anchor: session ?? anchor,
    source: source,
    target: shown ?? target,
    profiles: AndroidReserveProfiles(
      preferJson: preferJson,
      runningProfile: engine.profileRules,
    ),
    wifiMinutes: minutes,
    recover: recover,
  );
  Iterable<MethodCall> plans() =>
      calls.where((c) => c.method == 'armSessionSwitch');

  test(
    'an armed plan sends a complete validated profile without switching',
    () async {
      expect(await arm(), isNull);
      final values = plans().single.arguments as Map;
      expect(values['node'], target.id);
      expect(values['previous'], source.id);
      expect(values['wifiMinutes'], 3);
      expect(values['recover'], false);
      expect(values['sessionSeq'], 8);
      expect(values['stopEpoch'], 5);
      expect(values['planRevision'], 3);
      expect(values['config'], contains('second.invalid'));
      expect(values['planExpires'], expires.millisecondsSinceEpoch);
      expect(engine.current.nodeId, source.id);
      expect(await engine.cancelSessionSwitch(4), true);
      expect(await engine.cancelSessionSwitch(3), false);
    },
  );

  test(
    'stale dialogs, changed records and another subscription are refused',
    () async {
      final other = await server(await subscription('other'), 'other');
      for (final row in [
        source,
        other,
        target.copyWith(tags: '["only Mobile"]'),
        target.copyWith(rawSource: 'socks://changed.invalid:1080'),
      ]) {
        expect(await arm(shown: row), VpnError.selectionChanged);
      }
      for (final stale in [
        (source: source.id, session: 7, epoch: 5, revision: 3),
        (source: source.id, session: 8, epoch: 4, revision: 3),
        (source: target.id, session: 8, epoch: 5, revision: 3),
      ]) {
        expect(await arm(session: stale), VpnError.selectionChanged);
      }
      for (final invalid in [-1, 0, 21]) {
        expect(await arm(minutes: invalid), isNotNull);
      }
      expect(plans(), isEmpty);
    },
  );

  test(
    'recovery-only requires a live subscription and respects native rejection',
    () async {
      failure = 'networkConflict';
      expect(await arm(minutes: 0, recover: true), VpnError.networkConflict);
      expect((plans().single.arguments as Map)['recover'], true);
      await (db.update(db.subscriptions)
            ..where((t) => t.id.equals(source.subscriptionId!)))
          .write(SubscriptionsCompanion(expiresAt: Value(DateTime(2000))));
      expect(await arm(), VpnError.selectionChanged);
      expect(plans(), hasLength(1));
    },
  );

  test(
    'a JSON session cannot fall back to its own sibling or a plain label',
    () async {
      final rows = await pairedRows();
      for (final index in [1, 2, 4, 6, 7]) {
        expect(await arm(shown: rows[index]), VpnError.selectionChanged);
      }
      expect(plans(), isEmpty);
      expect(await arm(), isNull);
      final selected = plans().single.arguments as Map;
      expect(selected['node'], target.id);
      expect(selected['profile'], true);
      expect(selected['config'], contains('full.invalid'));
      expect(selected['config'], contains('balancerTag'));
    },
  );

  test(
    'a change of routing mode since connecting invalidates the source',
    () async {
      final rows = await pairedRows();
      engine.profileRules = false;
      expect(await arm(shown: rows[4]), VpnError.selectionChanged);
      expect(plans(), isEmpty);
      await db.settingsDao.put('vpn.useProfileRules', 'off');
      expect(await arm(shown: rows[2], preferJson: false), isNull);
      final values = plans().single.arguments as Map;
      expect(values['profile'], false);
      expect(values['node'], rows[2].id);
    },
  );

  test(
    'a JSON supplement is a profile even when rawSource is a link',
    () async {
      final rows = await pairedRows();
      final row = rows[4];
      await (db.update(
        db.serverNodes,
      )..where((t) => t.id.equals(row.id))).write(
        ServerNodesCompanion(providerJson: Value(jsonProfile('supplemented'))),
      );
      final selected = (await db.serverNodesDao.byId(row.id))!;
      expect(await arm(shown: selected), isNull);
      final values = plans().single.arguments as Map;
      expect(values['profile'], true);
      expect(values['config'], contains('supplemented.invalid'));
      expect(values['config'], isNot(contains('standalone.invalid')));
    },
  );

  test(
    'ambiguous and malformed variants cannot replace a hidden profile',
    () async {
      final rows = await pairedRows();
      const profiles = AndroidReserveProfiles(
        preferJson: true,
        runningProfile: true,
      );
      final label = rows[2].copyWith(isFavorite: true);
      final duplicate = target.copyWith(id: 888);
      final unsupported = target.copyWith(rawSource: '{}');
      for (final group in [
        [label, unsupported],
        [duplicate, target],
        [target, label, duplicate],
        [label, label.copyWith(id: 999)],
      ]) {
        expect(profiles.candidates(source, group), isEmpty);
      }
      for (final group in [
        [label, target],
        [target, label],
      ]) {
        expect(profiles.candidates(source, group).single.id, target.id);
      }
    },
  );

  var refreshes = 0;
  Future<void> start(
    WidgetTester t, {
    bool compact = false,
    bool armed = false,
    List<ServerNodeRow>? rows,
  }) async {
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = compact ? const Size(320, 568) : const Size(760, 740);
    addTearDown(t.view.reset);
    final style = {...auraStyle, if (!compact) 'card': 'matte'};
    refreshes = 0;
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          studioProvider.overrideWithValue(style),
          vpnEngineProvider.overrideWithValue(engine),
          serverListProvider.overrideWith(
            (ref) => Stream.value(
              rows ??
                  [
                    source,
                    target,
                    target.copyWith(id: 30, name: 'only Mobile'),
                    target.copyWith(id: 31, name: 'only Wi-Fi'),
                    target.copyWith(
                      id: 32,
                      name: 'different',
                      subscriptionId: const Value(500),
                    ),
                  ],
            ),
          ),
        ],
        child: MaterialApp(
          locale: Locale(compact ? 'ru' : 'en'),
          theme: (compact ? AppTheme.dark(style) : AppTheme.light(style))
              .copyWith(platform: TargetPlatform.android),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(compact ? 2 : 1),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: AndroidReservePanel(
                data: {
                  'available': true,
                  'revision': armed ? 4 : 3,
                  'node': source.id,
                  'sessionSeq': 8,
                  'stopEpoch': 5,
                  if (armed) ...{
                    'targetId': target.id,
                    'wifiMinutes': 3,
                    'recover': true,
                  },
                },
                refresh: () => refreshes++,
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Finder key(String name) => find.byKey(Key('reserve-$name'));
  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Iterable<MethodCall> checks() =>
      calls.where((c) => c.method == 'reserveCheck');
  Future<void> openCheck(WidgetTester t) async {
    await tap(t, key('open'));
    await tap(t, find.text('second'));
    expect(checks(), isEmpty);
    await tap(t, key('check-action'));
    expect(checks(), isEmpty);
    expect(plans(), isEmpty);
    expect(find.textContaining('cp.cloudflare.com'), findsOneWidget);
    expect(find.textContaining('www.gstatic.com'), findsOneWidget);
  }

  for (final language in ['ru', 'en']) {
    testWidgets(
      'a separate consent gates two-service JSON reserve in $language',
      (t) async {
        final rows = (await t.runAsync(pairedRows))!;
        checkReply = 'verified';
        await start(t, compact: language == 'ru', rows: rows);
        try {
          await openCheck(t);
          await tap(t, key('check-confirm'));
          final args = checks().single.arguments as Map;
          expect(
            args.keys,
            unorderedEquals([
              'id',
              'source',
              'target',
              'session',
              'epoch',
              'revision',
              'service',
              'timeout',
              'confirmed',
            ]),
          );
          expect(args['confirmed'], true);
          expect(args['service'], 'google');
          expect(args['target'], target.id);
          final selected = plans().single.arguments as Map;
          expect(selected['reserveProof'], args['id']);
          expect(selected['wifiMinutes'], 0);
          expect(selected['recover'], false);
          expect(selected['profile'], true);
          expect(selected['node'], target.id);
        } finally {
          await close(t);
        }
      },
    );
  }

  for (final verdict in [
    'reply',
    'unknown',
    'noTraffic',
    'cancelled',
    'unexpected',
  ]) {
    testWidgets('no automatic switch on $verdict', (t) async {
      checkReply = verdict;
      await start(t);
      try {
        await openCheck(t);
        await tap(t, key('check-confirm'));
        expect(checks(), hasLength(1));
        expect(plans(), isEmpty);
      } finally {
        await close(t);
      }
    });
  }

  for (final setting in [
    'ui.showCheck',
    'provider.hideCheck',
    'ping.service',
  ]) {
    testWidgets('an inactive or private control is respected: $setting', (
      t,
    ) async {
      final field = setting == 'provider.hideCheck'
          ? '$setting.${source.subscriptionId}'
          : setting;
      await t.runAsync(
        () => db.settingsDao.put(field, switch (setting) {
          'ui.showCheck' => 'off',
          'ping.service' => 'https://private.invalid/check',
          _ => 'on',
        }),
      );
      await start(t);
      try {
        await tap(t, key('open'));
        await tap(t, find.text('second'));
        expect(key('check-action'), findsNothing);
        expect(checks(), isEmpty);
        expect(plans(), isEmpty);
      } finally {
        await close(t);
      }
    });
  }

  testWidgets('dismissal never grants permission to probe', (t) async {
    await start(t);
    try {
      await openCheck(t);
      await tap(t, key('check-dismiss'));
      expect(checks(), isEmpty);
      expect(plans(), isEmpty);
    } finally {
      await close(t);
    }
  });

  testWidgets('the user can stop an in-flight reserve check', (t) async {
    checking = Completer<String>();
    await start(t);
    try {
      await openCheck(t);
      await tap(t, key('check-confirm'));
      await tap(t, key('check-cancel'));
      final cancelled = calls
          .where((c) => c.method == 'cancelReserveCheck')
          .single;
      expect(cancelled.arguments, (checks().single.arguments as Map)['id']);
      expect(checking!.isCompleted, isTrue);
      expect(plans(), isEmpty);
    } finally {
      await close(t);
    }
  });

  testWidgets('changed settings discard a late proof', (t) async {
    checking = Completer<String>();
    await start(t);
    try {
      await openCheck(t);
      await tap(t, key('check-confirm'));
      await t.runAsync(() => db.settingsDao.put('ui.showCheck', 'off'));
      checking!.complete('verified');
      await t.pumpAndSettle();
      expect(checks(), hasLength(1));
      expect(plans(), isEmpty);
    } finally {
      await close(t);
    }
  });

  testWidgets(
    'a late proof cannot replace the agreed JSON with its paired link',
    (t) async {
      final rows = (await t.runAsync(pairedRows))!;
      checking = Completer<String>();
      await start(t, rows: rows);
      try {
        await openCheck(t);
        await tap(t, key('check-confirm'));
        await t.runAsync(
          () => db.settingsDao.put('vpn.useProfileRules', 'off'),
        );
        checking!.complete('verified');
        await t.pumpAndSettle();
        expect(checks(), hasLength(1));
        expect(plans(), isEmpty);
      } finally {
        await close(t);
      }
    },
  );

  for (final language in ['ru', 'en']) {
    testWidgets('reserves show only the full JSON variant in $language', (
      t,
    ) async {
      final rows = (await t.runAsync(pairedRows))!;
      final l = await AppLocalizations.delegate.load(Locale(language));
      await start(t, compact: language == 'ru', rows: rows);
      try {
        await tap(t, key('open'));
        expect(find.text('first'), findsNothing);
        expect(find.text('second'), findsOneWidget);
        for (final filtered in ['hidden', 'standalone', 'mobile']) {
          expect(find.text(filtered), findsNothing);
        }
        expect(find.textContaining(l.routeProfile), findsOneWidget);
        await tap(t, find.text('second'));
        expect(find.textContaining(l.routeProfile), findsOneWidget);
        await tap(t, key('wifi'));
        await tap(t, key('arm'));
        expect((plans().single.arguments as Map)['node'], target.id);
      } finally {
        await close(t);
      }
    });

    testWidgets('armed JSON remains recognisable in $language', (t) async {
      final rows = (await t.runAsync(pairedRows))!;
      final l = await AppLocalizations.delegate.load(Locale(language));
      await start(t, compact: language == 'ru', rows: rows, armed: true);
      try {
        expect(find.textContaining('second'), findsOneWidget);
        expect(find.textContaining(l.routeProfile), findsOneWidget);
        expect(plans(), isEmpty);
      } finally {
        await close(t);
      }
    });
  }

  testWidgets(
    'settings changed during consent cannot substitute a plain route',
    (t) async {
      await t.runAsync(pairedRows);
      await start(t, rows: [source, target]);
      try {
        await tap(t, key('open'));
        await tap(t, find.text('second'));
        await tap(t, key('wifi'));
        await t.runAsync(
          () => db.settingsDao.put('vpn.useProfileRules', 'off'),
        );
        await t.pumpAndSettle();
        await tap(t, key('arm'));
        expect(plans(), isEmpty);
      } finally {
        await close(t);
      }
    },
  );

  testWidgets(
    'a link acquiring a JSON twin while the dialog is open is refused',
    (t) async {
      await start(t, rows: [source, target]);
      try {
        await tap(t, key('open'));
        await tap(t, find.text('second'));
        await tap(t, key('wifi'));
        await t.runAsync(
          () => server(
            source.subscriptionId!,
            'late',
            name: target.name,
            raw: jsonProfile('late'),
          ),
        );
        await tap(t, key('arm'));
        expect(plans(), isEmpty);
        expect(refreshes, 1);
      } finally {
        await close(t);
      }
    },
  );

  testWidgets('opening settings and choosing a server never arm the plan', (
    t,
  ) async {
    await start(t);
    await tap(t, key('open'));
    expect(find.text('only Mobile'), findsNothing);
    expect(find.text('different'), findsNothing);
    expect(find.text('first'), findsNothing);
    await tap(t, find.text('second'));
    expect(t.widget<FilledButton>(key('arm')).onPressed, isNull);
    await tap(t, key('wifi'));
    expect(t.widget<Slider>(key('delay')).value, 1);
    expect(t.widget<FilledButton>(key('arm')).onPressed, isNotNull);
    await tap(t, key('dismiss'));
    expect(plans(), isEmpty);
    expect(refreshes, 0);
    await close(t);
  });

  testWidgets(
    'large Russian text, Wi-Fi-only target cannot recover on mobile',
    (t) async {
      await start(t, compact: true);
      await tap(t, key('open'));
      await tap(t, find.text('only Wi-Fi'));
      expect(t.widget<SwitchListTile>(key('recover')).onChanged, isNull);
      await tap(t, key('wifi'));
      await tap(t, key('dismiss'));
      expect(plans(), isEmpty);
      expect(t.takeException(), isNull);
      await close(t);
    },
  );

  testWidgets('only the final button sends the selected triggers once', (
    t,
  ) async {
    await start(t);
    try {
      await tap(t, key('open'));
      await tap(t, find.text('second'));
      await tap(t, key('wifi'));
      await tap(t, key('recover'));
      expect(plans(), isEmpty);
      await tap(t, key('arm'));
      expect(refreshes, 1);
      final values = plans().single.arguments as Map;
      expect(values['recover'], true);
      expect(values['wifiMinutes'], 1);
      expect(values['node'], target.id);
      expect(engine.current.nodeId, source.id);
    } finally {
      await close(t);
    }
  });

  testWidgets('a pending plan can be cancelled by its revision alone', (
    t,
  ) async {
    await start(t, armed: true);
    await tap(t, key('cancel'));
    expect(
      calls.where((c) => c.method == 'cancelSessionSwitch').single.arguments,
      4,
    );
    expect(refreshes, 1);
    expect(plans(), isEmpty);
    await close(t);
  });
}
