import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/sharing/television.dart';

const _code = 'ABCDEJ29';
const _link = 'https://panel.invalid:8443/path%2Fname?x=3&y=abc%23xyz';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('pvpnass/tv');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  late Future<String?> Function(MethodCall) respond;
  late TelevisionTransfer transfer;
  late bool current;

  setUp(() {
    current = true;
    calls.clear();
    transfer = TelevisionTransfer(() async => current);
    respond = (call) async => switch (call.method) {
      'open' => 'ready',
      'send' => 'accepted',
      'cancel' => 'cancelled',
      _ => fail('Unexpected method'),
    };
    messenger.setMockMethodCallHandler(channel, (call) {
      calls.add(call);
      return respond(call);
    });
  });
  tearDown(() {
    transfer.dispose();
    messenger.setMockMethodCallHandler(channel, null);
  });

  Iterable<String> methods() => calls.map((item) => item.method);

  test('only exactly eight characters of the INCY alphabet can open', () async {
    for (final code in [
      '',
      'ABCDEJ2',
      'ABCDEJ29A',
      'abcdef23',
      ' ABCDEF2',
      'ABCDEF2\n',
      'ABCDEI23',
      'ABCDEO23',
      'ABCDEF10',
      'АВСDEF23',
      'ABCD-EFG',
    ]) {
      expect(TelevisionTransfer.validCode(code), isFalse);
      await transfer.open(code);
    }
    await transfer.sendConfirmed(() => fail('No open session'));
    expect(calls, isEmpty);
    expect(transfer.status, TelevisionStatus.entry);
    for (final code in ['ABCDEFGH', 'JKLMNPQR', 'STUVWXYZ', '23456789']) {
      expect(TelevisionTransfer.validCode(code), isTrue);
    }
  });

  test('primary preserves signed bytes and strips all fragments', () {
    for (final suffix in [
      '',
      '#title',
      '#title?fallback-url=https://b.invalid',
    ]) {
      expect(TelevisionTransfer.primary('$_link$suffix'), _link);
    }
    const prefix = 'https://panel.invalid/';
    final max = prefix + 't' * (8192 - prefix.length);
    expect(TelevisionTransfer.primary(max), max);
    expect(TelevisionTransfer.primary('$max#name'), max);
    expect(TelevisionTransfer.primary('https://1.1.1.1/'), isNotNull);
    expect(
      TelevisionTransfer.primary('https://[2606:4700:4700::1111]/'),
      isNotNull,
    );
    for (final unsafe in [
      null,
      '',
      'http://panel.invalid/',
      'HTTPS://panel.invalid/',
      'https://panel.invalid:0443/',
      'https://private.localdomain/',
      'https://a@panel.invalid/',
      'https://@panel.invalid/',
      'https://localhost/',
      'https://printer.local/',
      'https://a.lan/',
      'https://127.0.0.1/',
      'https://10.1.1.1/',
      'https://[::1]/',
      'https://[::ffff:7f00:1]/',
      'https://0x7f000001/',
      'https://panel.invalid:65536/',
      'https://panel.invalid/%0D%0A',
      'https://panel.invalid/?fallback-url=https%3A%2F%2Fother.invalid',
      'https://panel.invalid/?f%61llback-URL=https://other.invalid',
      'https://panel.invalid/?%252566allba%2563k-url=https://other.invalid',
      '$max!',
      prefix + 'я' * 4096,
    ]) {
      expect(TelevisionTransfer.primary(unsafe), isNull);
    }
  });

  test(
    'two explicit steps, one request each and an independent nonce',
    () async {
      await Future.wait([transfer.open(_code), transfer.open(_code)]);
      expect(transfer.status, TelevisionStatus.ready);
      final id = (calls.single.arguments as Map)['id'] as String;
      expect(id, matches(RegExp(r'^[a-f0-9]{32}$')));
      expect(calls.single.arguments, {'id': id, 'code': _code});
      var reads = 0;
      Future<String> read() async {
        reads++;
        return '$_link#title?fallback-url=https://b.invalid';
      }

      await Future.wait([
        transfer.sendConfirmed(read),
        transfer.sendConfirmed(read),
      ]);
      await transfer.open(_code);
      await transfer.sendConfirmed(read);
      transfer.cancel();
      expect(transfer.status, TelevisionStatus.accepted);
      expect(reads, 1);
      expect(methods(), ['open', 'send']);
      expect(calls.last.arguments, {'id': id, 'link': _link});

      final other = TelevisionTransfer(() async => true);
      await other.open('ABCDEFG2');
      other.dispose();
      expect(methods(), ['open', 'send', 'open', 'cancel']);
      final next = (calls[2].arguments as Map)['id'];
      expect(next, isNot(id));
      expect(calls.last.arguments, {'id': next});
    },
  );

  test('stale input stops before open', () async {
    current = false;
    await transfer.open(_code);
    expect(transfer.status, TelevisionStatus.sourceChanged);
    expect(calls, isEmpty);
  });

  test('recheck on reply, before and after the secret read', () async {
    for (final phase in ['reply', 'ready', 'read']) {
      calls.clear();
      current = true;
      final session = TelevisionTransfer(() async => current);
      respond = (call) async {
        if (phase == 'reply') current = false;
        return call.method == 'open' ? 'ready' : 'cancelled';
      };
      await session.open(_code);
      if (phase == 'ready') current = false;
      var reads = 0;
      await session.sendConfirmed(() async {
        current = false;
        reads++;
        return _link;
      });
      expect(reads, phase == 'read' ? 1 : 0);
      expect(methods(), ['open', 'cancel']);
      expect(session.status, TelevisionStatus.sourceChanged);
      session.dispose();
    }
  });

  test(
    'no fallback for unsupported link, no retries after rejection',
    () async {
      await transfer.open(_code);
      await transfer.sendConfirmed(() async => 'http://intranet.invalid/');
      await transfer.sendConfirmed(() => fail('Must not retry'));
      expect(transfer.status, TelevisionStatus.invalidLink);
      expect(methods(), ['open', 'cancel']);
    },
  );

  test('unexpected or missing open reply cannot authorize any read', () async {
    for (final reply in ['accepted', 'other', null, 'throw']) {
      calls.clear();
      final session = TelevisionTransfer(() async => true);
      respond = (_) async {
        if (reply == 'throw') throw PlatformException(code: 'synthetic');
        return reply;
      };
      await session.open(_code);
      await session.sendConfirmed(() => fail('Not ready'));
      expect(session.status, TelevisionStatus.failed);
      expect(methods(), ['open', 'cancel']);
      session.dispose();
    }
  });

  test('native failure codes are terminal and never cause a retry', () async {
    for (final reason in [
      TelevisionStatus.invalid,
      TelevisionStatus.expired,
      TelevisionStatus.used,
      TelevisionStatus.limited,
      TelevisionStatus.changed,
      TelevisionStatus.cancelled,
      TelevisionStatus.failed,
      TelevisionStatus.unknown,
    ]) {
      calls.clear();
      final session = TelevisionTransfer(() async => true);
      respond = (call) async => call.method == 'open' ? 'ready' : reason.name;
      await session.open(_code);
      await session.sendConfirmed(() async => _link);
      await session.sendConfirmed(() => fail('No retry'));
      await session.open(_code);
      expect(session.status, reason);
      expect(methods(), ['open', 'send', 'cancel']);
      session.dispose();
    }
  });

  test('invalid send reply or channel error leaves delivery unknown', () async {
    for (final reply in ['ready', 'other', null, 'throw']) {
      calls.clear();
      final session = TelevisionTransfer(() async => true);
      respond = (call) async {
        if (call.method == 'open') return 'ready';
        if (reply == 'throw') throw PlatformException(code: 'synthetic');
        return reply;
      };
      await session.open(_code);
      await session.sendConfirmed(() async => _link);
      await session.sendConfirmed(() => fail('Must not retry'));
      expect(session.status, TelevisionStatus.unknown);
      expect(methods(), ['open', 'send', 'cancel']);
      session.dispose();
    }
  });

  testWidgets('ready expires after two minutes without reading a secret', (
    t,
  ) async {
    await transfer.open(_code);
    await t.pump(const Duration(seconds: 119));
    expect(transfer.status, TelevisionStatus.ready);
    await t.pump(const Duration(seconds: 1));
    expect(transfer.status, TelevisionStatus.expired);
    await transfer.sendConfirmed(() => fail('Expired'));
    expect(methods(), ['open', 'cancel']);
  });

  for (final phase in ['open', 'read', 'send']) {
    testWidgets('late $phase result cannot resume or retry after timeout', (
      t,
    ) async {
      final pending = Completer<String>();
      respond = (call) async {
        if (call.method == phase) return await pending.future;
        return call.method == 'open' ? 'ready' : 'cancelled';
      };
      final request = transfer
          .open(_code)
          .then(
            (_) => transfer.sendConfirmed(
              () => phase == 'read' ? pending.future : Future.value(_link),
            ),
          );
      await t.pump();
      await t.pump(const Duration(seconds: 19));
      await request;
      pending.complete(
        phase == 'read'
            ? _link
            : phase == 'open'
            ? 'ready'
            : 'accepted',
      );
      await t.pump();
      await transfer.sendConfirmed(() => fail('Must not read again'));
      expect(
        transfer.status,
        phase == 'send' ? TelevisionStatus.unknown : TelevisionStatus.failed,
      );
      expect(methods(), ['open', if (phase == 'send') 'send', 'cancel']);
    });
  }
}
