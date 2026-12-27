import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Одно сетевое действие целиком привязано к способу подключения.
/// На Android даже после перенаправления нельзя сменить Xray на прямой путь.
abstract interface class ReleaseTransport {
  factory ReleaseTransport(String version) {
    final agent = 'PVPNASS/$version (${Platform.operatingSystem})';
    return Platform.isAndroid
        ? AndroidReleaseTransport(agent)
        : _DesktopReleaseTransport(agent);
  }

  Future<ReleaseResponse> open(Uri url, {String? etag});
  void close();
}

class ReleaseResponse {
  const ReleaseResponse(this.status, this.headers, this.body);
  final int status;
  final Map<String, String> headers;
  final Stream<List<int>> body;

  int? get length {
    final value = headers['content-length'];
    if (value == null) return null;
    final size = int.tryParse(value);
    if (size == null || size < 0) throw const FormatException('length');
    return size;
  }
}

class _DesktopReleaseTransport implements ReleaseTransport {
  _DesktopReleaseTransport(String agent)
    : _client = HttpClient()
        ..userAgent = agent
        ..connectionTimeout = const Duration(seconds: 12)
        ..autoUncompress = false;
  final HttpClient _client;

  @override
  Future<ReleaseResponse> open(Uri url, {String? etag}) async {
    final request = await _client.getUrl(url);
    request
      ..followRedirects = false
      ..persistentConnection = false;
    request.headers.set('Accept-Encoding', 'identity');
    if (url.host == 'api.github.com') {
      request.headers.set('Accept', 'application/vnd.github+json');
      if (etag != null) request.headers.set('If-None-Match', etag);
    }
    final response = await request.close().timeout(const Duration(seconds: 20));
    final headers = <String, String>{};
    response.headers.forEach((name, values) {
      headers[name.toLowerCase()] = values.join(', ');
    });
    final encoding = headers['content-encoding'];
    if (encoding != null && encoding.toLowerCase() != 'identity') {
      throw const FormatException('encoding');
    }
    return ReleaseResponse(response.statusCode, headers, response);
  }

  @override
  void close() => _client.close(force: true);
}

class AndroidReleaseTransport implements ReleaseTransport {
  AndroidReleaseTransport(this._agent);

  static const _channel = MethodChannel('pvpnass/vpn');
  static int _sequence = 0;
  final String _agent;
  final int _id = ++_sequence;
  var _closed = false;
  var _step = 0;

  @override
  Future<ReleaseResponse> open(Uri url, {String? etag}) async {
    if (_closed) throw const HttpException('closed');
    final step = ++_step;
    final reply = await _channel.invokeMapMethod<String, Object?>(
      'releaseOpen',
      {
        'id': _id,
        'step': step,
        'url': url.toString(),
        'agent': _agent,
        'etag': ?etag,
      },
    );
    if (_closed || reply == null || step != _step) {
      throw const HttpException('closed');
    }
    final headers = (reply['headers']! as Map<Object?, Object?>)
        .cast<String, String>();
    return ReleaseResponse(reply['status']! as int, headers, _read(step));
  }

  Stream<List<int>> _read(int step) async* {
    while (!_closed && step == _step) {
      final chunk = await _channel.invokeMethod<Uint8List>('releaseRead', {
        'id': _id,
        'step': step,
      });
      if (_closed || step != _step || chunk == null) {
        throw const HttpException('closed');
      }
      if (chunk.isEmpty) return;
      yield chunk;
    }
    throw const HttpException('closed');
  }

  @override
  void close() {
    if (_closed) return;
    _closed = true;
    if (_step != 0) {
      _channel.invokeMethod<void>('releaseClose', {'id': _id}).ignore();
    }
  }
}
