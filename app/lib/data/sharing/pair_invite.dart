import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

enum PairProblem implements Exception {
  network,
  changed,
  invalid,
  expired,
  failed,
  rejected,
  cancelled,
  wrongKind,
}

/// Старые ссылки по-прежнему относятся только к подпискам. Вид данных
/// входит в заголовок QR и в проверяемые данные каждого сообщения.
enum PairKind {
  subscription('', 8192, PairStage.subscription),
  server('server/', 60 * 1024, PairStage.server);

  PairKind(this.path, this.limit, this.stage);
  final String path;
  final int limit;
  final PairStage stage;

  // Длина кадра хранится в двух байтах. Учитываем nonce и тег AES-GCM.
  int get frameLimit => limit + 28;
}

/// В QR нет адреса подписки. Код для сверки глазами не является паролем.
/// Случайный ключ используется только для одной передачи и живёт в памяти.
final class PairInvite {
  PairInvite._(
    this.address,
    this.port,
    this.code,
    this.expires,
    this._bytes,
    this.kind,
  );

  factory PairInvite.create(
    PairNetwork network,
    int port, {
    required DateTime now,
    PairKind kind = PairKind.subscription,
  }) {
    if (port < 1024 || port > 65535) throw PairProblem.invalid;
    final random = Random.secure();
    return PairInvite._(
      network.address,
      port,
      random.nextInt(1000000).toString().padLeft(6, '0'),
      now.add(lifetime).millisecondsSinceEpoch ~/ 1000,
      Uint8List.fromList(List.generate(32, (_) => random.nextInt(256))),
      kind,
    );
  }

  factory PairInvite.parse(
    String text, {
    required DateTime now,
    PairKind? expected,
  }) {
    if (text.length > 160) throw PairProblem.invalid;
    final match = _pattern.firstMatch(text);
    if (match == null || match.end != text.length) throw PairProblem.invalid;
    final ip = match[1]!;
    final port = int.parse(match[2]!);
    final expires = int.parse(match[4]!);
    if (!PairNetwork.privateIp(ip) ||
        port < 1024 ||
        port > 65535 ||
        port.toString() != match[2]) {
      throw PairProblem.invalid;
    }
    final kind = text.startsWith('pvpnass-pair://v1/server/')
        ? PairKind.server
        : PairKind.subscription;
    if (expected != null && kind != expected) throw PairProblem.wrongKind;
    final raw = base64Url.decode('${match[5]!}=');
    final invitation = PairInvite._(ip, port, match[3]!, expires, raw, kind);
    if (raw.length != 32 || invitation.qr != text) {
      invitation.dispose();
      throw PairProblem.invalid;
    }
    if (!invitation.validAt(now)) {
      invitation.dispose();
      throw PairProblem.expired;
    }
    return invitation;
  }

  static final _pattern = RegExp(
    r'^pvpnass-pair://v1/(?:server/)?([0-9.]{7,15})/([0-9]{4,5})/([0-9]{6})/([1-9][0-9]{9})#([A-Za-z0-9_-]{43})$',
  );
  static const lifetime = Duration(minutes: 2);
  static final _cipher = AesGcm.with256bits();
  final String address;
  final PairKind kind;
  final int port;
  final String code;
  final int expires;
  final Uint8List _bytes;
  bool _closed = false;

  String get _header =>
      'pvpnass-pair://v1/${kind.path}$address/$port/$code/$expires';
  String get qr {
    if (_closed) throw PairProblem.expired;
    return '$_header#${base64Url.encode(_bytes).replaceFirst('=', '')}';
  }

  bool validAt(DateTime now) {
    final remaining = expires - now.millisecondsSinceEpoch ~/ 1000;
    return !_closed && remaining > 0 && remaining <= lifetime.inSeconds + 30;
  }

  /// Этапы привязаны к одноразовому приглашению и запросу принимающего
  /// устройства. Ответ одного этапа нельзя принять за данные следующего.
  Future<Uint8List> seal(
    PairStage stage,
    List<int> message, {
    List<int> challenge = const [],
  }) async {
    if (_closed) throw PairProblem.expired;
    final key = SecretKey(Uint8List.fromList(_bytes));
    try {
      final result = await _cipher.encrypt(
        message,
        secretKey: key,
        nonce: _cipher.newNonce(),
        aad: [...utf8.encode('$_header/${stage.name}'), ...challenge],
      );
      return result.concatenation();
    } finally {
      key.destroy();
    }
  }

  Future<List<int>> open(
    PairStage stage,
    Uint8List message, {
    List<int> challenge = const [],
  }) async {
    if (_closed) throw PairProblem.expired;
    if (message.length < 28 || message.length > kind.frameLimit) {
      throw PairProblem.invalid;
    }
    final key = SecretKey(Uint8List.fromList(_bytes));
    try {
      final box = SecretBox.fromConcatenation(
        message,
        nonceLength: 12,
        macLength: 16,
        copy: false,
      );
      return await _cipher.decrypt(
        box,
        secretKey: key,
        aad: [...utf8.encode('$_header/${stage.name}'), ...challenge],
      );
    } on SecretBoxAuthenticationError {
      throw PairProblem.rejected;
    } finally {
      key.destroy();
    }
  }

  void dispose() {
    _closed = true;
    _bytes.fillRange(0, _bytes.length, 0);
  }
}

enum PairStage { ready, subscription, received, server }

/// Только адреса из одной частной подсети. Никаких имён, маршрутизаторов,
/// автоматического обнаружения других устройств или соединений с интернетом.
final class PairNetwork {
  PairNetwork._(this.address, this.prefix, this.id, this.tv);
  factory PairNetwork.parse(Object? raw) {
    if (raw case {
      'ip': final String ip,
      'prefix': final int mask,
      'id': final int id,
      'tv': final bool tv,
    }) {
      if (!privateIp(ip) || mask < 8 || mask > 30 || id < 0) {
        throw PairProblem.network;
      }
      final n = PairNetwork._(ip, mask, id, tv);
      if (!n._host(_bits(ip))) throw PairProblem.network;
      return n;
    }
    throw PairProblem.network;
  }

  final String address;
  final int prefix;
  final int id;
  final bool tv;

  static bool privateIp(String ip) {
    if (ip.length > 15 || !RegExp(r'^[0-9.]+$').hasMatch(ip)) return false;
    final value = InternetAddress.tryParse(ip);
    if (value == null ||
        value.type != InternetAddressType.IPv4 ||
        value.rawAddress.join('.') != ip) {
      return false;
    }
    final b = value.rawAddress;
    return b[0] == 10 ||
        b[0] == 172 && b[1] >= 16 && b[1] <= 31 ||
        b[0] == 192 && b[1] == 168;
  }

  static int _bits(String ip) =>
      InternetAddress(ip).rawAddress.fold(0, (a, v) => (a << 8) | v);

  bool _host(int ip) {
    final mask = (1 << (32 - prefix)) - 1;
    final host = ip & mask;
    return host != 0 && host != mask;
  }

  bool accepts(String peer) {
    if (peer == address || !privateIp(peer)) return false;
    final ip = _bits(peer);
    return _host(ip) && ((ip ^ _bits(address)) >> (32 - prefix)) == 0;
  }

  bool sameAs(PairNetwork other) =>
      id == other.id && address == other.address && prefix == other.prefix;
}
