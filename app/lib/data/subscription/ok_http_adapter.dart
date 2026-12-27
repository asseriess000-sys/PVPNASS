import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';

/// Канал закрепляет маршрут до чтения идентификатора устройства. Для
/// выбора режима Android достаточно origin, без пути и секрета подписки.
final class AndroidSubscriptionRoute implements SubscriptionRoute {
  AndroidSubscriptionRoute._(this._id, this.allowExternalFallback);

  final int _id;
  @override
  final bool allowExternalFallback;

  static const _blocked = SubscriptionFailure(
    SubscriptionFailureCode.routeChanged,
  );

  static Future<AndroidSubscriptionRoute> acquire(
    Uri source, {
    required bool compatibility,
  }) async {
    try {
      final raw = await OkHttpAdapter.channel.invokeMethod<Object?>('acquire', {
        'scheme': source.scheme,
        'host': source.host,
        'port': source.port,
        'compatibility': compatibility,
      });
      if (raw case {'id': final int id, 'path': final String path}
          when id > 0 && const {'direct', 'loopback', 'xray'}.contains(path)) {
        return AndroidSubscriptionRoute._(id, path == 'direct');
      }
    } on Object {
      throw _blocked;
    }
    throw _blocked;
  }

  @override
  HttpClientAdapter adapter(SubscriptionClientOptions options) =>
      OkHttpAdapter(options, route: _id);

  @override
  Future<void> finish() async {
    try {
      final current = await OkHttpAdapter.channel.invokeMethod<bool>(
        'finishRoute',
        {'route': _id},
      );
      if (current != true) throw _blocked;
    } on Object {
      throw _blocked;
    }
  }
}

/// Один GET через Android. Клиент подписок по-прежнему проверяет каждый
/// переход, выбирает заголовки для новой панели и ограничивает размер тела.
final class OkHttpAdapter implements PublicFallbackAdapter {
  OkHttpAdapter(this.options, {this.route});

  static const channel = MethodChannel('pvpnass/subscription/http');
  static const _fields = {
    'accept',
    'user-agent',
    'if-none-match',
    'x-hwid',
    'x-device-os',
    'x-ver-os',
    'x-device-model',
  };
  static int _sequence = 0;
  final int _session = ++_sequence;
  final int? route;
  final SubscriptionClientOptions options;
  final _requests = <int, _Exchange>{};
  bool _closed = false;
  bool _released = false;

  static Duration _timeout(Duration? value, Duration fallback) {
    final selected = value == null || value <= Duration.zero ? fallback : value;
    return Duration(milliseconds: selected.inMilliseconds.clamp(1, 60000));
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions request,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (_closed || (request.cancelToken?.isCancelled ?? false)) {
      throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
    }
    final uri = request.uri;
    if (request.method != 'GET' ||
        requestStream != null ||
        request.data != null ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.port < 1 ||
        uri.port > 65535) {
      throw const SubscriptionFailure(SubscriptionFailureCode.invalidUrl);
    }
    final headers = <String, String>{};
    for (final entry in request.headers.entries) {
      final name = entry.key.toLowerCase();
      if (!_fields.contains(name)) continue;
      final Object? value = entry.value;
      if (value is! String ||
          value.codeUnits.any((c) => c < 32 || c > 126) ||
          name == 'if-none-match' && !SubscriptionClient.validTag(value)) {
        throw const SubscriptionFailure(SubscriptionFailureCode.invalidUrl);
      }
      headers[name] = value;
    }
    final connect = _timeout(request.connectTimeout, options.connectTimeout);
    final receive = _timeout(request.receiveTimeout, options.receiveTimeout);
    final limit = math.min(options.maxBytes, 10 * 1024 * 1024);
    if (limit < 1) {
      throw const SubscriptionFailure(SubscriptionFailureCode.tooLarge);
    }
    final id = ++_sequence;
    final exchange = _Exchange(id, () {
      _requests.remove(id);
      _releaseIfIdle();
    });
    _requests[id] = exchange;
    if (cancelFuture != null) {
      unawaited(cancelFuture.then<void>((_) => exchange.cancel()));
    }
    try {
      final raw = await exchange.call('get', connect + receive, {
        'session': _session,
        'route': ?route,
        if (request.extra['publicFallback'] == true) 'publicFallback': true,
        'url': uri.removeFragment().toString(),
        'scheme': uri.scheme,
        'host': uri.host,
        'port': uri.port,
        'headers': headers,
        'connectMs': connect.inMilliseconds,
        'receiveMs': receive.inMilliseconds,
        'maxBytes': limit,
      });
      if (raw case {
        'status': final int status,
        'headers': final Map<Object?, Object?> fields,
      }) {
        final responseHeaders = <String, List<String>>{};
        for (final entry in fields.entries) {
          final key = (entry.key! as String).toLowerCase();
          if (key == 'set-cookie' || key == 'set-cookie2') continue;
          final values = (entry.value! as List<Object?>).cast<String>();
          if (key == 'content-length') {
            final n = int.tryParse(values.single);
            if (n == null || n < 0) continue;
            if (status == 200 && n > limit) {
              throw const SubscriptionFailure(SubscriptionFailureCode.tooLarge);
            }
          }
          responseHeaders[key] = values;
        }
        if (status != 200) exchange.finish();
        return ResponseBody(
          status == 200 ? exchange.body(receive, limit) : const Stream.empty(),
          status,
          headers: responseHeaders,
          onClose: exchange.closeBody,
        );
      }
      throw const SubscriptionFailure(SubscriptionFailureCode.noConnection);
    } on SubscriptionFailure {
      exchange.cancel();
      rethrow;
    } on Object {
      exchange.cancel();
      throw const SubscriptionFailure(SubscriptionFailureCode.noConnection);
    }
  }

  @override
  void close({bool force = false}) {
    _closed = true;
    if (force) {
      for (final exchange in _requests.values.toList()) {
        exchange.cancel();
      }
    }
    _releaseIfIdle();
  }

  void _releaseIfIdle() {
    if (!_closed || _requests.isNotEmpty || _released) return;
    _released = true;
    unawaited(_release(_session));
  }

  static Future<void> _release(int session) async {
    try {
      await channel.invokeMethod<void>('close', {'session': session});
    } on Object {
      // При закрытии FlutterEngine Android освобождает все соединения.
    }
  }
}

class _Exchange {
  _Exchange(this.id, this._remove);
  final int id;
  final void Function() _remove;
  Completer<void>? _abort;
  bool _done = false;
  bool _bodyClosed = false;

  void finish() {
    if (_done) return;
    _done = true;
    _remove();
  }

  void cancel() {
    if (_done) return;
    unawaited(_cancelNative(id));
    finish();
    _abort?.complete();
  }

  void closeBody() {
    // Dio сам отправляет ошибку при отмене или истечении времени.
    // Второе исключение после отмены подписки на поток останется без
    // обработчика в Future от StreamSubscription.cancel().
    _bodyClosed = true;
    cancel();
  }

  static Future<void> _cancelNative(int id) async {
    try {
      await OkHttpAdapter.channel.invokeMethod<void>('cancel', {'id': id});
    } on Object {
      // При закрытии FlutterEngine Android сам остановит все его запросы.
    }
  }

  Future<Object?> call(
    String method,
    Duration timeout, [
    Map<String, Object> args = const {},
  ]) async {
    if (_done) {
      throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
    }
    final abort = _abort = Completer<void>();
    try {
      final result = await Future.any<Object?>([
        OkHttpAdapter.channel.invokeMethod<Object?>(method, {
          'id': id,
          ...args,
        }),
        abort.future.then<Object?>((_) => null),
      ]).timeout(timeout);
      if (_done) {
        throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
      }
      return result;
    } on TimeoutException {
      throw const SubscriptionFailure(SubscriptionFailureCode.timeout);
    } on PlatformException catch (error) {
      throw SubscriptionFailure(switch (error.code) {
        'cancelled' => SubscriptionFailureCode.cancelled,
        'routeChanged' => SubscriptionFailureCode.routeChanged,
        'timeout' => SubscriptionFailureCode.timeout,
        'invalidUrl' => SubscriptionFailureCode.invalidUrl,
        'tooLarge' => SubscriptionFailureCode.tooLarge,
        'tlsError' => SubscriptionFailureCode.tlsError,
        'dnsFailure' => SubscriptionFailureCode.dnsFailure,
        _ => SubscriptionFailureCode.noConnection,
      });
    } on SubscriptionFailure {
      rethrow;
    } on Object {
      throw const SubscriptionFailure(SubscriptionFailureCode.noConnection);
    } finally {
      _abort = null;
    }
  }

  Stream<Uint8List> body(Duration receive, int limit) async* {
    var left = limit;
    try {
      while (true) {
        final bytes = await call('read', receive);
        if (bytes == null) {
          finish();
          return;
        }
        if (bytes is! Uint8List || bytes.isEmpty) {
          throw const SubscriptionFailure(SubscriptionFailureCode.noConnection);
        }
        left -= bytes.length;
        if (left < 0) {
          throw const SubscriptionFailure(SubscriptionFailureCode.tooLarge);
        }
        yield bytes;
      }
    } on SubscriptionFailure {
      if (!_bodyClosed) rethrow;
    } finally {
      cancel();
    }
  }
}
