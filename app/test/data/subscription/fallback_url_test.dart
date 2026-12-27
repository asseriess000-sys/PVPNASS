import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/provider_defaults.dart';
import 'package:pvpnass/data/settings/routing_import.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/subscription/unsupported_link.dart';

const _origin = 'https://panel.example.invalid';
const _main = '$_origin/main.txt';
const _reserve = '$_origin/alternative?format=plain&edition=2';
const _manual = '$_origin/custom.txt';
const _node = 'socks://fixture.invalid:1080#Demo';
const _other = 'https://another.invalid/elsewhere';

String _payload(String name) => base64Url.encode(
  utf8.encode(
    jsonEncode({
      'Name': name,
      'ProxySites': ['full:media.test'],
      'Geoipurl': 'https://geo.invalid/list',
    }),
  ),
);

String _fragment(String alt) =>
    '$_main#Demo?view=1&fallback-url=${Uri.encodeComponent(alt)}';

ResponseBody _answer({
  int status = 200,
  String body = _node,
  Map<String, String> headers = const {},
}) => ResponseBody.fromString(
  body,
  status,
  headers: {
    'content-type': ['text/plain'],
    for (final entry in headers.entries) entry.key: [entry.value],
  },
);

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

final class _PublicAdapter extends _Adapter implements PublicFallbackAdapter {
  _PublicAdapter(super.reply);
}

Matcher _error(SubscriptionFailureCode code) =>
    throwsA(isA<SubscriptionFailure>().having((e) => e.code, 'code', code));

void main() {
  test('only distinct HTTPS URLs on the exact origin are eligible', () {
    expect(FallbackUrl.resolve(_main, _reserve), Uri.parse(_reserve));
    expect(
      FallbackUrl.resolve(_main, 'https://PANEL.EXAMPLE.INVALID:443/new'),
      Uri.parse('$_origin/new'),
    );
    expect(
      FallbackUrl.resolve('$_origin:8443/list', '$_origin:8443/other'),
      isNotNull,
    );
    expect(FallbackUrl.domain('https://[::1]:8443/list'), '[::1]:8443');
    expect(FallbackUrl.domain('$_main?format=raw'), 'panel.example.invalid');
    for (final alt in [
      null,
      '',
      _main,
      '$_main#',
      _other,
      '/relative',
      '//panel.example.invalid/alt',
      'http://panel.example.invalid/alt',
      'https://sub.panel.example.invalid/alt',
      'https://panel.example.invalid.another.invalid/alt',
      '$_origin:8443/new',
      '$_origin:0/new',
      '$_origin:65536/new',
      '$_origin:/new',
      'https://@panel.example.invalid/new',
      'https://abc@panel.example.invalid/new',
      'https://p%61nel.example.invalid/new',
      '$_reserve#other',
      '$_origin/bad%',
      '$_origin/line%0d%0a',
      '$_origin/line%00',
      '$_origin/back%5Cslash',
      '$_origin/a\\b',
      '$_origin/\tpath',
      '$_origin/a b',
      '$_origin/a\nb',
      '$_origin/${'a' * 8192}',
    ]) {
      expect(FallbackUrl.resolve(_main, alt), isNull);
    }
    for (final main in [
      'http://panel.example.invalid/list',
      'https://@panel.example.invalid/list',
      '$_origin:8443/list',
    ]) {
      expect(FallbackUrl.resolve(main, _reserve), isNull);
    }
    expect(FallbackUrl.active(_main, 'unexpected:$_reserve'), isNull);
    expect(
      FallbackUrl.active(_main, FallbackUrl.manual(Uri.parse(_other))),
      isNull,
    );
  });

  test('fragment is decoded once and never becomes the visible label', () {
    final url = _fragment(_reserve);
    expect(FallbackUrl.fromFragment(url), Uri.parse(_reserve));
    expect(FallbackUrl.primary(url), _main);
    expect(FallbackUrl.primary('$_main#Demo'), '$_main#Demo');
    expect(
      FallbackUrl.fromFragment(_fragment(Uri.encodeComponent(_reserve))),
      isNull,
    );
    expect(FallbackUrl.fromFragment('$url&Fallback-Url='), isNull);
    expect(FallbackUrl.fromFragment(_fragment(_other)), isNull);
    expect(FallbackUrl.primary('$_main#fallback-url=malformed'), _main);
    for (final input in [
      'happ://add/$url',
      'pvpnass://add?url=${Uri.encodeComponent(_main)}#${url.split('#').last}',
    ]) {
      for (final parser in [
        ImportService.singleSubscription,
        ImportService.analyze,
      ]) {
        final imported = (parser(input) as ImportSubscriptions).links.single;
        expect(imported.name, 'Demo');
        expect(imported.toString(), isNot(contains('alternative')));
        expect(FallbackUrl.fromFragment(imported.url), Uri.parse(_reserve));
      }
    }
    final malformed = ImportService.singleSubscription(
      'happ://add/$_main#fallback-url=${Uri.encodeComponent(_reserve)}',
    ) as ImportSubscriptions;
    expect(malformed.links.single.name, isNull);
    expect(
      SubscriptionHeaders.parse({
        'profile-title': url,
        'content-disposition': 'attachment; filename="$_manual"',
      }).displayTitle,
      isNull,
    );
  });

  late Future<ResponseBody> Function(RequestOptions) response;
  final requests = <RequestOptions>[];
  SubscriptionClient client({
    List<Duration> retry = const [],
    bool android = false,
    bool checked = true,
  }) => SubscriptionClient(
    appVersion: '1.0.8',
    osName: android ? 'Android' : 'Windows',
    identity: () async => const DeviceIdentity(
      hwid: 'synthetic',
      os: 'Example',
      osVersion: '0',
      model: 'Demo',
    ),
    options: SubscriptionClientOptions(retryDelays: retry),
    directAdapter: (_) {
      Future<ResponseBody> send(RequestOptions options) async {
        requests.add(options);
        return await response(options);
      }

      return checked ? _PublicAdapter(send) : _Adapter(send);
    },
  );
  List<Uri> urls() => requests.map((r) => r.uri).toList();
  setUp(() {
    requests.clear();
    response = (_) async => _answer();
  });

  test('an approved backup binds to its HTTPS source and cannot come from an old setting', () {
    final approved = ConfirmedFallback.prepare(_main, _other)!;
    expect(approved.source, 'panel.example.invalid');
    expect(approved.destination, 'another.invalid');
    expect(approved.stored, isNot(contains('main.txt')));
    expect(
      ConfirmedFallback.read(_main, approved.stored)?.destination,
      approved.destination,
    );
    expect(ConfirmedFallback.read(_manual, approved.stored), isNull);
    expect(approved.forPrimary(Uri.parse(_manual)), isNull);
    expect(FallbackUrl.fromFragment(_fragment(_other)), isNull);
    expect(FallbackUrl.active(_main, approved.stored), isNull);
    for (final tag in [
      FallbackUrl.imported,
      FallbackUrl.provider,
      FallbackUrl.manual,
    ]) {
      expect(ConfirmedFallback.read(_main, tag(Uri.parse(_other))), isNull);
    }
    for (final candidate in [
      _main,
      _reserve,
      '$_other#note',
      'http://another.invalid/list',
      'https://u@another.invalid/list',
      'https://another.invalid:8443/list',
      'https://127.0.0.1/list',
      'https://[::1]/list',
      'https://router.local/list',
      'https://router.home.arpa/list',
      'https://vpn/list',
      'https://xn--bad.invalid/list',
      'https://another.invalid/%0a',
      'https://another.invalid/привет',
      'https://another.invalid/\u202e',
      'https://another.invalid',
    ]) {
      expect(ConfirmedFallback.prepare(_main, candidate), isNull);
    }
  });

  test('an alternate host cannot receive a nested URL or the primary token', () {
    const main = '$_main?token=primary-only';
    for (final target in [
      '$_other?backup=primary-only',
      '$_other?next=${Uri.encodeQueryComponent(main)}',
      '$_other?next=${Uri.encodeQueryComponent(Uri.encodeQueryComponent(main))}',
    ]) {
      expect(ConfirmedFallback.prepare(main, target), isNull);
    }
    expect(
      ConfirmedFallback.prepare(main, '$_other?token=separate'),
      isNotNull,
    );
  });

  test('a different domain gets a single checked request without device or panel identifiers', () async {
    const main = '$_main?token=primary-only';
    const alternative = '$_other?backup=separate';
    final approval = ConfirmedFallback.prepare(main, alternative)!;
    response = (r) async => r.uri == Uri.parse(main)
        ? _answer(status: 503)
        : _answer(
            headers: {
              'fallback-url': _reserve,
              'etag': '"external"',
              'support-url': 'https://another.invalid/support',
              'profile-title': 'Unknown',
            },
          );
    final result = await client(android: true).fetch(
      main,
      userAgentOverride: 'Personal',
      ifNoneMatch: '"primary-tag"',
      crossOrigin: approval,
      mayFallback: () async => true,
    );
    expect(result.externalFallback, isTrue);
    expect(result.viaFallback, isTrue);
    expect(result.metadata.title, isNull);
    expect(result.metadata.supportUrl, isNull);
    expect(result.fallback, isNull);
    expect(result.etag, isNull);
    expect(urls(), [main, alternative].map(Uri.parse));
    expect(requests.first.headers['x-hwid'], 'synthetic');
    expect(requests.first.headers['If-None-Match'], '"primary-tag"');
    expect(requests.first.extra, isNot(contains('publicFallback')));
    expect(requests.last.extra['publicFallback'], isTrue);
    expect(requests.last.followRedirects, isFalse);
    expect(requests.last.headers, {
      'User-Agent': 'PVPNASS/1 (Android)',
      'Accept': '*/*',
    });
  });

  test('without Android, checked DNS or recent consent an external request never starts', () async {
    final approval = ConfirmedFallback.prepare(_main, _other)!;
    response = (_) async => _answer(status: 503);
    for (final (android, checked, allow) in <(bool, bool, bool?)>[
      (false, true, true),
      (true, false, true),
      (true, true, null),
      (true, true, false),
    ]) {
      requests.clear();
      await expectLater(
        client(android: android, checked: checked).fetch(
          _main,
          crossOrigin: approval,
          mayFallback: allow == null ? null : () async => allow,
        ),
        throwsA(isA<SubscriptionFailure>()),
      );
      expect(urls(), [Uri.parse(_main)]);
    }
    requests.clear();
    response = (r) async => r.uri == Uri.parse(_main)
        ? _answer(status: 503)
        : _answer(status: 302, headers: {'location': _manual});
    await expectLater(
      client(android: true)
          .fetch(_main, crossOrigin: approval, mayFallback: () async => true),
      _error(SubscriptionFailureCode.invalidUrl),
    );
    expect(urls(), [_main, _other].map(Uri.parse));
  });

  test(
    'temporary error gets one exact backup request after ordinary retries',
    () async {
      response = (request) async => request.uri.path == '/main.txt'
          ? _answer(status: 503)
          : _answer(
              headers: {'fallback-url': _manual, 'profile-title': 'Demo'},
            );
      final result = await client(retry: [Duration.zero])
          .fetch(_fragment(_reserve), userAgentOverride: 'Demo-UA');
      expect(urls(), [_main, _main, _reserve].map(Uri.parse));
      expect(requests.every((r) => !r.followRedirects), isTrue);
      expect(requests.every((r) => r.headers['x-hwid'] == 'synthetic'), isTrue);
      expect(
        requests.every((r) => r.headers['User-Agent'] == 'Demo-UA'),
        isTrue,
      );
      expect(result.viaFallback, isTrue);
      expect(result.fallback, isNull);
      expect(result.additionalFormat, isNull);
      expect(result.parsed.nodes, hasLength(1));
      expect(result.metadata.toString(), isNot(contains('alternative')));
    },
  );

  test(
    'backup never retries, follows a redirect, or derives a second format',
    () async {
      for (final status in [503, 301, 302, 307, 308]) {
        requests.clear();
        response = (request) async => request.uri.path == '/main.txt'
            ? _answer(status: 502)
            : _answer(status: status, headers: {'location': _other});
        await expectLater(
          client(retry: [Duration.zero])
              .fetch(_main, fallbackUrl: _reserve, sendHwid: false),
          _error(
            status == 503
                ? SubscriptionFailureCode.serverError
                : SubscriptionFailureCode.invalidUrl,
          ),
        );
        expect(urls(), [_main, _main, _reserve].map(Uri.parse));
        expect(requests.every((r) => !r.headers.containsKey('x-hwid')), isTrue);
      }
    },
  );

  test('the original path and query are not appended to the backup', () async {
    response = (r) async => r.uri.path == '/main.txt'
        ? throw DioException(
            requestOptions: r,
            type: DioExceptionType.connectionTimeout,
          )
        : _answer();
    final result = await client().fetch(
      '$_main?format=plain',
      fallbackUrl: _manual,
    );
    expect(result.viaFallback, isTrue);
    expect(requests.last.uri, Uri.parse(_manual));
  });

  test('untrusted origin, refusal, expiry and cancellation never trigger a backup GET', () async {
    for (final (status, headers, alt) in <(int, Map<String, String>, String)>[
      (401, {}, _reserve),
      (403, {}, _reserve),
      (404, {}, _reserve),
      (410, {}, _reserve),
      (429, {}, _reserve),
      (502, {}, _other),
      (503, {'x-hwid-limit': '1'}, _reserve),
      (500, {'x-hwid-not-supported': 'true'}, _reserve),
      (503, {'subscription-userinfo': 'expire=1'}, _reserve),
    ]) {
      requests.clear();
      response = (_) async => _answer(status: status, headers: headers);
      await expectLater(
        client().fetch(_main, fallbackUrl: alt),
        throwsA(isA<SubscriptionFailure>()),
      );
      expect(urls(), [Uri.parse(_main)]);
    }
    for (final type in [
      DioExceptionType.badCertificate,
      DioExceptionType.cancel,
    ]) {
      requests.clear();
      response = (r) async => throw DioException(requestOptions: r, type: type);
      await expectLater(
        client().fetch(_fragment(_reserve)),
        throwsA(isA<SubscriptionFailure>()),
      );
      expect(urls(), [Uri.parse(_main)]);
    }
    requests.clear();
    response = (_) async => _answer(status: 502);
    final token = CancelToken();
    await expectLater(
      client().fetch(
        _main,
        fallbackUrl: _reserve,
        cancelToken: token,
        mayFallback: () async {
          token.cancel();
          return true;
        },
      ),
      _error(SubscriptionFailureCode.cancelled),
    );
    expect(urls(), [Uri.parse(_main)]);
  });

  test(
    'original redirect cannot pass custom headers or appoint a backup',
    () async {
      response = (request) async => request.uri.path == '/main.txt'
          ? _answer(status: 302, headers: {'location': _other})
          : _answer(headers: {'fallback-url': _reserve});
      final result = await client().fetch(_main, userAgentOverride: 'Demo-UA');
      expect(result.fallback, isNull);
      expect(requests.last.headers['User-Agent'], isNot('Demo-UA'));
      expect(requests.last.headers.containsKey('x-hwid'), isFalse);
      expect(urls(), [_main, _other].map(Uri.parse));
    },
  );

  test('HTTP, comments, base64 and the large-body isolate return separate directives', () async {
    const body = '#fallback-url: $_reserve\n#dont-use-filter: 1\n$_node';
    for (final answer in [
      _answer(headers: {'FaLLbACK-URL': _reserve, 'DONT-USE-FILTER': 'true'}),
      _answer(body: body),
      _answer(body: base64.encode(utf8.encode(body))),
      _answer(body: '#${'a' * 66000}\n$body'),
    ]) {
      response = (_) async => answer;
      final r = await client().fetch(_main);
      expect(r.fallback, Uri.parse(_reserve));
      expect(r.filterDisabled, isTrue);
      expect(r.parsed.nodes, hasLength(1));
      expect(r.parsed.failures, isEmpty);
      expect(r.parsed.toString(), isNot(contains('alternative')));
    }
    response = (_) async => _answer(
      headers: {'fallback-url': _manual, 'dont-use-filter': 'yes'},
      body: '#fallback-url: $_reserve\n#dont-use-filter: 0\n$_node',
    );
    final r = await client().fetch(_main);
    expect(r.fallback, isNull);
    expect(r.filterDisabled, isFalse);
  });

  test('inline metadata works for plain, Base64 and JSON lists without extra downloads', () async {
    final title = base64.encode(utf8.encode('Пример'));
    final info = base64.encode(utf8.encode('Привет\nВторая строка'));
    final comments =
        '#PROFILE-title: base64:$title\n'
        '#profile-update-interval: 3\n#announce: base64:$info\n'
        '#support-url: https://support.invalid/contact\n#homepage: https://support.invalid/\n'
        '#subscription-refill-date: 1767225600\n'
        '#subscription-userinfo: upload=1; download=2; total=10; expire=0\n'
        '#hide-url: yes\n#hide-check: 1\n';
    for (final body in [
      '$comments$_node',
      base64.encode(utf8.encode('$comments$_node')),
      comments + base64.encode(utf8.encode(_node)),
      comments + jsonEncode([_node]),
      comments +
          jsonEncode({
            'links': [_node],
          }),
      '#${'a' * 66000}\n$comments$_node',
    ]) {
      requests.clear();
      response = (_) async => _answer(body: body);
      final r = await client().fetch(_main);
      expect(r.parsed.nodes, hasLength(1));
      expect(r.parsed.failures, isEmpty);
      expect(r.metadata.title, 'Пример');
      expect(r.metadata.updateIntervalHours, 3);
      expect(r.metadata.announce, 'Привет\nВторая строка');
      expect(r.metadata.supportUrl, 'https://support.invalid/contact');
      expect(r.metadata.webPageUrl, 'https://support.invalid/');
      expect(r.metadata.refillAt, DateTime.utc(2026));
      expect(r.metadata.traffic!.remainingBytes, 7);
      expect(r.hideUrl, isTrue);
      expect(r.hideCheck, isTrue);
      expect(urls(), [Uri.parse(_main)]);
    }
  });

  test(
    'HTTP overrides comments while a JSON privacy request remains independent',
    () async {
      response = (_) async => _answer(
        headers: {
          'subscription-name': 'Header',
          'profile-update-interval': '9',
          'homepage': 'https://main.invalid/',
          'hide-url': 'false',
          'hide-check': 'no',
        },
        body:
            '#profile-title: File\n#profile-update-interval: 2\n'
            '#profile-web-page-url: https://body.invalid/\n'
            '#hide-url: 1\n#hide-check: true\n$_node',
      );
      final r = await client().fetch('$_origin/json');
      expect(r.metadata.title, 'Header');
      expect(r.metadata.updateIntervalHours, 9);
      expect(r.metadata.webPageUrl, 'https://main.invalid/');
      expect(r.hideUrl, isFalse);
      expect(r.hideCheck, isFalse);
      final wrapper = jsonEncode({
        'hide_url': true,
        'hide_check': 1,
        'links': [_node],
      });
      response = (_) async => _answer(body: wrapper);
      final hidden = await client().fetch(_main);
      expect(hidden.hideUrl, isTrue);
      expect(hidden.hideCheck, isTrue);
      response = (_) async => _answer(
        body: wrapper,
        headers: {'hide-check': '0', 'hide-url': 'no'},
      );
      final mixed = await client().fetch(_main);
      expect(mixed.hideUrl, isTrue);
      expect(mixed.hideCheck, isFalse);
      response = (_) async => _answer(
        body: jsonEncode({
          'hide_url': false,
          'links': [_node],
        }),
        headers: {'hide-url': 'YES'},
      );
      expect((await client().fetch(_main)).hideUrl, isTrue);
    },
  );

  test(
    'an untrusted list cannot change transport, HWID, or leak directive values',
    () async {
      response = (_) async => _answer(
        body:
            '#profile-title: $_reserve\n#announce: $_reserve\n'
            '#support-url: javascript:show()\n#homepage: https://user@example.invalid/x\n'
            '#routing: off\n#x-hwid-not-supported: true\n#new-domain: another.invalid\n'
            '#profile-update-interval: 9${'9' * 50}\n$_node',
      );
      final r = await client().fetch(_main, sendHwid: false);
      expect(r.metadata.title, isNull);
      expect(r.metadata.announce, isNull);
      expect(r.metadata.supportUrl, isNull);
      expect(r.metadata.webPageUrl, isNull);
      expect(r.metadata.routing, isNull);
      expect(r.metadata.updateIntervalHours, isNull);
      expect(r.metadata.hwid.notSupported, isFalse);
      expect(urls(), [Uri.parse(_main)]);
      expect(requests.single.headers['x-hwid'], isNull);
      response = (_) async =>
          _answer(body: '#subscription-userinfo: expire=1\n');
      await expectLater(
        client().fetch(_main),
        _error(SubscriptionFailureCode.expired),
      );
    },
  );

  test(
    'website and support cannot expose private endpoints in card metadata',
    () async {
      response = (_) async => _answer(
        body:
            '#fallback-url: $_reserve\n#homepage: $_main#help\n'
            '#support-url: $_reserve\n$_node',
      );
      final first = await client().fetch(_main);
      expect(first.fallback, Uri.parse(_reserve));
      expect(first.metadata.supportUrl, isNull);
      expect(first.metadata.webPageUrl, isNull);
      response = (_) async => _answer(
        body:
            '#announce-url: $_manual\n#support-url: $_manual?contact=1\n$_node',
      );
      final direct = await client().fetch(_main, fallbackUrl: _manual);
      expect(direct.extras.announcement, isNull);
      expect(direct.metadata.supportUrl, isNull);
      response = (r) async => r.uri.path == '/main.txt'
          ? _answer(status: 503)
          : _answer(headers: {'homepage': _main, 'support-url': _manual});
      final second = await client().fetch(_main, fallbackUrl: _manual);
      expect(second.metadata.supportUrl, isNull);
      expect(second.metadata.webPageUrl, isNull);
    },
  );

  test(
    'embedded directives in mixed plain and base64 lists are not servers',
    () async {
      final title = base64Encode(utf8.encode('Demo\nLine 1\nLine 2'));
      final route = _payload('Office');
      final mixed = [
        '#profile-title: base64:$title',
        '#support-email: support+help@panel.example.invalid',
        '#announce-url: https://news.example.invalid/releases',
        'happ://routing/onadd/$route',
        'incy://autorouting/add/$_other',
        _node,
        '://routing/${_payload("Travel")}',
        'incy://routing/off',
      ].join('\n');
      for (final body in [mixed, base64Encode(utf8.encode(mixed))]) {
        response = (_) async => _answer(body: body);
        final r = await client().fetch(_main);
        expect(r.parsed.nodes, hasLength(1));
        expect(r.parsed.failures, isEmpty);
        expect(r.metadata.title, 'Demo');
        expect(r.metadata.routing, isNull);
        expect(r.extras.description, 'Line 1\nLine 2');
        expect(r.extras.email, 'support+help@panel.example.invalid');
        expect(r.extras.announcement?.host, 'news.example.invalid');
        expect(r.extras.skippedRoutes, isTrue);
        expect(r.extras.encode(), isNot(contains(_other)));
        final first = RoutingImport.parse(r.extras.routes.first);
        expect(first.name, 'Office');
        expect(first.activateRequested, isTrue);
        expect(RoutingImport.parse(r.extras.routes.last).name, 'Travel');
      }
      expect(urls(), [Uri.parse(_main), Uri.parse(_main)]);
    },
  );

  test(
    'Android caches HTTPS routing proposals without a second request',
    () async {
      const github = 'https://github.com/account/repo/blob/main/rules.json';
      const raw =
          'https://raw.githubusercontent.com/account/repo/main/rules.json';
      for (final (header, offer, expected) in [
        (
          'routing',
          '$_origin/office.deeplink',
          'routing/add/$_origin/office.deeplink',
        ),
        (
          'autorouting',
          'incy://autorouting/onadd/$github',
          'autorouting/onadd/$raw',
        ),
        ('routing', 'happ://routing/add/$raw', 'routing/add/$raw'),
      ]) {
        requests.clear();
        response = (_) async => _answer(headers: {header: offer});
        final result = await client(android: true).fetch(_main);
        expect(urls(), [Uri.parse(_main)]);
        final extra = result.extras;
        expect(extra.hint, 'provider1:r');
        expect(extra.routes, ['pvpnass://$expected']);
        expect(extra.encode(), isNot(contains(_main)));
        final cached = ProviderExtras.restore(extra.encode(), extra.hint);
        expect(cached?.routes, extra.routes);
        expect(
          ProviderExtras.restore(
            jsonEncode({'routes': extra.routes}),
            extra.hint,
          ),
          isNull,
        );
      }
    },
  );

  test(
    'a body line, redirect or reserve cannot suggest a remote download',
    () async {
      const command = 'incy://autorouting/onadd/$_origin/rules.json';
      for (final body in ['#autorouting: $command', command]) {
        response = (_) async => _answer(body: '$body\n$_node');
        expect(
          (await client(android: true).fetch(_main)).extras.routes,
          isEmpty,
        );
      }
      response = (_) async => _answer(headers: {'routing': command});
      expect((await client().fetch(_main)).extras.routes, isEmpty);
      expect(
        (await client(android: true).fetch('http://panel.example.invalid/main'))
            .extras
            .routes,
        isEmpty,
      );
      for (final redirect in [true, false]) {
        requests.clear();
        response = (request) async => request.uri == Uri.parse(_main)
            ? _answer(
                status: redirect ? 302 : 503,
                headers: {'location': _manual},
              )
            : _answer(headers: {'routing': command});
        final result = await client(android: true).fetch(_fragment(_manual));
        expect(urls(), [Uri.parse(_main), Uri.parse(_manual)]);
        expect(result.extras.routes, isEmpty);
      }
    },
  );

  test('an unsafe offer does not hide the rest of the subscription', () async {
    const private = '$_origin/personalId123/account.txt?token=subscriptionKey';
    for (final (owner, link) in [
      (_main, 'https://127.0.0.1/file.json'),
      (_main, 'https://other.invalid/file.json'),
      (_main, 'https://raw.githubusercontent.com/file.json'),
      (_main, '$_origin/other.json?token=value'),
      (_main, '$_origin/other.json#fragment'),
      (_main, '$_origin:444/other.json'),
      (_main, 'http://panel.example.invalid/other.json'),
      (private, '$_origin/other-subscriptionKey.json'),
      (
        private,
        'https://raw.githubusercontent.com/account/repo/main/personalId123.json',
      ),
      (
        'https://127.0.0.1/file.txt',
        'https://raw.githubusercontent.com/account/repo/main/file.json',
      ),
    ]) {
      requests.clear();
      response = (_) async =>
          _answer(headers: {'autorouting': 'incy://autorouting/onadd/$link'});
      final result = await client(android: true).fetch(owner);
      expect(result.parsed.nodes, hasLength(1));
      expect(result.extras.routes, isEmpty);
      expect(result.extras.skippedRoutes, isTrue);
      expect(urls(), [Uri.parse(owner)]);
    }
  });

  test('HTTP overrides body routing and contacts and supports a separate description', () async {
    final route = _payload('Header');
    final text = base64Encode(utf8.encode('Provider notes\n$_other'));
    for (final value in [
      route,
      'base64:$route',
      '://routing/add/$route',
      'incy://autorouting/onadd/$route',
      'pvpnass://routing/add/${Uri.encodeComponent(route)}',
      'incy://onadd/$route',
    ]) {
      response = (_) async => _answer(
        headers: {
          'support-email': 'primary@example.invalid',
          'profile-description': 'base64:$text',
          'announce-url': 'https://example.invalid/news',
          'routing': value,
        },
        body:
            '#support-email: other@example.invalid\n#announce-url: $_manual\n'
            '#autorouting: $_other\n#routing: off\n'
            'incy://routing/add/${_payload("Body")}\n$_node',
      );
      final r = await client().fetch(_main);
      expect(r.extras.email, 'primary@example.invalid');
      expect(r.extras.announcement?.host, 'example.invalid');
      expect(r.extras.description, 'Provider notes');
      expect(r.extras.skippedRoutes, isFalse);
      expect(RoutingImport.parse(r.extras.routes.single).name, 'Header');
      expect(r.metadata.toString(), isNot(contains(route)));
    }
    expect(urls().every((url) => url == Uri.parse(_main)), isTrue);
  });

  test(
    'contacts cannot add recipients, URI headers or untrusted protocols',
    () {
      for (final address in [
        'x@z.invalid,b@z.invalid',
        'x@y.invalid?subject=private',
        'mailto:x@y.invalid',
        'a@b.invalid\r\nBcc: other@z.invalid',
        'a%0dcc@domain.invalid',
        'a@b.invalid#subject',
        'a..b@y.invalid',
        'a@no-dot',
        'a@example.invalid\u202e',
      ]) {
        expect(ProviderExtras.parse(email: address).email, isNull);
      }
      for (final link in [
        _main,
        '$_main?query=1',
        '$_main#fragment',
        'http://example.invalid/',
        'https://user@example.invalid/news',
        'https://example.invalid:9999/',
        'https://example.invalid/%0a',
        'file://example.invalid',
        'https://127.0.0.1/news',
        'javascript:example()',
        'https://localhost/',
      ]) {
        expect(
          ProviderExtras.parse(
            announcement: link,
            privateUrls: [Uri.parse(_main)],
          ).announcement,
          isNull,
        );
      }
      expect(ProviderExtras.restore('not-json', 'provider1:r'), isNull);
      expect(
        ProviderExtras.restore('{"email":"nobody"}', 'provider1:i'),
        isNull,
      );
      expect(ProviderExtras.actions(_other).info, isFalse);
      expect(
        ProviderExtras.actions('happ://routing/onadd/test').routing,
        isFalse,
      );
    },
  );

  test(
    'external, off and oversized directives preserve servers without fetching',
    () async {
      for (final command in [
        '#routing: off',
        'incy://routing/off',
        'incy://routing/onadd/$_other',
        '://autorouting/add/${Uri.encodeComponent(_other)}',
        '://onadd/$_other',
        '#autorouting: $_other',
        '#routing: ${'a' * (ProviderExtras.maxInput + 1)}',
      ]) {
        response = (_) async =>
            _answer(body: '$command\n#profile-description: ignored\n$_node');
        final r = await client().fetch(_main);
        expect(r.extras.encode(), isNull);
        expect(r.extras.skippedRoutes, isTrue);
        expect(r.parsed.failures, isEmpty);
        expect(r.parsed.nodes, hasLength(1));
      }
      expect(urls(), List.filled(7, Uri.parse(_main)));
      final limit = ProviderExtras.parse(
        routing: [for (var i = 0; i < 6; i++) _payload('Profile $i')],
      );
      expect(limit.routes, hasLength(ProviderExtras.maxRoutes));
      expect(limit.skippedRoutes, isTrue);
    },
  );

  group('database and secure store', () {
    late AppDatabase db;
    late SubscriptionRepository repo;
    late InMemorySecureStore secrets;
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      secrets = InMemorySecureStore();
      await db.settingsDao.put('subs.hwid', 'off');
      repo = SubscriptionRepository(db: db, secrets: secrets, client: client());
    });

    Future<SubscriptionRow> add([String url = _main]) async {
      final result = await repo.add(url, name: url);
      return (await db.subscriptionsDao.byId(result.subscriptionId))!;
    }

    test('unsupported schemes survive a subscription preview, not a damaged refresh', () async {
      repo = SubscriptionRepository(
        db: db,
        secrets: secrets,
        client: client(android: true),
      );
      const bad =
          'tuic://hidden@host.invalid:443\nssr://private\nhysteria://demo.invalid:80?auth=hidden';
      response = (_) async => _answer(body: bad);
      Future<void> rejects(
        Future<Object?> action,
        SubscriptionFailureCode code,
      ) async {
        await expectLater(
          action,
          throwsA(
            isA<SubscriptionFailure>()
                .having((error) => error.code, 'code', code)
                .having(
                  (error) => error.unsupported,
                  'protocols',
                  UnsupportedLink.values.toSet(),
                )
                .having(
                  (error) => error.toString(),
                  'masked',
                  isNot(contains('hidden')),
                ),
          ),
        );
      }

      await rejects(repo.add(_main), SubscriptionFailureCode.noServers);
      expect(await db.subscriptionsDao.all(), isEmpty);
      response = (_) async => _answer(body: '$_node\n$bad');
      final result = await repo.add(_main);
      expect(result.accepted, 1);
      expect(result.skipped, [2, 3, 4]);
      expect(result.unsupported, UnsupportedLink.values.toSet());
      final id = result.subscriptionId;
      final before = await db.serverNodesDao.bySubscription(id);
      await rejects(repo.refresh(id), SubscriptionFailureCode.damagedRefresh);
      expect(await db.serverNodesDao.bySubscription(id), before);
    });

    test('a second site requires new consent and cannot replace primary metadata or the main URL', () async {
      repo = SubscriptionRepository(
        db: db,
        secrets: secrets,
        client: client(android: true),
      );
      response = (_) async => _answer(
        headers: {
          'profile-title': 'Original',
          'profile-update-interval': '18',
          'support-url': '$_origin/help',
          'dont-use-filter': '1',
        },
      );
      final row = await add();
      final key = FallbackUrl.key(row.urlSecretKey);
      requests.clear();
      await expectLater(
        repo.setFallback(row, address: _other),
        _error(SubscriptionFailureCode.invalidUrl),
      );
      await expectLater(
        repo.setFallback(
          row,
          address: _other,
          confirmHost: (first, second) async {
            expect(first, 'panel.example.invalid');
            expect(second, 'another.invalid');
            return false;
          },
        ),
        _error(SubscriptionFailureCode.cancelled),
      );
      expect(await secrets.contains(key), isFalse);
      await expectLater(
        repo.setFallback(
          row,
          address: _other,
          confirmHost: (_, _) async {
            await repo.setFallback(row, disable: true);
            return true;
          },
        ),
        _error(SubscriptionFailureCode.cancelled),
      );
      expect(await secrets.read(key), FallbackUrl.disabled);
      await repo.setFallback(
        row,
        address: _other,
        confirmHost: (_, _) async => true,
      );
      expect((await repo.fallbackStatus(row)).otherDomain, 'another.invalid');
      expect((await repo.fallbackStatus(row)).mode, FallbackMode.manual);
      expect(requests, isEmpty);
      response = (request) async => request.uri == Uri.parse(_main)
          ? _answer(status: 503)
          : _answer(
              headers: {
                'profile-title': 'Unknown',
                'profile-update-interval': '1',
                'fallback-url': _manual,
              },
            );
      final result = await repo.refresh(row.id);
      expect(result.viaFallback, isTrue);
      expect(urls(), [_main, _other].map(Uri.parse));
      final saved = (await db.subscriptionsDao.byId(row.id))!;
      expect(saved.name, row.name);
      expect(saved.updateIntervalHours, 18);
      expect(saved.supportUrl, row.supportUrl);
      expect(
        await db.settingsDao.get(SubscriptionHeaders.filterKey(row.id)),
        'on',
      );
      expect(
        (await db.settingsDao.all()).toString(),
        isNot(contains('another.invalid')),
      );
      expect(await repo.urlOf(row.id), _main);
      expect((await repo.fallbackStatus(row)).otherDomain, 'another.invalid');
      requests.clear();
      response = (_) async {
        await repo.setFallback(row, disable: true);
        return _answer(status: 503);
      };
      await expectLater(
        repo.refresh(row.id),
        _error(SubscriptionFailureCode.cancelled),
      );
      expect(urls(), [Uri.parse(_main)]);
      expect((await repo.fallbackStatus(row)).otherDomain, isNull);
    });

    test(
      'only HTTP may suggest order or provide a short expiry notice',
      () async {
        final encoded = base64Encode(utf8.encode('Продлите подписку'));
        response = (_) async => _answer(
          headers: {
            'SORT-ORDER': 'Name',
            'Expiry-Banner-Text': 'base64:$encoded',
            'Expiry-Banner-Button-URL': _other,
            'subscription-userinfo': 'expire=2000000000',
          },
        );
        final row = await add();
        final personal = ServerSort.forSubscription(row.id);
        final recommendation = ServerSort.recommendation(row.id);
        final expiry = SubscriptionHeaders.expiryKey(row.id);
        expect(
          await db.settingsDao.get(recommendation),
          ServerSort.alphabet.value,
        );
        expect(await db.settingsDao.get(expiry), 'Продлите подписку');
        expect(
          (await db.settingsDao.all()).toString(),
          isNot(contains(_other)),
        );
        expect(await db.settingsDao.get(personal), isNull);
        expect(await db.settingsDao.get(ServerSort.key), isNull);
        await db.settingsDao.put(personal, ServerSort.provider.value);
        response = (_) async => _answer(
          headers: {
            'sort-order': 'ping',
            'expiry-banner-text': _other,
            'subscription-userinfo': 'expire=2000000000',
          },
        );
        await repo.refresh(row.id);
        expect(await db.settingsDao.get(personal), ServerSort.provider.value);
        expect(
          await db.settingsDao.get(recommendation),
          ServerSort.latency.value,
        );
        expect(await db.settingsDao.get(expiry), isNull);
        response = (_) async => _answer(
          body: '#sort-order: name\n#expiry-banner-text: Ignored\n$_node',
          headers: {'subscription-userinfo': 'expire=2000000000'},
        );
        await repo.refresh(row.id);
        expect(await db.settingsDao.get(recommendation), isNull);
        expect(await db.settingsDao.get(expiry), isNull);
        response = (_) async => _answer(
          headers: {
            'sort-order': 'none',
            'expiry-banner-text': 'Unknown expiry',
          },
        );
        await repo.refresh(row.id);
        expect(
          await db.settingsDao.get(recommendation),
          ServerSort.provider.value,
        );
        expect(await db.settingsDao.get(expiry), isNull);
        await repo.remove(row.id);
        expect(await db.settingsDao.get(recommendation), isNull);
        expect(await db.settingsDao.get(personal), isNull);
        // Три ответа со статистикой запускают уже существующий поиск
        // профиля Xray. Новые поля сами запросов не добавляют.
        expect(urls(), [
          for (var i = 0; i < 3; i++) ...[
            Uri.parse(_main),
            Uri.parse('$_main/json'),
          ],
          Uri.parse(_main),
        ]);
      },
    );

    test(
      'expiry reminders start at 72 hours and never extend the subscription',
      () {
        final now = DateTime.utc(2026, 12, 21, 14);
        expect(SubscriptionHeaders.showExpiry(null, now), isFalse);
        expect(
          SubscriptionHeaders.showExpiry(
            now.add(const Duration(hours: 73)),
            now,
          ),
          isFalse,
        );
        expect(
          SubscriptionHeaders.showExpiry(
            now.add(const Duration(hours: 72)),
            now,
          ),
          isTrue,
        );
        expect(SubscriptionHeaders.showExpiry(now, now), isTrue);
        expect(
          SubscriptionHeaders.showExpiry(
            now.subtract(const Duration(days: 1)),
            now,
          ),
          isTrue,
        );
        expect(ServerSort.fromHeader('name, ping'), isNull);
        expect(ServerSort.fromHeader('random'), isNull);
      },
    );

    test(
      'Android proposals belong to the current HTTPS response only',
      () async {
        repo = SubscriptionRepository(
          db: db,
          secrets: secrets,
          client: client(android: true),
        );
        response = (_) async => _answer(
          headers: {
            'sort-order': 'name',
            'profile-update-interval': '24',
            'fallback-url': _manual,
          },
        );
        final row = await add();
        final key = ProviderDefaults.key(row.id);
        expect(await db.settingsDao.get(key), '{"sort":"1","hours":24}');
        expect(
          await db.settingsDao.get(ServerSort.forSubscription(row.id)),
          isNull,
        );
        response = (request) async => request.uri.path == '/main.txt'
            ? _answer(status: 503)
            : _answer(
                headers: {'sort-order': 'ping', 'profile-update-interval': '1'},
              );
        expect((await repo.refresh(row.id)).viaFallback, isTrue);
        expect(await db.settingsDao.get(key), isNull);
        response = (_) async => _answer(headers: {'sort-order': 'ping'});
        await repo.refresh(row.id);
        expect(await db.settingsDao.get(key), '{"sort":"2"}');
        await repo.remove(row.id);
        expect(await db.settingsDao.get(key), isNull);
      },
    );

    test('Android history starts on consent, survives blank responses and clears separately', () async {
      repo = SubscriptionRepository(
        db: db,
        secrets: secrets,
        client: client(android: true),
      );
      response = (_) async => _answer(
        headers: {
          'sub-info-text': 'Before consent',
          'fallback-url': _manual,
          'localMessages': '1',
        },
      );
      var row = await add();
      final key = ProviderExtras.key(row.urlSecretKey);
      Future<void> refresh() async {
        await repo.refresh(row.id);
        row = (await db.subscriptionsDao.byId(row.id))!;
      }

      expect(await secrets.read(key), isNot(contains('localMessages')));
      final initial = (await repo.providerHistory(row))!;
      expect(initial.enabled, isFalse);
      expect(await repo.providerHistory(row, enable: true), isNull);
      requests.clear();
      final empty = (await repo.providerHistory(
        row,
        expected: initial,
        enable: true,
      ))!;
      expect(requests, isEmpty);
      expect(empty.enabled, isTrue);
      expect(empty.items, isEmpty);
      expect((await repo.providerExtras(row))?.notice?.text, 'Before consent');

      response = (request) async => request.uri.path == '/main.txt'
          ? _answer(status: 503)
          : _answer(headers: {'announce': 'Alternate message'});
      await refresh();
      expect((await repo.providerHistory(row))?.items, isEmpty);
      response = (_) async => _answer(
        headers: {
          'sub-info-text': 'First message',
          'sub-info-button-text': 'Read',
          'sub-info-button-link': '$_origin/action',
          'announce': 'First message',
        },
      );
      await refresh();
      await refresh();
      final first = (await repo.providerHistory(row))!;
      expect(first.items.single.text, 'First message');
      expect((await repo.providerExtras(row))?.notice?.button, 'Read');
      response = (_) async => _answer();
      await refresh();
      expect((await repo.providerHistory(row))?.same(first), isTrue);
      expect(await secrets.read(key), isNot(contains('action')));
      expect(row.routingHint, isNull);
      response = (_) async =>
          _answer(headers: {'announce': 'Announcement only'});
      await refresh();
      final other = await add(_other);
      expect((await repo.providerHistory(other))?.enabled, isFalse);
      response = (_) async => _answer(headers: {'banner-text': 'New message'});
      await refresh();
      expect(
        await repo.providerHistory(row, expected: first, enable: false),
        isNull,
      );
      final current = (await repo.providerHistory(row))!;
      expect(current.items.map((row) => row.text), [
        'New message',
        'Announcement only',
        'First message',
      ]);
      for (final data in [row.toJson(), await db.settingsDao.all()]) {
        expect(data.toString(), isNot(contains('First message')));
      }
      final cleared = await repo.providerHistory(
        row,
        expected: current,
        enable: false,
      );
      expect(cleared?.enabled, isFalse);
      expect(await secrets.read(key), isNot(contains('localMessages')));
      expect((await repo.providerExtras(row))?.notice?.text, 'New message');
      await repo.providerHistory(row, expected: cleared, enable: true);
      await repo.remove(row.id);
      expect(await secrets.contains(key), isFalse);
      expect(await repo.providerHistory(row), isNull);
      expect((await repo.providerHistory(other))?.enabled, isFalse);
    });

    test('routing cache is local, independent, optional and deleted with its owner', () async {
      final inline = _payload('Local');
      final list =
          'incy://routing/onadd/$inline\n#support-email: help@example.invalid\n$_node';
      response = (_) async => _answer(body: list);
      final row = await add();
      final key = ProviderExtras.key(row.urlSecretKey);
      expect(row.routingHint, 'provider1:ri');
      for (final data in [row.toJson(), await db.settingsDao.all()]) {
        expect(data.toString(), isNot(contains(inline)));
        expect(data.toString(), isNot(contains('help@example.invalid')));
      }
      expect((await repo.providerExtras(row))!.routes.single, endsWith(inline));
      expect(await secrets.contains(key), isTrue);
      await repo.refresh(row.id);
      expect(await db.settingsDao.get(SiteSelector.key), isNull);
      expect(await db.settingsDao.get(SelectorProfiles.key), isNull);
      response = (_) async =>
          _answer(body: 'unknown://routing/onadd/$inline\n$_node');
      await expectLater(
        repo.refresh(row.id),
        _error(SubscriptionFailureCode.damagedRefresh),
      );
      expect(await secrets.contains(key), isTrue);
      response = (_) async => _answer();
      await repo.inspect(row.id);
      expect(await secrets.contains(key), isTrue);
      await repo.refresh(row.id);
      expect(await secrets.contains(key), isFalse);
      expect(await repo.providerExtras(row), isNull);
      response = (_) async => _answer(body: list);
      await repo.refresh(row.id);
      expect(await secrets.contains(key), isTrue);
      await repo.remove(row.id);
      expect(await secrets.keys(), isEmpty);
      expect(await repo.providerExtras(row), isNull);
      expect(urls().every((url) => url == Uri.parse(_main)), isTrue);
    });

    test(
      'a fallback response cannot replace trusted provider actions',
      () async {
        response = (_) async => _answer(
          headers: {'routing': _payload('Original'), 'fallback-url': _manual},
        );
        final row = await add();
        response = (r) async => r.uri.path == '/main.txt'
            ? _answer(status: 503)
            : _answer(
                headers: {
                  'routing': _payload('Alternate'),
                  'support-email': 'alt@example.invalid',
                },
              );
        await repo.refresh(row.id);
        final latest = (await db.subscriptionsDao.byId(row.id))!;
        final extras = (await repo.providerExtras(latest))!;
        expect(extras.email, isNull);
        expect(RoutingImport.parse(extras.routes.single).name, 'Original');
        expect(urls(), [_main, _main, _manual].map(Uri.parse));
      },
    );

    test('first import tries the fragment once, stores it separately and deletes both secrets', () async {
      response = (r) async => r.uri.path == '/main.txt'
          ? _answer(status: 503)
          : _answer(body: '#dont-use-filter: true\n$_node');
      final row = await add(_fragment(_reserve));
      final key = FallbackUrl.key(row.urlSecretKey);
      expect(row.name, 'panel.example.invalid');
      expect(await repo.urlOf(row.id), _main);
      expect(await secrets.read(row.urlSecretKey), _main);
      expect(
        FallbackUrl.active(_main, await secrets.read(key)),
        Uri.parse(_reserve),
      );
      expect((await repo.fallbackStatus(row)).mode, FallbackMode.provider);
      expect(
        await db.settingsDao.get(SubscriptionHeaders.filterKey(row.id)),
        'on',
      );
      expect(
        (await db.settingsDao.all()).toString(),
        isNot(contains('alternative')),
      );
      expect(row.toString(), isNot(contains('alternative')));
      expect(await repo.findByUrl(_main), row.id);
      expect((await repo.add(_main)).subscriptionId, row.id);
      await repo.remove(row.id);
      expect(await secrets.keys(), isEmpty);
      expect(
        await db.settingsDao.get(SubscriptionHeaders.filterKey(row.id)),
        isNull,
      );
      await expectLater(
        repo.setFallback(row, address: _manual),
        _error(SubscriptionFailureCode.cancelled),
      );
    });

    test(
      'only a successful refresh changes provider flags and addresses',
      () async {
        response = (_) async => _answer(
          headers: {'fallback-url': _reserve, 'dont-use-filter': '1'},
        );
        final row = await add();
        final key = FallbackUrl.key(row.urlSecretKey);
        final flag = SubscriptionHeaders.filterKey(row.id);
        expect(await db.settingsDao.get(flag), 'on');
        response = (_) async => _answer();
        await repo.inspect(row.id);
        expect(await db.settingsDao.get(flag), 'on');
        response = (_) async => _answer(status: 503);
        await expectLater(
          repo.refresh(row.id),
          _error(SubscriptionFailureCode.serverError),
        );
        expect(await db.settingsDao.get(flag), 'on');
        expect(await secrets.contains(key), isTrue);
        expect(await db.serverNodesDao.bySubscription(row.id), hasLength(1));
        response = (_) async => _answer();
        await repo.refresh(row.id);
        expect(await db.settingsDao.get(flag), isNull);
        expect(await secrets.contains(key), isFalse);
      },
    );

    test(
      'manual, disabled, and reset choices take precedence over the panel',
      () async {
        final row = await add();
        await expectLater(
          repo.setFallback(row, address: _other),
          _error(SubscriptionFailureCode.invalidUrl),
        );
        await repo.setFallback(row, address: _manual);
        response = (_) async => _answer(headers: {'fallback-url': _reserve});
        await repo.refresh(row.id);
        expect((await repo.fallbackStatus(row)).mode, FallbackMode.manual);
        response = (r) async => r.uri.path == '/main.txt'
            ? _answer(status: 503)
            : _answer(headers: {'fallback-url': _reserve});
        expect((await repo.refresh(row.id)).viaFallback, isTrue);
        expect(requests.last.uri, Uri.parse(_manual));
        await repo.setFallback(row, disable: true);
        expect((await repo.fallbackStatus(row)).mode, FallbackMode.disabled);
        requests.clear();
        await expectLater(
          repo.inspect(row.id),
          _error(SubscriptionFailureCode.serverError),
        );
        expect(urls(), [Uri.parse(_main)]);
        response = (_) async => _answer(headers: {'fallback-url': _reserve});
        await repo.refresh(row.id);
        expect((await repo.fallbackStatus(row)).mode, FallbackMode.disabled);
        await repo.setFallback(row);
        expect((await repo.fallbackStatus(row)).mode, FallbackMode.automatic);
        await repo.refresh(row.id);
        expect((await repo.fallbackStatus(row)).mode, FallbackMode.provider);
      },
    );

    test('no stale backup after an edit, policy change, or delete during primary GET', () async {
      final row = await add(_fragment(_reserve));
      for (final change in <Future<void> Function()>[
        () => db.settingsDao.put('subs.timeout', '12'),
        () => repo.setFallback(row, address: _manual),
        () => repo.remove(row.id),
      ]) {
        requests.clear();
        response = (_) async {
          await change();
          return _answer(status: 503);
        };
        await expectLater(
          repo.refresh(row.id),
          _error(SubscriptionFailureCode.cancelled),
        );
        expect(urls(), [Uri.parse(_main)]);
      }
      expect(await secrets.keys(), isEmpty);
    });

    test('private sharing, active check and card metadata follow successful refreshes', () async {
      response = (_) async => _answer(
        body:
            '#subscription-name: Panel\n#profile-update-interval: 6\n'
            '#hide-url: true\n#hide-check: yes\n#fallback-url: $_manual\n$_node',
      );
      final row = await add();
      final hidden = SubscriptionHeaders.hideUrlKey(row.id);
      final check = SubscriptionHeaders.hideCheckKey(row.id);
      expect(row.name, 'Panel');
      expect(row.updateIntervalHours, 6);
      expect(await db.settingsDao.get(hidden), 'on');
      expect(await db.settingsDao.get(check), 'on');
      expect(await repo.urlOf(row.id), isNull);
      expect(
        await repo.urlOf(
          row.id,
          disclosureConfirmed: true,
          expectedKey: row.urlSecretKey,
        ),
        _main,
      );
      expect(await repo.urlOf(row.id), isNull);
      response = (r) async =>
          r.uri.path == '/main.txt' ? _answer(status: 503) : _answer();
      expect((await repo.refresh(row.id)).viaFallback, isTrue);
      expect(await repo.addressHidden(row.id), isTrue);
      expect(await db.settingsDao.get(check), 'on');
      response = (_) async => _answer();
      await repo.inspect(row.id);
      expect(await repo.addressHidden(row.id), isTrue);
      await repo.refresh(row.id);
      expect(await repo.addressHidden(row.id), isFalse);
      expect(await db.settingsDao.get(check), isNull);
      expect(await repo.urlOf(row.id), _main);
      response = (_) async =>
          _answer(headers: {'hide-url': '1', 'hide-check': 'true'});
      await repo.refresh(row.id);
      await repo.remove(row.id);
      expect(await db.settingsDao.get(hidden), isNull);
      expect(await db.settingsDao.get(check), isNull);
    });

    test('legacy fragment never leaves through share and reset removes it permanently', () async {
      final row = await add();
      await secrets.write(row.urlSecretKey, _fragment(_reserve));
      expect(await repo.urlOf(row.id), _main);
      expect((await repo.fallbackStatus(row)).mode, FallbackMode.automatic);
      await repo.refresh(row.id);
      requests.clear();
      response = (_) async => _answer(status: 503);
      await expectLater(
        repo.inspect(row.id),
        _error(SubscriptionFailureCode.serverError),
      );
      expect(urls(), [Uri.parse(_main)]);
      await repo.setFallback(row);
      expect(await secrets.read(row.urlSecretKey), _main);
      expect((await repo.fallbackStatus(row)).mode, FallbackMode.automatic);
    });
  });
}
