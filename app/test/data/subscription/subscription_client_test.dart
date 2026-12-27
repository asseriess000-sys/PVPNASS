import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';

import '../../support/fixtures.dart';
import '../../support/test_server.dart';

// Локальный тестовый сервер слушает только 127.0.0.1 и живёт на время теста.
// Системный прокси, маршруты и DNS не трогаются (D20).

const _identity = DeviceIdentity(
  hwid: 'fixture0hwid0000000000000000000',
  os: 'Windows',
  osVersion: '10.0.26200',
  model: 'Fixture PC',
);

SubscriptionClient client({
  SubscriptionClientOptions options = const SubscriptionClientOptions(
    retryDelays: [Duration.zero, Duration.zero],
  ),
  Future<LocalHttpProxy?> Function()? localProxy,
}) => SubscriptionClient(
  appVersion: '0.1.0',
  identity: () async => _identity,
  options: options,
  localProxy: localProxy,
  sleep: (_) async {},
);

Matcher failsWith(SubscriptionFailureCode code) =>
    throwsA(isA<SubscriptionFailure>().having((f) => f.code, 'code', code));

void main() {
  late TestServer server;
  tearDown(() => server.close());

  test('base and JSON share a connection scoped to one refresh', () async {
    final ports = <int>[];
    server = await TestServer.start((r) async {
      ports.add(r.connectionInfo!.remotePort);
      await respond(
        r,
        Fixtures.read('subscription/remnawave-links.txt'),
        headers: Fixtures.headers('subscription/remnawave-headers.txt'),
      );
    });
    final source = client();
    await source.fetch(server.url());
    await source.fetch(server.url());
    expect(ports, hasLength(4));
    expect(ports.first, ports[1]);
    expect(ports[2], ports.last);
    expect(ports[1], isNot(ports[2]));
  });

  test(
    'large subscriptions survive isolate parsing and preserve order',
    () async {
      server = await TestServer.start(
        (r) => respond(
          r,
          List.generate(
            2400,
            (i) => 'socks://example$i.invalid:1080#Node$i',
          ).join('\n'),
        ),
      );
      final result = await client().fetch(server.url());
      expect(result.parsed.nodes, hasLength(2400));
      expect(result.parsed.nodes.last.node.name, 'Node2399');
    },
  );

  test(
    'cancel interrupts retry sleep without sending another request',
    () async {
      final paused = Completer<void>();
      final token = CancelToken();
      final source = SubscriptionClient(
        appVersion: '1.0.6',
        identity: () async => _identity,
        sleep: (_) {
          token.cancel();
          return paused.future;
        },
      );
      server = await TestServer.start((r) => respond(r, '', status: 503));
      await expectLater(
        source.fetch(server.url(), cancelToken: token),
        failsWith(SubscriptionFailureCode.cancelled),
      );
      expect(server.requests, hasLength(1));
      paused.complete();
    },
  );

  test(
    'успех: правильные заголовки запроса, разбор тела и заголовков',
    () async {
      server = await TestServer.start(
        (r) => respond(
          r,
          Fixtures.read('subscription/remnawave-base64.txt'),
          headers: Fixtures.headers('subscription/remnawave-headers.txt'),
        ),
      );
      final res = await client().fetch(server.url());
      expect(server.requests.last.uri.path, '/sub/fixture-token/json');
      expect(server.requests.last.headers.value('x-hwid'), _identity.hwid);
      final h = server.requests.first.headers;
      expect(h.value('user-agent'), 'PVPNASS/0.1.0 (Windows)');
      expect(h.value('accept'), '*/*');
      expect(h.value('x-hwid'), _identity.hwid);
      expect(h.value('x-device-os'), 'Windows');
      expect(h.value('x-ver-os'), '10.0.26200');
      expect(h.value('x-device-model'), 'Fixture PC');
      expect(res.parsed.nodes, hasLength(11));
      expect(res.metadata.title, '🔴 PVPNASS Fixture');
      expect(res.viaLocalProxy, isFalse);
    },
  );

  test(
    'без HWID (переключатель выключен) заголовков x-hwid нет; свой UA',
    () async {
      server = await TestServer.start(
        (r) => respond(r, Fixtures.read('subscription/remnawave-links.txt')),
      );
      await client().fetch(
        server.url(),
        sendHwid: false,
        userAgentOverride: 'Custom/1',
      );
      expect(server.requests, hasLength(2));
      for (final request in server.requests) {
        expect(request.headers.value('x-hwid'), isNull);
        expect(request.headers.value('user-agent'), 'Custom/1');
      }
    },
  );

  test('заглушка «Приложение не поддерживается» → hwidNotSupported', () async {
    server = await TestServer.start(
      (r) => respond(
        r,
        Fixtures.read('subscription/hwid-not-supported-base64.txt'),
        headers: Fixtures.headers(
          'subscription/hwid-not-supported-headers.txt',
        ),
      ),
    );
    await expectLater(
      client().fetch(server.url()),
      throwsA(
        isA<SubscriptionFailure>()
            .having(
              (f) => f.code,
              'code',
              SubscriptionFailureCode.hwidNotSupported,
            )
            .having((f) => f.notices, 'notices', [
              'Приложение не поддерживается',
            ]),
      ),
    );
  });

  test('лимит устройств: заголовок при 200 и при 404', () async {
    server = await TestServer.start(
      (r) => respond(
        r,
        '',
        status: 404,
        headers: {'x-hwid-max-devices-reached': 'true'},
      ),
    );
    await expectLater(
      client().fetch(server.url()),
      failsWith(SubscriptionFailureCode.hwidLimitReached),
    );
    server.handler = (r) => respond(
      r,
      Fixtures.read('subscription/remnawave-links.txt'),
      headers: {'x-hwid-active': 'true', 'x-hwid-max-devices-reached': 'true'},
    );
    await expectLater(
      client().fetch(server.url()),
      failsWith(SubscriptionFailureCode.hwidLimitReached),
    );
  });

  test('HTTP-коды → понятные ошибки; 4xx не повторяем', () async {
    var status = 404;
    server = await TestServer.start((r) => respond(r, 'x', status: status));
    await expectLater(
      client().fetch(server.url()),
      failsWith(SubscriptionFailureCode.notFound),
    );
    status = 403;
    await expectLater(
      client().fetch(server.url()),
      failsWith(SubscriptionFailureCode.forbidden),
    );
    status = 429;
    await expectLater(
      client().fetch(server.url()),
      failsWith(SubscriptionFailureCode.rateLimited),
    );
    status = 418;
    await expectLater(
      client().fetch(server.url()),
      failsWith(SubscriptionFailureCode.httpError),
    );
    expect(
      server.requests,
      hasLength(4),
      reason: 'по одному запросу на каждый',
    );
  });

  test('5xx повторяется с паузами; после успеха — результат', () async {
    var calls = 0;
    final pauses = <Duration>[];
    server = await TestServer.start((r) {
      calls++;
      return calls < 3
          ? respond(r, 'oops', status: 502)
          : respond(r, Fixtures.read('subscription/remnawave-links.txt'));
    });
    final c = SubscriptionClient(
      appVersion: '0.1.0',
      identity: () async => _identity,
      sleep: (d) async => pauses.add(d),
    );
    final res = await c.fetch(server.url('/sub/entry/v2ray'));
    expect(res.parsed.nodes, isNotEmpty);
    expect(calls, 3);
    expect(pauses, const [
      Duration(milliseconds: 600),
      Duration(milliseconds: 1800),
    ]);
  });

  test('5xx всё время → serverError после всех повторов', () async {
    server = await TestServer.start((r) => respond(r, 'down', status: 503));
    await expectLater(
      client().fetch(server.url()),
      failsWith(SubscriptionFailureCode.serverError),
    );
    expect(server.requests, hasLength(3));
  });

  test('слишком большой ответ (с длиной и без) → tooLarge', () async {
    const small = SubscriptionClientOptions(maxBytes: 1000, retryDelays: []);
    server = await TestServer.start((r) => respond(r, 'a' * 5000));
    await expectLater(
      client(options: small).fetch(server.url()),
      failsWith(SubscriptionFailureCode.tooLarge),
    );
    // Без Content-Length (chunked): считаем байты по ходу загрузки.
    server.handler = (r) async {
      r.response.bufferOutput = false;
      for (var i = 0; i < 10; i++) {
        r.response.write('b' * 500);
        await r.response.flush();
      }
      await r.response.close();
    };
    await expectLater(
      client(options: small).fetch(server.url()),
      failsWith(SubscriptionFailureCode.tooLarge),
    );
  });

  test('редирект выполняется', () async {
    server = await TestServer.start((r) async {
      if (r.uri.path == '/old') {
        await r.response.redirect(Uri.parse(server.url('/new')));
        return;
      }
      await respond(r, Fixtures.read('subscription/remnawave-links.txt'));
    });
    final res = await client().fetch(server.url('/old'));
    expect(res.parsed.nodes, hasLength(11));
    expect(server.requests.map((r) => r.uri.path), ['/old', '/new']);
    expect(server.requests.last.headers.value('x-hwid'), _identity.hwid);
  });

  test(
    'redirect to another origin does not disclose HWID or device details',
    () async {
      final other = await TestServer.start(
        (r) => respond(r, 'socks://example.invalid:1080'),
      );
      addTearDown(other.close);
      server = await TestServer.start(
        (r) => r.response.redirect(Uri.parse(other.url())),
      );
      await client().fetch(server.url());
      expect(server.requests.single.headers.value('x-hwid'), _identity.hwid);
      for (final name in [
        'x-hwid',
        'x-device-os',
        'x-ver-os',
        'x-device-model',
      ]) {
        expect(other.requests.single.headers.value(name), isNull);
      }
    },
  );

  test('JSON with different account cannot replace a matching link', () async {
    server = await TestServer.start(
      (r) => r.uri.path.endsWith('/json')
          ? respond(
              r,
              jsonEncode({
                'remarks': 'FI',
                'outbounds': [
                  {
                    'protocol': 'vless',
                    'settings': {
                      'address': 'fi.invalid',
                      'port': 443,
                      'id': 'other-account',
                    },
                  },
                ],
              }),
            )
          : respond(
              r,
              'vless://d3ee0e18-a3dd-4f32-9b5a-d665e2e44fad@fi.invalid:443#FI',
              headers: {'x-hwid-active': 'true'},
            ),
    );
    final result = await client().fetch(server.url());
    expect(result.providerProfiles, isEmpty);
    expect(result.parsed.nodes, hasLength(2));
  });

  test(
    'x-hwid-not-supported cannot be ignored even for a parseable node',
    () async {
      server = await TestServer.start(
        (r) => respond(
          r,
          'socks://example.invalid:1080',
          headers: {'x-hwid-not-supported': 'true'},
        ),
      );
      await expectLater(
        client().fetch(server.url()),
        failsWith(SubscriptionFailureCode.hwidNotSupported),
      );
    },
  );

  test('сервер молчит → timeout (с повторами)', () async {
    server = await TestServer.start((r) async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await respond(r, 'late');
    });
    final c = client(
      options: const SubscriptionClientOptions(
        receiveTimeout: Duration(milliseconds: 150),
        retryDelays: [Duration.zero],
      ),
    );
    await expectLater(
      c.fetch(server.url()),
      failsWith(SubscriptionFailureCode.timeout),
    );
    expect(server.requests, hasLength(2));
  });

  test(
    'прямой путь закрыт → запасной через локальный прокси (с паролем)',
    () async {
      // «Прокси» — тоже локальный тестовый сервер: проверяет пароль (407 → повтор)
      // и сам отдаёт подписку, будто сходил к панели через туннель.
      server = await TestServer.start((r) {
        final auth = r.headers.value('proxy-authorization');
        if (auth != 'Basic ${base64.encode(utf8.encode('u:p'))}') {
          r.response.headers.set('proxy-authenticate', 'Basic realm="pvpnass"');
          return respond(r, '', status: 407);
        }
        return respond(r, Fixtures.read('subscription/remnawave-links.txt'));
      });
      // Свободный порт, на котором никто не слушает → «нет соединения».
      final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final deadPort = probe.port;
      await probe.close();
      final c = client(
        localProxy: () async =>
            LocalHttpProxy(port: server.port, user: 'u', password: 'p'),
      );
      final res = await c.fetch('http://127.0.0.1:$deadPort/sub/x');
      expect(res.viaLocalProxy, isTrue);
      expect(res.parsed.nodes, hasLength(11));
      // Через прокси идёт абсолютный адрес — так и должно быть.
      expect(server.requests.last.uri.toString(), contains('/sub/x'));
    },
  );

  test('без прокси недоступный сервер → noConnection', () async {
    server = await TestServer.start((r) => respond(r, ''));
    final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final deadPort = probe.port;
    await probe.close();
    await expectLater(
      client().fetch('http://127.0.0.1:$deadPort/x'),
      failsWith(SubscriptionFailureCode.noConnection),
    );
  });

  test('https на обычный http-сервер → tlsError', () async {
    server = await TestServer.start((r) => respond(r, ''));
    await expectLater(
      client(options: const SubscriptionClientOptions(retryDelays: []))
          .fetch('https://127.0.0.1:${server.port}/x'),
      failsWith(SubscriptionFailureCode.tlsError),
    );
  });

  test('HTML вместо подписки, пустой ответ, истёкшая подписка', () async {
    server = await TestServer.start(
      (r) => respond(r, '<html><body>Вход</body></html>'),
    );
    await expectLater(
      client().fetch(server.url()),
      failsWith(SubscriptionFailureCode.htmlPage),
    );
    server.handler = (r) => respond(r, '');
    await expectLater(
      client().fetch(server.url()),
      failsWith(SubscriptionFailureCode.emptyResponse),
    );
    server.handler = (r) => respond(
      r,
      'vless://00000000-0000-0000-0000-000000000000@0.0.0.0:1#Подписка истекла',
      headers: {
        'subscription-userinfo':
            'upload=0; download=0; total=0; expire=1000000000',
      },
    );
    await expectLater(
      client().fetch(server.url()),
      throwsA(
        isA<SubscriptionFailure>()
            .having((f) => f.code, 'code', SubscriptionFailureCode.expired)
            .having((f) => f.notices, 'notices', ['Подписка истекла']),
      ),
    );
    server.handler = (r) => respond(
      r,
      'vless://00000000-0000-0000-0000-000000000000@0.0.0.0:1#Пусто',
    );
    await expectLater(
      client().fetch(server.url()),
      failsWith(SubscriptionFailureCode.noServers),
    );
  });

  test('неверный адрес подписки', () async {
    server = await TestServer.start((r) => respond(r, ''));
    for (final bad in ['ftp://x.example.com/s', 'not a url', 'https://', '']) {
      await expectLater(
        client().fetch(bad),
        failsWith(SubscriptionFailureCode.invalidUrl),
        reason: bad,
      );
    }
    expect(server.requests, isEmpty);
  });

  test('отмена запроса → cancelled', () async {
    server = await TestServer.start((r) async {
      await Future<void>.delayed(const Duration(seconds: 2));
      await respond(r, '');
    });
    final token = CancelToken();
    final future = client().fetch(server.url(), cancelToken: token);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    token.cancel();
    await expectLater(future, failsWith(SubscriptionFailureCode.cancelled));
  });

  group('mapError и User-Agent', () {
    test('технические ошибки → коды', () {
      expect(
        SubscriptionClient.mapError(
          const SocketException('Failed host lookup: x'),
        ).code,
        SubscriptionFailureCode.dnsFailure,
      );
      expect(
        SubscriptionClient.mapError(
          const SocketException('x', osError: OSError('No such host', 11001)),
        ).code,
        SubscriptionFailureCode.dnsFailure,
      );
      expect(
        SubscriptionClient.mapError(const HandshakeException('bad cert')).code,
        SubscriptionFailureCode.tlsError,
      );
      expect(
        SubscriptionClient.mapError(TimeoutException('t')).code,
        SubscriptionFailureCode.timeout,
      );
      expect(
        SubscriptionClient.mapError(
          DioException(
            requestOptions: RequestOptions(),
            type: DioExceptionType.badCertificate,
          ),
        ).code,
        SubscriptionFailureCode.tlsError,
      );
      expect(
        SubscriptionClient.mapError(StateError('?')).code,
        SubscriptionFailureCode.noConnection,
      );
    });

    test('наш User-Agent не попадает под чужие правила Remnawave', () {
      final ua = SubscriptionClient.userAgentFor('0.1.0', 'Windows');
      expect(SubscriptionClient.isUserAgentSafe(ua), isTrue);
      expect(
        SubscriptionClient.isUserAgentSafe('PVPNASS/1.0 (Android)'),
        isTrue,
      );
      expect(SubscriptionClient.isUserAgentSafe('clash-verge/1.0'), isFalse);
      expect(SubscriptionClient.isUserAgentSafe('MyApp SFI/1'), isFalse);
    });

    test('toString ошибки не содержит ссылку', () {
      expect(
        const SubscriptionFailure(
          SubscriptionFailureCode.notFound,
          httpStatus: 404,
        ).toString(),
        'SubscriptionFailure(notFound, http 404)',
      );
    });
  });
}
