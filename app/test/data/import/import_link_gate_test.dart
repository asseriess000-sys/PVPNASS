import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/import/import_link_gate.dart';

void main() {
  test('duplicate delivery waits for completion and a short cooldown', () {
    var elapsed = Duration.zero;
    final gate = ImportLinkGate(elapsed: () => elapsed);
    const link = 'pvpnass://add/https://source.invalid/demo';
    final finish = gate.reserve(link)!;
    expect(gate.reserve(link), isNull);
    elapsed = const Duration(minutes: 5);
    expect(gate.reserve(link), isNull);
    final second = gate.reserve('$link-2')!;
    finish();
    second();
    expect(gate.reserve(link), isNull);
    elapsed += const Duration(seconds: 2);
    final next = gate.reserve(link)!;
    finish();
    expect(gate.reserve(link), isNull);
    next();
  });

  test('pending confirmations are bounded even for different URLs', () {
    final gate = ImportLinkGate();
    final pending = [for (var i = 0; i < 8; i++) gate.reserve('pending-$i')!];
    expect(gate.reserve('one-too-many'), isNull);
    pending.first();
    for (var i = 0; i < 80; i++) {
      gate.reserve('other-$i')!();
    }
    expect(gate.reserve('pending-7'), isNull);
  });
}
