import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/core/logging/secret_redactor.dart';
import 'package:pvpnass/data/sharing/pair_invite.dart';
import 'package:pvpnass/data/sharing/pair_server.dart';
import 'package:pvpnass/data/sharing/pair_transfer.dart';
import 'package:pvpnass/features/import/qr_image.dart';

const _server = 'socks://fixture.invalid:1080#Office';
const _url = 'https://fixture.invalid/sub';
const _target = '{"address":"fixture.invalid","port":1080}';
const _single = '{"protocol":"socks","settings":{"servers":[$_target]}}';
const _json = '{"outbounds":[$_single,{"protocol":"blackhole"}]}';
PairInvite _invite() => PairInvite.create(
  PairNetwork.parse(const {
    'ip': '192.168.10.11',
    'prefix': 24,
    'id': 5,
    'tv': true,
  }),
  55010,
  kind: PairKind.server,
  now: DateTime.now(),
);

void main() {
  test(
    'one server, no subscription, commands, lists or hidden second user',
    () {
      for (final item in [_server, _json]) {
        final result = PairServer.preview(item);
        expect(result?.parsed.nodes.single.node.rawSource, item);
        expect(PairTransfer.supported(item), isFalse);
        expect(PairTransfer.supported(item, kind: PairKind.server), isTrue);
      }
      for (final invalid in [
        _url,
        'pvpnass://add/$_url',
        'pvpnass://add/$_server',
        '$_server\n$_server',
        '$_server\n#other',
        '$_server\n$_url',
        '$_server\u202e',
        '$_server\x00',
        base64.encode(utf8.encode(_server)),
        '[$_json]',
        '{"profiles":[$_json]}',
        '{"outbounds":[$_single,$_single]}',
        '{"outbounds":[],"outbounds":[$_single]}',
        '{"outbounds":[$_single],"inbounds":[{"protocol":"http"}]}',
        '{"outbounds":[$_single],"routing":{"balancers":[{}]}}',
        '{"outbounds":[$_single],"servers":[$_single]}',
        _json.replaceFirst(_target, '$_target,$_target'),
        _json.replaceFirst(
          _target,
          '{"address":"fixture.invalid","port":1080,"users":[{},{}]}',
        ),
        '$_server${'я' * 31000}',
        'socks://0.0.0.0:80',
        ' ',
      ]) {
        expect(PairServer.preview(invalid), isNull);
      }
    },
  );

  test(
    'server QR binds the intended data type and contains no server',
    () async {
      final invite = _invite();
      addTearDown(invite.dispose);
      final now = DateTime.now();
      final qr = readQrImage(drawQrImage(invite.qr));
      expect(qr, isNot(contains('fixture.invalid')));
      expect(SecretRedactor.redact('invite=$qr'), 'invite=pvpnass-pair://***');
      expect(
        () => PairInvite.parse(qr, now: now, expected: PairKind.subscription),
        throwsA(PairProblem.wrongKind),
      );
      final target = PairInvite.parse(qr, now: now, expected: PairKind.server);
      addTearDown(target.dispose);
      expect(target.qr, invite.qr);
      final original = PairInvite.parse(
        qr.replaceFirst('/server/', '/'),
        now: now,
      );
      addTearDown(original.dispose);
      expect(original.kind, PairKind.subscription);
      final message = await target.seal(PairStage.ready, const [1, 2]);
      await expectLater(
        original.open(PairStage.ready, message),
        throwsA(PairProblem.rejected),
      );
    },
  );

  test(
    'an HTTPS URL on a server invitation is refused before a write',
    () async {
      final invite = _invite();
      addTearDown(invite.dispose);
      final sending = PairTransfer(
        const Stream.empty(),
        (_) async => fail('unexpected write'),
        invite: invite,
        verify: () async => fail('unexpected validation'),
      );
      addTearDown(sending.close);
      await expectLater(sending.send(_url), throwsA(PairProblem.rejected));
    },
  );

  test(
    'single server transfer in memory supports >8 KiB and split frames',
    () async {
      final payload = _json.replaceFirst('{', '{"remarks":"${'a' * 9000}",');
      final invite = _invite();
      final target = PairInvite.parse(invite.qr, now: DateTime.now());
      final toTv = StreamController<Uint8List>();
      final toPhone = StreamController<Uint8List>();
      final packets = <Uint8List>[];
      Future<void> put(StreamController<Uint8List> stream, Uint8List p) async {
        packets.add(p);
        stream
          ..add(Uint8List.sublistView(p, 0, 1))
          ..add(Uint8List.sublistView(p, 1, 4))
          ..add(Uint8List.sublistView(p, 4));
      }

      final phone = PairTransfer(
        toPhone.stream,
        (p) => put(toTv, p),
        invite: target,
        verify: () async {},
      );
      final tv = PairTransfer(
        toTv.stream,
        (p) => put(toPhone, p),
        invite: invite,
        verify: () async {},
      );
      try {
        final result = await (phone.send(payload), tv.receive()).wait;
        expect(result.$2 == payload, isTrue);
        expect(packets, hasLength(3));
        for (final packet in packets) {
          expect(
            utf8.decode(packet, allowMalformed: true),
            isNot(contains('fixture.invalid')),
          );
        }
        await expectLater(tv.receive(), throwsA(PairProblem.cancelled));
      } finally {
        await phone.close();
        await tv.close();
        await toTv.close();
        await toPhone.close();
        invite.dispose();
        target.dispose();
      }
    },
  );
}
