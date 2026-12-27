import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/windows/windows_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

enum CheckIssue {
  unknown,
  direct,
  blocked,
  timeout,
  inactive,
  invalid,
  limit,
  noReply;

  static CheckIssue fromResult(int? code) => switch (code) {
    -2 => direct,
    -3 => blocked,
    -4 => timeout,
    -5 => inactive,
    -6 => invalid,
    -7 => limit,
    -8 => noReply,
    _ => unknown,
  };
}

/// Проверка именно работающего профиля по кнопке. Не запускает второе ядро,
/// не подменяет пинг в списке и не переключает настройки маршрутизации.
class ActiveCheck {
  ActiveCheck({this.createClient});
  final HttpClient Function()? createClient;
  HttpClient? _client;
  bool _android = false;
  bool _cancelled = false;
  bool _started = false;
  CheckIssue issue = CheckIssue.unknown;

  static Uri endpoint(String service) => switch (service) {
    'google' => Uri.https('www.gstatic.com', '/generate_204'),
    'cloudflare' => Uri.https('cp.cloudflare.com', '/generate_204'),
    'apple' => Uri.https('captive.apple.com', '/hotspot-detect.html'),
    _ when ProbeSettings.validTarget(service) => Uri.parse(service),
    _ => throw const FormatException(),
  };

  static bool acceptable(String service, int status) => switch (service) {
    'google' || 'cloudflare' => status == 204,
    'apple' => status == 200,
    _ => ProbeSettings.validTarget(service) && status >= 200 && status < 300,
  };

  Future<int?> run(VpnEngine engine, int node, ProbeOptions options) async {
    bool valid() =>
        !_cancelled &&
        engine.current.nodeId == node &&
        engine.current.phase == VpnPhase.connected;
    if (_started || !valid()) {
      issue = CheckIssue.inactive;
      return null;
    }
    _started = true;
    final seconds = options.timeout.clamp(1, 20);
    final service = options.service;
    try {
      final target = endpoint(service);
      int? result;
      if (engine is AndroidVpnEngine) {
        _android = true;
        result = await AndroidVpnEngine.channel
            .invokeMethod<int>('checkActive', {
              'node': node,
              'service': service,
              'timeout': seconds,
            })
            .timeout(Duration(seconds: seconds + 2));
      } else if (engine is WindowsVpnEngine) {
        final proxy = engine.proxy;
        if (proxy == null) {
          issue = CheckIssue.inactive;
          return null;
        }
        final timeout = Duration(seconds: seconds);
        result = await viaProxy(proxy, target, service, timeout);
        if (!identical(engine.proxy, proxy)) {
          issue = CheckIssue.inactive;
          return null;
        }
      }
      if (!valid()) {
        issue = CheckIssue.inactive;
        return null;
      }
      if (result != null && result > 0) return result;
      issue = engine is AndroidVpnEngine
          ? CheckIssue.fromResult(result)
          : CheckIssue.noReply;
      return null;
    } on TimeoutException {
      issue = CheckIssue.timeout;
      cancel();
      return null;
    } on FormatException {
      issue = CheckIssue.invalid;
      return null;
    } on IOException {
      issue = valid() ? CheckIssue.noReply : CheckIssue.inactive;
      return null;
    } on Object {
      return null;
    } finally {
      _android = false;
    }
  }

  Future<int?> viaProxy(
    LocalHttpProxy proxy,
    Uri target,
    String service,
    Duration timeout,
  ) async {
    if (_cancelled ||
        proxy.host != '127.0.0.1' ||
        proxy.port <= 0 ||
        proxy.port > 65535 ||
        target != endpoint(service)) {
      return null;
    }
    final client = (createClient?.call() ?? HttpClient())
      ..findProxy = (_) => 'PROXY ${proxy.host}:${proxy.port}';
    if (proxy.user != null) {
      client.addProxyCredentials(
        proxy.host,
        proxy.port,
        '',
        HttpClientBasicCredentials(proxy.user!, proxy.password ?? ''),
      );
    }
    return await _request(client, target, service, timeout);
  }

  Future<int?> _request(
    HttpClient client,
    Uri target,
    String service,
    Duration timeout,
  ) async {
    _client = client
      ..connectionTimeout = timeout
      ..autoUncompress = false
      ..userAgent = null;
    Future<int?> once() async {
      final elapsed = Stopwatch()..start();
      final request = await client.getUrl(target);
      request
        ..followRedirects = false
        ..persistentConnection = false;
      final response = await request.close();
      if (!acceptable(service, response.statusCode) ||
          response.contentLength > 65536) {
        return null;
      }
      var received = 0;
      await for (final part in response) {
        received += part.length;
        if (_cancelled || received > 65536) return null;
      }
      return _cancelled ? null : max(1, elapsed.elapsedMilliseconds);
    }

    try {
      return await once().timeout(timeout);
    } finally {
      client.close(force: true);
      _client = null;
    }
  }

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _client?.close(force: true);
    if (_android) {
      unawaited(
        AndroidVpnEngine.channel
            .invokeMethod<void>('cancelActiveCheck')
            .catchError((Object _) {}),
      );
    }
  }
}
