import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pvpnass/data/parsers/subscription_url.dart';
import 'package:pvpnass/data/settings/public_ip.dart';
import 'package:pvpnass/data/settings/routing_import.dart';

/// Разбор адреса никогда не открывает сеть. В журнал и публичное состояние
/// передаём только тип ошибки. Путь может содержать личный идентификатор.
final class RoutingSource {
  const RoutingSource._(this.uri, this.auto, this.activate, this._packages);
  final Uri uri;
  final bool auto;
  final bool activate;
  final bool _packages;
  static const int packageLimit = 64 * 1024;

  static final _command = RegExp(
    r'^(?:(?:incy|happ|pvpnass)?://)?(?:(auto)?routing/)?(onadd|add)/(.+)$',
    caseSensitive: false,
  );
  static final _label = RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$');
  static final _segment = RegExp(r'^[A-Za-z0-9_.~-]{1,255}$');
  static final _web = RegExp('^https://', caseSensitive: false);

  /// null означает «разобрать как локальные данные». Недопустимый адрес
  /// остаётся недопустимым и на втором этапе после чтения из хранилища.
  static RoutingSource? parse(String value) => _parse(value, false);
  static RoutingSource? packageList(String value) => _parse(value, true);

  static RoutingSource? _parse(String value, bool packages) {
    if (value.length > 8192) return null;
    final text = value.replaceFirst(RegExp(r'^\uFEFF'), '').trim();
    final command = packages ? null : _command.firstMatch(text);
    var raw = command?[3] ?? text;
    if (command != null &&
        raw.startsWith(RegExp('^https%3a', caseSensitive: false))) {
      try {
        raw = Uri.decodeComponent(raw);
      } on Object {
        return null;
      }
    }
    if (raw.length > 2048 ||
        !_web.hasMatch(raw) ||
        raw.contains(RegExp('[^A-Za-z0-9._~:/-]')) ||
        raw.split('/').any((s) => s == '.' || s == '..')) {
      return null;
    }
    var uri = SubscriptionUrl.parse(raw);
    if (uri == null || uri.hasQuery || uri.hasFragment || !allowsSite(uri)) {
      return null;
    }
    final path = uri.pathSegments;
    if (path.isEmpty ||
        path.any((s) => !_segment.hasMatch(s)) ||
        !RegExp(
          packages ? r'\.(csv|txt)$' : r'\.(json|deeplink)$',
          caseSensitive: false,
        ).hasMatch(path.last)) {
      return null;
    }
    if (uri.host == 'github.com') {
      if (path.length < 5 ||
          path[2] != 'blob' ||
          !RegExp(r'^[A-Za-z0-9-]{1,39}$').hasMatch(path.first)) {
        return null;
      }
      uri = Uri.https(
        'raw.githubusercontent.com',
        [path[0], path[1], ...path.skip(3)].join('/'),
      );
    }
    return RoutingSource._(
      uri,
      command?[1] != null,
      command?[2]?.toLowerCase() == 'onadd',
      packages,
    );
  }

  /// Первая проверка имени. Перед соединением отдельно проверяются все IP.
  static bool allowsSite(Uri uri) {
    if (uri.scheme != 'https' ||
        uri.port != 443 ||
        uri.userInfo.isNotEmpty ||
        uri.host.length > 253) {
      return false;
    }
    final labels = uri.host.split('.');
    return labels.length >= 2 &&
        RegExp(r'^[a-z]{2,63}$').hasMatch(labels.last) &&
        labels.every((s) => _label.hasMatch(s) && !s.startsWith('xn--')) &&
        !const {
          'localhost',
          'local',
          'internal',
          'lan',
          'onion',
          'home',
          'arpa',
          'corp',
        }.contains(labels.last);
  }

  /// Даже доверенный сайт может вернуть только локальный профиль. Повторно
  /// разбирать внешний URL как команду и выполнять второй запрос нельзя.
  Future<RoutingImport> decode(String source) async {
    final text = source.replaceFirst(RegExp(r'^\uFEFF'), '').trim();
    if (text.isEmpty || source.length > RoutingImport.maxBytes) {
      throw text.isEmpty
          ? RoutingImportIssue.empty
          : RoutingImportIssue.tooLarge;
    }
    final encoded = RegExp(r'^[A-Za-z0-9+/_-]+={0,2}$').hasMatch(text);
    return await RoutingImport.parseAsync(
      encoded ? 'routing/add/$text' : text,
      requestActivation: activate,
    );
  }
}

/// Ровно одна попытка. В отличие от загрузки подписок, здесь нет HWID,
/// авторизации, fallback, редиректов и неявной загрузки файлов Geo*.
class RoutingRequest {
  HttpClient? _client;
  ConnectionTask<Socket>? _connecting;
  Socket? _connected;
  bool _cancelled = false;
  final _stop = Completer<void>();
  bool get cancelled => _cancelled;

  void cancel() {
    _cancelled = true;
    if (!_stop.isCompleted) _stop.complete();
    _close();
  }

  void _close() {
    _connecting?.cancel();
    _connecting = null;
    _connected?.destroy();
    _connected = null;
    _client?.close(force: true);
    _client = null;
  }

  void _check() {
    if (cancelled) throw RoutingImportIssue.outdated;
  }

  /// Только публичные A-записи. В частности, не принимаем локальный адрес
  /// среди публичных и не используем второй DNS-запрос при соединении.
  static InternetAddress destination(List<InternetAddress> addresses) {
    if (addresses.isEmpty || !addresses.every(PublicIp.v4)) {
      throw RoutingImportIssue.invalid;
    }
    return addresses.first;
  }

  Future<Socket> _open(Uri uri) async {
    _check();
    final ip = destination(
      await InternetAddress.lookup(uri.host, type: InternetAddressType.IPv4),
    );
    _check();
    final task = _connecting = await Socket.startConnect(ip, uri.port);
    if (cancelled) task.cancel();
    final socket = _connected = await task.socket;
    _connecting = null;
    try {
      _check();
      // Сокет уже привязан к проверенному IP. SNI и обычную проверку
      // сертификата проводим по исходному DNS-имени, без исключений.
      final tls = _connected = await SecureSocket.secure(
        socket,
        host: uri.host,
      );
      _check();
      return tls;
    } on Object {
      _connected?.destroy();
      rethrow;
    }
  }

  Future<RoutingImport> load(RoutingSource source) async {
    if (source._packages) throw RoutingImportIssue.invalid;
    final body = await _download(source);
    _check();
    final result = await source.decode(body);
    _check();
    return result;
  }

  Future<String> loadPackages(RoutingSource source) async {
    if (!source._packages) throw RoutingImportIssue.invalid;
    return await _download(source);
  }

  Future<String> _download(RoutingSource source) async {
    _check();
    try {
      return await Future.any<String>([
        _fetch(source),
        _stop.future.then<String>((_) => throw RoutingImportIssue.outdated),
      ]).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          cancel();
          throw RoutingImportIssue.storage;
        },
      );
    } on RoutingImportIssue {
      rethrow;
    } on Object {
      throw RoutingImportIssue.storage;
    } finally {
      _close();
    }
  }

  Future<String> _fetch(RoutingSource source) async {
    final client = _client = HttpClient()
      ..autoUncompress = false
      ..findProxy = ((_) => 'DIRECT')
      ..connectionFactory = (uri, host, port) async {
        if (uri != source.uri || host != null || port != null) {
          throw RoutingImportIssue.invalid;
        }
        return ConnectionTask.fromSocket(_open(uri), _closeSocket);
      };
    final request = await client.getUrl(source.uri);
    _check();
    request
      ..followRedirects = false
      ..persistentConnection = false
      ..headers.set(HttpHeaders.acceptEncodingHeader, 'identity')
      ..headers.set(
        HttpHeaders.acceptHeader,
        source._packages
            ? 'text/csv, text/plain'
            : 'application/json, text/plain',
      );
    final response = await request.close();
    _check();
    final body = await read(
      response,
      status: response.statusCode,
      length: response.contentLength,
      encoding: response.headers.value(HttpHeaders.contentEncodingHeader),
      type: response.headers.contentType?.mimeType,
      packages: source._packages,
    );
    _check();
    return body;
  }

  void _closeSocket() {
    _cancelled = true;
    _connecting?.cancel();
    _connected?.destroy();
  }

  static Future<String> read(
    Stream<List<int>> stream, {
    required int status,
    required int length,
    String? encoding,
    String? type,
    bool packages = false,
  }) async {
    final limit = packages
        ? RoutingSource.packageLimit
        : RoutingImport.maxBytes;
    final allowed = packages
        ? const {'text/csv', 'text/plain', 'application/octet-stream'}
        : const {
            'application/json',
            'text/json',
            'text/plain',
            'application/octet-stream',
          };
    if (status != HttpStatus.ok ||
        (encoding != null && encoding.toLowerCase() != 'identity') ||
        (type != null && !allowed.contains(type.toLowerCase()))) {
      throw RoutingImportIssue.storage;
    }
    if (length > limit) throw RoutingImportIssue.tooLarge;
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      if (bytes.length + chunk.length > limit) {
        throw RoutingImportIssue.tooLarge;
      }
      bytes.add(chunk);
    }
    if (length >= 0 && bytes.length != length) throw RoutingImportIssue.invalid;
    try {
      return utf8.decode(bytes.takeBytes());
    } on FormatException {
      throw RoutingImportIssue.invalid;
    }
  }
}
