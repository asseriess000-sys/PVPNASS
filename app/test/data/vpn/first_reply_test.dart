import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/vpn/session_engine.dart';

void main() {
  test('idle time and rounded rates cannot generate a warning', () {
    final watch = FirstReplyWatch();
    bool sample(int s, int up, int down) =>
        watch.sample(seconds: s, sent: up, received: down);
    expect(sample(0, 0, 0), isFalse);
    expect(sample(300, 0, 0), isFalse);
    expect(sample(400, 23, 0), isFalse);
    expect(sample(407, 40, 0), isFalse);
    expect(sample(408, 40, 0), isTrue);
    expect(sample(409, 40, 1), isFalse);
    expect(sample(600, 40, 1), isFalse);
  });

  test('a reboot, missing counters or network switch clears the deadline', () {
    final watch = FirstReplyWatch();
    bool sample(int seconds, int? up, int? down) =>
        watch.sample(seconds: seconds, sent: up, received: down);
    expect(sample(2, 100, 0), isFalse);
    expect(sample(12, 50, 0), isFalse);
    expect(sample(20, null, null), isFalse);
    expect(sample(21, 100, 0), isFalse);
    expect(sample(50, 110, null), isFalse);
    expect(sample(51, 120, 0), isFalse);
    expect(sample(59, 120, 0), isTrue);
    watch.reset();
    expect(sample(65, 150, 0), isFalse);
    expect(sample(1, 150, 0), isFalse);
    expect(sample(9, 150, 0), isTrue);
    expect(sample(10, 150, -1), isFalse);
  });
}
