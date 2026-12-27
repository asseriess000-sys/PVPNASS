import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/core/logging/secret_redactor.dart';
import 'package:pvpnass/data/sharing/pair_invite.dart';
import 'package:pvpnass/data/sharing/pair_transfer.dart';
import 'package:pvpnass/features/import/qr_image.dart';

PairNetwork _network({
  int id = 5,
  int prefix = 24,
  String ip = '192.168.10.11',
}) => PairNetwork.parse({'ip': ip, 'prefix': prefix, 'id': id, 'tv': true});

const _url = 'https://example.invalid/path?test=true';

void main() {
  test('QR survives drawing and decoding, redaction and expiry', () {
    final now = DateTime.now();
    final invite = PairInvite.create(_network(), 52518, now: now);
    final raw = readQrImage(drawQrImage(invite.qr));
    final other = PairInvite.parse(raw, now: now);
    expect(other.qr, invite.qr);
    expect(other.address, '192.168.10.11');
    expect(other.port, 52518);
    expect(other.code, matches(r'^\d{6}$'));
    expect(other.validAt(now.add(const Duration(seconds: 119))), isTrue);
    expect(SecretRedactor.redact('invite=$raw'), 'invite=pvpnass-pair://***');
    expect(
      () => PairInvite.parse(raw, now: now.add(PairInvite.lifetime)),
      throwsA(PairProblem.expired),
    );
    expect(
      () =>
          PairInvite.parse(raw, now: now.subtract(const Duration(minutes: 1))),
      throwsA(PairProblem.expired),
    );
    other.dispose();
    expect(other.validAt(now), isFalse);
    expect(() => other.qr, throwsA(PairProblem.expired));
    invite.dispose();
  });

  test('reject malformed invitations and non-private hosts', () {
    final now = DateTime.now();
    final invite = PairInvite.create(_network(), 52518, now: now);
    final raw = invite.qr;
    for (final value in [
      'https://example.invalid/',
      raw.toUpperCase(),
      raw.substring(1),
      '$raw\n',
      ' $raw',
      raw.replaceFirst('52518', '09999'),
      raw.replaceFirst('/52518/', '/1000/'),
      raw.replaceFirst('/52518/', '/70000/'),
      raw.replaceFirst('/v1/', '/v2/'),
      for (final host in [
        'example.invalid',
        '127.0.0.1',
        '172.32.0.1',
        '172.15.0.1',
        '100.64.0.1',
        '192.0.2.1',
        '10.00.0.1',
        '[::1]',
      ])
        raw.replaceFirst(invite.address, host),
    ]) {
      expect(
        () => PairInvite.parse(value, now: now),
        throwsA(PairProblem.invalid),
      );
    }
    invite.dispose();
  });

  test('only an individual peer on the original subnet is eligible', () {
    final local = _network();
    expect(local.tv, isTrue);
    expect(local.accepts('192.168.10.254'), isTrue);
    expect(local.sameAs(_network()), isTrue);
    expect(local.sameAs(_network(id: 6)), isFalse);
    expect(local.sameAs(_network(prefix: 23)), isFalse);
    for (final text in [
      '192.168.10.11',
      '192.168.10.0',
      '192.168.10.255',
      '192.168.9.9',
      'localhost',
      '10.0.0.5',
    ]) {
      expect(local.accepts(text), isFalse);
    }
    for (final address in ['172.16.0.1', '172.31.0.2', '10.20.30.5']) {
      expect(PairNetwork.privateIp(address), isTrue);
    }
    for (final address in ['0.0.0.0', '10.0.0.255', '10.0.0.0']) {
      expect(() => _network(ip: address), throwsA(PairProblem.network));
    }
    for (final prefix in [-1, 0, 7, 31, 32]) {
      expect(() => _network(prefix: prefix), throwsA(PairProblem.network));
    }
    expect(() => PairNetwork.parse(null), throwsA(PairProblem.network));
  });

  test(
    'one HTTPS subscription without credentials, whitespace or extra lines',
    () {
      expect(PairTransfer.supported(_url), isTrue);
      for (final text in [
        '',
        'http://example.invalid',
        'https://',
        'https://@example.invalid',
        'https://a@b.invalid/',
        'https://a.invalid:0/',
        'https://a.invalid:70000/',
        '$_url\n$_url',
        '$_url\u202e',
        '$_url?${'я' * 4100}',
        r'https://a.invalid\text',
      ]) {
        expect(PairTransfer.supported(text), isFalse);
      }
    },
  );

  for (final split in [true, false]) {
    test('one transfer in memory, split frames = $split', () async {
      final now = DateTime.now();
      final ticket = PairInvite.create(_network(), 52518, now: now);
      final read = PairInvite.parse(ticket.qr, now: now);
      final incoming = StreamController<Uint8List>();
      final replies = StreamController<Uint8List>();
      final packets = <Uint8List>[];
      Future<void> put(StreamController<Uint8List> stream, Uint8List p) async {
        packets.add(p);
        if (split) {
          stream
            ..add(Uint8List.sublistView(p, 0, 1))
            ..add(Uint8List.sublistView(p, 1, 4))
            ..add(Uint8List.sublistView(p, 4));
        } else {
          stream.add(p);
        }
      }

      var checks = 0;
      Future<void> verify() async {
        checks++;
      }

      final sending = PairTransfer(
        replies.stream,
        (p) => put(incoming, p),
        invite: read,
        verify: verify,
      );
      final receiving = PairTransfer(
        incoming.stream,
        (p) => put(replies, p),
        invite: ticket,
        verify: verify,
      );
      try {
        final result = await (sending.send(_url), receiving.receive()).wait;
        expect(result.$2, _url);
        expect(checks, 6);
        expect(packets, hasLength(3));
        for (final packet in packets) {
          expect(
            utf8.decode(packet, allowMalformed: true),
            isNot(contains('example.invalid')),
          );
        }
        await expectLater(sending.send(_url), throwsA(PairProblem.cancelled));
        await expectLater(receiving.receive(), throwsA(PairProblem.cancelled));
      } finally {
        await sending.close();
        await receiving.close();
        await incoming.close();
        await replies.close();
        read.dispose();
        ticket.dispose();
      }
    });
  }

  test(
    'invalid input, incomplete reply or change of network prevents send',
    () async {
      final now = DateTime.now();
      final invite = PairInvite.create(_network(), 52518, now: now);
      for (final bytes in [
        <int>[],
        [0, 16],
        [255, 255],
        [0, 28, ...List.filled(29, 0)],
        List.filled(8500, 0),
      ]) {
        final channel = PairTransfer(
          Stream.value(Uint8List.fromList(bytes)),
          (_) async => fail('unexpected write'),
          invite: invite,
          verify: () async {},
        );
        await expectLater(channel.send(_url), throwsA(isA<PairProblem>()));
        await channel.close();
      }
      final channel = PairTransfer(
        const Stream.empty(),
        (_) async => fail('unexpected write'),
        invite: invite,
        verify: () async => throw PairProblem.changed,
      );
      await expectLater(channel.receive(), throwsA(PairProblem.changed));
      await channel.close();
      invite.dispose();
    },
  );

  test('cancel while waiting for device does not write a link', () async {
    final invite = PairInvite.create(_network(), 52518, now: DateTime.now());
    final stream = StreamController<Uint8List>();
    final sender = PairTransfer(
      stream.stream,
      (_) async => fail('unexpected write'),
      invite: invite,
      verify: () async {},
    );
    final stopped = expectLater(
      sender.send(_url),
      throwsA(PairProblem.cancelled),
    );
    await sender.close();
    await stream.close();
    await stopped;
    invite.dispose();
  });
}
