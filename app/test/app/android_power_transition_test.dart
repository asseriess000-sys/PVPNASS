import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';

void main() {
  testWidgets(
    'Android wait reflection fades in and out only during transition',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.settingsDao.put('ui.glass', 'balanced');
      final phase = ValueNotifier(VpnPhase.disconnected);
      final ratio = ValueNotifier<double>(2);
      final reduce = ValueNotifier(false);
      final dark = ValueNotifier(true);
      addTearDown(phase.dispose);
      addTearDown(ratio.dispose);
      addTearDown(reduce.dispose);
      addTearDown(dark.dispose);
      final surface = find.byKey(const Key('power-surface'));
      CustomPainter paint() => tester.widget<CustomPaint>(surface).painter!;
      final key = find.byKey(const Key('power-action'));
      Future<void> start(VpnPhase next) async {
        phase.value = next;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
      }

      Future<void> finish() async {
        await tester.pump(const Duration(milliseconds: 340));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }

      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              studioProvider.overrideWithValue(auraStyle),
              motionAllowedProvider.overrideWithValue(true),
            ],
            child: MaterialApp(
              home: ListenableBuilder(
                listenable: Listenable.merge([phase, ratio, reduce, dark]),
                builder: (context, _) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    devicePixelRatio: ratio.value,
                    disableAnimations: reduce.value,
                  ),
                  child: Theme(
                    data: ThemeData(
                      brightness: dark.value
                          ? Brightness.dark
                          : Brightness.light,
                      platform: TargetPlatform.android,
                    ),
                    child: Center(
                      child: PowerEffect(
                        phase: phase.value,
                        label: phase.value.name,
                        onPressed: () {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final hit = tester.getRect(key);
        await start(VpnPhase.connecting);
        expect(tester.binding.transientCallbackCount, greaterThan(0));
        expect(surface, findsOneWidget);
        final entering = paint();
        await tester.pump(const Duration(milliseconds: 100));
        expect(paint().shouldRepaint(entering), isTrue);
        await finish();
        final waiting = paint();
        await tester.pump(const Duration(milliseconds: 90));
        expect(paint().shouldRepaint(waiting), isFalse);
        expect(tester.binding.transientCallbackCount, 0);
        expect(tester.getRect(key), hit);

        await start(VpnPhase.connected);
        final on = paint();
        await finish();
        expect(paint().shouldRepaint(on), isTrue);
        await start(VpnPhase.disconnecting);
        await finish();
        expect(paint().shouldRepaint(waiting), isFalse);
        await start(VpnPhase.disconnected);
        final leaving = paint();
        await finish();
        expect(paint().shouldRepaint(leaving), isTrue);
        expect(tester.binding.transientCallbackCount, 0);
        expect(tester.getRect(key), hit);

        final idle = paint();
        await start(VpnPhase.connecting);
        await start(VpnPhase.disconnected);
        await finish();
        expect(paint().shouldRepaint(idle), isFalse);
        expect(tester.binding.transientCallbackCount, 0);
        ratio.value = 3;
        dark.value = false;
        await tester.pump();
        expect(paint().shouldRepaint(idle), isTrue);
        expect(tester.getRect(key), hit);
        dark.value = true;
        await tester.pumpAndSettle();
        expect(paint().shouldRepaint(idle), isFalse);
        expect(tester.binding.transientCallbackCount, 0);

        reduce.value = true;
        await start(VpnPhase.connecting);
        expect(tester.binding.transientCallbackCount, 0);
        expect(paint().shouldRepaint(waiting), isFalse);
        await start(VpnPhase.error);
        expect(tester.binding.transientCallbackCount, 0);
        expect(paint().shouldRepaint(waiting), isTrue);
        await finish();
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      }
    },
  );
}
