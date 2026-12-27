import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/app/routing_worker.dart';
import 'package:pvpnass/app/subscription_refresh.dart';
import 'package:pvpnass/app/subscription_worker.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/routing_bindings.dart';
import 'package:pvpnass/data/settings/routing_feeds.dart';
import 'package:pvpnass/data/settings/routing_import.dart';
import 'package:pvpnass/data/settings/routing_source.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/subscription/subscription_schedule.dart';
import 'package:pvpnass/data/vpn/fake_vpn_engine.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';

class _Requests implements SubscriptionRepository {
  _Requests(this.db, this.now);
  final AppDatabase db;
  final DateTime Function() now;
  final foreground = <Duration?>[];
  final system = <int>[];
  bool hold = false;
  bool cancelled = false;

  @override
  Future<List<int>> refreshDue({
    Duration? userInterval,
    bool Function()? canRefresh,
    bool recoverProfiles = false,
  }) async {
    if (canRefresh?.call() == true) foreground.add(userInterval);
    return [];
  }

  @override
  void cancelAutomatic() {}

  @override
  bool takeNewNotice(int id) => false;

  @override
  Future<bool> refreshManaged(
    SubscriptionRow source, {
    required bool scheduled,
    required CancelToken cancel,
    required bool Function() idle,
    Future<bool> Function()? allowed,
    Future<bool> Function(Set<int> stale)? invalidate,
  }) async {
    expectSync(scheduled, isTrue);
    expectSync(idle(), isTrue);
    expectSync(await allowed?.call(), isTrue);
    system.add(source.id);
    if (hold) {
      await cancel.whenCancel;
      cancelled = true;
      throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
    }
    await db.subscriptionsDao.patch(
      source.id,
      SubscriptionsCompanion(lastUpdatedAt: Value(now())),
    );
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bridge =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = SubscriptionJobs.channel;
  late AppDatabase db;
  late FakeVpnEngine engine;
  late _Requests repo;
  late int source;
  final schedules = <Map<Object?, Object?>>[];
  final reminders = <Map<Object?, Object?>>[];
  final unmetered = <Object?>[];
  final warnings = <int>[];
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.settingsDao.put(SubscriptionSchedule.background, 'on');
    await db.settingsDao.put(SubscriptionSchedule.unmetered, 'on');
    await db.settingsDao.put('subs.interval', '30m');
    schedules.clear();
    reminders.clear();
    warnings.clear();
    unmetered.clear();
    bridge.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'expiry':
          reminders.add(call.arguments as Map<Object?, Object?>);
          return true;
        case 'schedule':
          schedules.add(call.arguments as Map<Object?, Object?>);
          return true;
        case 'allowed':
          unmetered.add(call.arguments);
          return true;
        default:
          fail('Unexpected worker action');
      }
    });
    addTearDown(() => bridge.setMockMethodCallHandler(channel, null));
  });

  Completer<Object?> send(String method) {
    final result = Completer<Object?>();
    unawaited(
      bridge.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall(method)),
        (data) => result.complete(channel.codec.decodeEnvelope(data!)),
      ),
    );
    return result;
  }

  for (final action in ['stop', 'resume', 'vpn', 'routeChanged']) {
    testWidgets('a warm routing job is independent and cancels on $action', (
      t,
    ) async {
      final clock = t.binding.clock.now;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await db.settingsDao.put(SubscriptionSchedule.background, 'off');
      await db.settingsDao.put('subs.interval', 'off');
      final feeds = RoutingFeeds(db, InMemorySecureStore());
      const body = '{"Name":"Office","ProxySites":["full:sample.test"]}';
      final source = RoutingSource.parse(
        'https://rules.example.org/fixture.json',
      )!;
      final plan = await RoutingPlan.preview(
        db,
        RoutingImport.parse(body),
        defaultName: 'Import',
        beforeName: 'Before',
        label: (_, i) => '$i',
      );
      await feeds.save(
        plan,
        source,
        hours: 12,
        expected: null,
        replace: false,
        apply: false,
        invalidateProfile: () async {},
        now: clock().subtract(const Duration(days: 1)),
      );
      Future<RoutingBinding> current() async =>
          (await RoutingBindings.all(db)).values.single;
      await feeds.background(
        await current(),
        approved: source,
        schedule: (_) async => true,
      );
      final before = await current();
      final pending = Completer<Uint8List>();
      final loads = <Map<Object?, Object?>>[];
      final cancels = <Object?>[];
      bridge.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'expiry':
          case 'schedule':
          case 'allowedRouting':
            return true;
          case 'loadRouting':
            loads.add(call.arguments as Map<Object?, Object?>);
            return await pending.future;
          case 'cancelRouting':
            cancels.add(call.arguments);
            return null;
          default:
            fail('Unexpected worker action');
        }
      });
      repo = _Requests(db, clock);
      engine = FakeVpnEngine();
      final planner = SubscriptionPlanner(
        db,
        repo,
        engine,
        android: true,
        clock: clock,
        startupPing: () => fail('Unexpected launch probe'),
        warning: () => warnings.add(1),
        routing: () => RoutingWorker(feeds, clock: clock),
      )..start();
      try {
        await t.pump();
        final foreground = send('runRouting');
        await t.pump(Duration.zero);
        expect(foreground.isCompleted, isTrue);
        expect(await foreground.future, isNull);
        expect(loads, isEmpty);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        final job = send('runRouting');
        await t.pump(Duration.zero);
        expect(loads.single, {
          'id': isA<int>(),
          'url': source.uri.toString(),
          'host': source.uri.host,
          'background': true,
          'packages': false,
        });
        final duplicate = send('runRouting');
        await t.pump(Duration.zero);
        expect(duplicate.isCompleted, isTrue);
        expect(await duplicate.future, isNull);
        expect(job.isCompleted, isFalse);
        switch (action) {
          case 'stop':
            send('stop');
          case 'resume':
            t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          case 'vpn':
            engine.connect(1);
          case 'routeChanged':
            pending.completeError(PlatformException(code: 'routeChanged'));
        }
        for (var turn = 0; turn < 5 && !job.isCompleted; turn++) {
          await t.pump(const Duration(milliseconds: 1));
        }
        expect(job.isCompleted, isTrue);
        expect(await job.future, isNull);
        expect(cancels, [loads.single['id']]);
        if (!pending.isCompleted) {
          pending.complete(Uint8List.fromList(body.codeUnits));
          await t.pump(Duration.zero);
        }
        expect(await current(), before);
        expect(repo.system, isEmpty);
        expect(repo.foreground, isEmpty);
        expect(warnings, isEmpty);
      } finally {
        planner.dispose();
        if (!pending.isCompleted) pending.complete(Uint8List(0));
        engine.dispose();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pump(Duration.zero);
      }
    });
  }

  testWidgets(
    'expiry reminders are independent of network refresh and contain only dates',
    (t) async {
      final clock = t.binding.clock.now;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await db.settingsDao.put(SubscriptionSchedule.background, 'off');
      await db.settingsDao.put('subs.interval', 'off');
      await db.settingsDao.put('subs.notify', 'on');
      await db.settingsDao.put('ui.language', 'russian');
      Future<int> add(String name, DateTime? end, {bool never = false}) =>
          db.subscriptionsDao.insert(
            SubscriptionsCompanion.insert(
              name: name,
              urlSecretKey: 'private-$name',
              lastUpdatedAt: Value(clock()),
              expiresAt: Value(end),
              neverExpires: Value(never),
            ),
          );
      final first = clock().add(const Duration(days: 1));
      final later = clock().add(const Duration(days: 20));
      final renewed = clock().add(const Duration(days: 45));
      final old = await add('first', first);
      final same = await add('same', first);
      final another = await add('another', later);
      await add('unknown', null);
      await add('past', clock().subtract(const Duration(minutes: 1)));
      await add('never', later.add(const Duration(hours: 1)), never: true);
      repo = _Requests(db, clock);
      engine = FakeVpnEngine();
      final planner = SubscriptionPlanner(
        db,
        repo,
        engine,
        android: true,
        clock: clock,
        startupPing: () => fail('Unexpected startup ping'),
        warning: () => warnings.add(1),
      )..start();
      try {
        await t.pump();
        expect(reminders.last['dates'], isEmpty);
        await db.settingsDao.put(SubscriptionSchedule.expiryReminder, 'on');
        await t.pump();
        expect(reminders.last, {
          'dates': [first.millisecondsSinceEpoch, later.millisecondsSinceEpoch],
          'language': 'ru',
        });
        await db.subscriptionsDao.remove(same);
        await db.subscriptionsDao.patch(
          old,
          SubscriptionsCompanion(expiresAt: Value(renewed)),
        );
        await db.settingsDao.put('ui.language', 'english');
        await t.pump();
        expect(reminders.last, {
          'dates': [
            later.millisecondsSinceEpoch,
            renewed.millisecondsSinceEpoch,
          ],
          'language': 'en',
        });
        await db.subscriptionsDao.remove(another);
        await t.pump();
        expect(reminders.last['dates'], [renewed.millisecondsSinceEpoch]);
        await db.settingsDao.put(SubscriptionSchedule.expiryReminder, 'off');
        await t.pump();
        expect(reminders.last['dates'], isEmpty);
        expect(reminders.toString(), isNot(contains('private-')));
        expect(repo.foreground, isEmpty);
        expect(repo.system, isEmpty);
        expect(schedules.every((plan) => plan['due'] == 0), isTrue);
        expect(warnings, isEmpty);
      } finally {
        planner.dispose();
        engine.dispose();
        await t.pump(Duration.zero);
      }
    },
  );

  testWidgets(
    'External navigation skips launch actions but preserves scheduled work',
    (t) async {
      final clock = t.binding.clock.now;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await db.settingsDao.put('subs.pingStart', 'on');
      await db.settingsDao.put('subs.startup', 'on');
      await db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(
          name: 'Future refresh',
          urlSecretKey: 'synthetic',
          lastUpdatedAt: Value(clock()),
        ),
      );
      repo = _Requests(db, clock);
      engine = FakeVpnEngine();
      final planner = SubscriptionPlanner(
        db,
        repo,
        engine,
        android: true,
        clock: clock,
        startupPing: () => fail('Unexpected startup ping'),
        warning: () => warnings.add(1),
      )..start(launchActions: false);
      try {
        await t.pump();
        expect(repo.foreground, isEmpty);
        expect(
          schedules.single['due'],
          clock().add(const Duration(minutes: 30)).millisecondsSinceEpoch,
        );
        await t.pump(const Duration(minutes: 31));
        expect(repo.foreground, [const Duration(minutes: 30)]);
        expect(warnings, isEmpty);
      } finally {
        planner.dispose();
        engine.dispose();
        await t.pump(Duration.zero);
      }
    },
  );

  void scenario(String label, Future<void> Function(WidgetTester t) run) {
    testWidgets(label, (t) async {
      final clock = t.binding.clock.now;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      source = await db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(
          name: 'Schedule fixture',
          urlSecretKey: 'synthetic',
          lastUpdatedAt: Value(clock()),
        ),
      );
      repo = _Requests(db, clock);
      engine = FakeVpnEngine();
      final planner = SubscriptionPlanner(
        db,
        repo,
        engine,
        android: true,
        clock: clock,
        startupPing: () => fail('Unexpected latency probe'),
        warning: () => warnings.add(1),
      )..start();
      try {
        await t.pump();
        expect(repo.foreground, [const Duration(minutes: 30)]);
        expect(schedules.single, {
          'due': clock()
              .add(const Duration(minutes: 30))
              .millisecondsSinceEpoch,
          'unmetered': true,
        });
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await t.pump(const Duration(minutes: 31));
        expect(repo.foreground, hasLength(1));
        expect(repo.system, isEmpty);
        await run(t);
        expect(warnings, isEmpty);
      } finally {
        planner.dispose();
        engine.dispose();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pump(Duration.zero);
      }
    });
  }

  scenario(
    'warm Android job waits for system permission and shares the database',
    (t) async {
      final request = send('run');
      await t.pump();
      expect(request.isCompleted, isTrue);
      expect(await request.future, {
        'due': t.binding.clock
            .now()
            .add(const Duration(minutes: 30))
            .millisecondsSinceEpoch,
        'unmetered': true,
      });
      expect(repo.system, [source]);
      expect(unmetered, isNotEmpty);
      expect(unmetered.every((flag) => flag == true), isTrue);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      expect(repo.foreground, hasLength(1));
      expect(
        (await db.subscriptionsDao.byId(source))?.lastUpdatedAt,
        t.binding.clock.now(),
      );
      await db.settingsDao.put(SubscriptionSchedule.background, 'off');
      await t.pump();
      expect(schedules.last['due'], 0);
    },
  );

  for (final action in ['stop', 'settings', 'session']) {
    scenario('warm Android job rejects overlap and cancels on $action', (
      t,
    ) async {
      repo.hold = true;
      final request = send('run');
      await t.pump();
      expect(repo.system, [source]);
      expect(request.isCompleted, isFalse);
      await db.settingsDao.put(SubscriptionSchedule.expiryReminder, 'on');
      await t.pump();
      expect(repo.cancelled, isFalse);
      expect(request.isCompleted, isFalse);
      final repeated = send('run');
      await t.pump();
      expect(repeated.isCompleted, isTrue);
      expect(await repeated.future, isNull);
      switch (action) {
        case 'stop':
          send('stop');
        case 'settings':
          await db.settingsDao.put(SubscriptionSchedule.background, 'off');
        case 'session':
          engine.connect(1);
      }
      await t.pump();
      expect(request.isCompleted, isTrue);
      expect(await request.future, isNull);
      expect(repo.cancelled, isTrue);
      expect(repo.system, [source]);
      expect(repo.foreground, hasLength(1));
      expect(
        (await db.subscriptionsDao.byId(source))!.lastUpdatedAt,
        t.binding.clock.now().subtract(const Duration(minutes: 31)),
      );
      if (action == 'settings') expect(schedules.last['due'], 0);
    });
  }
}
