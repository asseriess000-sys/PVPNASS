import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/subscription/update_schedule.dart';
import 'package:pvpnass/domain/config/site_selector.dart';

/// Все запросы завершаются в памяти, до транспорта и DNS дело не доходит.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);
  final Future<ResponseBody> Function(RequestOptions) reply;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => reply(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  test('only explicit values override the global setting, including off', () {
    final values = <String, String>{
      for (final k in ProviderOptions.switches) k: 'off',
      'subs.interval': '30m',
      'subs.timeout': '7',
      'vpn.startChoice': 'random',
      'vpn.routingProfile': 'Test profile',
      'ping.method': 'HEAD',
      'ping.service': 'https://example.invalid/path',
      'ping.display': 'bars',
      'dns.remote': 'https://dns.invalid/dns-query\n192.0.2.1',
    };
    expect(values.keys, unorderedEquals(ProviderOptions.fields));
    final encoded = ProviderOptions.encode(values);
    expect(ProviderOptions.decode(encoded), values);
    final settings = {
      'ui.theme': 'light',
      'subs.notify': 'on',
      'subs.timeout': '17',
      'vpn.useProfileRules': 'on',
      ProviderOptions.key(1): encoded,
      ProviderOptions.key(2): '{"subs.startup":"on","dns.remote":""}',
      'dns.remote': '192.0.2.2',
    };
    final one = ProviderOptions.effective(settings, 1);
    expect(one, {...settings, ...values});
    expect(ProviderOptions.timeout(settings, 1), const Duration(seconds: 7));
    expect(ProviderOptions.effective(settings, null), settings);
    expect(ProviderOptions.effective(settings, 3), settings);
    expect(ProviderOptions.effective(settings, 2)['dns.remote'], '192.0.2.2');
    settings['subs.notify'] = 'off';
    settings['subs.timeout'] = '41';
    expect(ProviderOptions.effective(settings, 2)['subs.notify'], 'off');
    expect(ProviderOptions.timeout(settings, 2), const Duration(seconds: 41));
    expect(ProviderOptions.decode(settings[ProviderOptions.key(2)]), {
      'subs.startup': 'on',
    });
    expect(ProviderOptions.portable(values), {
      'subs.interval': '30m',
      'subs.timeout': '7',
      'subs.notify': 'off',
      'ui.compactPower': 'off',
      'ui.keepExpanded': 'off',
      'ui.hiddenHome': 'off',
      'ping.method': 'HEAD',
      'ping.display': 'bars',
      'ping.showTime': 'off',
      'vpn.customRouting': 'off',
      'vpn.routingProfile': 'Test profile',
    });
    expect(ProviderOptions.portable({'ping.service': 'google'}), {
      'ping.service': 'google',
    });
  });

  test('keys, JSON, ranges and URL validation fail closed', () {
    expect(ProviderOptions.idFor(ProviderOptions.key(712)), 712);
    for (final key in [
      'subs.provider.0',
      'subs.provider.07',
      'subs.provider.+3',
      'subs.provider.4.extra',
      'subs.provider.1x',
      'xsubs.provider.3',
    ]) {
      expect(ProviderOptions.idFor(key), isNull, reason: key);
    }
    for (final raw in [
      'x',
      '[]',
      '{"subs.startup":"on","subs.startup":"off"}',
      '{"subs.startup":"on","bad":"value"}',
      '{"subs.startup":null}',
      '{"subs.startup":true}',
      '{"subs.startup":[]}',
      ' ' * 17000,
    ]) {
      expect(() => ProviderOptions.decodeChecked(raw), throwsFormatException);
      expect(ProviderOptions.decode(raw), isEmpty);
    }
    for (final entry in {
      'subs.startup': ['true', '', 'On'],
      'subs.interval': ['0', '00', '-1', '1.5', '731', '30m '],
      'subs.timeout': ['4', '61', '05', '10s'],
      'ping.method': ['POST', 'get'],
      'ping.display': ['all', 'speed'],
      'ping.showTime': ['1', 'true', 'On'],
      'ping.service': [
        'http://example.invalid',
        'https://user@example.invalid/path',
        'https://example.invalid/?token=x',
        'https://lan.local',
      ],
      'vpn.startChoice': ['first', 'default'],
      'vpn.defaultDirect': ['off'],
      'subs.okHttp': ['off'],
      'dns.remote': [
        '192.0.2.1\n\n192.0.2.2',
        'http://dns.invalid',
        'https://@dns.invalid',
        'https://user@dns.invalid/a',
        'https://dns.invalid/?x=1',
        'https://dns.invalid:65536',
        'tls://a.b:0',
        'https://a.b:/dns-query',
        'https://a.b/../c',
        'udp://192.0.2.1/path',
        'https://bad_label.invalid/dns-query',
        r'https://a.b\test',
        '999.2.3.4',
        List.filled(17, '192.0.2.1').join('\n'),
      ],
    }.entries) {
      for (final v in entry.value) {
        expect(
          ProviderOptions.valid(entry.key, v),
          isFalse,
          reason: '${entry.key} $v',
        );
        expect(
          () => ProviderOptions.encode({entry.key: v}),
          throwsFormatException,
        );
      }
    }
    for (final dns in [
      '2001:db8::1',
      '192.0.2.1',
      'https://dns.invalid/dns-query',
      'tls://[2001:db8::1]:853',
      'udp://192.0.2.1:53',
      'tcp://dns.invalid:53',
      '192.0.2.1\nhttps://dns.invalid/a',
    ]) {
      expect(ProviderOptions.validDns(dns), isTrue, reason: dns);
    }
    for (final value in ['auto', 'off', '1', '30m', '30', '730']) {
      expect(ProviderOptions.valid('subs.interval', value), isTrue);
    }
    expect(ProviderOptions.interval('30m'), const Duration(minutes: 30));
    expect(ProviderOptions.interval('730'), const Duration(hours: 730));
    expect(ProviderOptions.interval('731'), isNull);
    expect(ProviderOptions.interval('off'), isNull);
    expect(ProviderOptions.timeout({'subs.timeout': ''}, null), isNull);
  });

  test('a local schedule can opt in while the global interval is off', () {
    final options = {'subs.interval': 'off', 'subs.startup': 'on'};
    expect(ProviderOptions.automatic(options), isFalse);
    expect(ProviderOptions.onLaunch(options), isFalse);
    options[ProviderOptions.key(3)] = '{"subs.startup":"on"}';
    expect(ProviderOptions.automatic(options), isFalse);
    expect(ProviderOptions.onLaunch(options), isFalse);
    options[ProviderOptions.key(7)] =
        '{"subs.interval":"auto","subs.startup":"off"}';
    expect(ProviderOptions.automatic(options), isTrue);
    expect(ProviderOptions.onLaunch(options), isFalse);
    options[ProviderOptions.key(7)] = '{"subs.interval":"30m"}';
    expect(ProviderOptions.onLaunch(options), isTrue);
  });

  group('database and offline provider transport', () {
    late AppDatabase db;
    late SubscriptionRepository repo;
    late DateTime now;
    late int status;
    late String body;
    final calls = <RequestOptions>[];
    final events = <int>[];
    Future<void> Function()? onReply;

    setUp(() async {
      now = DateTime(2026, 12, 21, 10);
      db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      status = 200;
      body = 'socks://fixture.invalid:1080#Demo';
      onReply = null;
      calls.clear();
      events.clear();
      await db.settingsDao.put('subs.hwid', 'off');
      repo = SubscriptionRepository(
        db: db,
        secrets: InMemorySecureStore(),
        clock: () => now,
        onRefreshed: events.add,
        client: SubscriptionClient(
          appVersion: '1.0.8',
          identity: () async => fail('No HWID expected'),
          options: const SubscriptionClientOptions(retryDelays: []),
          directAdapter: (settings) => _Adapter((request) async {
            calls.add(request);
            expect(request.connectTimeout, settings.connectTimeout);
            expect(request.receiveTimeout, settings.receiveTimeout);
            await onReply?.call();
            return ResponseBody.fromString(
              body,
              status,
              headers: {
                'content-type': ['text/plain'],
                'profile-update-interval': ['2'],
              },
            );
          }),
        ),
      );
    });

    Future<int> add(String host) async =>
        (await repo.add('https://$host.invalid/json')).subscriptionId;
    Future<void> override(int id, Map<String, String> values) =>
        db.settingsDao.put(ProviderOptions.key(id), jsonEncode(values));
    Future<SubscriptionRow> row(int id) async =>
        (await db.subscriptionsDao.byId(id))!;
    Future<ServerNodeRow> node(int id) async =>
        (await db.serverNodesDao.bySubscription(id)).single;

    for (final replaced in [false, true]) {
      test(
        'remote subscription refresh invalidates dependent selectors only after a target change, new id=$replaced',
        () async {
          final primary = await add('first');
          final second = await add('second');
          final target = (await node(second)).id;
          await SelectorProfiles.put(db, 'Fixture', [
            SiteSelector.parse('Extra', target, 'selector.example.invalid'),
          ], previous: null);
          await override(primary, {
            ProviderOptions.profile: 'Fixture',
            'vpn.customRouting': 'on',
          });
          final unchanged = await repo.refresh(second);
          expect(unchanged.sync.changedIds, isEmpty);
          expect(unchanged.sync.removedIds, isEmpty);
          expect(await ProviderRoutes.bound(db), {primary: 'Fixture'});
          body = replaced
              ? 'socks://replacement.invalid:1080#Demo'
              : 'socks://fixture.invalid:1080#NewName';
          final changed = await repo.refresh(second);
          expect(changed.sync.removedIds, replaced ? [target] : <int>[]);
          expect(changed.sync.changedIds, replaced ? <int>[] : [target]);
          expect(await ProviderRoutes.bound(db), isEmpty);
          expect(
            ProviderOptions.decode(
              await db.settingsDao.get(ProviderOptions.key(primary)),
            ),
            {'vpn.customRouting': 'off'},
          );
          expect(
            await db.settingsDao.get(ProviderOptions.detachedKey(primary)),
            'on',
          );
        },
      );
    }

    test('global and individual budgets affect add, inspect and refresh independently', () async {
      final one = await add('first');
      expect(calls.single.connectTimeout, const Duration(seconds: 10));
      expect(calls.single.receiveTimeout, const Duration(seconds: 20));
      await db.settingsDao.put('subs.timeout', '37');
      final two = await add('second');
      expect(calls.last.receiveTimeout, const Duration(seconds: 37));
      await override(one, {'subs.timeout': '6', 'subs.interval': 'off'});
      await repo.inspect(one);
      expect(calls.last.connectTimeout, const Duration(seconds: 6));
      expect(calls.last.receiveTimeout, const Duration(seconds: 6));
      calls.clear();
      await Future.wait([repo.refresh(one), repo.refresh(two)]);
      expect(
        {for (final r in calls) r.uri.host: r.connectTimeout?.inSeconds},
        {'first.invalid': 6, 'second.invalid': 37},
      );
      expect(events, unorderedEquals([one, two]));
      await repo.remove(one);
      expect(await db.settingsDao.get(ProviderOptions.key(one)), isNull);
    });

    test('periodic refresh uses half hour, manual, auto and long intervals per source', () async {
      final one = await add('first');
      final two = await add('second');
      final three = await add('third');
      final four = await add('fourth');
      await db.settingsDao.put('subs.interval', 'off');
      await override(one, {'subs.interval': '30m'});
      await override(two, {'subs.interval': 'auto'});
      await override(three, {'subs.interval': '730'});
      await db.settingsDao.remove('subs.jsonChecked.$four');
      calls.clear();
      Future<List<int>> periodic() => repo.refreshDue(
        userInterval: const Duration(hours: 9),
        canRefresh: () => true,
        recoverProfiles: true,
      );
      now = now.add(const Duration(minutes: 29));
      expect(await periodic(), isEmpty);
      expect(calls, isEmpty);
      now = now.add(const Duration(minutes: 1));
      expect(await periodic(), [one]);
      await override(one, {'subs.interval': 'off'});
      now = now.add(const Duration(minutes: 90));
      expect(await periodic(), [two]);
      await override(two, {'subs.interval': 'off'});
      now = now.add(const Duration(hours: 727));
      expect(await periodic(), isEmpty);
      now = now.add(const Duration(hours: 1));
      expect(await periodic(), [three]);
      expect(calls.map((r) => r.uri.host), [
        'first.invalid',
        'second.invalid',
        'third.invalid',
      ]);
      expect(events, [one, two, three]);
      expect(
        UpdateSchedule.intervalFor(await row(two)),
        const Duration(hours: 2),
      );
      expect(
        UpdateSchedule.intervalFor(
          await row(two),
          userOverride: const Duration(days: 45),
        ),
        const Duration(hours: 730),
      );
      expect(
        UpdateSchedule.intervalFor(await row(two), userOverride: Duration.zero),
        const Duration(minutes: 30),
      );
      await repo.refresh(four);
      expect(calls.last.uri.host, 'fourth.invalid');
    });

    test(
      'forced startup, regular due checks and opt-out are independent',
      () async {
        final one = await add('first');
        final two = await add('second');
        final three = await add('third');
        final four = await add('fourth');
        await db.settingsDao.put('subs.startup', 'on');
        await override(one, {'subs.startup': 'off', 'subs.interval': '30m'});
        await override(two, {'subs.startup': 'off'});
        await override(three, {'subs.interval': 'off', 'subs.startup': 'on'});
        now = now.add(const Duration(minutes: 30));
        calls.clear();
        expect(await repo.refreshOnStart(() => false), isEmpty);
        expect(calls, isEmpty);
        expect(await repo.refreshOnStart(() => true), [one, four]);
        await db.settingsDao.put('subs.startup', 'off');
        await override(two, {'subs.startup': 'on'});
        expect(await repo.refreshOnStart(() => true), [two]);
        expect(events, [one, four, two]);
      },
    );

    test(
      'changing order leaves the selected server and manual grouping intact',
      () async {
        final one = await add('first');
        final two = await add('second');
        final three = await add('third');
        final servers = await node(two);
        await db.settingsDao.put(
          SubscriptionRepository.selectedNodeKey,
          '${servers.id}',
        );
        await override(two, {'ping.display': 'bars'});
        final current = await row(two);
        Future<List<int>> order() async =>
            (await db.subscriptionsDao.all()).map((r) => r.id).toList();
        expect(await repo.move(current, ProviderMove.first), isTrue);
        expect(await order(), [two, one, three]);
        expect(
          ProviderOptions.ordered<int?>(
            [one, one, three, null, two, three, 1000],
            await db.subscriptionsDao.all(),
            (v) => v,
          ).toList(),
          [null, two, one, one, three, three, 1000],
        );
        await repo.move(current, ProviderMove.down);
        expect(await order(), [one, two, three]);
        await repo.move(current, ProviderMove.up);
        expect(await order(), [two, one, three]);
        await repo.move(current, ProviderMove.last);
        final added = await add('fourth');
        expect(await order(), [one, three, two, added]);
        expect(
          await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
          '${servers.id}',
        );
        expect(await node(two), servers);
        expect(
          ProviderOptions.decode(
            await db.settingsDao.get(ProviderOptions.key(two)),
          ),
          {'ping.display': 'bars'},
        );
        await repo.remove(two);
        expect(await repo.move(current, ProviderMove.first), isFalse);
        expect(await order(), [one, three, added]);
      },
    );

    test('a global change invalidates every generation but migration preserves running checks', () async {
      final first = await add('first');
      final second = await add('second');
      final dao = db.serverNodesDao;
      final groups = <int?>[null, first, second, 99];
      List<int> current() => groups.map(dao.generation).toList();
      final initial = current();
      await dao.saveDelay((await node(first)).id, 23, now);
      await dao.clearDelays(invalidate: false);
      expect(current(), initial);
      expect((await node(first)).lastDelayMs, isNull);
      await ProbeSettings.save(db, ProbeSettings.method, 'TCP');
      final updated = current();
      for (final (i, previous) in initial.indexed) {
        expect(updated[i], greaterThan(previous));
      }
      await ProbeSettings.save(db, ProbeSettings.method, 'TCP');
      expect(current(), updated);
      await ProbeSettings.save(db, ProbeSettings.method, 'GET');
      for (final (i, previous) in updated.indexed) {
        expect(current()[i], greaterThan(previous));
      }
    });

    for (final code in [200, 403]) {
      test(
        'schedule change cancels a stale $code without replacing the snapshot',
        () async {
          final id = await add('first');
          final previous = await row(id);
          await override(id, {'subs.interval': '1'});
          now = now.add(const Duration(hours: 1));
          status = code;
          onReply = () => override(id, {'subs.interval': 'off'});
          expect(await repo.refreshDue(canRefresh: () => true), isEmpty);
          expect(await row(id), previous);
          expect(events, isEmpty);
          expect(await repo.refreshDue(), isEmpty);
        },
      );
    }

    test('atomic write invalidates only dependent delays and rolls back on native failure', () async {
      final one = await add('first');
      final two = await add('second');
      final source = await row(one);
      for (final id in [one, two]) {
        await db.serverNodesDao.saveDelay((await node(id)).id, 23, now);
      }
      var invalidations = 0;
      final key = ProviderOptions.key(one);
      final oldOne = db.serverNodesDao.generation(one);
      final oldTwo = db.serverNodesDao.generation(two);
      Future<void> save(
        Map<String, String> values, {
        bool fail = false,
      }) async => await ProviderOptions.save(
        db,
        source,
        previous: await db.settingsDao.get(key),
        overrides: values,
        invalidateProfile: () async {
          if (fail) throw StateError('unavailable');
          invalidations++;
        },
      );
      await save({'ui.compactPower': 'on'});
      await save({'ui.compactPower': 'on'});
      expect(invalidations, 1);
      expect((await node(one)).lastDelayMs, 23);
      await expectLater(
        save({'ping.method': 'TCP'}, fail: true),
        throwsStateError,
      );
      expect(ProviderOptions.decode(await db.settingsDao.get(key)), {
        'ui.compactPower': 'on',
      });
      expect((await node(one)).lastDelayAt, now);
      expect(db.serverNodesDao.generation(one), oldOne);
      await save({'ping.method': 'TCP'});
      final newOne = db.serverNodesDao.generation(one);
      expect(newOne, greaterThan(oldOne));
      expect(db.serverNodesDao.generation(two), oldTwo);
      expect((await node(one)).lastDelayMs, isNull);
      expect((await node(one)).lastDelayAt, isNull);
      expect((await node(two)).lastDelayMs, 23);
      await save({});
      expect(db.serverNodesDao.generation(one), greaterThan(newOne));
      expect(db.serverNodesDao.generation(two), oldTwo);
      expect(await db.settingsDao.get(key), isNull);
      expect(invalidations, 3);
    });

    test('stale dialogs, changed defaults and deleted sources cannot overwrite newer choices', () async {
      final id = await add('first');
      final source = await row(id);
      final before = await ProviderOptions.watch(db, id).first;
      Future<void> stale({Map<String, String>? expected}) =>
          ProviderOptions.save(
            db,
            source,
            previous: null,
            expected: expected,
            overrides: {'vpn.autoConnect': 'on'},
            invalidateProfile: () async => fail('stale change committed'),
          );
      await db.settingsDao.put('vpn.defaultDirect', 'on');
      await expectLater(stale(expected: before), throwsFormatException);
      await override(id, {'subs.timeout': '7'});
      await expectLater(stale(), throwsFormatException);
      await repo.remove(id);
      await expectLater(stale(), throwsFormatException);
      expect(await db.settingsDao.get(ProviderOptions.key(id)), isNull);
    });
  });
}
