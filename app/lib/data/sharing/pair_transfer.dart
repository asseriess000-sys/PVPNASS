import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pvpnass/data/sharing/pair_invite.dart';
import 'package:pvpnass/data/sharing/pair_server.dart';

/// Стороны обмениваются только тремя ограниченными сообщениями. Прочитанный
/// QR не даёт разрешения ни отправить ссылку, ни добавить её в приложение.
final class PairTransfer {
  PairTransfer(
    Stream<Uint8List> input,
    this._write, {
    required this.invite,
    required this.verify,
  }) : _input = StreamIterator(input);

  static const timeout = Duration(seconds: 8);
  int get _frameLimit => invite.kind.frameLimit;
  final PairInvite invite;
  final Future<void> Function() verify;
  final Future<void> Function(Uint8List) _write;
  final StreamIterator<Uint8List> _input;
  bool _began = false;
  bool _closed = false;

  static bool supported(String text, {PairKind kind = PairKind.subscription}) {
    if (kind == PairKind.server) return PairServer.preview(text) != null;
    if (!text.startsWith('https://') ||
        text.length > kind.limit ||
        utf8.encode(text).length > kind.limit ||
        text.contains(
          RegExp(r'[\s\\\x00-\x1f\x7f\u202a-\u202e\u2066-\u2069]|://[^/?#]*@'),
        )) {
      return false;
    }
    final u = Uri.tryParse(text);
    return u != null &&
        u.userInfo.isEmpty &&
        u.hasAuthority &&
        u.host.isNotEmpty &&
        u.port > 0 &&
        u.port <= 65535;
  }

  void _start() {
    if (_began || _closed) throw PairProblem.cancelled;
    _began = true;
  }

  Future<void> _ensureValid() async {
    if (_closed) throw PairProblem.cancelled;
    await verify().timeout(timeout);
    if (_closed) throw PairProblem.cancelled;
    if (!invite.validAt(DateTime.now())) throw PairProblem.expired;
  }

  Future<void> _send(Uint8List body) async {
    if (body.length > _frameLimit) throw PairProblem.invalid;
    await _ensureValid();
    final frame = Uint8List(body.length + 2);
    ByteData.sublistView(frame).setUint16(0, body.length);
    frame.setRange(2, frame.length, body);
    await _write(frame).timeout(timeout);
  }

  Future<Uint8List> _next() async {
    final frame = Uint8List(_frameLimit + 2);
    int? size;
    var read = 0;
    while (!_closed && await _input.moveNext()) {
      final packet = _input.current;
      if (packet.length > frame.length - read) throw PairProblem.invalid;
      frame.setRange(read, read + packet.length, packet);
      read += packet.length;
      if (read < 2) continue;
      size ??= ByteData.sublistView(frame).getUint16(0);
      if (size < 28 || size > _frameLimit || read > size + 2) {
        throw PairProblem.invalid;
      }
      if (read == size + 2) return Uint8List.sublistView(frame, 2, read);
    }
    throw _closed ? PairProblem.cancelled : PairProblem.failed;
  }

  Future<List<int>> _read(
    PairStage stage, {
    List<int> challenge = const [],
  }) async {
    final bytes = await _next().timeout(timeout);
    await _ensureValid();
    return await invite.open(stage, bytes, challenge: challenge);
  }

  Future<void> send(String link) async {
    _start();
    if (!supported(link, kind: invite.kind)) throw PairProblem.rejected;
    // До ответа устройства, показавшего QR, ничего не передаём в сокет.
    final challenge = await _read(PairStage.ready);
    if (challenge.length != 16) throw PairProblem.invalid;
    final bytes = utf8.encode(link);
    try {
      await _send(
        await invite.seal(invite.kind.stage, bytes, challenge: challenge),
      );
    } finally {
      bytes.fillRange(0, bytes.length, 0);
    }
    final ack = await _read(PairStage.received, challenge: challenge);
    if (ack.length != 1 || ack.first != 1) throw PairProblem.rejected;
  }

  Future<String> receive() async {
    _start();
    final r = Random.secure();
    final challenge = List.generate(16, (_) => r.nextInt(256));
    await _send(await invite.seal(PairStage.ready, challenge));
    final data = await _read(invite.kind.stage, challenge: challenge);
    late final String link;
    try {
      link = utf8.decode(data);
      if (!supported(link, kind: invite.kind)) throw PairProblem.rejected;
    } finally {
      if (data is Uint8List) data.fillRange(0, data.length, 0);
    }
    await _send(
      await invite.seal(PairStage.received, const [1], challenge: challenge),
    );
    return link;
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _input.cancel();
  }
}
