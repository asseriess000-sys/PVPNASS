import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/ok_http_adapter.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';

const _url = 'https://panel.invalid/subscription';
const _device = DeviceIdentity(
  hwid: 'fixture0hwid0000000000000000000',
  os: 'Android',
  osVersion: '15',
  model: 'Fixture',
);
const _options = SubscriptionClientOptions(retryDelays: []);

SubscriptionClient _client({
  SubscriptionClientOptions options = _options,
  Future<LocalHttpProxy?> Function()? localProxy,
  void Function()? created,
}) => SubscriptionClient(
  appVersion: '1.0.7',
  identity: () async => _device,
  osName: 'Android',
  options: options,
  localProxy: localProxy,
  directAdapter: (options) {
    created?.call();
    return OkHttpAdapter(options);
  },
);

Matcher _failure(SubscriptionFailureCode code) =>
    throwsA(isA<SubscriptionFailure>().having((f) => f.code, 'code', code));

Map<String, Object> _reply(
  int status, [
  Map<String, String> fields = const {},
]) => {
  'status': status,
  'headers': {
    for (final entry in fields.entries) entry.key: [entry.value],
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  void mock(Future<Object?> Function(MethodCall) handle) {
    calls.clear();
    messenger.setMockMethodCallHandler(OkHttpAdapter.channel, (call) async {
      calls.add(call);
      if (call.method == 'close' || call.method == 'cancel') return null;
      return await handle(call);
    });
  }

  tearDown(() {
    messenger.setMockMethodCallHandler(OkHttpAdapter.channel, null);
  });
  List<Map<Object?, Object?>> args(String method) => [
    for (final call in calls)
      if (call.method == method) call.arguments as Map<Object?, Object?>,
  ];

  SubscriptionClient pinned({bool compatibility = false}) => SubscriptionClient(
    appVersion: '1.0.9',
    osName: 'Android',
    options: _options,
    identity: () async => _device,
    acquireRoute: (uri) =>
        AndroidSubscriptionRoute.acquire(uri, compatibility: compatibility),
    directAdapter: (_) => throw StateError('unexpected platform adapter'),
    localProxy: () => throw StateError('unexpected proxy fallback'),
  );

  test(
    'Android pins the primary request and a redirect to one route',
    () async {
      final chunks = <Uint8List?>[
        utf8.encode('socks://node.invalid:1080#Node'),
        null,
      ];
      mock(
        (call) async => switch (call.method) {
          'acquire' => {'id': 42, 'path': 'xray'},
          'finishRoute' => true,
          'read' => chunks.removeAt(0),
          'get' when args('get').length == 1 => _reply(302, {
            'Location': 'https://other.invalid/nodes',
          }),
          'get' => _reply(200),
          _ => throw StateError('unexpected method'),
        },
      );
      final response = await pinned(compatibility: true)
          .withTimeout(const Duration(seconds: 10))
          .fetch('$_url?token=fixture#hidden', ifNoneMatch: '"demo"');
      expect(response.parsed.nodes.single.node.name, 'Node');
      expect(args('acquire').single, {
        'scheme': 'https',
        'host': 'panel.invalid',
        'port': 443,
        'compatibility': true,
      });
      expect(args('get').map((get) => get['route']), [42, 42]);
      expect(args('get').last['headers'], {
        'accept': '*/*',
        'user-agent': 'PVPNASS/1.0.9 (Android)',
      });
      expect(args('finishRoute').single['route'], 42);
    },
  );

  test(
    'blocked or unavailable native channel cannot start an IO GET',
    () async {
      for (final reply in [
        null,
        {'id': 1, 'path': 'blocked'},
        {'id': -1, 'path': 'direct'},
      ]) {
        mock((_) async => reply);
        await expectLater(
          pinned().fetch(_url),
          _failure(SubscriptionFailureCode.routeChanged),
        );
        expect(args('get'), isEmpty);
      }
      mock((_) async => throw PlatformException(code: 'routeChanged'));
      await expectLater(
        pinned().fetch(_url),
        _failure(SubscriptionFailureCode.routeChanged),
      );
    },
  );

  test('a stale route invalidates a successful body and a valid 304', () async {
    for (final status in [200, 304]) {
      final chunks = <Uint8List?>[
        utf8.encode('socks://node.invalid:1080#Node'),
        null,
      ];
      mock(
        (call) async => switch (call.method) {
          'acquire' => {'id': 4, 'path': 'xray'},
          'finishRoute' => false,
          'get' => _reply(args('get').length == 1 ? status : 404),
          'read' => chunks.removeAt(0),
          _ => throw StateError('unexpected method'),
        },
      );
      await expectLater(
        pinned().fetch(_url, ifNoneMatch: '"demo"'),
        _failure(SubscriptionFailureCode.routeChanged),
      );
      expect(args('get'), hasLength(status == 200 ? 2 : 1));
      expect(args('get').every((get) => get['route'] == 4), isTrue);
      expect(args('finishRoute'), hasLength(1));
    }
  });

  test(
    'only a pinned idle Android route permits an approved second domain',
    () async {
      const spare = 'https://backup.invalid/private';
      final other = ConfirmedFallback.prepare(_url, spare)!;
      for (final mode in ['xray', 'loopback', 'direct']) {
        mock(
          (call) async => switch (call.method) {
            'acquire' => {'id': 42, 'path': mode},
            'finishRoute' => true,
            'get' => _reply(503),
            _ => throw StateError('unexpected method'),
          },
        );
        await expectLater(
          pinned().fetch(
            _url,
            crossOrigin: other,
            mayFallback: () async => true,
            ifNoneMatch: '"demo"',
            userAgentOverride: 'custom',
          ),
          _failure(SubscriptionFailureCode.serverError),
        );
        expect(args('get'), hasLength(mode == 'direct' ? 2 : 1));
        if (mode == 'direct') {
          final last = args('get').last;
          expect(last['route'], 42);
          expect(last['publicFallback'], isTrue);
          expect(last['url'], spare);
          expect(last['headers'], {
            'accept': '*/*',
            'user-agent': 'PVPNASS/1 (Android)',
          });
        }
      }
    },
  );

  test(
    'a route failure never hands credentials to a spare transport',
    () async {
      mock(
        (call) async => switch (call.method) {
          'acquire' => {'id': 9, 'path': 'xray'},
          'finishRoute' => true,
          'get' => throw PlatformException(
            code: 'routeChanged',
            message: 'private',
          ),
          _ => throw StateError('unexpected method'),
        },
      );
      await expectLater(
        pinned().fetch(_url, fallbackUrl: 'https://panel.invalid/second'),
        _failure(SubscriptionFailureCode.routeChanged),
      );
      expect(args('get'), hasLength(1));
      expect(args('finishRoute'), hasLength(1));
    },
  );

  test(
    'Android forwards one valid validator only on the primary GET',
    () async {
      const tag = 'W/"fixture"';
      mock((call) async => _reply(304, {'ETag': tag}));
      await expectLater(
        _client().fetch(_url, ifNoneMatch: tag),
        throwsA(isA<SubscriptionNotModified>()),
      );
      expect(args('get').single['headers'], containsPair('if-none-match', tag));
      expect(args('read'), isEmpty);
      for (final bad in ['*', '', 'W/"a", "b"', '"x"\r\nCookie: y']) {
        await expectLater(
          _client().fetch(_url, ifNoneMatch: bad),
          _failure(SubscriptionFailureCode.httpError),
        );
        expect(args('get').last['headers'], isNot(contains('if-none-match')));
      }
      mock((call) async => _reply(304, {'ETag': '"different"'}));
      await expectLater(
        _client().fetch(_url, ifNoneMatch: tag),
        _failure(SubscriptionFailureCode.httpError),
      );
    },
  );

  test('direct redirects keep HWID on the original origin only', () async {
    final chunks = <Uint8List?>[
      utf8.encode('socks://example.invalid:'),
      utf8.encode('1080#Node'),
      null,
    ];
    mock((call) async {
      if (call.method == 'read') return chunks.removeAt(0);
      if (args('get').length == 1) {
        return _reply(302, {'Location': 'https://other.invalid/nodes'});
      }
      return _reply(200, {'Content-Type': 'text/plain'});
    });
    final result = await _client()
        .withTimeout(const Duration(seconds: 42))
        .fetch(_url);
    expect(result.parsed.nodes.single.node.name, 'Node');
    expect(result.redirected, isTrue);
    expect(result.viaLocalProxy, isFalse);
    expect(result.contentType, 'text/plain');
    final gets = args('get');
    expect(gets, hasLength(2));
    expect(gets.first['host'], 'panel.invalid');
    expect(gets.last['host'], 'other.invalid');
    expect(gets.first['scheme'], 'https');
    expect(gets.first['port'], 443);
    expect(gets.first['headers'], {
      'accept': '*/*',
      'user-agent': 'PVPNASS/1.0.7 (Android)',
      ..._device.headers,
    });
    expect(gets.last['headers'], {
      'accept': '*/*',
      'user-agent': 'PVPNASS/1.0.7 (Android)',
    });
    expect(gets.first['session'], gets.last['session']);
    expect(gets.first['id'], isNot(gets.last['id']));
    expect(gets.last['connectMs'], 42000);
    expect(gets.first['receiveMs'], 42000);
    expect(args('read'), hasLength(3));
    expect(args('close').single['session'], gets.first['session']);
    expect(args('cancel'), isEmpty);
  });

  test('downgrade redirect is rejected before the second GET', () async {
    mock((_) async => _reply(307, {'location': 'http://panel.invalid/next'}));
    await expectLater(
      _client().fetch(_url),
      _failure(SubscriptionFailureCode.invalidUrl),
    );
    expect(args('get'), hasLength(1));
    expect(args('read'), isEmpty);
  });

  test(
    'redirect cannot copy a subscription URL or its named credentials',
    () async {
      const source =
          'https://panel.invalid/list?token=demo%2Fvalue&password=q%2Bx';
      const cdn = 'https://cdn.invalid/file';
      for (final other in [
        '$cdn?next=${Uri.encodeComponent(source)}',
        '$cdn?next=${Uri.encodeComponent(Uri.encodeComponent(source))}',
        '$cdn?Token=demo%2Fvalue',
        '$cdn?account=demo%252Fvalue',
        '$cdn?access_token=q%2Bx',
        '$cdn?url=${Uri.encodeComponent(_url)}',
      ]) {
        mock(
          (call) async => switch (call.method) {
            'acquire' => {'id': 42, 'path': 'xray'},
            'finishRoute' => true,
            'get' =>
              args('get').length == 1
                  ? _reply(302, {'Location': other})
                  : _reply(404),
            _ => throw StateError('unexpected method'),
          },
        );
        await expectLater(
          pinned().fetch(other.contains('url=') ? _url : source),
          _failure(SubscriptionFailureCode.unsafeRedirect),
        );
        expect(args('get'), hasLength(1));
      }
      for (final next in [
        '$cdn?token=demo%2Fvalue-2&signature=independent',
        '$cdn?value=prefix-q%2Bx-suffix',
        'https://panel.invalid/second?token=demo%2Fvalue',
      ]) {
        mock(
          (call) async => switch (call.method) {
            'acquire' => {'id': 42, 'path': 'xray'},
            'finishRoute' => true,
            'get' =>
              args('get').length == 1
                  ? _reply(302, {'Location': next})
                  : _reply(404),
            _ => throw StateError('unexpected method'),
          },
        );
        await expectLater(
          pinned().fetch(source),
          _failure(SubscriptionFailureCode.notFound),
        );
        expect(args('get'), hasLength(2));
      }
    },
  );

  test('404 HWID headers still reach the subscription parser', () async {
    mock((_) async => _reply(404, {'x-hwid-max-devices-reached': 'true'}));
    await expectLater(
      _client().fetch(_url, sendHwid: false),
      _failure(SubscriptionFailureCode.hwidLimitReached),
    );
    expect(args('get').single['headers'], isNot(contains('x-hwid')));
    expect(args('read'), isEmpty);
  });

  test('only subscription headers pass, no fragments or cookies', () async {
    mock(
      (_) async =>
          _reply(403, {'Set-Cookie': 'fixture', 'Set-Cookie2': 'fixture'}),
    );
    final adapter = OkHttpAdapter(
      const SubscriptionClientOptions(maxBytes: 12000000),
    );
    final response = await adapter.fetch(
      RequestOptions(
        path: '$_url#local',
        headers: {
          'Cookie': 'fixture',
          'Authorization': 'fixture',
          'User-Agent': 'App',
          'Accept': '*/*',
        },
      ),
      null,
      null,
    );
    adapter.close();
    expect(response.headers, isEmpty);
    expect(args('get').single['url'], _url);
    expect(args('get').single['headers'], {
      'accept': '*/*',
      'user-agent': 'App',
    });
    expect(args('get').single['maxBytes'], 10 * 1024 * 1024);
    expect(args('get').single['connectMs'], 10000);
    expect(args('get').single['receiveMs'], 20000);
  });

  test(
    'only GET is accepted, with no user info, request body or newlines',
    () async {
      mock((_) async => _reply(403));
      final adapter = OkHttpAdapter(_options);
      for (final request in [
        RequestOptions(path: _url, method: 'POST'),
        RequestOptions(path: _url, data: 'body'),
        RequestOptions(path: 'file:///local'),
        RequestOptions(path: 'https://user@panel.invalid/'),
        RequestOptions(path: _url, headers: {'Accept': 'ok\r\nCookie: bad'}),
      ]) {
        await expectLater(
          adapter.fetch(request, null, null),
          _failure(SubscriptionFailureCode.invalidUrl),
        );
      }
      expect(calls, isEmpty);
      adapter.close(force: true);
    },
  );

  for (final declared in [true, false]) {
    test(
      'oversized ${declared ? "declared" : "streamed"} body is cancelled',
      () async {
        mock((call) async {
          if (call.method == 'read') return Uint8List(3);
          return _reply(200, {if (declared) 'content-length': '5'});
        });
        await expectLater(
          _client(
            options: const SubscriptionClientOptions(
              retryDelays: [],
              maxBytes: 4,
            ),
          ).fetch(_url),
          _failure(SubscriptionFailureCode.tooLarge),
        );
        expect(args('get').single['maxBytes'], 4);
        expect(args('read'), hasLength(declared ? 0 : 2));
        expect(args('cancel').single['id'], args('get').single['id']);
      },
    );
  }

  test(
    'native failure codes survive Dio, exception details are discarded',
    () async {
      final client = _client();
      final sessions = <Object?>{};
      for (final expected in [
        SubscriptionFailureCode.timeout,
        SubscriptionFailureCode.dnsFailure,
        SubscriptionFailureCode.tlsError,
        SubscriptionFailureCode.noConnection,
        SubscriptionFailureCode.cancelled,
        SubscriptionFailureCode.tooLarge,
        SubscriptionFailureCode.invalidUrl,
      ]) {
        mock(
          (_) async =>
              throw PlatformException(code: expected.name, message: 'private'),
        );
        await expectLater(
          client.fetch(_url),
          throwsA(
            isA<SubscriptionFailure>()
                .having((f) => f.code, 'code', expected)
                .having(
                  (f) => f.toString(),
                  'print',
                  isNot(contains('private')),
                ),
          ),
        );
        expect(sessions.add(args('get').single['session']), isTrue);
        expect(args('close'), hasLength(1));
      }
    },
  );

  test('proxy fallback bypasses the direct adapter', () async {
    final token = CancelToken();
    var viaProxy = 0;
    var direct = 0;
    mock((_) async => throw PlatformException(code: 'dnsFailure'));
    final client = _client(
      created: () => direct++,
      localProxy: () async {
        viaProxy++;
        token.cancel();
        return const LocalHttpProxy(port: 18888);
      },
    );
    // A cancelled request is sufficient to exercise adapter selection.
    // Forbid any real HttpClient even if the cancellation path regresses.
    await HttpOverrides.runZoned(
      () => expectLater(
        client.fetch(_url, cancelToken: token),
        _failure(SubscriptionFailureCode.cancelled),
      ),
      createHttpClient: (_) => throw StateError('unexpected transport'),
    );
    expect(viaProxy, 1);
    expect(direct, 1);
    expect(args('get'), hasLength(1));
  });

  for (final stalled in ['get', 'read']) {
    test(
      'timeout releases the stalled $stalled without a second error',
      () async {
        final pending = Completer<Object?>();
        mock((call) async {
          if (call.method == stalled) return await pending.future;
          return _reply(200);
        });
        await expectLater(
          _client().withTimeout(const Duration(milliseconds: 100)).fetch(_url),
          _failure(SubscriptionFailureCode.timeout),
        );
        pending.complete(null);
        await Future<void>.delayed(Duration.zero);
        expect(args('cancel').single['id'], args('get').single['id']);
        expect(args('close'), hasLength(1));
      },
    );

    test('cancellation interrupts $stalled and ignores a late reply', () async {
      final blocked = Completer<void>();
      final released = Completer<Object?>();
      final token = CancelToken();
      mock((call) async {
        if (call.method == stalled) {
          blocked.complete();
          return await released.future;
        }
        return _reply(200);
      });
      final result = expectLater(
        _client().fetch(_url, cancelToken: token),
        _failure(SubscriptionFailureCode.cancelled),
      );
      await blocked.future;
      token.cancel();
      await result;
      released.complete(stalled == 'get' ? _reply(200) : Uint8List(1));
      await Future<void>.delayed(Duration.zero);
      expect(args('cancel').single['id'], args('get').single['id']);
      expect(args('close'), hasLength(1));
      expect(args('read'), hasLength(stalled == 'get' ? 0 : 1));
    });
  }

  test(
    'forced close aborts all outstanding GETs and refuses new calls',
    () async {
      final pending = Completer<Object?>();
      mock((_) => pending.future);
      final adapter = OkHttpAdapter(_options);
      Future<void> start() => expectLater(
        adapter.fetch(RequestOptions(path: _url), null, null),
        _failure(SubscriptionFailureCode.cancelled),
      );
      final first = start();
      final second = start();
      adapter.close(force: true);
      await Future.wait([first, second, start()]);
      pending.complete(_reply(200));
      expect(args('get'), hasLength(2));
      expect(args('cancel'), hasLength(2));
      expect(args('close'), hasLength(1));
    },
  );
}
