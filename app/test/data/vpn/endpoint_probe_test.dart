import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/vpn/endpoint_probe.dart';

void main() {
  const options = (
    method: 'TCP',
    service: 'google',
    mode: 'fresh',
    samples: 3,
    timeout: 10,
  );
  final a = InternetAddress('2001:db8::1');
  final b = InternetAddress('2001:db8::2');
  final v4 = InternetAddress('192.0.2.1');
  test(
    'unavailable IPv6 leaves budget for IPv4, samples use one address',
    () async {
      final called = <InternetAddress>[];
      final result = await EndpointProbe().collect(
        [a, a, b, v4],
        options,
        Stopwatch(),
        (ip, duration) async {
          called.add(ip);
          if (ip == a) {
            expect(duration.inMilliseconds, lessThan(5000));
            throw const SocketException('unavailable');
          }
          return [0, 0, 180, 33, 45][called.length];
        },
      );
      expect(result, 45);
      expect(called, [a, v4, v4, v4]);
    },
  );

  test('partial sample never mixes two endpoints', () async {
    var count = 0;
    final result = await EndpointProbe().collect([a, b], options, Stopwatch(), (
      ip,
      _,
    ) async {
      expect(ip, a);
      return count++ == 0 ? 11 : null;
    });
    expect(result, isNull);
    expect(count, 2);
  });

  test('cancel interrupts a pending direct probe immediately', () async {
    final pending = Completer<int?>();
    final probe = EndpointProbe();
    final result = probe.collect(
      [v4],
      options,
      Stopwatch(),
      (_, _) => pending.future,
    );
    probe.cancel();
    expect(await result, isNull);
    pending.complete(42);
    expect(EndpointProbe.parseReply('reply time=12,64 ms', windows: false), 13);
  });
}
