import 'dart:async';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/app/subscription_worker.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/subscription/subscription_schedule.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

class _Local implements HttpClientAdapter {
  _Local(this.receive);
  final Future<ResponseBody> Function(RequestOptions) receive;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => receive(options);

  @override
  void close({bool force = false}) {}
}

class _Secrets extends InMemorySecureStore {
  void Function()? afterWrite;

  @override
  Future<void> write(String key, String value) async {
    await super.write(key, value);
    if (key.startsWith(ProviderExtras.prefix)) afterWrite?.call();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const preferences = MethodChannel('pvpnass/preferences');
  final bridge =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late AppDatabase db;
  late SubscriptionRepository repo;
  late _Secrets secrets;
  late DateTime time;
  late bool allowed;
  late bool validCache;
  late bool notModified;
  final events = <int>[];
  final messages = <Object?>[];
  final expiryPlans = <Object?>[];
  final requests = <String>[];
  final invalidated = <List<Object?>>[];
  final failures = <String>{};
  final headers = <String, List<String>>{};
  Future<void> Function()? pending;
  var host = 'server';

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    time = DateTime(2026, 12, 21, 12);
    requests.clear();
    headers.clear();
    failures.clear();
    invalidated.clear();
    messages.clear();
    expiryPlans.clear();
    events.clear();
    pending = null;
    host = 'server';
    allowed = true;
    validCache = true;
    notModified = false;
    bridge
      ..setMockMethodCallHandler(SubscriptionJobs.channel, (call) async {
        switch (call.method) {
          case 'expiry':
            expiryPlans.add(call.arguments);
            return true;
          case 'allowed':
            return allowed;
          case 'invalidate':
            invalidated.add(call.arguments as List<Object?>);
            return validCache;
          case 'schedule':
            expect(
              (call.arguments as Map).keys,
              unorderedEquals(['due', 'unmetered']),
            );
            return true;
          default:
            fail('Unexpected native method');
        }
      })
      ..setMockMethodCallHandler(preferences, (call) async {
        expect(call.method, 'refreshed');
        messages.add(call.arguments);
        return true;
      });
    addTearDown(() {
      bridge
        ..setMockMethodCallHandler(SubscriptionJobs.channel, null)
        ..setMockMethodCallHandler(preferences, null);
    });
    await db.settingsDao.put('subs.hwid', 'off');
    await db.settingsDao.put('subs.notify', 'on');
    await db.settingsDao.put('subs.pingRefresh', 'on');
    await db.settingsDao.put('ui.language', 'english');
    secrets = _Secrets();
    repo = SubscriptionRepository(
      db: db,
      secrets: secrets,
      clock: () => time,
      onRefreshed: events.add,
      client: SubscriptionClient(
        appVersion: '1.0.8',
        identity: () async => fail('HWID was disabled'),
        options: const SubscriptionClientOptions(retryDelays: []),
        directAdapter: (_) => _Local((options) async {
          final name = options.uri.host.split('.').first;
          requests.add(name);
          await pending?.call();
          if (notModified) {
            expect(options.headers['If-None-Match'], '"fixture-etag"');
            return ResponseBody.fromString('', 304, headers: headers);
          }
          return ResponseBody.fromString(
            'socks://$host.invalid:1080#Demo',
            failures.contains(name) ? 503 : 200,
            headers: {
              'content-type': ['text/plain'],
              'profile-update-interval': ['2'],
              ...headers,
            },
          );
        }),
      ),
    );
  });

  Future<int> add(String name) async =>
      (await repo.add('https://$name.invalid/json')).subscriptionId;
  Future<SubscriptionRow> row(int id) async =>
      (await db.subscriptionsDao.byId(id))!;
  SubscriptionWorker worker() =>
      SubscriptionWorker(db, repo, clock: () => time);
  Future<void> enable() =>
      db.settingsDao.put(SubscriptionSchedule.background, 'on');

  test(
    'no Android activity without consent, no schedule for manual-only sources',
    () async {
      final id = await add('local');
      requests.clear();
      events.clear();
      time = time.add(const Duration(days: 1));
      expect((await worker().run())?['due'], 0);
      await enable();
      await db.settingsDao.put('subs.interval', 'off');
      expect((await worker().run())?['due'], 0);
      expect(requests, isEmpty);
      expect(messages, isEmpty);
      expect(events, isEmpty);
      expect((await row(id)).lastError, isNull);
      expect(
        canServiceSubscriptions(const VpnSession(VpnPhase.connected)),
        isFalse,
      );
      expect(
        canServiceSubscriptions(
          const VpnSession(VpnPhase.error, error: VpnError.cleanupFailed),
        ),
        isFalse,
      );
    },
  );

  test(
    'a completed background refresh replaces the old local expiry date',
    () async {
      final old = time.add(const Duration(days: 5));
      final fresh = time.add(const Duration(days: 14));
      String header(DateTime end) =>
          'expire=${end.millisecondsSinceEpoch ~/ 1000}';
      headers['subscription-userinfo'] = [header(old)];
      await add('local');
      await enable();
      await db.settingsDao.put(SubscriptionSchedule.expiryReminder, 'on');
      time = time.add(const Duration(days: 1));
      headers['subscription-userinfo'] = [header(fresh)];
      requests.clear();
      await worker().run();
      expect(requests, ['local']);
      expect(expiryPlans.single, {
        'language': 'en',
        'dates': [fresh.millisecondsSinceEpoch],
      });
      expect(
        canServiceSubscriptions(
          const VpnSession(VpnPhase.error, error: VpnError.otherVpn),
        ),
        isFalse,
      );
    },
  );

  test(
    'narrow schedule query and system payload contain no profiles or links',
    () async {
      final id = await add('primary');
      await enable();
      await db.settingsDao.put(SubscriptionSchedule.unmetered, 'on');
      await db.settingsDao.put('vpn.selectorProfiles', 'private');
      await db.settingsDao.put('ui.studio', 'private');
      await db.settingsDao.put(
        ProviderOptions.key(id),
        '{"subs.interval":"30m"}',
      );
      final settings = await SubscriptionSchedule.read(db);
      expect(settings.values, isNot(contains('private')));
      final sample = await row(id);
      final next = SubscriptionSchedule.next([sample], settings, time);
      expect(next, time.add(const Duration(minutes: 30)));
      expect(SubscriptionJobs.plan(settings, next), {
        'due': next!.millisecondsSinceEpoch,
        'unmetered': true,
      });
      expect(await SubscriptionJobs.schedule(settings, next), isTrue);
      expect(SubscriptionDue(sample, settings).personal, isTrue);
      expect(SubscriptionDue(sample, {}).provider, isTrue);
      expect(
        SubscriptionDue(sample, {'subs.interval': 'off'}).dueAt(time),
        isFalse,
      );
      expect(SubscriptionSchedule.next([], settings, time), isNull);
    },
  );

  test('per-provider schedule, notification only for opted-in updates, no ping event', () async {
    final one = await add('first');
    final two = await add('second');
    await add('manual');
    await enable();
    await db.settingsDao.put('subs.interval', 'off');
    await db.settingsDao.put(
      ProviderOptions.key(one),
      '{"subs.interval":"30m"}',
    );
    await db.settingsDao.put(
      ProviderOptions.key(two),
      '{"subs.interval":"auto","subs.notify":"off"}',
    );
    requests.clear();
    events.clear();
    time = time.add(const Duration(minutes: 29));
    expect(
      (await worker().run())?['due'],
      time.add(const Duration(minutes: 1)).millisecondsSinceEpoch,
    );
    expect(requests, isEmpty);
    time = time.add(const Duration(minutes: 91));
    final result = await worker().run();
    expect(requests, ['first', 'second']);
    expect(
      result?['due'],
      time.add(const Duration(minutes: 30)).millisecondsSinceEpoch,
    );
    expect(events, isEmpty);
    expect(messages, hasLength(1));
    expect(messages.single.toString(), isNot(contains('invalid')));
    expect(messages.single.toString(), contains('1'));
    expect((await row(one)).lastUpdatedAt, time);
    expect((await row(two)).lastUpdatedAt, time);
  });

  test('one anonymous notice per banner change, no repeat for 304 or silent sources', () async {
    headers['etag'] = ['"fixture-etag"'];
    final id = await add('updates');
    await enable();
    final key = ProviderInbox.key(id);
    Future<void> cycle() async {
      messages.clear();
      time = time.add(const Duration(hours: 3));
      final next = await worker().run();
      expect(
        next?['due'],
        time.add(const Duration(hours: 2)).millisecondsSinceEpoch,
      );
    }

    headers['sub-info-text'] = ['Provider maintenance'];
    headers['sub-info-button-text'] = ['Details'];
    headers['sub-info-button-link'] = ['https://news.invalid/maintenance'];
    await cycle();
    expect(messages.single.toString(), contains('New provider message'));
    expect(messages.single.toString(), isNot(contains('maintenance')));
    expect(messages.single.toString(), isNot(contains('invalid')));
    final first = await row(id);
    final state = ProviderInbox.visible(
      await db.settingsDao.get(key),
      nearExpiry: false,
    )!;
    expect(state.unread, isTrue);
    expect(await repo.readNotice(first, state), isTrue);
    final read = await db.settingsDao.get(key);
    expect(ProviderInbox.visible(read, nearExpiry: false)?.unread, isFalse);
    expect(read, isNot(contains('maintenance')));
    expect(first.toJson().toString(), isNot(contains('maintenance')));
    await cycle();
    expect(messages.single.toString(), isNot(contains('New provider message')));
    expect(await db.settingsDao.get(key), read);

    notModified = true;
    headers['sub-info-text'] = ['Ignored message'];
    await cycle();
    expect(messages, isEmpty);
    expect(await db.settingsDao.get(key), read);
    notModified = false;
    headers['sub-info-text'] = ['Updated message'];
    await cycle();
    expect(messages.single.toString(), contains('New provider message'));
    expect(messages.single.toString(), isNot(contains('Updated message')));
    expect(await repo.readNotice(first, state), isFalse);
    expect(
      ProviderInbox.visible(
        await db.settingsDao.get(key),
        nearExpiry: false,
      )?.unread,
      isTrue,
    );
    await db.settingsDao.put(ProviderOptions.key(id), '{"subs.notify":"off"}');
    headers['sub-info-text'] = ['Silent message'];
    await cycle();
    expect(messages, isEmpty);
    expect(repo.takeNewNotice(id), isFalse);
    headers['sub-info-text'] = ['0'];
    await cycle();
    expect(await db.settingsDao.get(key), isNull);
    headers['sub-info-text'] = ['Final message'];
    await cycle();
    expect(await db.settingsDao.get(key), isNotNull);
    await repo.remove(id);
    expect(await db.settingsDao.get(key), isNull);
  });

  test(
    'one source failure schedules retry without blocking another source',
    () async {
      final first = await add('first');
      final second = await add('second');
      final old = (await row(first)).lastUpdatedAt;
      await enable();
      time = time.add(const Duration(hours: 3));
      failures.add('first');
      requests.clear();
      final result = await worker().run();
      expect(
        result?['due'],
        time.add(const Duration(minutes: 30)).millisecondsSinceEpoch,
      );
      expect(requests, unorderedEquals(['first', 'second']));
      expect((await row(first)).lastUpdatedAt, old);
      expect((await row(first)).lastError, 'serverError');
      expect((await row(second)).lastUpdatedAt, time);
      expect(await db.serverNodesDao.bySubscription(first), hasLength(1));
      requests.clear();
      failures.clear();
      time = time.add(const Duration(minutes: 29));
      await worker().run();
      expect(requests, isEmpty);
      time = time.add(const Duration(minutes: 1));
      await worker().run();
      expect(requests, ['first']);
      expect((await row(first)).lastError, isNull);
    },
  );

  for (final reason in [
    'stop',
    'vpn',
    'permission',
    'metered',
    'adapter',
    'source',
    'stale',
    'cache',
  ]) {
    test(
      'cancelled or superseded response keeps local data ($reason)',
      () async {
        final id = await add('first');
        final old = await row(id);
        final nodes = await db.serverNodesDao.bySubscription(id);
        await enable();
        requests.clear();
        time = time.add(const Duration(hours: 3));
        host = 'changed';
        final task = worker();
        pending = () async {
          switch (reason) {
            case 'stop':
              task.stop();
            case 'vpn':
              allowed = false;
            case 'permission':
              await db.settingsDao.put(SubscriptionSchedule.background, 'off');
            case 'metered':
              await db.settingsDao.put(SubscriptionSchedule.unmetered, 'on');
            case 'adapter':
              await db.settingsDao.put('subs.okHttp', 'on');
            case 'source':
              await db.settingsDao.put(
                ProviderOptions.key(id),
                '{"subs.interval":"off"}',
              );
            case 'stale':
              await db.subscriptionsDao.patch(
                id,
                SubscriptionsCompanion(lastUpdatedAt: Value(time)),
              );
            case 'cache':
              validCache = false;
          }
        };
        await task.run();
        expect(requests, ['first']);
        expect(await db.serverNodesDao.bySubscription(id), nodes);
        final after = await row(id);
        expect(
          after.lastUpdatedAt,
          reason == 'stale' ? time : old.lastUpdatedAt,
        );
        expect(after.lastAttemptAt, old.lastAttemptAt);
        expect(after.lastError, isNull);
        expect(messages, isEmpty);
        if (reason == 'cache') expect(invalidated.single, [nodes.single.id]);
      },
    );
  }

  for (final abort in ['stop', 'write']) {
    test(
      'provider data is restored on late cancellation or storage failure ($abort)',
      () async {
        headers['fallback-url'] = ['https://panel.invalid/first'];
        headers['profile-description'] = ['Before'];
        headers['sub-info-text'] = ['Old notice'];
        final id = await add('panel');
        final banner = await db.settingsDao.get(ProviderInbox.key(id));
        final source = await row(id);
        final reserve = FallbackUrl.key(source.urlSecretKey);
        final details = ProviderExtras.key(source.urlSecretKey);
        final initial = await secrets.read(reserve);
        final previous = await secrets.read(details);
        expect(initial, isNotNull);
        expect(previous, isNotNull);
        final oldNodes = await db.serverNodesDao.bySubscription(id);
        headers['fallback-url'] = ['https://panel.invalid/other'];
        headers['profile-description'] = ['Updated'];
        headers['sub-info-text'] = ['Different notice'];
        host = 'changed';
        time = time.add(const Duration(hours: 4));
        await enable();
        final task = worker();
        secrets.afterWrite = () {
          secrets.afterWrite = null;
          if (abort == 'stop') {
            task.stop();
          } else {
            throw StateError('Storage error');
          }
        };
        if (abort == 'stop') {
          expect(await task.run(), isNull);
        } else {
          await expectLater(task.run(), throwsStateError);
        }
        expect(secrets.afterWrite, isNull);
        expect(await row(id), source);
        expect(await db.serverNodesDao.bySubscription(id), oldNodes);
        expect(await secrets.read(reserve), initial);
        expect(await secrets.read(details), previous);
        expect(await db.settingsDao.get(ProviderInbox.key(id)), banner);
        expect(repo.takeNewNotice(id), isFalse);
        expect(messages, isEmpty);
      },
    );
  }

  test(
    'stale failed HTTP response cannot overwrite a newer successful refresh',
    () async {
      final id = await add('primary');
      await enable();
      time = time.add(const Duration(hours: 4));
      failures.add('primary');
      pending = () async {
        await db.subscriptionsDao.patch(
          id,
          SubscriptionsCompanion(
            lastUpdatedAt: Value(time),
            lastAttemptAt: Value(time),
          ),
        );
      };
      await worker().run();
      expect((await row(id)).lastError, isNull);
    },
  );

  test(
    'manual batch is explicit, deduplicated and can stop between requests',
    () async {
      final one = await add('one');
      final two = await add('two');
      await db.settingsDao.put('subs.interval', 'off');
      final first = await row(one);
      final second = await row(two);
      time = time.add(const Duration(minutes: 1));
      requests.clear();
      events.clear();
      final batch = RefreshBatch();
      await batch.run(
        repo,
        [first, first, second],
        scheduled: false,
        idle: () => true,
        progress: batch.stop,
      );
      expect(batch.success, {one});
      expect(requests, ['one']);
      expect(events, [one]);
      expect(batch.stopped, isTrue);
      final stale = RefreshBatch();
      await stale.run(repo, [first], scheduled: false, idle: () => true);
      expect(stale.skipped, {one});
      expect(requests, ['one']);
    },
  );

  test(
    'automatic request cancelled before later idle transition is not applied',
    () async {
      final id = await add('source');
      final old = await row(id);
      requests.clear();
      events.clear();
      time = time.add(const Duration(days: 1));
      final waiting = Completer<void>();
      final signal = Completer<void>();
      pending = () async {
        signal.complete();
        await waiting.future;
      };
      final currently = repo.refreshDue(canRefresh: () => true);
      await signal.future;
      repo.cancelAutomatic();
      waiting.complete();
      expect(await currently, isEmpty);
      expect(await row(id), old);
      expect(events, isEmpty);
    },
  );
}
