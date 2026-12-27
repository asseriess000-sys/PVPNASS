import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_card.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

const _capture = Key('glass-capture');

Widget _scene({
  double ratio = 1,
  double width = 320,
  double height = 68,
  bool light = false,
  int revision = 0,
  int copies = 1,
}) {
  final theme = light ? AppTheme.light(auraStyle) : AppTheme.dark(auraStyle);
  return ProviderScope(
    overrides: [
      studioProvider.overrideWithValue(auraStyle),
      reduceTransparencyProvider.overrideWithValue(false),
    ],
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(devicePixelRatio: ratio),
        child: Theme(
          data: theme.copyWith(platform: TargetPlatform.android),
          child: Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: _capture,
              child: ColoredBox(
                color: Colors.black,
                child: BackdropGroup(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < copies; i++)
                        SizedBox(
                          key: ValueKey((revision, i)),
                          width: width,
                          height: height,
                          child: const GlassCard(
                            padding: EdgeInsets.zero,
                            quality: GlassQuality.high,
                            child: SizedBox.expand(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<int> _center(WidgetTester t) async {
  final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(_capture));
  final sample = await t.runAsync(() async {
    final image = await boundary.toImage();
    try {
      final rgba = (await image.toByteData())!;
      final index = (image.width * (image.height ~/ 2) + image.width ~/ 2) * 4;
      return rgba.getUint8(index);
    } finally {
      image.dispose();
    }
  });
  return sample!;
}

void main() {
  testWidgets('Android glass paints at native resolution on its first frame', (
    t,
  ) async {
    await t.pumpWidget(_scene());
    final dark = await _center(t);
    expect(dark, greaterThan(0));
    await t.pumpWidget(_scene(light: true));
    final day = await _center(t);
    expect(day, greaterThan(dark + 70));
    await t.pumpWidget(_scene(light: true, ratio: 2));
    expect(await _center(t), closeTo(day, 2));
    await t.pumpWidget(_scene(light: true, width: 400, height: 300, ratio: 3));
    expect(await _center(t), closeTo(day, 2));
  });

  testWidgets('Android glass cache is shared, bounded and released', (t) async {
    final previous = ui.Image.onCreate;
    final created = <ui.Image>[];
    ui.Image.onCreate = (image) {
      previous?.call(image);
      created.add(image);
    };
    addTearDown(() => ui.Image.onCreate = previous);
    List<ui.Image> active() => created.where((i) => !i.debugDisposed).toList();

    await t.pumpWidget(_scene(copies: 6));
    final first = active().single;
    expect((first.width, first.height), (320, 136));
    await t.pumpWidget(_scene(copies: 6, revision: 1));
    expect(active().single, same(first));

    await t.pumpWidget(_scene(ratio: 2));
    expect(first.debugDisposed, isTrue);
    final dense = active().single;
    expect((dense.width, dense.height), (640, 272));
    await t.pumpWidget(_scene(light: true, ratio: 2));
    expect(dense.debugDisposed, isTrue);
    final day = active().single;
    expect(day.width * day.height * 4, lessThanOrEqualTo(3 * 1024 * 1024));
    t.binding.handleMemoryPressure();
    expect(day.debugDisposed, isTrue);
    await t.pumpWidget(_scene(light: true, ratio: 2, revision: 2));
    final restored = active().single;
    expect((restored.width, restored.height), (640, 272));

    // Большие панели отрисовываются напрямую, без выделения текстуры.
    final count = created.length;
    await t.pumpWidget(_scene(ratio: 3, width: 400, height: 300));
    expect(created, hasLength(count));
    expect(active(), isEmpty);
    await t.pumpWidget(_scene());
    final last = active().single;
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
    expect(last.debugDisposed, isTrue);
  });
}
