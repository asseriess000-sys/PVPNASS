import 'dart:async';
import 'dart:io';

// Локальный тестовый HTTP-сервер: слушает только 127.0.0.1 и живёт на время
// теста. Системный прокси, маршруты и DNS не трогаются (D20).

typedef Handler = FutureOr<void> Function(HttpRequest request);

class TestServer {
  TestServer._(this._server);
  final HttpServer _server;
  final requests = <HttpRequest>[];
  late Handler handler;

  static Future<TestServer> start(Handler handler) async {
    final s = TestServer._(
      await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    )..handler = handler;
    s._server.listen((r) async {
      s.requests.add(r);
      await s.handler(r);
    });
    return s;
  }

  String url([String path = '/sub/fixture-token']) =>
      'http://127.0.0.1:${_server.port}$path';
  int get port => _server.port;
  Future<void> close() => _server.close(force: true);
}

Future<void> respond(
  HttpRequest r,
  String body, {
  int status = 200,
  Map<String, String> headers = const {},
}) async {
  r.response.statusCode = status;
  headers.forEach(r.response.headers.set);
  r.response.write(body);
  await r.response.close();
}
