import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/server_name.dart';
import 'package:pvpnass/features/settings/android_vpn_protection.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';

import '../support/android_ui_fakes.dart';

void main() {
  for (final (theme, scale) in [
    (ThemePreference.dark, 1.0),
    (ThemePreference.light, 1.6),
  ]) {
    testWidgets(
      'Android home keeps independent actions at ${theme.name} x$scale',
      (t) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        t.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(390, 844);
        addTearDown(t.view.reset);
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final events = StreamController<VpnSession>.broadcast();
        addTearDown(events.close);
        final engine = RecordingAndroidVpnEngine()..events = events.stream;
        final sub = await db.subscriptionsDao.insert(
          SubscriptionsCompanion.insert(name: 'Nordic', urlSecretKey: 'sample'),
        );
        final id = await db.serverNodesDao.insert(
          ServerNodesCompanion.insert(
            subscriptionId: Value(sub),
            name: '🇫🇮 Helsinki',
            stableKey: 'test',
            protocol: 'socks',
            address: 'test.invalid',
            port: 1080,
            rawSource: 'socks://test.invalid:1080',
            lastDelayMs: const Value(30),
          ),
        );
        await db.settingsDao.put(SubscriptionRepository.selectedNodeKey, '$id');
        await db.settingsDao.put('ui.season', 'off');
        if (scale > 1) {
          await db.settingsDao.put('ui.motion', 'off');
          await db.settingsDao.put('ui.reduceTransparency', 'on');
        }
        try {
          await t.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                vpnEngineProvider.overrideWithValue(engine),
                systemManagedVpnProvider.overrideWith((_) async => false),
                subscriptionRepositoryProvider.overrideWithValue(
                  RejectedRefreshRepository(),
                ),
                secureStoreProvider.overrideWithValue(InMemorySecureStore()),
                initialPreferencesProvider.overrideWithValue(
                  AppPreferences(
                    language: LanguagePreference.russian,
                    theme: theme,
                  ),
                ),
              ],
              child: const PvpnassApp(),
            ),
          );
          await t.pumpAndSettle();
          Finder byKey(String name) => find.byKey(Key(name));
          final power = byKey('power-action');
          final picker = byKey('server-picker');
          final ping = byKey('ping-current');
          final favorite = byKey('favorite-current');
          final l = AppLocalizations.of(t.element(find.byType(PowerEffect)));
          final status = find.text(l.statusOff);
          final clock = find.text('00:00:00');
          expect(t.getBottomLeft(status).dy, lessThan(t.getTopLeft(clock).dy));
          expect(t.getBottomLeft(clock).dy, lessThan(t.getTopLeft(power).dy));
          // FittedBox меняет размер кнопки при выводе на экран.
          // Проверяем фактическую область касания после масштабирования.
          expect(t.getRect(power).width, greaterThanOrEqualTo(160));
          for (final target in [power, picker, ping, favorite]) {
            expect(target.hitTestable(), findsOneWidget);
            expect(t.getSize(target).shortestSide, greaterThanOrEqualTo(48));
          }
          expect(t.getRect(picker).overlaps(t.getRect(ping)), isFalse);
          expect(t.getRect(ping).overlaps(t.getRect(favorite)), isFalse);

          final buttonRect = t.getRect(power);
          double depth() => PressFeedback.depthOf(t.element(power));
          expect(depth(), 0);
          final gesture = await t.startGesture(buttonRect.center);
          await t.pump();
          await t.pump(const Duration(milliseconds: 100));
          expect(depth(), scale > 1 ? 0 : 1);
          expect(t.getRect(power), buttonRect);
          expect(find.text(l.statusOn), findsNothing);
          expect(engine.opens, isEmpty);
          await gesture.cancel();
          await t.pumpAndSettle();
          expect(depth(), 0);
          expect(t.getRect(power), buttonRect);
          expect(engine.opens, isEmpty);

          // Сообщения платформы приходят и без касания главной кнопки.
          for (final phase in [
            VpnPhase.connecting,
            VpnPhase.connected,
            VpnPhase.disconnecting,
            VpnPhase.disconnected,
          ]) {
            engine.current = VpnSession(phase, nodeId: id, seconds: 5422);
            events.add(engine.current);
            await t.pumpAndSettle();
            final on = phase == VpnPhase.connected
                ? findsOneWidget
                : findsNothing;
            expect(find.text(l.statusOn), on);
            expect(find.text('01:30:22'), on);
            expect(
              t.widget<PowerEffect>(find.byType(PowerEffect)).phase,
              phase,
            );
            if (phase == VpnPhase.connected) {
              await _activeCheck(t, l);
            }
          }
          await db.settingsDao.put(
            studioKey,
            jsonEncode({...auraStyle, 'timer': 'off', 'buttonSize': 'small'}),
          );
          await t.pumpAndSettle();
          expect(clock, findsNothing);
          expect(t.getRect(power).width, lessThan(buttonRect.width));

          engine.current = VpnSession(
            VpnPhase.error,
            error: VpnError.networkUnavailable,
            nodeId: id,
          );
          events.add(engine.current);
          await t.pumpAndSettle();
          expect(find.text(l.linuxWaiting), findsOneWidget);
          expect(byKey('connection-retry').hitTestable(), findsOneWidget);
          expect(power.hitTestable(), findsOneWidget);
          if (theme == ThemePreference.light) {
            // Образцы фона под текстом на светлых волнах, 390 × 844.
            void readable(String text, Color background) {
              final ink = t.widget<Text>(find.text(text)).style!.color!;
              final ratio =
                  (background.computeLuminance() + .05) /
                  (ink.computeLuminance() + .05);
              expect(ratio, greaterThanOrEqualTo(4.5), reason: text);
            }

            readable(l.linuxWaiting, const Color(0xffeadee1));
            readable(l.delayValue(30), const Color(0xffdcd9e4));
          }
          expect(
            find.descendant(
              of: find.byType(PowerEffect),
              matching: find.byIcon(Icons.refresh_rounded),
            ),
            findsNothing,
          );
          expect(engine.measured, isEmpty);
          expect(engine.opens, isEmpty);
          expect(engine.stops, 0);
        } finally {
          await t.pumpWidget(const SizedBox.shrink());
          await t.pump(Duration.zero);
        }
      },
    );
  }
}

Future<void> _activeCheck(WidgetTester t, AppLocalizations l) async {
  final messenger = t.binding.defaultBinaryMessenger;
  var probes = 0;
  // Отвечаем на проверку на границе Flutter. Служба и сеть не запускаются.
  messenger.setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
    if (call.method != 'checkActive') return null;
    return (++probes).isOdd ? -8 : 47;
  });
  final initial = t.view.physicalSize;
  final power = find.byKey(const Key('power-action'));
  final probe = find.byKey(const Key('check-active'));
  final details = find.byKey(const Key('active-check-details'));
  final name = find.descendant(
    of: find.byKey(const Key('server-picker')),
    matching: find.byType(ServerName),
  );
  try {
    for (final size in [initial, const Size(360, 720), const Size(320, 640)]) {
      t.view.physicalSize = size;
      await t.pumpAndSettle();
      final before = probes;
      final y = t.getCenter(power).dy;
      await t.tap(probe);
      await t.pumpAndSettle();
      expect(probes, before + 1);
      expect(t.getCenter(power).dy, closeTo(y, 1), reason: '$size');
      for (final point in [-.9, 0.0, .9]) {
        expect(
          name.hitTestable(at: Alignment(0, point)),
          findsOneWidget,
          reason: '$size',
        );
      }
      final message = find.text(l.activeCheckNoReply);
      expect(message, findsNothing);
      expect(probe.hitTestable(), findsOneWidget);
      expect(t.getSemantics(details).label, contains(l.activeCheckNoReply));
      expect(t.getSemantics(probe).label, contains(l.activeCheckAgain));
      await t.tap(details);
      await t.pumpAndSettle();
      expect(message, findsOneWidget);
      expect(t.widget<Text>(message).maxLines, isNull);
      expect(t.getBottomRight(message).dy, lessThanOrEqualTo(size.height));
      await t.tap(details);
      await t.pumpAndSettle();
      expect(probes, before + 1);
      await t.tap(probe);
      await t.pumpAndSettle();
      expect(probes, before + 2);
      expect(message, findsNothing);
      expect(details, findsNothing);
      expect(find.text(l.activeChecked(47)), findsOneWidget);
    }
  } finally {
    messenger.setMockMethodCallHandler(AndroidVpnEngine.channel, null);
    t.view.physicalSize = initial;
    await t.pumpAndSettle();
  }
}
