import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/active_outbounds.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';

class _Phone implements AndroidVpnEngine {
  @override
  VpnSession current = const VpnSession(VpnPhase.disconnected);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('unexpected VPN call');
}

void main() {
  for (final compact in [true, false]) {
    testWidgets(
      'outbound counts respect session and visibility compact=$compact',
      (t) async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        await db.settingsDao.put('ui.motion', 'off');
        final vpn = _Phone();
        final events = StreamController<VpnSession>.broadcast();
        addTearDown(events.close);
        final locale = Locale(compact ? 'ru' : 'en');
        final l = await AppLocalizations.delegate.load(locale);
        t.view
          ..devicePixelRatio = 1
          ..physicalSize = compact
              ? const Size(320, 568)
              : const Size(440, 880);
        addTearDown(t.view.reset);
        if (compact) {
          t.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        }
        final calls = <int>[];
        const empty = '{"items":[],"more":0}';
        const many = '{"items":[[2,3],[6,2],[8,1]],"more":2}';
        var reply = empty;
        Completer<String>? pending;
        final messenger = t.binding.defaultBinaryMessenger
          ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
            expect(call.method, 'activeOutbounds');
            calls.add(call.arguments as int);
            if (pending case final future?) return await future.future;
            return reply;
          });
        addTearDown(
          () => messenger.setMockMethodCallHandler(
            AndroidVpnEngine.channel,
            null,
          ),
        );
        final visible = ValueNotifier(true);
        addTearDown(visible.dispose);
        Future<void> tick(
          int seconds, {
          int node = 7,
          VpnPhase phase = VpnPhase.connected,
        }) async {
          vpn.current = VpnSession(phase, nodeId: node, seconds: seconds);
          events.add(vpn.current);
          await t.pumpAndSettle();
        }

        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        try {
          await t.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                vpnEngineProvider.overrideWithValue(vpn),
                sessionProvider.overrideWith((ref) => events.stream),
              ],
              child: MaterialApp(
                locale: locale,
                theme: compact ? AppTheme.dark() : AppTheme.light(),
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: ValueListenableBuilder<bool>(
                    valueListenable: visible,
                    builder: (context, shown, child) => TickerMode(
                      enabled: shown,
                      child: const SingleChildScrollView(
                        child: Column(
                          children: [ActiveOutbounds(), ActiveOutbounds()],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          await tick(0);
          expect(calls, isEmpty);
          await tick(0, phase: VpnPhase.connecting);
          await db.settingsDao.put(ActiveOutbounds.setting, 'on');
          await t.pumpAndSettle();
          expect(calls, isEmpty);
          await tick(0);
          expect(calls, [7]);
          expect(find.text(l.nativeNoOutbounds), findsNWidgets(2));
          await tick(1);
          expect(calls, [7]);
          reply = many;
          await tick(2);
          expect(calls, [7, 7]);
          expect(find.text(l.nativeOutboundCount(2, 3)), findsNWidgets(2));
          expect(find.text(l.nativeOutboundMore(2)), findsNWidgets(2));

          visible.value = false;
          await t.pumpAndSettle();
          await tick(4);
          expect(calls, [7, 7]);
          visible.value = true;
          await t.pumpAndSettle();
          expect(calls, [7, 7, 7]);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          await t.pumpAndSettle();
          await tick(6);
          expect(calls, hasLength(3));
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await t.pumpAndSettle();
          expect(calls, hasLength(4));
          pending = Completer<String>();
          await tick(8);
          await tick(10);
          expect(calls, hasLength(5));
          final delayed = pending;
          pending = null;
          reply = empty;
          await tick(0, node: 8);
          delayed.complete(many);
          await t.pumpAndSettle();
          expect(calls.last, 8);
          expect(find.text(l.nativeNoOutbounds), findsNWidgets(2));
          expect(find.text(l.nativeOutboundCount(2, 3)), findsNothing);
          var seconds = 0;
          for (final invalid in [
            '{"items":[["secret",1]],"more":0}',
            '{"items":[[1,2],[1,1]],"more":0}',
            '{"items":[[1,-1]],"more":0}',
            '{"items":[[1,2]],"more":999}',
            'malformed',
          ]) {
            reply = invalid;
            await tick(seconds += 2, node: 8);
            expect(find.text(l.nativeActiveOutbounds), findsNothing);
          }
          final before = calls.length;
          await db.settingsDao.put(ActiveOutbounds.setting, 'off');
          await t.pumpAndSettle();
          await tick(22);
          expect(calls, hasLength(before));
          await tick(23, phase: VpnPhase.disconnected);
          await db.settingsDao.put(ActiveOutbounds.setting, 'on');
          await t.pumpAndSettle();
          expect(calls, hasLength(before));
        } finally {
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await t.pumpWidget(const SizedBox.shrink());
          await t.pumpAndSettle();
        }
      },
    );
  }
}
