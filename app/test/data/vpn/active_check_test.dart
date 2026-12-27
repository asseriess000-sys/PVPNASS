import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/vpn/active_check.dart';
import 'package:pvpnass/data/vpn/windows/windows_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

const ProbeOptions _options = (
  method: 'TCP',
  service: 'google',
  timeout: 3,
  mode: 'fresh',
  samples: 3,
);
const _port = LocalHttpProxy(port: 8081, user: 'local', password: 'fake');

class _Engine extends Fake implements WindowsVpnEngine {
  @override
  LocalHttpProxy? proxy = _port;
  @override
  VpnSession current = const VpnSession(VpnPhase.connected, nodeId: 7);
}

class _FakeClient extends Fake implements HttpClient {
  _FakeClient(this.response);
  final Future<HttpClientResponse> response;
  @override
  Duration? connectionTimeout;
  @override
  bool autoUncompress = true;
  @override
  String? userAgent;
  @override
  String Function(Uri)? findProxy;
  int calls = 0;
  bool closed = false;
  bool withAuth = false;
  Uri? target;
  _Request? request;
  @override
  void addProxyCredentials(
    String host,
    int port,
    String realm,
    HttpClientCredentials credentials,
  ) {
    withAuth =
        host == '127.0.0.1' &&
        port == 8081 &&
        credentials is HttpClientBasicCredentials;
  }

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    target = url;
    calls++;
    return request = _Request(response);
  }

  @override
  void close({bool force = false}) {
    closed = force;
  }
}

class _Request extends Fake implements HttpClientRequest {
  _Request(this.result);
  final Future<HttpClientResponse> result;
  @override
  bool followRedirects = true;
  @override
  bool persistentConnection = true;
  @override
  Future<HttpClientResponse> close() => result;
}

class _Reply extends Stream<List<int>> implements HttpClientResponse {
  _Reply(this.statusCode, {this.contentLength = -1, this.size = 0});
  final int size;
  @override
  final int statusCode;
  @override
  final int contentLength;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream.value(List<int>.filled(size, 0)).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('single GET uses the active loopback proxy only, redirects and persistence off', () async {
    final client = _FakeClient(Future.value(_Reply(204)));
    final check = ActiveCheck(createClient: () => client);
    final engine = _Engine();
    expect(await check.run(engine, 7, _options), greaterThan(0));
    expect(client.target, ActiveCheck.endpoint('google'));
    expect(client.findProxy!(client.target!), 'PROXY 127.0.0.1:8081');
    expect(client.withAuth, isTrue);
    expect(client.connectionTimeout, const Duration(seconds: 3));
    expect(client.request!.followRedirects, isFalse);
    expect(client.request!.persistentConnection, isFalse);
    expect(client.autoUncompress, isFalse);
    expect(client.closed, isTrue);
    expect(await check.run(engine, 7, _options), isNull);
    expect(client.calls, 1);
  });
  test(
    'no client created for stale, invalid, unconnected or nonlocal endpoints',
    () async {
      final engine = _Engine();
      var created = 0;
      Future<int?> run([ProbeOptions options = _options]) => ActiveCheck(
        createClient: () {
          created++;
          throw StateError('unexpected client');
        },
      ).run(engine, 7, options);
      expect(
        await run((
          method: 'GET',
          mode: 'fresh',
          samples: 1,
          timeout: 2,
          service: 'http://example.org',
        )),
        isNull,
      );
      engine.proxy = null;
      expect(await run(), isNull);
      for (final proxy in [
        const LocalHttpProxy(port: 65536),
        const LocalHttpProxy(host: 'example.invalid', port: 8081),
      ]) {
        engine.proxy = proxy;
        expect(await run(), isNull);
      }
      engine
        ..proxy = _port
        ..current = const VpnSession(VpnPhase.connected, nodeId: 8);
      expect(await run(), isNull);
      engine.current = const VpnSession(VpnPhase.disconnecting, nodeId: 7);
      expect(await run(), isNull);
      expect(created, 0);
    },
  );
  test(
    'discard the response after cancellation or proxy replacement',
    () async {
      for (final change in ['cancel', 'path', 'session']) {
        final response = Completer<HttpClientResponse>();
        final client = _FakeClient(response.future);
        final engine = _Engine();
        final check = ActiveCheck(createClient: () => client);
        final pending = check.run(engine, 7, _options);
        await Future<void>.delayed(Duration.zero);
        switch (change) {
          case 'cancel':
            check.cancel();
            expect(client.closed, isTrue);
          case 'path':
            engine.proxy = const LocalHttpProxy(port: 8083);
          default:
            engine.current = const VpnSession(VpnPhase.disconnected);
        }
        response.complete(_Reply(204));
        expect(await pending, isNull);
        expect(client.closed, isTrue);
      }
    },
  );
  test(
    'restricted status and body limits, no retry via direct connection',
    () async {
      for (final reply in [
        _Reply(301),
        _Reply(200),
        _Reply(204, contentLength: 65537),
        _Reply(204, size: 65537),
      ]) {
        final client = _FakeClient(Future.value(reply));
        final check = ActiveCheck(createClient: () => client);
        expect(await check.run(_Engine(), 7, _options), isNull);
        expect(client.calls, 1);
        expect(client.closed, isTrue);
      }
      expect(ActiveCheck.acceptable('apple', 200), isTrue);
      expect(ActiveCheck.acceptable('cloudflare', 200), isFalse);
      expect(
        ActiveCheck.acceptable('https://probe.example.org/ok', 202),
        isTrue,
      );
      expect(
        ActiveCheck.acceptable('https://probe.example.org/ok', 302),
        isFalse,
      );
    },
  );
}
