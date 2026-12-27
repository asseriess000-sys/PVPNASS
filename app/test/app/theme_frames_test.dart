import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/ambient_clock.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/landscape.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';

void main() {
  testWidgets('background rate is bounded and hidden screens stop ticking', (
    t,
  ) async {
    final clock = AmbientClock(
      const Duration(seconds: 16),
      const Duration(milliseconds: 50),
    );
    addTearDown(clock.dispose);
    var ticks = 0;
    clock.animation.addListener(() => ticks++);
    Future<void> display(bool visible) => t.pumpWidget(
      TickerMode(
        enabled: visible,
        child: Builder(
          builder: (context) {
            clock.update(context, active: true);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await display(true);
    await t.pump(const Duration(seconds: 1));
    expect(ticks, inInclusiveRange(1, 20));
    final first = ticks;
    await display(false);
    await t.pump(const Duration(seconds: 1));
    expect(ticks, first);
    await display(true);
    clock.didChangeAppLifecycleState(AppLifecycleState.paused);
    await t.pump(const Duration(seconds: 1));
    expect(ticks, first);
    clock.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await t.pump(const Duration(milliseconds: 100));
    expect(ticks, greaterThan(first));
    await display(false);
  });

  testWidgets(
    'touch shifts the two layers in opposite directions and reduced motion stops them',
    (t) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.settingsDao.put('ui.motion', 'on');
      await db.settingsDao.put(
        studioKey,
        jsonEncode({...auraStyle, 'background': 'lofi'}),
      );
      try {
        await t.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              theme: AppTheme.dark(auraStyle),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: const GlowBackground(
                child: ColoredBox(color: Colors.transparent),
              ),
            ),
          ),
        );
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 40));
        }
        expect(find.byType(AnimatedSlide), findsNWidgets(2));
        final touch = await t.startGesture(const Offset(230, 110));
        await touch.moveTo(const Offset(600, 150));
        await t.pump();
        final layers = t.widgetList<AnimatedSlide>(find.byType(AnimatedSlide));
        expect(layers.first.offset.dx, lessThan(0));
        expect(layers.last.offset.dx, greaterThan(0));
        await touch.up();
        await t.pump();
        expect(
          t
              .widgetList<AnimatedSlide>(find.byType(AnimatedSlide))
              .every((e) => e.offset == Offset.zero),
          isTrue,
        );
        await db.settingsDao.put('ui.motion', 'off');
        await t.pumpAndSettle();
        expect(find.byType(AnimatedSlide), findsNothing);
        expect(
          t.widget<StudioBackground>(find.byType(StudioBackground)).animated,
          isFalse,
        );
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(Duration.zero);
        await db.close();
      }
    },
  );
  testWidgets(
    'backgrounds, full resolution assets and all three mascot states',
    (t) async {
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(720, 1800);
      addTearDown(t.view.reset);
      final db = AppDatabase(NativeDatabase.memory());
      await db.settingsDao.put('ui.motion', 'off');
      const capture = Key('artwork');
      Future<void> draw(Widget child) async {
        await t.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              theme: AppTheme.dark(auraStyle),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: RepaintBoundary(key: capture, child: child),
            ),
          ),
        );
        await t.pumpAndSettle();
      }

      await draw(const SizedBox.shrink());
      final root = t.element(find.byKey(capture));
      await t.runAsync(() async {
        for (final file in landscapeAssets.values.map((e) => e.$1).toSet()) {
          await precacheImage(
            AssetImage('assets/images/scene_$file.png'),
            root,
          );
        }
      });
      final ids = [
        ...landscapeAssets.keys,
        'carbon',
        'carbonGold',
        'pixels',
        'kyoto',
        'fireflies',
        'aurora',
        'alps',
        'holiday',
        'terminal',
        'esports',
      ];
      expect(ids.toSet(), hasLength(24));
      await draw(
        Wrap(
          children: [
            for (final id in ids)
              SizedBox(
                width: 180,
                height: 300,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Theme(
                    data: id == 'kyoto'
                        ? AppTheme.light(auraStyle)
                        : AppTheme.dark(auraStyle),
                    child: StudioBackground(
                      style: {
                        ...auraStyle,
                        'background': id,
                        'accent': switch (id) {
                          'carbon' => 'FF314C',
                          'carbonGold' => 'FFBC45',
                          'kyoto' => 'E13645',
                          'alps' => '889EFF',
                          'holiday' => '5EE8AB',
                          'terminal' => '56DCD1',
                          'esports' => 'A13AFF',
                          _ => 'A58AFF',
                        },
                      },
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
      expect(find.byType(Landscape), findsNWidgets(14));
      expect(t.takeException(), isNull);
      await expectLater(
        find.byKey(capture),
        matchesGoldenFile('goldens/scenes-ru-720.png'),
      );
      t.view.physicalSize = const Size(960, 360);
      await draw(
        ColoredBox(
          color: const Color(0xff141321),
          child: Wrap(
            children: [
              for (final phase in [
                VpnPhase.disconnected,
                VpnPhase.connecting,
                VpnPhase.connected,
              ])
                for (final key in [
                  'beams',
                  'gem',
                  'grin',
                  'bud',
                  'sprite',
                  'bot',
                  'astronaut',
                  'fox',
                ])
                  SizedBox.square(
                    dimension: 120,
                    child: Center(
                      child: SizedBox.square(
                        dimension: 100,
                        child: FittedBox(
                          child: PowerEffect(
                            preview: {...auraStyle, 'power': key},
                            phase: phase,
                            label: key,
                            onPressed: () {},
                            thumbnail: true,
                          ),
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      );
      expect(t.takeException(), isNull);
      await expectLater(
        find.byKey(capture),
        matchesGoldenFile('goldens/powers-ru-960.png'),
      );
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(Duration.zero);
      await db.close();
    },
  );
}
