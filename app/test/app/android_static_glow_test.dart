import 'dart:typed_data';

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/ambient_clock.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';

void main() {
  testWidgets(
    'Android caches idle waves and releases them on input or low memory',
    (tester) async {
      final ratio = ValueNotifier<double>(2);
      addTearDown(ratio.dispose);
      final frozen = find.descendant(
        of: find.byType(StudioBackground),
        matching: find.byType(RawImage),
      );
      Future<void> idle() async {
        await tester.pump(DecorationActivity.idleDelay);
        await tester.pump();
      }

      Future<void> wake() async {
        await tester.tap(find.byType(StudioBackground), warnIfMissed: false);
        await tester.pump();
      }

      Future<Uint8List> pixels() async {
        final layer = tester.renderObject<RenderRepaintBoundary>(
          find
              .descendant(
                of: find.byType(StudioBackground),
                matching: find.byType(RepaintBoundary),
              )
              .first,
        );
        final result = await tester.runAsync(() async {
          final image = await layer.toImage(pixelRatio: ratio.value);
          try {
            return (await image.toByteData())!.buffer.asUint8List();
          } finally {
            image.dispose();
          }
        });
        return result!;
      }

      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: TargetPlatform.android),
            home: Center(
              child: SizedBox(
                width: 280,
                height: 480,
                child: ValueListenableBuilder<double>(
                  valueListenable: ratio,
                  builder: (context, dpr, _) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(devicePixelRatio: dpr),
                    child: const DecorationActivity(
                      child: StudioBackground(
                        style: auraStyle,
                        animated: true,
                        cacheIdleWaves: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(frozen, findsNothing);
        await idle();
        expect(frozen, findsOneWidget);
        final initial = tester.widget<RawImage>(frozen).image!;
        expect(initial.width, 560);
        expect(initial.height, 960);
        ratio.value = 3;
        await tester.pump();
        expect(initial.debugDisposed, isTrue);
        final resized = tester.widget<RawImage>(frozen).image!;
        expect(resized.width, 840);
        await wake();
        expect(frozen, findsNothing);
        expect(resized.debugDisposed, isTrue);
        await idle();
        expect(frozen, findsOneWidget);
        final behind = tester.widget<RawImage>(frozen).image!;
        final navigator =
            Navigator.of(
              tester.element(find.byType(StudioBackground)),
            )..push<void>(
              MaterialPageRoute<void>(builder: (_) => const SizedBox.expand()),
            );
        await tester.pumpAndSettle();
        expect(behind.debugDisposed, isTrue);
        navigator.pop();
        await tester.pumpAndSettle();
        expect(frozen, findsOneWidget);
        final after = tester.widget<RawImage>(frozen).image!;
        final cached = await pixels();
        tester.binding.handleMemoryPressure();
        await tester.pump();
        expect(after.debugDisposed, isTrue);
        expect(frozen, findsNothing);
        final direct = await pixels();
        expect(cached.length, direct.length);
        var error = 0;
        for (var i = 0; i < direct.length; i++) {
          error += (cached[i] - direct[i]).abs();
        }
        expect(error / direct.length, lessThan(.5));
        await wake();
        ratio.value = 6;
        await tester.pump();
        await idle();
        expect(frozen, findsNothing);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      }
    },
  );
}
