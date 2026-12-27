import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';

const _source = 'https://one.invalid/main.txt';
const _second = 'https://two.invalid/main.txt';
const _node = 'socks://fixture.invalid:1080#Node';
const _validator = '"test-etag"';
const _identity = DeviceIdentity(
  hwid: 'test',
  os: 'Android',
  osVersion: '15',
  model: 'test',
);

ResponseBody _answer(
  int code, {
  String body = _node,
  Map<String, String> fields = const {},
}) => ResponseBody.fromString(
  body,
  code,
  headers: {
    for (final e in fields.entries) e.key: [e.value],
  },
);

class _Source implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  FutureOr<ResponseBody> Function(RequestOptions) reply = (_) =>
      _answer(200, fields: const {'etag': _validator});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return await reply(options);
  }

  @override
  void close({bool force = false}) {}
}

Matcher _failure(SubscriptionFailureCode code) =>
    throwsA(isA<SubscriptionFailure>().having((e) => e.code, 'code', code));

void main() {
  late AppDatabase db;
  late InMemorySecureStore secrets;
  late _Source adapter;
  late DateTime now;
  late SubscriptionClient client;
  late SubscriptionRepository repo;
  SubscriptionRepository repository() => SubscriptionRepository(
    db: db,
    secrets: secrets,
    client: client,
    clock: () => now,
  );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    secrets = InMemorySecureStore();
    adapter = _Source();
    now = DateTime.utc(2026, 12, 27);
    client = SubscriptionClient(
      appVersion: 'test',
      identity: () async => _identity,
      options: const SubscriptionClientOptions(retryDelays: []),
      directAdapter: (_) => adapter,
    );
    repo = repository();
  });
  tearDown(() => db.close());

  for (final mode in [
    'manual',
    'automatic',
    'rename',
    'rename existing',
    'scheduled',
    'inspect',
    'cache refused',
    'existing',
    'disabled',
    'active',
    'late',
  ]) {
    test('Android profile priority when JSON becomes available, $mode', () async {
      var available = mode.endsWith('existing');
      final rename = mode.startsWith('rename');
      var west = 'West';
      final blocked = mode == 'active' || mode == 'late';
      final cache = <int>{};
      var checks = 0;
      final android = SubscriptionRepository(
        db: db,
        secrets: secrets,
        clock: () => now,
        canReplaceNodes: (ids) async =>
            !blocked || ++checks == 1 && mode == 'late',
        invalidateNodes: (ids) async {
          if (mode == 'scheduled') {
            fail('foreground invalidation during a job');
          }
          cache.addAll(ids);
          return mode != 'cache refused';
        },
        client: SubscriptionClient(
          appVersion: 'test',
          osName: 'Android',
          identity: () async => _identity,
          options: const SubscriptionClientOptions(retryDelays: []),
          directAdapter: (_) => adapter,
        ),
      );
      adapter.reply = (r) {
        if (!r.uri.path.endsWith('/json')) {
          return _answer(
            200,
            body: rename
                ? 'socks://fixture.invalid:1080#$west\nsocks://second.invalid:1080#East'
                : 'socks://fixture.invalid:1080#West\nsocks://fixture.invalid:1080#East',
          );
        }
        if (!available) return _answer(404, body: '');
        return _answer(
          200,
          body: jsonEncode([
            for (final name in [west, 'East'])
              {
                'remarks': name,
                'outbounds': [
                  {
                    'tag': 'proxy',
                    'protocol': 'socks',
                    'settings': {
                      'servers': [
                        {'address': '$name.invalid', 'port': 1080},
                      ],
                    },
                  },
                ],
                'routing': {
                  'balancers': [
                    {
                      'tag': 'auto',
                      'selector': ['proxy'],
                    },
                  ],
                  'rules': [
                    {'network': 'tcp,udp', 'balancerTag': 'auto'},
                  ],
                },
              },
          ]),
        );
      };
      final id = (await android.add('https://one.invalid/source'))
          .subscriptionId;
      final initial = await db.serverNodesDao.bySubscription(id);
      expect(initial, hasLength(available ? 4 : 2));
      const key = SubscriptionRepository.selectedNodeKey;
      final uri = initial.firstWhere(
        (r) => r.name == 'West' && r.rawSource.startsWith('socks'),
      );
      // Плитка помнит последний запущенный сервер. Он может отличаться
      // от сервера, который выбрали в окне уже после остановки.
      final oldLinks = initial
          .where((r) => r.rawSource.startsWith('socks'))
          .map((r) => r.id)
          .toSet();
      expect(oldLinks, hasLength(2));
      await db.settingsDao.put(key, uri.id.toString());
      if (mode == 'disabled') {
        await db.settingsDao.put('vpn.useProfileRules', 'off');
      }
      available = true;
      if (rename) west = 'West2';
      now = now.add(const Duration(days: 7));
      if (mode == 'automatic') {
        expect(await android.refreshDue(canRefresh: () => true), [id]);
      } else if (mode == 'scheduled') {
        expect(
          await android.refreshManaged(
            (await db.subscriptionsDao.byId(id))!,
            scheduled: true,
            cancel: CancelToken(),
            idle: () => true,
            invalidate: (ids) async {
              cache.addAll(ids);
              return true;
            },
          ),
          isTrue,
        );
        expect(cache, oldLinks);
      } else if (mode == 'inspect') {
        final source = (await db.subscriptionsDao.byId(id))!;
        final inspection = await android.inspect(id);
        await android.fillMissing(
          source,
          SubscriptionRepository.missingProfiles(initial, inspection),
        );
      } else if (blocked || mode == 'cache refused') {
        await expectLater(
          android.refresh(id),
          _failure(
            blocked
                ? SubscriptionFailureCode.activeProfileChanged
                : SubscriptionFailureCode.cancelled,
          ),
        );
        expect(await db.serverNodesDao.bySubscription(id), initial);
        expect(await db.settingsDao.get(key), uri.id.toString());
        return;
      } else {
        await android.refresh(id);
      }
      final updated = await db.serverNodesDao.bySubscription(id);
      expect(updated, hasLength(4));
      final profile = updated.singleWhere(
        (r) => r.name == west && r.rawSource.startsWith('{'),
      );
      expect(updated.singleWhere((r) => r.id == uri.id).name, west);
      final preserve = mode.endsWith('existing') || mode == 'disabled';
      if (mode == 'rename existing') {
        // В самой переименованной паре обновились обе исходные строки.
        expect(
          cache,
          initial.where((r) => r.name == 'West').map((r) => r.id).toSet(),
        );
      } else {
        expect(cache, preserve ? isEmpty : oldLinks);
      }
      expect(
        await db.settingsDao.get(key),
        (preserve ? uri.id : profile.id).toString(),
      );
    });
  }

  test('unprotected public IP in a spare outbound cannot replace the last working subscription', () async {
    final id = (await repo.add(_source)).subscriptionId;
    final previous = await db.serverNodesDao.bySubscription(id);
    adapter.reply = (_) => _answer(
      200,
      body: jsonEncode({
        'outbounds': [
          {
            'protocol': 'socks',
            'tag': 'proxy',
            'settings': {'address': 'fixture.invalid', 'port': 1080},
          },
          {
            'protocol': 'trojan',
            'tag': 'unused',
            'settings': {
              'servers': [
                {'address': '192.0.2.1', 'port': 443, 'password': 'synthetic'},
              ],
            },
          },
          {'protocol': 'blackhole', 'tag': 'deny'},
        ],
        'routing': {
          'rules': [
            {'type': 'field', 'network': 'tcp,udp', 'outboundTag': 'deny'},
          ],
        },
      }),
    );
    await expectLater(
      repo.refresh(id),
      _failure(SubscriptionFailureCode.unknownFormat),
    );
    expect(await db.serverNodesDao.bySubscription(id), previous);
  });

  for (final duplicates in [false, true]) {
    test(
      'concurrent imports honour duplicates=$duplicates and own their secrets',
      () async {
        if (duplicates) await db.settingsDao.put('subs.allowDuplicates', 'on');
        final response = Completer<ResponseBody>();
        final pending = Completer<void>();
        adapter.reply = (_) {
          pending.complete();
          return response.future;
        };
        final opening = repo.add(_source);
        await pending.future;
        adapter.reply = (_) => _answer(200);
        final winner = await repository().add(_source);
        response.complete(_answer(200));
        final other = await opening;
        final records = await db.subscriptionsDao.all();
        expect(records, hasLength(duplicates ? 2 : 1));
        expect(other.subscriptionId == winner.subscriptionId, !duplicates);
        expect(
          await secrets.keys(prefix: SecretKeys.subscriptionPrefix),
          records.map((r) => r.urlSecretKey).toSet(),
        );
      },
    );
  }

  test(
    'a manual preview cannot attach stale rules after same-second refresh',
    () async {
      var offer = false;
      adapter.reply = (r) {
        if (!r.uri.path.endsWith('/json')) {
          return _answer(200, body: 'socks://edge.invalid:1080#Amsterdam');
        }
        if (!offer) return _answer(404, body: '');
        return _answer(
          200,
          body: jsonEncode([
            {
              'remarks': 'Amsterdam',
              'outbounds': [
                {
                  'tag': 'proxy',
                  'protocol': 'socks',
                  'settings': {
                    'servers': [
                      {'address': 'edge.invalid', 'port': 1080},
                    ],
                  },
                },
                {'tag': 'deny', 'protocol': 'blackhole'},
              ],
              'routing': {
                'rules': [
                  {'type': 'field', 'port': '25', 'outboundTag': 'deny'},
                ],
              },
            },
          ]),
        );
      };
      final id = (await repo.add(_source.replaceFirst('.txt', '')))
          .subscriptionId;
      final before = (await db.subscriptionsDao.byId(id))!;
      final rows = await db.serverNodesDao.bySubscription(id);
      offer = true;
      final preview = await repo.inspect(id);
      final missing = SubscriptionRepository.missingProfiles(rows, preview);
      expect(missing.length, 1);
      offer = false;
      await repository().refresh(id);
      expect(await db.settingsDao.get('subs.jsonChecked.$id'), '2');
      expect(await db.subscriptionsDao.byId(id), before);
      await expectLater(
        repo.fillMissing(before, missing),
        _failure(SubscriptionFailureCode.cancelled),
      );
      expect(
        (await db.serverNodesDao.bySubscription(id)).single.providerJson,
        isNull,
      );
      expect(await db.settingsDao.get('subs.jsonChecked.$id'), '2');
    },
  );

  test(
    'an opaque provider response cannot replace a working profile',
    () async {
      final id = (await repo.add(_source)).subscriptionId;
      final old = await db.serverNodesDao.bySubscription(id);
      const tag = 'AAAAAAAAAAAAAAAAAAAAAA==';
      adapter.reply = (_) => _answer(
        200,
        fields: const {'Encrypt-Tag': tag, 'profile-title': 'Untrusted'},
        body: base64.encode([255, 0, 252, 16]),
      );
      await expectLater(
        repo.refresh(id),
        _failure(SubscriptionFailureCode.encryptedContent),
      );
      expect(await db.serverNodesDao.bySubscription(id), old);
      expect((await db.subscriptionsDao.byId(id))!.name, 'one.invalid');
      await expectLater(
        repo.add(_second),
        _failure(SubscriptionFailureCode.encryptedContent),
      );
      expect(await db.subscriptionsDao.all(), hasLength(1));
      for (final body in [_node, base64.encode(utf8.encode(_node))]) {
        adapter.reply = (_) =>
            _answer(200, fields: const {'encrypt-tag': tag}, body: body);
        await repo.refresh(id);
        expect(await db.serverNodesDao.bySubscription(id), old);
      }
      adapter.reply = (_) => _answer(
        200,
        fields: const {'encrypt-tag': '', 'profile-title': 'Unknown'},
        body: '?',
      );
      await expectLater(
        repo.refresh(id),
        _failure(SubscriptionFailureCode.unknownFormat),
      );
      adapter.reply = (_) => _answer(403, fields: const {'encrypt-tag': tag});
      await expectLater(
        repo.refresh(id),
        _failure(SubscriptionFailureCode.forbidden),
      );
    },
  );

  test('drip-fed data cannot extend the total timeout of one GET', () async {
    final stopped = Completer<void>();
    var sent = 0;
    Timer? timer;
    final stream = StreamController<Uint8List>(
      onCancel: () {
        timer?.cancel();
        if (!stopped.isCompleted) stopped.complete();
      },
    );
    addTearDown(() {
      timer?.cancel();
      unawaited(stream.close());
    });
    adapter.reply = (request) {
      timer = Timer.periodic(const Duration(milliseconds: 20), (timer) {
        if (++sent == 80) {
          timer.cancel();
          stream.add(utf8.encode(_node));
          unawaited(stream.close());
        } else {
          stream.add(Uint8List.fromList([32]));
        }
      });
      return ResponseBody(stream.stream, 200);
    };
    final withLimit = client.withTimeout(const Duration(milliseconds: 250));
    await expectLater(
      withLimit.fetch(_source),
      _failure(SubscriptionFailureCode.timeout),
    );
    await stopped.future.timeout(const Duration(seconds: 2));
    expect(sent, lessThan(80));
    expect(adapter.requests, hasLength(1));
  });

  test(
    'ETag applies only to its committed source and 304 preserves local state',
    () async {
      final id = (await repo.add(_source)).subscriptionId;
      final row = (await db.serverNodesDao.bySubscription(id)).single;
      await db.serverNodesDao.setFavorite(row.id, favorite: true);
      await db.serverNodesDao.saveDelay(row.id, 42, now);
      final old = await db.serverNodesDao.bySubscription(id);
      now = now.add(const Duration(hours: 12));
      adapter.reply = (request) {
        expect(request.headers['If-None-Match'], _validator);
        return _answer(
          304,
          body: '',
          fields: const {
            'etag': _validator,
            'profile-title': 'malicious',
            'hide-url': '1',
          },
        );
      };
      final result = await repo.refresh(id);
      expect(result.sync.added, 0);
      expect(result.sync.updated, 0);
      expect(result.sync.removedIds, isEmpty);
      expect(await db.serverNodesDao.bySubscription(id), old);
      final current = (await db.subscriptionsDao.byId(id))!;
      expect(current.lastError, isNull);
      expect(current.name, 'one.invalid');
      expect(current.lastUpdatedAt?.isAtSameMomentAs(now), isTrue);
      expect(await repo.addressHidden(id), isFalse);

      adapter.reply = (_) => _answer(304, body: '');
      await expectLater(
        repo.add(_second),
        _failure(SubscriptionFailureCode.httpError),
      );
      expect(adapter.requests.last.headers['If-None-Match'], isNull);
      expect(await db.subscriptionsDao.all(), hasLength(1));

      adapter.reply = (_) => _answer(200);
      await repo.inspect(id);
      expect(adapter.requests.last.headers['If-None-Match'], isNull);
      await repo.setHwidEnabled(id, enabled: false);
      await repo.refresh(id);
      expect(adapter.requests.last.headers['If-None-Match'], isNull);
      await repo.remove(id);
      expect(await secrets.keys(), isEmpty);
    },
  );

  test(
    'conditional header never follows redirects, even to another path',
    () async {
      final id = (await repo.add(_source)).subscriptionId;
      adapter.reply = (request) => switch (request.path) {
        _source => _answer(302, fields: const {'location': '/next'}),
        'https://one.invalid/next' => _answer(
          302,
          fields: const {'location': _second},
        ),
        _ => _answer(200),
      };
      await repo.refresh(id);
      final hops = adapter.requests.skip(1).toList();
      expect(hops, hasLength(3));
      expect(hops.first.headers['If-None-Match'], _validator);
      expect(hops[1].headers['If-None-Match'], isNull);
      expect(hops[2].headers['If-None-Match'], isNull);
      expect(hops[2].headers['x-hwid'], isNull);
    },
  );

  test(
    'reject malformed URLs, redirect destinations and HTML before importing',
    () async {
      for (final url in [
        'https://@one.invalid/abc',
        'https://one.invalid:/abc',
        'https://one.invalid/a%0d%0aB',
        r'https://one.invalid\a',
      ]) {
        await expectLater(
          client.fetch(url),
          _failure(SubscriptionFailureCode.invalidUrl),
        );
      }
      expect(adapter.requests, isEmpty);
      for (final location in [
        'https://other.invalid:70000/sub',
        'https://@other.invalid/sub',
        'http://one.invalid/sub',
        'https://other.invalid/%0a',
      ]) {
        adapter.reply = (_) => _answer(302, fields: {'location': location});
        await expectLater(
          client.fetch(_source),
          _failure(SubscriptionFailureCode.invalidUrl),
        );
      }
      adapter.reply = (_) =>
          _answer(200, fields: const {'content-type': 'text/html'});
      await expectLater(
        client.fetch(_source),
        _failure(SubscriptionFailureCode.htmlPage),
      );
      expect(adapter.requests, hasLength(5));
    },
  );

  test(
    'custom headers cannot follow a cross-origin bounce back to the source',
    () async {
      adapter.reply = (request) => switch (request.path) {
        _source => _answer(302, fields: const {'location': _second}),
        _second => _answer(
          302,
          fields: const {'location': 'https://one.invalid/end'},
        ),
        _ => _answer(200, fields: const {'etag': _validator}),
      };
      final result = await client.fetch(
        _source,
        userAgentOverride: 'Custom/1',
        ifNoneMatch: _validator,
      );
      expect(result.redirected, isTrue);
      expect(result.etag, isNull);
      final first = adapter.requests.first.headers;
      expect(first['User-Agent'], 'Custom/1');
      expect(first['x-hwid'], isNotNull);
      expect(first['If-None-Match'], _validator);
      for (final request in adapter.requests.skip(1)) {
        expect(request.headers['x-hwid'], isNull);
        expect(request.headers['If-None-Match'], isNull);
        expect(request.headers['User-Agent'], isNot('Custom/1'));
        expect(request.headers['Accept'], '*/*');
      }
      await expectLater(
        client.fetch(_source, userAgentOverride: 'Bad\r\nX: Y'),
        _failure(SubscriptionFailureCode.invalidUrl),
      );
      expect(adapter.requests, hasLength(3));
    },
  );

  test(
    'malformed equivalents of an existing address never trigger a refresh',
    () async {
      await repo.add(_source);
      for (final malformed in [
        'https://@one.invalid/main.txt',
        'https://one.invalid:/main.txt',
        r'https://one.invalid\main.txt',
      ]) {
        await expectLater(
          repo.add(malformed),
          _failure(SubscriptionFailureCode.invalidUrl),
        );
      }
      expect(adapter.requests, hasLength(1));
    },
  );

  test('public card keeps escaped URL components and removes private addresses', () {
    const url = 'https://support.invalid/a%2Fb?help=one%26two&lang=en';
    const escaped =
        'https%3A%2F%2Fsupport.invalid%2Fa%252Fb%3Fhelp%3Done%2526two%26lang%3Den';
    final metadata = SubscriptionHeaders.parse({
      'support-url': url,
      'profile-web-page-url': escaped,
    });
    expect(metadata.supportUrl, url);
    expect(metadata.webPageUrl, url);
    for (final bad in [
      'https://@test.invalid/sub',
      'https://test.invalid:/sub',
      'https://test.invalid/%0a',
      'mailto:help@test.invalid?body=ok%0aBcc:someone',
      'mailto:help@test.invalid?body=ok%250aBcc:someone',
    ]) {
      expect(
        SubscriptionHeaders.parse({'support-url': bad}).supportUrl,
        isNull,
      );
    }
    for (final value in [
      _source,
      '$_source/?details=1',
      'https://support.invalid/#${Uri.encodeComponent(_source)}',
      'https://support.invalid/contact?redirect=${Uri.encodeComponent(_source)}',
      'https://support.invalid/contact?redirect=${Uri.encodeComponent(Uri.encodeComponent(_source))}',
      'https://support.invalid/help?secret=hidden',
      'https://support.invalid/help#access_token=hidden',
      'https://support.invalid/help?link=%253Faccess_token%253Dhidden',
    ]) {
      final raw = SubscriptionHeaders.parse({'support-url': value});
      expect(
        SubscriptionHeaders.forCard(raw, [Uri.parse(_source)]).supportUrl,
        isNull,
      );
    }
    expect(
      SubscriptionHeaders.forCard(
        SubscriptionHeaders.parse({'profile-web-page-url': _source}),
        [Uri.parse('$_source/')],
      ).webPageUrl,
      isNull,
    );
    expect(
      SubscriptionHeaders.forCard(metadata, [Uri.parse(_source)]).supportUrl,
      url,
    );
  });

  test(
    '304 can never authorize a missing or invalid additional profile',
    () async {
      final source = _source.replaceFirst('.txt', '');
      adapter.reply = (request) => request.path == source
          ? _answer(200, fields: const {'etag': _validator})
          : _answer(304, body: '');
      final id = (await repo.add(source)).subscriptionId;
      await repo.refresh(id);
      expect(adapter.requests, hasLength(4));
      for (final request in adapter.requests) {
        expect(request.headers['If-None-Match'], isNull);
      }
    },
  );

  test('Hiddify Panel requests sibling Xray template only for matching HTTP metadata', () async {
    const root = 'https://one.invalid/account/fixture/';
    const extra = '${root}xray';
    const headers = {
      'profile-title': 'base64:VGVzdA==',
      'profile-web-page-url': root,
      'profile-update-interval': '1',
      'subscription-userinfo': 'download=7; total=1000; expire=0',
    };
    final config = jsonEncode({
      'remarks': 'Node',
      'outbounds': [
        {
          'protocol': 'socks',
          'tag': 'proxy',
          'settings': {'address': 'fixture.invalid', 'port': 1080},
        },
      ],
      'routing': {
        'rules': [
          {
            'domain': ['domain:fixture.invalid'],
            'outboundTag': 'proxy',
          },
        ],
      },
    });
    for (final suffix in ['auto', 'sub', 'sub64', 'sub/']) {
      adapter.requests.clear();
      final url = '$root$suffix';
      adapter.reply = (request) => request.path == extra
          ? _answer(200, body: config)
          : _answer(
              200,
              fields: headers,
              body: suffix == 'sub64'
                  ? base64.encode(utf8.encode(_node))
                  : _node,
            );
      final response = await client.fetch(url);
      expect(adapter.requests.map((r) => r.path), [url, extra]);
      expect(response.providerProfiles.values.single, config);
      expect(response.metadata.webPageUrl, isNull);
    }
    for (final page in [
      'https://other.invalid/',
      'https://one.invalid/other/',
    ]) {
      adapter.requests.clear();
      adapter.reply = (_) =>
          _answer(200, fields: {...headers, 'profile-web-page-url': page});
      await client.fetch('${root}sub64');
      expect(adapter.requests.map((r) => r.path), [
        '${root}sub64',
        '${root}sub64/json',
      ]);
    }
    adapter.requests.clear();
    adapter.reply = (_) => _answer(
      200,
      body:
          '${headers.entries.map((e) => '#${e.key}: ${e.value}').join('\n')}\n$_node',
    );
    final response = await client.fetch('${root}sub');
    expect(response.metadata.webPageUrl, isNull);
    expect(adapter.requests.map((r) => r.path), [
      '${root}sub',
      '${root}sub/json',
    ]);
  });

  test('Hiddify double-slash metadata supports Base64 and HTTP precedence', () async {
    const url = 'https://one.invalid/v2ray';
    final title = base64.encode(utf8.encode('Тест сети'));
    var lines =
        '//profile-title: base64:$title\r\n'
        '//profile-update-interval: 24\r\n'
        '//subscription-userinfo: upload=1; download=2; total=10; expire=0\r\n'
        '//support-url: https://support.invalid/contact\r\n'
        '//moved-permanently-to: https://third.invalid/sub\r\n'
        '//block-quic: off\r\n';
    for (final body in [_node, base64Url.encode(utf8.encode(_node))]) {
      adapter.reply = (_) => _answer(
        200,
        body: '$lines$body',
        fields: const {'profile-update-interval': '6'},
      );
      final result = await client.fetch(url);
      expect(result.metadata.title, 'Тест сети');
      expect(result.metadata.updateIntervalHours, 6);
      expect(result.metadata.traffic?.usedBytes, 3);
      expect(result.metadata.traffic?.remainingBytes, 7);
      expect(result.metadata.traffic?.neverExpires, isTrue);
      expect(result.metadata.supportUrl, 'https://support.invalid/contact');
      expect(result.parsed.nodes.single.node.name, 'Node');
      expect(result.fallback, isNull);
    }
    expect(adapter.requests.map((request) => request.path), [url, url]);
    lines = '${'//padding\n' * 10}//profile-title: Ignored\n';
    adapter.reply = (_) => _answer(200, body: '$lines$_node');
    expect((await client.fetch(url)).metadata.title, isNull);
  });

  test(
    '3X-UI JSON with a configurable path retains exact client order',
    () async {
      Map<String, Object?> config(String name) => {
        'remarks': name,
        'inbounds': [
          {'protocol': 'socks', 'listen': '127.0.0.1', 'port': 10808},
        ],
        'outbounds': [
          {
            'tag': 'proxy',
            'protocol': 'trojan',
            'settings': {
              'address': '$name.invalid',
              'port': 443,
              'password': 'demo',
              'level': 8,
            },
            'streamSettings': {'network': 'ws', 'security': 'tls'},
          },
        ],
      };
      const url = 'https://panel.invalid/account/custom-path/sample';
      for (final body in [
        config('first'),
        [config('second'), config('first')],
      ]) {
        adapter.reply = (_) => _answer(200, body: jsonEncode(body));
        final result = await client.fetch(url);
        expect(
          result.parsed.nodes.map((e) => e.node.name),
          body is List ? ['second', 'first'] : ['first'],
        );
        expect(result.additionalFormat, isNull);
      }
      expect(adapter.requests.map((r) => r.path), [url, url]);
    },
  );

  test(
    'X-UI links remain usable while incompatible client bodies are rejected',
    () async {
      const list =
          'vless://demo@one.invalid:443?security=tls#VLESS\n'
          'vmess://demo@two.invalid:443?security=tls#VMess\n'
          'trojan://demo@three.invalid:443#Trojan\n'
          'ss://aes-128-gcm:demo@four.invalid:8443#SS';
      adapter.reply = (_) =>
          _answer(200, body: base64.encode(utf8.encode(list)));
      final result = await client.fetch(_source);
      expect(result.parsed.nodes.map((e) => e.node.name), [
        'VLESS',
        'VMess',
        'Trojan',
        'SS',
      ]);
      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.headers['Accept'], '*/*');
      expect(request.headers['User-Agent'], startsWith('PVPNASS/'));
      for (final invalid in [
        'proxies:\n  - name: Example\n    type: ss',
        '{"outbounds":[{"type":"direct","tag":"direct"}]}',
      ]) {
        adapter.reply = (_) => _answer(200, body: invalid);
        await expectLater(
          client.fetch(_source),
          _failure(SubscriptionFailureCode.unknownFormat),
        );
      }
    },
  );

  test('stale UI/background response cannot overwrite a more recent commit in same second', () async {
    final id = (await repo.add(_source)).subscriptionId;
    final entered = Completer<void>();
    final waiting = Completer<ResponseBody>();
    adapter.reply = (_) {
      entered.complete();
      return waiting.future;
    };
    final response = repo.refresh(id);
    await entered.future;
    adapter.reply = (_) =>
        _answer(200, body: 'socks://new.invalid:1080#Current');
    await repository().refresh(id);
    final before = await db.serverNodesDao.bySubscription(id);
    waiting.complete(_answer(200, body: 'socks://old.invalid:1080#Obsolete'));
    await expectLater(response, _failure(SubscriptionFailureCode.cancelled));
    expect(await db.serverNodesDao.bySubscription(id), before);
    expect(before.single.name, 'Current');
  });

  test('an incompatible transport never erases every usable server', () async {
    final id = (await repo.add(_source)).subscriptionId;
    final current = await db.serverNodesDao.bySubscription(id);
    for (final body in [
      'trojan://demo@test.invalid:443?type=quic',
      'vless://demo@test.invalid:443?security=none',
      'ss://aes-128-gcm:demo@test.invalid:8443?plugin=unsupported',
    ]) {
      adapter.reply = (_) => _answer(200, body: body);
      await expectLater(
        repo.refresh(id),
        _failure(SubscriptionFailureCode.damagedRefresh),
      );
      expect(await db.serverNodesDao.bySubscription(id), current);
    }
    expect(
      NodeRows.toNode(
        current.single.copyWith(
          providerJson: const Value('socks://different.invalid:1080'),
        ),
      ),
      isNull,
    );
  });

  test('new endpoint cannot erase the last routed profile', () async {
    String profile(String host, {required bool routed}) => jsonEncode({
      'outbounds': [
        {
          'tag': 'proxy',
          'protocol': 'socks',
          'settings': {'address': host, 'port': 1080},
        },
      ],
      if (routed)
        'routing': {
          'rules': [
            {
              'domain': ['full:example.invalid'],
              'outboundTag': 'proxy',
            },
          ],
        },
    });
    adapter.reply = (_) =>
        _answer(200, body: profile('one.invalid', routed: true));
    final id = (await repo.add(_source)).subscriptionId;
    final before = await db.serverNodesDao.bySubscription(id);
    adapter.reply = (_) =>
        _answer(200, body: profile('two.invalid', routed: false));
    await expectLater(
      repo.refresh(id),
      _failure(SubscriptionFailureCode.missingProfile),
    );
    expect(await db.serverNodesDao.bySubscription(id), before);
    adapter.reply = (_) =>
        _answer(200, body: profile('two.invalid', routed: true));
    await repo.refresh(id);
    expect(
      (await db.serverNodesDao.bySubscription(id)).single.address,
      'two.invalid',
    );
  });

  test(
    'link-only and JSON panels keep routes, selection and metadata isolated',
    () async {
      final source = _source.replaceFirst('.txt', '');
      final extra = '$source/json';
      String config(String route) => jsonEncode({
        'remarks': 'Node',
        'outbounds': [
          {
            'tag': 'proxy',
            'protocol': 'socks',
            'settings': {'address': 'fixture.invalid', 'port': 1080},
          },
          {'tag': 'direct', 'protocol': 'freedom'},
          {'tag': 'block', 'protocol': 'blackhole'},
        ],
        'routing': {
          'rules': [
            for (final target in ['proxy', 'direct', route])
              {
                'domain': ['full:$target.invalid'],
                'outboundTag': target,
              },
          ],
        },
        'dns': {
          'servers': ['192.0.2.53'],
        },
        'vendorExtension': {'preserved': true},
      });

      var payload = config('block');
      adapter.reply = (request) => _answer(
        200,
        body: request.path == extra ? payload : _node,
        fields: const {'etag': _validator},
      );
      final id = (await repo.add(source)).subscriptionId;
      final other = (await repo.add(_second)).subscriptionId;
      final before = await db.serverNodesDao.bySubscription(id);
      final untouched = await db.serverNodesDao.bySubscription(other);
      expect(before.single.providerJson, payload);
      expect(untouched.single.providerJson, isNull);
      expect(before.single.rawSource, _node);
      await db.settingsDao.put(
        SubscriptionRepository.selectedNodeKey,
        before.single.id.toString(),
      );
      for (final damaged in [
        config('missing'),
        '[${config('block')},null]',
        '{"outbounds":[]}',
        '<html>Not a subscription</html>',
      ]) {
        payload = damaged;
        await expectLater(
          repo.refresh(id),
          throwsA(isA<SubscriptionFailure>()),
        );
        expect(await db.serverNodesDao.bySubscription(id), before);
        expect(await db.serverNodesDao.bySubscription(other), untouched);
      }
      payload = config('block').replaceFirst('preserved', 'changed');
      await repo.refresh(id);
      final latest = (await db.serverNodesDao.bySubscription(id)).single;
      expect(latest.providerJson, payload);
      expect(latest.id, before.single.id);
      expect(
        (await repository().nodeById(latest.id) as XrayJsonNode?)?.config,
        jsonDecode(payload),
      );
      expect(await repository().nodeById(untouched.single.id), isA<LinkNode>());
      expect(
        await db.settingsDao.get(SubscriptionRepository.selectedNodeKey),
        latest.id.toString(),
      );
      for (final request in adapter.requests.where(
        (r) => r.path.startsWith(source),
      )) {
        expect(request.headers.containsKey('If-None-Match'), isFalse);
      }
    },
  );
}
