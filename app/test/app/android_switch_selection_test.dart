import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/updates/recovery.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/choose_server.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/server_group_snapshot.dart';
import 'package:pvpnass/features/settings/app_commands.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

import '../support/android_ui_fakes.dart';

// Ответы платформы подставлены, реальные соединения, порты и TUN не нужны.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late AndroidVpnEngine engine;
  late List<Map<Object?, Object?>> commands;
  late TestDefaultBinaryMessenger messenger;
  const events = MethodChannel('pvpnass/events');
  late int sub;
  Future<int> insert(String label, String raw) => db.serverNodesDao.insert(
    ServerNodesCompanion.insert(
      subscriptionId: Value(sub),
      stableKey: label,
      name: 'West',
      protocol: 'socks',
      address: 'fixture.invalid',
      port: 1080,
      rawSource: raw,
    ),
  );
  late int first;
  const key = SubscriptionRepository.selectedNodeKey;
  Future<void> render(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (i == 1 || i == 6) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
      }
    }
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    commands = <Map<Object?, Object?>>[];

    messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(events, (call) async => null)
          ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
            switch (call.method) {
              case 'device':
                return {'id': 'fixture'};
              case 'state':
                return {'phase': 'disconnected', 'stopEpoch': 3, 'eventSeq': 1};
              case 'autoMtu':
                return 1430;
              case 'connect':
                commands.add(call.arguments as Map<Object?, Object?>);
            }
            return null;
          });
    await db.settingsDao.put('ui.motion', 'off');
    await db.settingsDao.put('vpn.confirmSwitch', 'on');
    sub = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(name: 'Source', urlSecretKey: 'fixture'),
    );
    first = await insert('link', 'socks://fixture.invalid:1080#West');

    await db.settingsDao.put(key, first.toString());
    engine = await AndroidVpnEngine.create(db);
  });
  tearDown(() async {
    await engine.dispose();
    await db.close();
    messenger
      ..setMockMethodCallHandler(events, null)
      ..setMockMethodCallHandler(AndroidVpnEngine.channel, null);
  });
  Future<void> postSwitch(
    String phase, {
    required int seq,
    int? session,
    int epoch = 3,
    int? id,
    bool proxy = false,
    bool profile = false,
    String? error,
  }) async {
    await messenger.handlePlatformMessage(
      'pvpnass/events',
      const StandardMethodCodec().encodeSuccessEnvelope({
        'phase': phase,
        'stopEpoch': epoch,
        'eventSeq': seq,
        'sessionSeq': session ?? seq - 1,
        'node': id ?? first,
        'proxyOnly': proxy,
        'profile': profile,
        'error': ?error,
      }),
      (_) {},
    );
  }

  Future<void> mutateTarget(int target, String mode) async {
    final statement = db.update(db.serverNodes)
      ..where((n) => n.id.equals(target));
    switch (mode) {
      case 'link':
        await statement.write(
          const ServerNodesCompanion(
            rawSource: Value('socks://changed.invalid:1080#West'),
          ),
        );
      case 'profile':
        await statement.write(
          const ServerNodesCompanion(
            providerJson: Value(
              '{"routing":{"rules":[]},"outbounds":[{"protocol":"socks","settings":{"servers":[{"address":"changed.invalid","port":443}]}}]}',
            ),
          ),
        );
      case 'tags':
        await statement.write(
          const ServerNodesCompanion(tags: Value('["LTE"]')),
        );
      case 'delete':
        await (db.delete(
          db.serverNodes,
        )..where((n) => n.id.equals(target))).go();
      case 'delay':
        await db.serverNodesDao.saveDelay(
          target,
          22,
          DateTime.utc(2026, 12, 27),
        );
      case 'previousJson':
      case 'previousTags':
        await (db.delete(
          db.serverNodes,
        )..where((n) => n.id.equals(target))).go();
        await mutateTarget(first, mode == 'previousJson' ? 'profile' : 'tags');
      case 'revert':
        await (db.delete(
          db.serverNodes,
        )..where((n) => n.id.equals(target))).go();
        await (db.update(
          db.serverNodes,
        )..where((n) => n.id.equals(first))).write(
          const ServerNodesCompanion(
            rawSource: Value('socks://changed.invalid:1080#West'),
          ),
        );
      case 'none':
        break;
    }
  }

  Future<void> openConfirmation(
    WidgetTester t,
    VpnEngine active,
    Future<void> Function(BuildContext, WidgetRef) action,
  ) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          vpnEngineProvider.overrideWithValue(active),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          theme: ThemeData(platform: TargetPlatform.android),
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                key: const Key('target'),
                onPressed: () => action(context, ref),
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      ),
    );
    await render(t);
    await t.tap(find.byKey(const Key('target')));
    await render(t);
  }

  testWidgets(
    'a manual stop revokes a pending start for the same selected row',
    (t) async {
      final phone = RecordingAndroidVpnEngine();
      try {
        await openConfirmation(
          t,
          phone,
          (context, ref) => confirmCommand(context, ref, AppCommand.connect),
        );
        expect(phone.opens, isEmpty);
        phone.disconnect();
        await t.tap(find.byType(FilledButton));
        await render(t);
        expect(phone.opens, isEmpty);
        expect(phone.stops, 1);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(const Duration(seconds: 4));
      }
    },
  );

  for (final mode in [
    'none',
    'delay',
    'link',
    'profile',
    'tags',
    'delete',
    'revert',
    'previousJson',
    'previousTags',
    'preparing-link',
    'preparing-profile',
    'preparing-tags',
    'preparing-delete',
    'preparing-pair',
    'preparing-revert',
    'preparing-disabled',
    'preparing-policy',
    'preparing-stop',
    'preparing-revoked',
    'preparing-blocked',
    'preparing-other',
  ]) {
    testWidgets('Android proxy while closing prior connection $mode', (
      t,
    ) async {
      final target = (await t.runAsync(() async {
        await db.settingsDao.put('android.inbound', 'proxy');
        if (mode == 'preparing-disabled') {
          await db.settingsDao.put('vpn.restoreSwitch', 'off');
        }
        final next = await insert('next', 'socks://next.invalid:1080#West');
        await postSwitch('connected', seq: 7, proxy: true);
        return (await db.serverNodesDao.byId(next))!;
      }))!;
      final calls = <String>[];
      final snapshot = mode == 'preparing-pair'
          ? ServerGroupSnapshot(
              (await t.runAsync(() => db.serverNodesDao.bySubscription(sub)))!,
            )
          : null;
      final preparing = mode.startsWith('preparing-');
      var intervened = false;
      final events = engine.changes.listen((state) async {
        if (!preparing ||
            intervened ||
            state.phase != VpnPhase.connecting ||
            state.nodeId != target.id) {
          return;
        }
        intervened = true;
        // Локальное connecting уже показано, но команда connect ещё не ушла.
        switch (mode) {
          case 'preparing-pair':
            await insert('new-sibling', 'socks://new.invalid:1080#West');
          case 'preparing-policy':
            await db.settingsDao.put('vpn.restoreSwitch', 'off');
          case 'preparing-disabled':
            await mutateTarget(target.id, 'delete');
          case 'preparing-stop':
            await postSwitch('disconnected', seq: 42, epoch: 4);
          case 'preparing-revoked':
            await postSwitch('error', seq: 42, error: 'permissionRevoked');
          case 'preparing-blocked':
            await postSwitch('error', seq: 42, error: 'trafficBlocked');
          case 'preparing-other':
            await postSwitch('connected', seq: 42, proxy: true);
          default:
            await mutateTarget(target.id, mode.substring('preparing-'.length));
        }
      });
      messenger.setMockMethodCallHandler(AndroidVpnEngine.channel, (
        call,
      ) async {
        calls.add(call.method);
        switch (call.method) {
          case 'validate':
            return null;
          case 'autoMtu':
            return 1430;
          case 'stop':
            if (!preparing) await mutateTarget(target.id, mode);
            await postSwitch('disconnected', seq: 8);
          case 'connect':
            final request = call.arguments as Map<Object?, Object?>;
            commands.add(request);
            await postSwitch(
              'connected',
              seq: 9,
              proxy: true,
              id: request['node']! as int,
              profile: request['profile'] == true,
            );
        }
        return null;
      });
      try {
        await openConfirmation(
          t,
          engine,
          (context, ref) =>
              chooseServer(context, ref, target, null, snapshot: snapshot),
        );
        expect(commands, isEmpty);
        expect(calls, isNot(contains('stop')));
        await t.tap(find.byType(FilledButton));
        await render(t);
        expect(calls, contains('validate'));
        expect(calls, contains('stop'));
        expect(intervened, preparing);
        final chosen = commands.map((r) => r['node']).toList();
        if (mode == 'none' || mode == 'delay') {
          expect(chosen, [target.id]);
        } else if (const {
          'link',
          'profile',
          'tags',
          'delete',
          'pair',
        }.contains(mode.replaceFirst('preparing-', ''))) {
          expect(chosen, [
            first,
          ], reason: 'only the unchanged previous server can be restored');
        } else {
          expect(
            chosen,
            isEmpty,
            reason: 'no current consent to restore the previous server',
          );
        }
      } finally {
        await t.runAsync(events.cancel);
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(const Duration(seconds: 4));
      }
    });
  }

  testWidgets(
    'a new sibling while TUN settings load invalidates the displayed group',
    (t) async {
      final rows = (await t.runAsync(() async {
        await db.settingsDao.put('android.mtu', 'auto');
        await insert('next', 'socks://next.invalid:1080#West');
        await postSwitch('connected', seq: 7);
        return await db.serverNodesDao.bySubscription(sub);
      }))!;
      final target = rows.singleWhere((r) => r.id != first);
      var mtu = 0;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(AndroidVpnEngine.channel, (
        call,
      ) async {
        calls.add(call.method);
        if (call.method == 'autoMtu') {
          if (++mtu == 2) {
            await insert('new-sibling', 'socks://new.invalid:1080#West');
          }
          return 1430;
        }
        if (call.method == 'switchServer') {
          return {
            'state': {
              'phase': 'connected',
              'node': target.id,
              'sessionSeq': 9,
              'eventSeq': 9,
              'stopEpoch': 3,
              'profile': false,
            },
          };
        }
        return null;
      });
      try {
        await openConfirmation(
          t,
          engine,
          (context, ref) => chooseServer(
            context,
            ref,
            target,
            null,
            snapshot: ServerGroupSnapshot(rows),
          ),
        );
        await t.tap(find.byType(FilledButton));
        await render(t);
        expect(mtu, 2);
        expect(
          calls,
          isNot(anyElement(isIn(['switchServer', 'stop', 'connect']))),
        );
        expect(engine.current.nodeId, first);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(const Duration(seconds: 4));
      }
    },
  );

  for (final change in ['delete', 'invalid', 'wrong kind', 'demo']) {
    test(
      'a replaced row before the first read is a cancelled selection ($change)',
      () async {
        await db.settingsDao.put('vpn.autoConnect', 'on');
        final shown = (await db.serverNodesDao.byId(first))!;
        final report = await ReleaseRecovery.verify(db, {
          'operation': 'example',
          'installed': true,
          'active': true,
          'eligible': true,
          'profile': false,
          'node': first,
          'beta': false,
          'fingerprint': await releaseFingerprint(db),
        });
        expect(report.automatic, isTrue);
        if (change == 'delete') {
          await mutateTarget(first, change);
        } else {
          await (db.update(
            db.serverNodes,
          )..where((n) => n.id.equals(first))).write(switch (change) {
            'demo' => const ServerNodesCompanion(
              address: Value('demo.invalid'),
            ),
            'wrong kind' => const ServerNodesCompanion(
              kind: Value('separator'),
            ),
            _ => const ServerNodesCompanion(providerJson: Value('broken')),
          });
        }
        final done = engine.changes.firstWhere(
          (s) => s.phase != VpnPhase.connecting,
        );
        engine.connectSelected(shown);
        expect((await done).phase, VpnPhase.disconnected);
        await engine.resumeConfirmed(
          first,
          stopEpoch: 3,
          stillSelected: () => report.stillSelected(db),
        );
        expect(engine.current.phase, VpnPhase.disconnected);
        await engine.connectOnLaunch(
          first,
          3,
          stillSelected: () => report.stillSelected(db),
        );
        expect(engine.current.phase, VpnPhase.disconnected);
        await engine.connectOnLaunch(first, 3);
        expect(engine.current.phase, VpnPhase.disconnected);
        expect(commands, isEmpty);
      },
    );
  }

  test('an unchanged unsupported selection still reports the error', () async {
    await (db.update(db.serverNodes)..where((n) => n.id.equals(first))).write(
      const ServerNodesCompanion(providerJson: Value('broken')),
    );
    final selected = (await db.serverNodesDao.byId(first))!;
    final done = engine.changes.firstWhere(
      (s) => s.phase != VpnPhase.connecting,
    );
    engine.connectSelected(selected);
    expect((await done).error, VpnError.unsupportedProfile);
    expect(commands, isEmpty);
  });

  for (final newer in [true, false]) {
    test(
      'a newer native start of this same node wins, a stale snapshot does not ($newer)',
      () async {
        await db.settingsDao.put('android.mtu', 'auto');
        final queried = Completer<void>();
        final mtu = Completer<int>();
        messenger.setMockMethodCallHandler(AndroidVpnEngine.channel, (
          call,
        ) async {
          if (call.method == 'autoMtu') {
            queried.complete();
            return await mtu.future;
          }
          if (call.method == 'connect') {
            commands.add(call.arguments as Map<Object?, Object?>);
          }
          return null;
        });
        final pending = engine.resumeConfirmed(
          first,
          stopEpoch: 3,
          stillSelected: () async => true,
        );
        await queried.future.timeout(const Duration(seconds: 3));
        await postSwitch('connecting', seq: newer ? 7 : 1, profile: true);
        mtu.complete(1430);
        await pending;
        expect(commands, hasLength(newer ? 0 : 1));
        expect(engine.current.phase, VpnPhase.connecting);
        if (newer) expect(engine.profileRules, isTrue);
      },
    );
  }

  test(
    'the last proxy read checks the snapshot preserved before stopping',
    () async {
      await db.settingsDao.put('android.inbound', 'proxy');
      final guard = (await engine.proxyGuards({first}))[first]!;
      expect(await guard(), isTrue);
      await mutateTarget(first, 'tags');
      final done = engine.changes.firstWhere(
        (s) => s.phase != VpnPhase.connecting,
      );
      engine.connectForSwitch(first, 3, stillSelected: guard);
      expect((await done).phase, VpnPhase.disconnected);
      expect(commands, isEmpty);
    },
  );

  for (final stop in [true, false]) {
    test(
      'a native event wins while a failed read rechecks selection (stop=$stop)',
      () async {
        await mutateTarget(first, 'delete');
        final checking = Completer<void>();
        final choice = Completer<bool>();
        final pending = engine.resumeConfirmed(
          first,
          stopEpoch: 3,
          stillSelected: () {
            checking.complete();
            return choice.future;
          },
        );
        await checking.future.timeout(const Duration(seconds: 3));
        await postSwitch(
          stop ? 'disconnected' : 'connecting',
          seq: 7,
          epoch: stop ? 4 : 3,
          profile: true,
        );
        choice.complete(false);
        await pending;
        expect(
          engine.current.phase,
          stop ? VpnPhase.disconnected : VpnPhase.connecting,
        );
        expect(engine.stopEpoch, stop ? 4 : 3);
        if (!stop) expect(engine.profileRules, isTrue);
        expect(commands, isEmpty);
      },
    );
  }

  test(
    'a delayed channel failure does not overwrite the native starting event',
    () async {
      messenger.setMockMethodCallHandler(AndroidVpnEngine.channel, (
        call,
      ) async {
        if (call.method == 'connect') {
          commands.add(call.arguments as Map<Object?, Object?>);
          await postSwitch('connecting', seq: 7, profile: true);
          throw PlatformException(code: 'late');
        }
        return null;
      });
      await engine.resumeConfirmed(
        first,
        stopEpoch: 3,
        stillSelected: () async => true,
      );
      expect(commands, hasLength(1));
      expect(engine.current.phase, VpnPhase.connecting);
      expect(engine.profileRules, isTrue);
    },
  );

  for (final profile in [true, false]) {
    for (final reported in [true, false]) {
      test(
        'Switch request profile=$profile but native profile=$reported',
        () async {
          final target = await insert('next', 'socks://next.invalid:1080#West');
          if (profile) await mutateTarget(target, 'profile');
          await postSwitch('connected', seq: 7);
          messenger.setMockMethodCallHandler(AndroidVpnEngine.channel, (
            call,
          ) async {
            switch (call.method) {
              case 'validate':
                // Счётчики меняют номер события, но не номер сеанса TUN.
                await postSwitch('connected', seq: 8, session: 6);
                return null;
              case 'autoMtu':
                return 1430;
              case 'switchServer':
                commands.add(call.arguments as Map<Object?, Object?>);
                return {
                  'state': {
                    'phase': 'connected',
                    'node': target,
                    'sessionSeq': 7,
                    'eventSeq': 9,
                    'stopEpoch': 3,
                    'profile': reported,
                  },
                };
            }
            return null;
          });
          expect(await engine.validateSwitch(target), isNull);
          final reason = await engine.switchWhileConnected(
            target,
            3,
            restore: true,
          );
          expect(commands.single['profile'], profile);
          expect(
            reason,
            reported == profile ? null : VpnError.switchUnconfirmed,
          );
        },
      );
    }
  }
}
