import 'package:drift/native.dart';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, kSecondaryMouseButton;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/features/home/automatic_choice.dart';
import 'package:pvpnass/features/home/latency_indicator.dart';
import 'package:pvpnass/features/settings/settings_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

void main() {
  test('a successful slow response is not a failure, even near expiry', () {
    final at = DateTime.utc(2026, 12, 21, 21, 45, 37);
    final end = at.add(AutomaticChoice.lifetime);
    final expired = end.add(const Duration(microseconds: 1));
    expect(const LatencySample(null, null).status(at), LatencyStatus.empty);
    for (final ms in [1, 150, 480, 1500]) {
      final result = LatencySample(ms, at);
      expect(result.status(at), LatencyStatus.reachable);
      expect(result.status(end), LatencyStatus.reachable);
      expect(result.status(expired), LatencyStatus.stale);
      expect(LatencySample(ms, expired).status(at), LatencyStatus.stale);
      expect(
        LatencySample(ms, at, testing: true).status(expired),
        LatencyStatus.checking,
      );
    }
    for (final ms in [null, 0, -1]) {
      expect(LatencySample(ms, at).status(at), LatencyStatus.failed);
      expect(LatencySample(ms, at).status(expired), LatencyStatus.stale);
    }
    expect(ProbeSettings.keys.contains(ProbeSettings.showTime), isFalse);
    expect(ProbeSettings.keys.contains(ProbeSettings.display), isFalse);
  });

  late AppDatabase db;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  Future<void> start(WidgetTester t, Locale locale, Widget child) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(auraStyle),
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: child),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> stop(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
  }

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets(
      'all five styles show the local clock, detail on right click but no hover popups in $locale',
      (t) async {
        final l = await AppLocalizations.delegate.load(locale);
        final at = DateTime.now().toUtc().subtract(const Duration(minutes: 2));
        final sample = LatencySample(480, at);
        await db.settingsDao.put(ProbeSettings.showTime, 'on');
        await db.settingsDao.put(ProbeSettings.display, 'time');
        await db.settingsDao.put(
          ProviderOptions.key(2),
          ProviderOptions.encode({
            'ping.display': 'check',
            'ping.showTime': 'off',
          }),
        );
        await start(
          t,
          locale,
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final mode in ProbeSettings.displays)
                  LatencyIndicator(
                    480,
                    lastDelayAt: at,
                    preview: mode,
                    longPress: true,
                  ),
                LatencyIndicator(480, lastDelayAt: at, subscriptionId: 2),
              ],
            ),
          ),
        );
        try {
          expect(find.text(sample.clock()), findsNWidgets(5));
          expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
          expect(find.byIcon(Icons.priority_high_rounded), findsNothing);
          expect(find.text(l.delayValue(480)), findsNWidgets(2));
          final icon = find.byIcon(Icons.check_rounded).first;
          final message = sample.describe(
            t.element(icon),
            LatencyStatus.reachable,
          );
          expect(message, contains(l.delayValue(480)));
          expect(message, contains(sample.clock(seconds: true)));
          expect(find.byType(Tooltip), findsNothing);
          expect(find.text(message, findRichText: true), findsNothing);
          final mouse = await t.createGesture(
            kind: PointerDeviceKind.mouse,
            buttons: kSecondaryMouseButton,
          );
          await mouse.addPointer(location: Offset.zero);
          await mouse.moveTo(t.getCenter(icon));
          await t.pump(const Duration(seconds: 1));
          await t.pumpAndSettle();
          expect(find.text(message, findRichText: true), findsNothing);
          await mouse.down(t.getCenter(icon));
          await mouse.up();
          await t.pumpAndSettle();
          expect(find.text(message, findRichText: true), findsOneWidget);
          await mouse.removePointer();
          await t.pumpAndSettle();
          await db.settingsDao.remove(ProviderOptions.key(2));
          await t.pumpAndSettle();
          expect(find.text(sample.clock()), findsNWidgets(6));
          expect(find.byIcon(Icons.check_rounded), findsOneWidget);
          expect(find.text(l.delayValue(480)), findsNWidgets(3));
          expect(t.takeException(), isNull);
        } finally {
          await stop(t);
        }
      },
    );

    testWidgets(
      'settings change status and time without clearing measurements in $locale',
      (t) async {
        final l = await AppLocalizations.delegate.load(locale);
        t.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(320, 480);
        addTearDown(t.view.reset);
        t.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final row = await db.serverNodesDao.insert(
          ServerNodesCompanion.insert(
            stableKey: 'fixture',
            name: 'Test',
            protocol: 'socks',
            address: 'test.invalid',
            port: 1080,
            rawSource: 'socks://test.invalid:1080',
          ),
        );
        final at = DateTime(2026, 12, 21, 16, 20, 45);
        await db.serverNodesDao.saveDelay(row, 480, at);
        await start(
          t,
          locale,
          SettingsView(initialSection: l.pingSettings, onBack: () {}),
        );
        Future<void> tap(String label) async {
          final finder = find.text(label);
          await Scrollable.ensureVisible(t.element(finder), alignment: .45);
          await t.pumpAndSettle();
          await t.tap(finder);
          await t.pumpAndSettle();
        }

        try {
          await tap(l.pingV2Check);
          expect(find.byType(LatencyLegend), findsOneWidget);
          expect(await db.settingsDao.get(ProbeSettings.display), 'check');
          await tap(l.pingV2ShowTime);
          expect(await db.settingsDao.get(ProbeSettings.showTime), 'on');
          final node = (await db.serverNodesDao.byId(row))!;
          expect(node.lastDelayMs, 480);
          expect(node.lastDelayAt, at);
          expect(t.takeException(), isNull);
        } finally {
          await stop(t);
        }
      },
    );
  }

  testWidgets('empty, checking, failure and stale are distinct in check mode', (
    t,
  ) async {
    final now = DateTime.now();
    final old = now.subtract(const Duration(minutes: 6));
    await db.settingsDao.put(ProbeSettings.display, 'check');
    await db.settingsDao.put(ProbeSettings.showTime, 'on');
    await start(
      t,
      const Locale('en'),
      Column(
        children: [
          const LatencyIndicator(null),
          LatencyIndicator(480, lastDelayAt: now, testing: true),
          LatencyIndicator(null, lastDelayAt: now),
          LatencyIndicator(null, lastDelayAt: old),
          LatencyIndicator(480, lastDelayAt: old),
        ],
      ),
    );
    try {
      expect(find.byIcon(Icons.remove_rounded), findsOneWidget);
      expect(find.byIcon(Icons.hourglass_top_rounded), findsOneWidget);
      expect(find.byIcon(Icons.priority_high_rounded), findsOneWidget);
      expect(find.byIcon(Icons.schedule_rounded), findsNWidgets(2));
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      expect(find.byType(Tooltip), findsNothing);
      expect(find.text(LatencySample(480, now).clock()), findsOneWidget);
      expect(find.text(LatencySample(480, old).clock()), findsNWidgets(2));
    } finally {
      await stop(t);
    }
  });
}
