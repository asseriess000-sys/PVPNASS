import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/connection_card.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/android_vpn_protection.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

class _Device implements AndroidVpnEngine {
  @override
  String get sessionMode => 'android';
  @override
  bool get hasLocalProxy => false;
  @override
  VpnSession current = const VpnSession(VpnPhase.connected, nodeId: 7);
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('unexpected VPN call ${invocation.memberName}');
}

void main() {
  for (final aura in [true, false]) {
    testWidgets(
      'memory independent of transfer rate and stops when hidden, aura=$aura',
      (t) async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        await db.settingsDao.put('ui.motion', 'off');
        await db.settingsDao.put('ui.showSpeed', 'off');
        await db.settingsDao.put('ui.memory', 'on');
        final engine = _Device();
        final events = StreamController<VpnSession>.broadcast();
        addTearDown(events.close);
        t.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(390, 844);
        addTearDown(t.view.reset);
        final calls = <int>[];
        final messenger = t.binding.defaultBinaryMessenger
          ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
            expect(call.method, 'coreStats');
            calls.add(call.arguments as int);
            return {'memoryMiB': 30 + calls.length};
          });
        addTearDown(
          () => messenger.setMockMethodCallHandler(
            AndroidVpnEngine.channel,
            null,
          ),
        );
        const locale = Locale('ru');
        final l = await AppLocalizations.delegate.load(locale);
        Future<void> tick(int seconds) async {
          engine.current = VpnSession(
            VpnPhase.connected,
            nodeId: 7,
            seconds: seconds,
          );
          events.add(engine.current);
          await t.pumpAndSettle();
        }

        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        try {
          await t.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                vpnEngineProvider.overrideWithValue(engine),
                sessionProvider.overrideWith((ref) => events.stream),
                systemManagedVpnProvider.overrideWith((ref) async => false),
                studioProvider.overrideWithValue(
                  aura ? auraStyle : const {'layout': 'panels'},
                ),
              ],
              child: MaterialApp(
                locale: locale,
                theme: AppTheme.dark(),
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: ConnectionCard(
                      node: null,
                      actions: const SizedBox.shrink(),
                      openServers: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(calls, [7]);
          expect(find.text(l.tunnelMemoryValue(31)), findsOneWidget);
          expect(find.textContaining(l.mbps), findsNothing);
          await tick(5);
          expect(calls, [7, 7]);
          await tick(9);
          expect(calls, [7, 7]);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          await t.pumpAndSettle();
          await tick(10);
          expect(calls, [7, 7]);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await t.pumpAndSettle();
          expect(calls, [7, 7, 7]);
          await db.settingsDao.put('ui.memory', 'off');
          await t.pumpAndSettle();
          await tick(15);
          expect(calls, [7, 7, 7]);
          expect(find.text(l.tunnelMemoryValue(33)), findsNothing);
          await db.settingsDao.put('ui.showSpeed', 'on');
          await t.pumpAndSettle();
          expect(find.textContaining(l.mbps), findsNWidgets(2));
        } finally {
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await t.pumpWidget(const SizedBox.shrink());
          await t.pumpAndSettle();
        }
      },
    );
  }
}
