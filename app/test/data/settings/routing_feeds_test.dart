import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/app/routing_refresh.dart';
import 'package:pvpnass/app/routing_worker.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/android_dns.dart';
import 'package:pvpnass/data/settings/routing_bindings.dart';
import 'package:pvpnass/data/settings/routing_feeds.dart';
import 'package:pvpnass/data/settings/routing_import.dart';
import 'package:pvpnass/data/settings/routing_source.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/data/vpn/fake_vpn_engine.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

const initial = '{"Name":"Office","ProxySites":["full:video.test"]}';
const changed =
    '{"Name":"Office","GlobalProxy":false,"DirectSites":["full:video.test"]}';
const secretUrl = 'https://routes.example.org/private/demo.json';

class _Request extends RoutingRequest {
  _Request(this.reply);
  final Future<String> Function() reply;
  int calls = 0;
  @override
  Future<RoutingImport> load(RoutingSource source) async {
    calls++;
    expect(source.uri.toString(), secretUrl);
    return await source.decode(await reply());
  }
}

void main() {
  late AppDatabase db;
  late InMemorySecureStore store;
  late RoutingFeeds feeds;
  late RoutingBinding original;
  final source = RoutingSource.parse(secretUrl)!;
  final start = DateTime.utc(2026, 12);
  final tomorrow = start.add(const Duration(hours: 24));
  Future<RoutingPlan> preview(String text) => RoutingPlan.preview(
    db,
    RoutingImport.parse(text),
    defaultName: 'Import',
    beforeName: 'Previous',
    label: (action, i) => '$i ${action.name}',
  );

  Future<void> save(
    RoutingPlan plan, {
    RoutingBinding? expected,
    bool replace = false,
    int hours = 24,
    bool fail = false,
  }) => feeds.save(
    plan,
    source,
    hours: hours,
    expected: expected,
    replace: replace,
    apply: true,
    invalidateProfile: () async {
      if (fail) throw RoutingImportIssue.storage;
    },
    now: start,
  );
  Future<RoutingBinding> current() async =>
      (await RoutingBindings.all(db)).values.single;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    store = InMemorySecureStore();
    feeds = RoutingFeeds(db, store);
    await save(await preview(initial));
    original = await current();
  });

  Future<void> background({bool enabled = true, bool ok = true}) async =>
      await feeds.background(
        await current(),
        approved: enabled ? source : null,
        schedule: (due) async {
          expect(due, enabled ? tomorrow.millisecondsSinceEpoch : 0);
          return ok;
        },
      );

  RoutingWorker worker(
    RoutingRequest request, {
    bool Function()? allowed,
    DateTime? now,
  }) => RoutingWorker(
    feeds,
    request: () => request,
    clock: () => now ?? tomorrow,
    permit: () async => allowed?.call() ?? true,
  );

  test(
    'legacy schedule never opts into background or sends a URL to Android',
    () async {
      final request = _Request(() async => initial);
      final old = await db.settingsDao.get(RoutingBindings.key);
      expect(RoutingBindings.decode(old)['Office']!.background, isFalse);
      expect(await worker(request).run(), {'due': 0, 'unmetered': true});
      expect(request.calls, 0);
      await expectLater(
        background(ok: false),
        throwsA(RoutingImportIssue.storage),
      );
      expect(await db.settingsDao.get(RoutingBindings.key), old);
      await background();
      expect((await current()).background, isTrue);
      expect(await worker(request, now: start).run(), {
        'due': tomorrow.millisecondsSinceEpoch,
        'unmetered': true,
      });
      expect(request.calls, 0);
      expect(
        (await db.settingsDao.all()).toString(),
        isNot(contains('routes.example.org')),
      );
      await background(enabled: false, ok: false);
      expect(await db.settingsDao.get(RoutingBindings.key), old);
      expect(await worker(request).run(), {'due': 0, 'unmetered': true});
      expect(request.calls, 0);
    },
  );

  test(
    'background review stores a status only and rechecks idle permission',
    () async {
      await background();
      final old = await SelectorProfiles.revision(db);
      var idle = false;
      final request = _Request(() async => changed);
      expect(await worker(request, allowed: () => idle).run(), isNull);
      expect(request.calls, 0);
      idle = true;
      final interrupted = _Request(() async {
        idle = false;
        return changed;
      });
      expect(await worker(interrupted, allowed: () => idle).run(), isNull);
      expect(interrupted.calls, 1);
      expect((await current()).checked, original.checked);
      final result = await worker(request).run();
      expect(result, {
        'due': tomorrow.add(const Duration(hours: 24)).millisecondsSinceEpoch,
        'unmetered': true,
      });
      expect(request.calls, 1);
      expect((await current()).state, RoutingCheck.changed);
      expect((await current()).background, isTrue);
      expect(await SelectorProfiles.revision(db), old);
      expect(await worker(request).run(), result);
      expect(request.calls, 1);
    },
  );

  test(
    'replacement, unlink or revocation invalidates background work',
    () async {
      await background();
      final active = await current();
      final request = _Request(() async {
        await background(enabled: false);
        return changed;
      });
      await worker(request).run();
      expect(request.calls, 1);
      expect(await current(), original);
      await background();
      await save(await preview(initial), expected: active, replace: true);
      expect((await current()).background, isFalse);
      await expectLater(
        feeds.background(active, approved: source, schedule: (_) async => true),
        throwsA(RoutingImportIssue.outdated),
      );
      await worker(request).run();
      expect(request.calls, 1);
      await background();
      await feeds.remove(await current());
      expect(await worker(request).run(), {'due': 0, 'unmetered': true});
      expect(request.calls, 1);
    },
  );

  test(
    'consent binds the exact URL and rejects a substituted private value',
    () async {
      final other = RoutingSource.parse(
        'https://another.example.org/other.json',
      )!;
      await expectLater(
        feeds.background(
          original,
          approved: other,
          schedule: (_) async => true,
        ),
        throwsA(RoutingImportIssue.outdated),
      );
      await background();
      await store.write(
        RoutingBindings.secret(original.id),
        other.uri.toString(),
      );
      final request = _Request(() async => changed);
      await worker(request).run();
      expect(request.calls, 0);
      expect((await current()).state, RoutingCheck.failed);
    },
  );

  test(
    'job stop actively cancels the in-flight request and declines late data',
    () async {
      await background();
      final pending = Completer<String>();
      final started = Completer<void>();
      final request = _Request(() {
        started.complete();
        return pending.future;
      });
      final job = worker(request);
      final result = job.run();
      await started.future.timeout(const Duration(seconds: 3));
      job.stop();
      expect(request.cancelled, isTrue);
      pending.complete(changed);
      expect(await result, isNull);
      expect((await current()).checked, original.checked);
    },
  );

  test('a DNS-only feed change requires fresh consent despite identical site groups', () async {
    const first =
        '{"Name":"Office","ProxySites":["full:video.test"],"RemoteDns":"1.1.1.1"}';
    const second =
        '{"Name":"Office","ProxySites":["full:video.test"],"RemoteDns":"9.9.9.9"}';
    await feeds.save(
      await preview(first),
      source,
      hours: 24,
      expected: original,
      replace: true,
      apply: true,
      applyAndroidDns: true,
      invalidateProfile: () async {},
      now: start,
    );
    final settings = await db.settingsDao.all();
    expect(AndroidDnsSettings.current(settings)?.remote, '1.1.1.1');
    final feed = await current();
    await feeds.check(
      feed,
      _Request(() async => second),
      now: tomorrow,
      allowed: () => true,
    );
    expect((await current()).state, RoutingCheck.changed);
    expect(
      await db.settingsDao.get(AndroidDnsSettings.imported),
      settings[AndroidDnsSettings.imported],
    );
  });

  test('opt-in source kept private, all four intervals obeyed, protected session blocks checks', () async {
    expect(
      (await db.settingsDao.all()).toString(),
      isNot(contains('routes.example.org')),
    );
    expect(await store.read(RoutingBindings.secret(original.id)), secretUrl);
    for (final hours in [12, 24, 72, 168]) {
      final currentFeed = await current();
      await save(
        await preview(initial),
        expected: currentFeed,
        replace: true,
        hours: hours,
      );
      final active = await current();
      expect(active.id, isNot(currentFeed.id));
      expect(
        await store.contains(RoutingBindings.secret(currentFeed.id)),
        isFalse,
      );
      final due = start.add(Duration(hours: hours));
      expect(
        RoutingFeeds.due(active, due.subtract(const Duration(milliseconds: 1))),
        isFalse,
      );
      expect(RoutingFeeds.due(active, due), isTrue);
      final request = _Request(() async => changed);
      await feeds.check(active, request, now: due, allowed: () => false);
      expect(request.calls, 0);
    }
    await expectLater(
      save(await preview(initial), replace: true, hours: 1),
      throwsA(RoutingImportIssue.invalid),
    );
    expect(await store.keys(), hasLength(1));
  });

  test('changed rules and failures update the status only', () async {
    final baseline = await SelectorProfiles.revision(db);
    final request = _Request(() async => changed);
    await feeds.check(original, request, now: start, allowed: () => true);
    expect(request.calls, 0);
    await feeds.check(original, request, now: tomorrow, allowed: () => true);
    expect((await current()).state, RoutingCheck.changed);
    expect(await SelectorProfiles.revision(db), baseline);
    await feeds.check(original, request, now: tomorrow, allowed: () => true);
    expect(request.calls, 1);
    var next = tomorrow;
    for (final reply in [
      '{}',
      'https://other.invalid/demo.json',
      initial.replaceAll('Office', 'Unrelated'),
      initial,
    ]) {
      next = next.add(const Duration(hours: 24));
      await feeds.check(
        await current(),
        _Request(() async => reply),
        now: next,
        allowed: () => true,
      );
      expect(
        (await current()).state,
        reply == initial ? RoutingCheck.current : RoutingCheck.failed,
      );
      expect(await SelectorProfiles.revision(db), baseline);
    }
  });

  test(
    'unlink during a download keeps rules and discards a late answer',
    () async {
      final before = await SelectorProfiles.revision(db);
      final check = _Request(() async {
        await feeds.remove(original);
        return changed;
      });
      await feeds.check(original, check, now: tomorrow, allowed: () => true);
      expect(check.calls, 1);
      expect(await RoutingBindings.all(db), isEmpty);
      expect(await store.keys(), isEmpty);
      expect(await SelectorProfiles.revision(db), before);
      await expectLater(
        feeds.source(original),
        throwsA(RoutingImportIssue.outdated),
      );
      await expectLater(
        save(await preview(changed), expected: original, replace: true),
        throwsA(RoutingImportIssue.outdated),
      );
      expect(await store.keys(), isEmpty);
      expect(await SelectorProfiles.revision(db), before);
    },
  );

  test(
    'failed activation rolls back profile, existing binding and secret',
    () async {
      final baseline = await SelectorProfiles.revision(db);
      final plan = await preview(changed);
      await expectLater(
        save(plan, expected: original, replace: true, fail: true),
        throwsA(RoutingImportIssue.storage),
      );
      expect(await SelectorProfiles.revision(db), baseline);
      expect(await current(), original);
      expect(await store.keys(), {RoutingBindings.secret(original.id)});
      expect(await RoutingBindings.obsolete(db), isEmpty);
      await save(plan, expected: original, replace: true);
      expect((await SelectorProfiles.revision(db)).active.direct, isTrue);
      expect((await current()).id, isNot(original.id));
      expect(await store.keys(), hasLength(1));
    },
  );

  test(
    'manual profile edit or removal invalidates future checks atomically',
    () async {
      final before = await SelectorProfiles.revision(db);
      final old = SelectorProfiles.read(before.saved)['Office'];
      await SelectorProfiles.put(db, 'Office', null, previous: old);
      expect(await RoutingBindings.all(db), isEmpty);
      expect(await RoutingBindings.obsolete(db), {original.id});
      final request = _Request(() async => changed);
      await feeds.check(original, request, now: tomorrow, allowed: () => true);
      expect(request.calls, 0);
      await feeds.collect();
      expect(await store.keys(), isEmpty);
      expect(await db.settingsDao.get(SiteSelector.key), before.groups);
    },
  );

  test('corrupt private records and malformed public indices never trigger a request', () async {
    await store.write(
      RoutingBindings.secret(original.id),
      'https://127.0.0.1/test.json',
    );
    final request = _Request(() async => changed);
    await feeds.check(original, request, now: tomorrow, allowed: () => true);
    expect(request.calls, 0);
    expect((await current()).state, RoutingCheck.failed);
    for (final raw in ['{}', '[["x","bad",12,0,"current"]]', '[null]']) {
      expect(() => RoutingBindings.decode(raw), throwsFormatException);
    }
  });

  test('foreground planner serializes checks and cancels in background or on VPN transition', () async {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    final engine = FakeVpnEngine();
    final pending = Completer<String>();
    final started = Completer<void>();
    final first = _Request(() {
      started.complete();
      return pending.future;
    });
    final second = _Request(() async => changed);
    var issued = 0;
    final planner = RoutingPlanner(
      feeds,
      engine,
      () => issued++ == 0 ? first : second,
      () => tomorrow,
    );
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    planner.start();
    try {
      await Future<void>.delayed(Duration.zero);
      expect(issued, 0);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await started.future.timeout(const Duration(seconds: 3));
      expect(first.calls, 1);
      expect(
        routingMayConnect(
          const VpnSession(VpnPhase.disconnected, alwaysOn: true),
        ),
        isFalse,
      );
      engine.connect(42);
      await Future<void>.delayed(Duration.zero);
      expect(first.cancelled, isTrue);
      pending.complete(initial);
      await Future<void>.delayed(Duration.zero);
      expect(await current(), original);
      final next = db.settingsDao
          .watch(RoutingBindings.key)
          .firstWhere(
            (raw) =>
                RoutingBindings.decode(raw)['Office']?.state ==
                RoutingCheck.changed,
          );
      engine.disconnect();
      await next.timeout(const Duration(seconds: 3));
      expect(second.calls, 1);
      expect((await current()).state, RoutingCheck.changed);
      binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);
      expect(issued, 2);
    } finally {
      planner.dispose();
      if (!pending.isCompleted) pending.complete(initial);
      engine.dispose();
      await Future<void>.delayed(Duration.zero);
    }
  });
}
