import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/vpn/fake_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

void main() {
  for (final scenario in DemoScenario.values) {
    testWidgets('demo: ${scenario.name}', (tester) async {
      final engine = FakeVpnEngine(scenario: scenario);
      addTearDown(engine.dispose);
      final states = <VpnPhase>[];
      final sub = engine.changes.listen((s) => states.add(s.phase));
      addTearDown(sub.cancel);
      engine
        ..connect(7)
        ..connect(8);
      expect(engine.current.nodeId, 7);
      expect(engine.current.phase, VpnPhase.connecting);
      await tester.pump(const Duration(seconds: 1));
      if (scenario == DemoScenario.slow) {
        expect(engine.current.phase, VpnPhase.connecting);
        await tester.pump(const Duration(seconds: 5));
      }
      if (scenario == DemoScenario.failure) {
        expect(engine.current.error, VpnError.connectionFailed);
      } else {
        expect(engine.current.phase, VpnPhase.connected);
        await tester.pump(const Duration(seconds: 1));
        final first = engine.current;
        await tester.pump(const Duration(seconds: 1));
        expect(engine.current.downloadKiB, isNot(first.downloadKiB));
        expect(engine.current.uploadKiB, isNot(first.uploadKiB));
        expect(engine.current.seconds, 2);
        if (scenario == DemoScenario.interruption) {
          await tester.pump(const Duration(seconds: 2));
          expect(engine.current.error, VpnError.connectionLost);
        }
      }
      engine.disconnect();
      expect(engine.current.phase, VpnPhase.disconnecting);
      await tester.pump(const Duration(seconds: 1));
      expect(states.last, VpnPhase.disconnected);
      expect(engine.current.nodeId, isNull);
      expect(engine.current.seconds, 0);
    });
  }

  testWidgets('отмена ожидания не оживляет предыдущую сессию', (tester) async {
    final engine = FakeVpnEngine(scenario: DemoScenario.slow)
      ..connect(1)
      ..disconnect();
    await tester.pump(const Duration(seconds: 1));
    engine.connect(2);
    await tester.pump(const Duration(seconds: 5));
    expect(engine.current.phase, VpnPhase.connecting);
    expect(engine.current.nodeId, 2);
    engine.dispose();
    await tester.pump(const Duration(seconds: 2));
    expect(engine.current.phase, VpnPhase.connecting);
  });
}
