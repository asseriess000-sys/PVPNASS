import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/app/start_selection.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/updates/recovery.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late int node;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    node = await db.serverNodesDao.insert(
      ServerNodesCompanion.insert(
        stableKey: 'example',
        name: 'Example',
        protocol: 'socks',
        address: 'example.invalid',
        port: 443,
        rawSource: 'socks://example.invalid:443',
        providerJson: const Value(
          '{"routing":{"rules":[]},"outbounds":[{"protocol":"socks","settings":{"servers":[{"address":"example.invalid","port":443}]}}]}',
        ),
      ),
    );
    await db.settingsDao.put('vpn.selectedNodeId', node.toString());
    await db.settingsDao.put('vpn.autoConnect', 'on');
    await db.settingsDao.put('updates.beta', 'on');
    await db.settingsDao.put('ui.studio', '{"color":"red"}');
  });
  tearDown(() => db.close());

  Future<Map<String, Object?>> receipt() async => {
    'operation': 'example',
    'version': '1.0.9-beta.2',
    'installed': true,
    'active': true,
    'eligible': true,
    'node': node,
    'beta': true,
    'fingerprint': await releaseFingerprint(db),
  };

  for (final change in [
    'vpn.autoConnect',
    'vpn.selectedNodeId',
    'updates.beta',
  ]) {
    test(
      'a change to $change during releaseHandled revokes automatic recovery',
      () async {
        const channel = MethodChannel('pvpnass/vpn');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        final data = await receipt();
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'releaseReport') return data;
          if (call.method == 'releaseHandled') {
            await db.settingsDao.put(
              change,
              change == 'vpn.selectedNodeId' ? '999' : 'off',
            );
            return true;
          }
          fail('Unexpected: ${call.method}');
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        final plan = await ReleaseRecovery.read(db);
        expect(plan!.installed, isTrue);
        expect(await plan.stillSelected(db), isFalse);
        expect(plan.automatic, isFalse);
        expect(plan.node, isNull);
      },
    );
  }

  for (final change in [
    'stop',
    'before',
    'channel',
    'none',
    'ordinary',
    'ordinary selection',
    'ordinary off',
    'ordinary per subscription',
    'confirmed',
    'confirmed stale',
    'confirmed stop',
  ]) {
    test('Android launch checks a delayed command after $change', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const events = MethodChannel('pvpnass/events');
      final commands = <Object?>[];
      final sent = Completer<void>();
      messenger
        ..setMockMethodCallHandler(events, (_) async => null)
        ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
          switch (call.method) {
            case 'state':
              return {'phase': 'disconnected', 'stopEpoch': 3, 'eventSeq': 12};
            case 'device':
              return {'id': 'fixture'};
            case 'connect':
              commands.add(call.arguments);
              sent.complete();
          }
          return null;
        });
      final engine = await AndroidVpnEngine.create(db);
      addTearDown(() async {
        await engine.dispose();
        messenger
          ..setMockMethodCallHandler(AndroidVpnEngine.channel, null)
          ..setMockMethodCallHandler(events, null);
      });
      final report = await ReleaseRecovery.verify(db, await receipt());
      final epoch = engine.stopEpoch;
      Future<void> stop() async {
        await messenger.handlePlatformMessage(
          'pvpnass/events',
          const StandardMethodCodec().encodeSuccessEnvelope({
            'phase': 'disconnected',
            'stopEpoch': 4,
            'eventSeq': 13,
          }),
          (_) {},
        );
        await Future<void>.delayed(Duration.zero);
        expect(engine.stopEpoch, 4);
      }

      if (change == 'before') await stop();
      if (change.startsWith('confirmed')) {
        expect(await report.stillSelected(db), isTrue);
        if (change == 'confirmed stop') await stop();
        await engine.resumeConfirmed(
          node,
          stopEpoch: change == 'confirmed stop' ? epoch : null,
          stillSelected: () async {
            if (change == 'confirmed stale') {
              await db.settingsDao.put('vpn.selectedNodeId', '999');
            }
            return await report.stillSelected(db);
          },
        );
        if (change == 'confirmed') {
          expect(commands.single, containsPair('node', node));
        } else {
          expect(commands, isEmpty);
          expect(engine.current.phase, VpnPhase.disconnected);
        }
        return;
      }
      if (change.startsWith('ordinary')) {
        final sub = await db.subscriptionsDao.insert(
          SubscriptionsCompanion.insert(
            name: 'Example',
            urlSecretKey: 'fixture',
          ),
        );
        final row = (await db.serverNodesDao.byId(node))!;
        await db
            .update(db.serverNodes)
            .replace(row.copyWith(subscriptionId: Value(sub)));
        expect(await startSelection(db, android: true), node);
        if (change == 'ordinary selection') {
          await db.settingsDao.put('vpn.selectedNodeId', '999');
        } else if (change == 'ordinary off') {
          await db.settingsDao.put('vpn.autoConnect', 'off');
        } else if (change == 'ordinary per subscription') {
          await db.settingsDao.put(
            ProviderOptions.key(sub),
            ProviderOptions.encode({'vpn.autoConnect': 'off'}),
          );
        }
        await engine.connectOnLaunch(node, epoch);
        if (change == 'ordinary') {
          expect(commands.single, containsPair('node', node));
          expect(commands.single, containsPair('profile', true));
        } else {
          expect(commands, isEmpty);
          expect(engine.current.phase, VpnPhase.disconnected);
        }
        return;
      }
      var checks = 0;
      await engine.connectOnLaunch(
        node,
        epoch,
        stillSelected: () async {
          checks++;
          if (change == 'stop') await stop();
          if (change == 'channel') {
            await db.settingsDao.put('updates.beta', 'off');
          }
          return await report.stillSelected(db);
        },
      );
      expect(checks, change == 'before' ? 0 : 1);
      if (change == 'none') {
        expect(sent.isCompleted, isTrue);
        expect(commands.single, containsPair('stopEpoch', 3));
        expect(commands.single, containsPair('node', node));
      } else {
        expect(commands, isEmpty);
        expect(engine.current.phase, VpnPhase.disconnected);
      }
    });
  }

  test('an external installer cancellation only offers manual recovery for the same lost session', () async {
    const channel = MethodChannel('pvpnass/vpn');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final initial = <String, Object?>{
      'phase': 'disconnected',
      'sessionSeq': 91,
      'stopEpoch': 3,
    };
    var status = initial;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return status;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final cancel = {...await receipt(), 'stopEpoch': 3, 'sessionSeq': 91};
    final plan = await ReleaseRecovery.cancelledInstaller(db, cancel);
    expect(plan!.node, node);
    expect(plan.stopEpoch, 3);
    expect(plan.installed, isFalse);
    expect(plan.automatic, isFalse);
    expect(plan.claimNotice(), isTrue);
    expect(plan.claimNotice(), isFalse);
    expect(await plan.stillSelected(db), isTrue);
    for (final changes in [
      {'stopEpoch': 4},
      {'sessionSeq': 101},
      {'phase': 'connected'},
      {'error': 'cleanupFailed'},
      {'error': 'permissionRevoked'},
    ]) {
      status = {...initial, ...changes};
      expect(await plan.stillSelected(db), isFalse);
      expect(await ReleaseRecovery.cancelledInstaller(db, cancel), isNull);
    }
    status = initial;
    for (final changes in [
      {'active': false},
      {'node': 999},
      {'stopEpoch': null},
      {'sessionSeq': null},
      {'beta': false},
      {'fingerprint': 'unknown'},
    ]) {
      expect(
        await ReleaseRecovery.cancelledInstaller(db, {...cancel, ...changes}),
        isNull,
      );
    }
    await db.settingsDao.put('vpn.selectedNodeId', '999');
    expect(await plan.stillSelected(db), isFalse);
    expect(await ReleaseRecovery.cancelledInstaller(db, cancel), isNull);
    expect(calls, isNotEmpty);
    expect(calls, everyElement('state'));
  });

  test('only one launch claims an operation, waits for pending state and never replays install', () async {
    const channel = MethodChannel('pvpnass/vpn');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var waiting = true;
    var handled = false;
    final result = await receipt();
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'releaseReport') {
        if (handled) return null;
        if (waiting) return {'waiting': true};
        return result;
      }
      if (call.method != 'releaseHandled') fail('Unexpected command');
      expect(call.arguments, {'operation': 'example'});
      return handled = true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final pending = await ReleaseRecovery.read(db);
    expect(pending!.waiting, isTrue);
    expect(pending.claimNotice(), isFalse);
    waiting = false;
    final done = await ReleaseRecovery.read(db);
    expect(done!.automatic, isTrue);
    expect(done.claimNotice(), isTrue);
    expect(done.claimNotice(), isFalse);
    expect(await ReleaseRecovery.read(db), isNull);
    expect(calls, [
      'releaseReport',
      'releaseReport',
      'releaseHandled',
      'releaseReport',
    ]);
  });

  test('the previous unversioned journal is accepted, unknown formats block restore', () async {
    // Снимок из первой версии стенда для базы setUp. Это эталон старого
    // сериализатора, его не пересчитывает реализация нового формата.
    const old =
        'c57a177c11c535f5f11ff3d4b140f6bbc9460501d08554e41aacbcec2c45c89d';
    final earlier = {...await receipt(), 'fingerprint': old};
    final result = await ReleaseRecovery.verify(db, earlier);
    expect(result.intact, isTrue);
    expect(result.automatic, isTrue);
    expect(await result.stillSelected(db), isTrue);
    final current = await releaseFingerprint(db);
    expect(current, matches(RegExp(r'^v2:[0-9a-f]{64}$')));
    for (final bad in [
      'v2:$old',
      'v3:$old',
      current.substring(3),
      'v2:',
      null,
    ]) {
      final blocked = await ReleaseRecovery.verify(db, {
        ...earlier,
        'fingerprint': bad,
      });
      expect(blocked.intact, isFalse);
      expect(blocked.automatic, isFalse);
    }
    await db.settingsDao.put('vpn.useProfileRules', 'off');
    expect((await ReleaseRecovery.verify(db, earlier)).automatic, isFalse);
  });

  test('endpoint fields and ordering are checked even if stableKey and source do not change', () async {
    for (final edit in const [
      ServerNodesCompanion(address: Value('other.invalid')),
      ServerNodesCompanion(port: Value(1080)),
      ServerNodesCompanion(network: Value('tcp')),
      ServerNodesCompanion(security: Value('tls')),
      ServerNodesCompanion(tags: Value('["test"]')),
      ServerNodesCompanion(sortOrder: Value(4)),
    ]) {
      final before = await receipt();
      await db.serverNodesDao.updateManual(node, edit);
      final after = await ReleaseRecovery.verify(db, before);
      expect(after.intact, isFalse);
      expect(after.automatic, isFalse);
    }
    final source = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(name: 'Source', urlSecretKey: 'fixture'),
    );
    for (final edit in const [
      SubscriptionsCompanion(sortOrder: Value(4)),
      SubscriptionsCompanion(hwidEnabled: Value(false)),
      SubscriptionsCompanion(userAgentOverride: Value('Fixture')),
      SubscriptionsCompanion(nameIsCustom: Value(true)),
      SubscriptionsCompanion(updateIntervalHours: Value(24)),
    ]) {
      final before = await receipt();
      await db.subscriptionsDao.patch(source, edit);
      expect((await ReleaseRecovery.verify(db, before)).automatic, isFalse);
    }
  });

  test('only an installed build and unchanged profile are eligible for automatic restore', () async {
    final original = await receipt();
    final ready = await ReleaseRecovery.verify(db, original);
    expect(ready.node, node);
    expect(ready.automatic, isTrue);
    for (final changes in [
      {'active': false},
      {'eligible': false},
      {'installed': false},
      {'node': 999},
      {'fingerprint': 'unknown'},
      {'beta': false},
    ]) {
      final result = await ReleaseRecovery.verify(db, {
        ...original,
        ...changes,
      });
      expect(result.automatic, isFalse);
    }
    await db.settingsDao.put('vpn.autoConnect', 'off');
    final manual = await ReleaseRecovery.verify(db, await receipt());
    expect(manual.automatic, isFalse);
    expect(manual.node, node);
    final stopped = await ReleaseRecovery.verify(db, {
      ...await receipt(),
      'active': false,
    });
    expect(stopped.node, isNull);
  });

  test('channel, routes, profile identity and theme are checked separately from statistics', () async {
    final original = await receipt();
    await db.settingsDao.put('updates.last', '2026-12-27T00:00:00Z');
    await db.serverNodesDao.saveDelay(node, 11, DateTime(2026, 12, 27));
    expect((await ReleaseRecovery.verify(db, original)).automatic, isTrue);
    for (final field in {
      'ui.studio': '{"color":"blue"}',
      'ui.theme': 'system',
      'vpn.useProfileRules': 'off',
      'dns.remote': 'example.invalid',
      'updates.beta': 'off',
    }.entries) {
      final old = await db.settingsDao.get(field.key);
      await db.settingsDao.put(field.key, field.value);
      expect((await ReleaseRecovery.verify(db, original)).intact, isFalse);
      if (old == null) {
        await db.settingsDao.remove(field.key);
      } else {
        await db.settingsDao.put(field.key, old);
      }
    }
    await db.serverNodesDao.updateManual(
      node,
      const ServerNodesCompanion(providerJson: Value(null)),
    );
    expect((await ReleaseRecovery.verify(db, original)).intact, isFalse);
    await db.serverNodesDao.remove(node);
    expect((await ReleaseRecovery.verify(db, original)).node, isNull);
  });
}
