import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart'
    show ApplyInterceptor, QueryExecutor, QueryInterceptor, Value;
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
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/fake_vpn_engine.dart';
import 'package:pvpnass/data/vpn/session_engine.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/server_group_snapshot.dart';
import 'package:pvpnass/features/home/server_tile.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

class _Reads extends QueryInterceptor {
  int count = 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    count++;
    return executor.runSelect(statement, args);
  }
}

class _Probes extends FakeVpnEngine implements SessionEngine {
  _Probes(this.db);

  final AppDatabase db;
  final measured = <int>[];
  final results = <int, int>{};
  Completer<void>? wait;

  @override
  String get sessionMode => 'android';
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

enum _Action { best, automatic, row }

enum _Frame { before, after, selected }

const String _selected = SubscriptionRepository.selectedNodeKey;
const _name = 'West';

String _profile({int port = 1080}) => jsonEncode({
  'remarks': _name,
  'outbounds': [
    {
      'protocol': 'socks',
      'tag': 'one',
      'settings': {'address': 'fixture.invalid', 'port': port},
    },
  ],
  'routing': {
    'balancers': [
      {
        'tag': 'all',
        'selector': ['one'],
      },
    ],
    'rules': [
      {'type': 'field', 'network': 'tcp,udp', 'balancerTag': 'all'},
    ],
  },
});

Future<int> _insert(AppDatabase db, int sub, String name, String raw) =>
    db.serverNodesDao.insert(
      ServerNodesCompanion.insert(
        subscriptionId: Value(sub),
        stableKey: '$name-$raw',
        name: name,
        protocol: 'socks',
        address: 'fixture.invalid',
        port: 1080,
        rawSource: raw,
      ),
    );

// Отдельному исполнителю не доступны счётчики поколений из дерева виджетов.
Future<int> _writeFromBackground(String path, int sub) => Isolate.run(() async {
  final db = AppDatabase(NativeDatabase(File(path)));
  try {
    return await _insert(db, sub, _name, _profile());
  } finally {
    await db.close();
  }
});

void main() {
  late AppDatabase db;
  late _Probes engine;
  late int sub;
  late int first;
  late int previous;
  late DateTime now;
  const pick = Key('auto-pick-server');

  test(
    'Android group snapshot reads each source once for 200 candidates',
    () async {
      final reads = _Reads();
      final database = AppDatabase(
        NativeDatabase.memory().interceptWith(reads),
      );
      addTearDown(database.close);
      final rows = <ServerNodeRow>[];
      for (final name in ['One', 'Two']) {
        final id = await database.subscriptionsDao.insert(
          SubscriptionsCompanion.insert(name: name, urlSecretKey: name),
        );
        for (var i = 0; i < 100; i++) {
          await _insert(
            database,
            id,
            'Node $i',
            'socks://fixture.invalid:1080#$i',
          );
        }
        rows.addAll(await database.serverNodesDao.bySubscription(id));
      }
      final snapshot = ServerGroupSnapshot(rows);
      reads.count = 0;
      expect(await snapshot.matches(database, rows), isTrue);
      expect(reads.count, 2);
      reads.count = 0;
      expect(await snapshot.matches(database, [rows.first]), isTrue);
      expect(reads.count, 1);
    },
  );

  Future<void> start(
    WidgetTester t, {
    bool activeChoice = false,
    bool paired = false,
    File? file,
  }) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    db = AppDatabase(
      file == null ? NativeDatabase.memory() : NativeDatabase(file),
    );
    addTearDown(() => db.close());
    await db.settingsDao.put('ui.motion', 'off');
    engine = _Probes(db);
    sub = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(name: 'First', urlSecretKey: 'fixture'),
    );
    first = await _insert(db, sub, _name, 'socks://fixture.invalid:1080#West');
    previous = await _insert(
      db,
      sub,
      'Other',
      'socks://near.invalid:1080#Other',
    );
    if (paired) await _insert(db, sub, _name, _profile());
    await db.settingsDao.put(
      _selected,
      (activeChoice ? first : previous).toString(),
    );
    now = DateTime.now();
    await db.serverNodesDao.saveDelay(first, 1, now);
    await db.serverNodesDao.saveDelay(previous, 300, now);
    engine.results.addAll({first: 1, previous: 300});
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          vpnEngineProvider.overrideWith((ref) {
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
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('server-picker')));
    await t.pumpAndSettle();
  }

  Future<void> close(WidgetTester t) async {
    debugDefaultTargetPlatformOverride = null;
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
  }

  Future<Finder> target(WidgetTester t, _Action action) async {
    if (action == _Action.best) {
      final best = find
          .descendant(
            of: find.byType(ServerTabs),
            matching: find.byKey(const ValueKey(2)),
          )
          .last;
      await t.ensureVisible(best);
      await t.pumpAndSettle();
      await t.tap(best);
    } else if (action == _Action.automatic) {
      await t.tap(find.byIcon(Icons.swap_vert_rounded));
    }
    await t.pumpAndSettle();
    final finder = switch (action) {
      _Action.best => find.byKey(const Key('pick-best')),
      _Action.automatic => find.byKey(pick),
      _Action.row => find.byType(ServerTile).first,
    };
    await t.ensureVisible(finder);
    await t.pumpAndSettle();
    return finder;
  }

  for (final action in _Action.values) {
    for (final frame in _Frame.values) {
      testWidgets('Android ${action.name} and first JSON / ${frame.name}', (
        t,
      ) async {
        try {
          await start(t, activeChoice: frame == _Frame.selected);
          final button = await target(t, action);
          final added = await t.runAsync(
            () => db.transaction(() async {
              final id = await _insert(db, sub, _name, _profile());
              await db.serverNodesDao.saveDelay(id, 42, now);
              if (frame == _Frame.selected) {
                await db.settingsDao.put(_selected, id.toString());
              }
              db.serverNodesDao.invalidateMeasurements(sub);
              return id;
            }),
          );
          engine.results[added!] = 42;
          if (frame == _Frame.after) await t.pumpAndSettle();
          await t.tap(button);
          await t.pumpAndSettle();
          // Новая строка после кадра действительно предлагает JSON. До него
          // сохранённый выбор не должен меняться, в том числе у старого меню.
          final freshRow = frame == _Frame.after && action == _Action.row;
          final expected = frame == _Frame.selected || freshRow
              ? added
              : previous;
          expect(await db.settingsDao.get(_selected), expected.toString());
          expect(engine.measured, isEmpty);
          expect(engine.current.phase, VpnPhase.disconnected);
        } finally {
          await close(t);
        }
      });
    }
  }

  testWidgets(
    'Android open menu rejects old generation with identical profiles',
    (t) async {
      try {
        await start(t);
        final button = await target(t, _Action.automatic);
        db.serverNodesDao.invalidateMeasurements(sub);
        await t.tap(button);
        await t.pumpAndSettle();
        expect(await db.settingsDao.get(_selected), previous.toString());
        expect(engine.measured, isEmpty);
        expect(engine.current.phase, VpnPhase.disconnected);
      } finally {
        await close(t);
      }
    },
  );

  for (final action in _Action.values) {
    testWidgets(
      'Android ${action.name} detects a new group from a second isolate',
      (t) async {
        final folder = Directory.systemTemp.createTempSync(
          'pvpnass-selection-',
        );
        final file = File('${folder.path}/selection.sqlite');
        addTearDown(() {
          if (file.existsSync()) file.deleteSync();
          folder.deleteSync();
        });
        try {
          await start(t, file: file);
          final dao = db.serverNodesDao;
          final before = dao.generation(sub);
          final button = await target(t, action);
          expect(
            await t.runAsync(() => _writeFromBackground(file.path, sub)),
            isNotNull,
          );
          expect(dao.generation(sub), before);
          await t.tap(button);
          await t.pumpAndSettle();
          expect(await db.settingsDao.get(_selected), previous.toString());
          expect(engine.measured, isEmpty);
          expect(engine.current.phase, VpnPhase.disconnected);
        } finally {
          await close(t);
        }
      },
    );
  }

  for (final change in [
    'rename',
    'ambiguous',
    'changed partner',
    'metrics',
    'another source',
  ]) {
    testWidgets('Android explicit link from variant menu / $change', (t) async {
      try {
        await start(t, paired: true);
        final l = await AppLocalizations.delegate.load(const Locale('en'));
        final menu = find.descendant(
          of: find.byType(ServerTile).first,
          matching: find.byIcon(Icons.expand_more),
        );
        await t.tap(menu);
        await t.pumpAndSettle();
        final option = find.text(l.profileLink);
        expect(option, findsOneWidget);
        final dao = db.serverNodesDao;
        final json = (await dao.bySubscription(sub)).last;
        switch (change) {
          case 'rename':
            await (db.update(db.serverNodes)
                  ..where((n) => n.id.equals(json.id)))
                .write(const ServerNodesCompanion(name: Value('East')));
          case 'ambiguous':
            await _insert(db, sub, ' West ', _profile(port: 1081));
          case 'changed partner':
            await (db.update(
              db.serverNodes,
            )..where((n) => n.id.equals(json.id))).write(
              ServerNodesCompanion(rawSource: Value(_profile(port: 1081))),
            );
          case 'metrics':
            await dao.saveDelay(first, 99, DateTime.now());
            await dao.setFavorite(json.id, favorite: true);
          case 'another source':
            final other = await db.subscriptionsDao.insert(
              SubscriptionsCompanion.insert(
                name: 'Second',
                urlSecretKey: 'fixture-two',
              ),
            );
            await _insert(db, other, _name, _profile());
        }
        await t.tapAt(t.getCenter(option));
        await t.pumpAndSettle();
        final changed = const {
          'rename',
          'ambiguous',
          'changed partner',
        }.contains(change);
        expect(
          await db.settingsDao.get(_selected),
          (changed ? previous : first).toString(),
        );
        expect(engine.current.phase, VpnPhase.disconnected);
      } finally {
        await close(t);
      }
    });
  }

  for (final setting in [_selected, 'vpn.useProfileRules']) {
    testWidgets('Android automatic respects newer $setting in SQLite', (
      t,
    ) async {
      final folder = Directory.systemTemp.createTempSync('pvpnass-choice-');
      final file = File('${folder.path}/selection.sqlite');
      final path = file.path;
      addTearDown(() {
        if (file.existsSync()) file.deleteSync();
        folder.deleteSync();
      });
      try {
        await start(t, file: file);
        final button = await target(t, _Action.automatic);
        final manual = await _insert(
          db,
          sub,
          'Manual',
          'socks://fixture.invalid:1080#Manual',
        );
        final value = setting == _selected ? '$manual' : 'off';
        await t.runAsync(() => _changeSetting(path, setting, value));
        await t.tap(button);
        await t.pumpAndSettle();
        expect(
          await db.settingsDao.get(_selected),
          (setting == _selected ? manual : previous).toString(),
        );
        expect(engine.measured, isEmpty);
      } finally {
        await close(t);
      }
    });
  }

  for (final changedName in [_name, 'Other', 'Unrelated']) {
    testWidgets('Android automatic checks $changedName after measurement', (
      t,
    ) async {
      try {
        await start(t);
        final button = await target(t, _Action.automatic);
        engine.wait = Completer<void>();
        await t.tap(button);
        await t.pumpAndSettle();
        expect(engine.measured, contains(first));
        await _insert(db, sub, changedName, _profile());
        engine.wait!.complete();
        await t.pumpAndSettle();
        expect(
          await db.settingsDao.get(_selected),
          (changedName == 'Unrelated' ? first : previous).toString(),
        );
        expect(engine.current.phase, VpnPhase.disconnected);
      } finally {
        await close(t);
      }
    });
  }
}

Future<void> _changeSetting(String path, String key, String value) =>
    Isolate.run(() async {
      final db = AppDatabase(NativeDatabase(File(path)));
      try {
        await db.settingsDao.put(key, value);
      } finally {
        await db.close();
      }
    });
