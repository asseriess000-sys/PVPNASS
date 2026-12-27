import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/vpn_error_text.dart';
import 'package:pvpnass/features/settings/android_background.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'revocation has a distinct recovery message in both languages',
    () async {
      for (final code in ['ru', 'en']) {
        final l = await AppLocalizations.delegate.load(Locale(code));
        final message = vpnErrorText(l, VpnError.permissionRevoked, 'android');
        expect(message, l.androidRevoked);
        expect(message, isNot(l.androidDenied));
        final conflict = vpnErrorText(l, VpnError.otherVpn, 'android');
        expect(conflict, l.androidOtherVpn);
        expect(conflict, isNot(l.androidSwitchIncompatible));
        expect(conflict, isNot(l.androidDenied));
      }
    },
  );
  late AppDatabase db;
  final calls = <MethodCall>[];
  late Map<String, Object?> response;
  Completer<Map<String, Object?>>? pending;
  var openFailure = false;
  var settingFailure = false;
  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('ui.motion', 'off');
    calls.clear();
    pending = null;
    openFailure = false;
    settingFailure = false;
    response = {
      'sampledAt': 1000000000,
      'xiaomi': true,
      'vpn': true,
      'notifications': 'appBlocked',
      'plan': {'revision': 1, 'available': false},
      'restricted': true,
      'exempt': false,
      'service': true,
      'core': true,
      'tun': true,
      'network': false,
      'posted': false,
      'exit': {'event': 'MEMORY', 'time': 1000000000},
      'events': [
        {'event': 'OFFLINE', 'time': 1000000001},
        {'event': 'CHECK_FAILED', 'time': 1000000002},
        {'event': 'SWITCH_WIFI', 'time': 1000000004},
        {'event': 'SWITCH_RECOVERED', 'time': 1000000005},
        {'event': 'SWITCH_FAILED', 'time': 1000000006},
        {'event': 'untrusted text', 'time': 1000000003},
        {'event': 'STARTED', 'time': -1},
        {'event': 'SCREEN_STOP', 'time': 9000000000000000},
        'untrusted text',
      ],
    };
  });
  tearDown(() => db.close());

  Future<AppLocalizations> start(WidgetTester t, String lang) async {
    final compact = lang == 'ru';
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = compact ? const Size(320, 568) : const Size(760, 540);
    addTearDown(t.view.reset);
    final style = {...auraStyle, if (!compact) 'card': 'matte'};
    final messenger = t.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'backgroundStatus':
            return pending?.future ?? response;
          case 'openBackground':
            if (openFailure) throw PlatformException(code: 'unavailable');
            return call.arguments == 'autostart' ? 'app' : 'opened';
          case 'wifiReminder':
            if (settingFailure) return false;
            response['wifiReminder'] = call.arguments;
            return true;
          default:
            fail('Unexpected side effect: ${call.method}');
        }
      });
    addTearDown(
      () => messenger.setMockMethodCallHandler(AndroidVpnEngine.channel, null),
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          studioProvider.overrideWithValue(style),
        ],
        child: MaterialApp(
          locale: Locale(lang),
          theme: (compact ? AppTheme.dark(style) : AppTheme.light(style))
              .copyWith(platform: TargetPlatform.android),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(compact ? 2 : 1),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: const Scaffold(
            body: SingleChildScrollView(child: AndroidBackgroundTile()),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final l = AppLocalizations.of(
      t.element(find.byType(AndroidBackgroundTile)),
    );
    expect(calls, isEmpty);
    await tap(t, find.text(l.backgroundWorkTitle));
    expect(calls.map((c) => c.method), ['backgroundStatus']);
    return l;
  }

  Finder key(String id) => find.byKey(Key('background-$id'));
  Future<void> resume(WidgetTester t) async {
    t.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
  }

  for (final lang in ['ru', 'en']) {
    testWidgets('Background access, separate settings and return ($lang)', (
      t,
    ) async {
      final l = await start(t, lang);
      expect(find.textContaining(l.backgroundVpnActive), findsOneWidget);
      expect(find.textContaining(l.backgroundNotificationsOff), findsOneWidget);
      expect(find.textContaining(l.backgroundRestricted), findsOneWidget);
      expect(find.textContaining(l.backgroundBatteryXiaomi), findsOneWidget);
      expect(find.textContaining(l.backgroundXiaomiStart), findsOneWidget);
      expect(find.textContaining(l.backgroundNotPosted), findsOneWidget);
      expect(find.textContaining(l.backgroundExitMemory), findsOneWidget);
      expect(find.textContaining(l.backgroundOffline), findsOneWidget);
      expect(key('sampled'), findsOneWidget);
      expect(find.textContaining(l.backgroundCheckFailed), findsOneWidget);
      expect(find.text(l.reserveDisabled), findsOneWidget);
      expect(find.textContaining(l.reserveUsedWifi), findsOneWidget);
      expect(find.textContaining(l.reserveUsedRecovery), findsOneWidget);
      expect(find.textContaining(l.reserveFailed), findsOneWidget);
      expect(
        t.widget<ListTile>(find.byKey(const Key('reserve-open'))).onTap,
        isNull,
      );
      expect(find.textContaining('untrusted text'), findsNothing);
      expect(find.textContaining(l.backgroundStarted), findsNothing);
      for (final action in ['vpn', 'notifications', 'battery', 'autostart']) {
        final item = key(action);
        final help = find.descendant(
          of: item,
          matching: find.byType(OptionHelpButton),
        );
        final before = calls.length;
        await tap(t, help);
        expect(calls.length, before);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(calls.length, before);
        final title = switch (action) {
          'vpn' => l.backgroundVpn,
          'notifications' => l.notificationTitle,
          'battery' => l.batteryPage,
          _ => l.backgroundAutostart,
        };
        await tap(t, find.text(title));
        expect(calls.last.method, 'openBackground');
        expect(calls.last.arguments, action);
      }
      // Открытие системного раздела не равнозначно получению разрешения.
      expect(find.textContaining(l.backgroundNotificationsOff), findsOneWidget);
      expect(find.textContaining(l.backgroundFallback), findsOneWidget);
      pending = Completer<Map<String, Object?>>();
      await resume(t);
      expect(calls.last.method, 'backgroundStatus');
      expect(find.textContaining(l.backgroundVpnActive), findsNothing);
      final current = {
        'notifications': 'channelBlocked',
        'exempt': true,
        'restricted': false,
        'vpn': false,
      };
      pending!.complete(current);
      await t.pumpAndSettle();
      expect(find.textContaining(l.backgroundChannelOff), findsOneWidget);
      expect(find.textContaining(l.backgroundNotificationsOff), findsNothing);
      expect(find.textContaining(l.backgroundXiaomiStart), findsNothing);
      expect(find.textContaining(l.backgroundRestricted), findsNothing);
      expect(find.textContaining(l.backgroundCheckSettings), findsWidgets);
      expect(find.textContaining(l.backgroundExempt), findsOneWidget);
      expect(find.textContaining(l.backgroundExitMemory), findsNothing);
      expect(key('sampled'), findsNothing);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(Duration.zero);
    });
  }

  testWidgets(
    'Wi-Fi suggestions are opt-in, permission-aware and never initiate connection',
    (t) async {
      response['wifiReminder'] = false;
      final l = await start(t, 'ru');
      final tile = find.byKey(const Key('background-wifi-reminder'));
      await tap(t, find.text(l.backgroundWifiTitle));
      expect(calls.map((call) => call.method), ['backgroundStatus']);
      response['notifications'] = 'allowed';
      await resume(t);
      await t.pumpAndSettle();
      await tap(t, find.text(l.backgroundWifiTitle));
      expect(
        calls.where((call) => call.method == 'wifiReminder').single.arguments,
        true,
      );
      expect(t.widget<SwitchListTile>(tile).value, isTrue);
      settingFailure = true;
      await tap(t, find.text(l.backgroundWifiTitle));
      expect(t.widget<SwitchListTile>(tile).value, isTrue);
      expect(find.textContaining(l.storageFailed), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(Duration.zero);
    },
  );

  testWidgets('Timeout or late native status never confirms access', (t) async {
    final l = await start(t, 'en');
    pending = Completer<Map<String, Object?>>();
    await resume(t);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.textContaining(l.backgroundVpnActive), findsNothing);
    expect(find.textContaining(l.backgroundUnavailable), findsOneWidget);
    final old = pending!;
    pending = null;
    response = {'notifications': 'allowed', 'vpn': 'invalid'};
    await tap(t, key('refresh'));
    old.complete({'vpn': true});
    await t.pumpAndSettle();
    expect(find.textContaining(l.backgroundNotificationsOn), findsOneWidget);
    expect(find.textContaining(l.backgroundVpnActive), findsNothing);
    expect(calls.where((c) => c.method == 'backgroundStatus'), hasLength(3));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
  });

  testWidgets('Unconfirmed cleanup leads to app details without reconnecting', (
    t,
  ) async {
    response = {
      'events': [
        {'event': 'CLEANUP_FAILED', 'time': 1000000000},
      ],
    };
    final l = await start(t, 'en');
    final failure = find.text(l.androidCleanupFailed);
    expect(failure, findsOneWidget);
    await openAndroidAppDetails(t.element(failure));
    await t.pumpAndSettle();
    expect(calls.map((call) => call.method), [
      'backgroundStatus',
      'openBackground',
    ]);
    expect(calls.last.arguments, 'app');
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
  });

  testWidgets('Local ports report their own service without claiming a VPN', (
    t,
  ) async {
    response = {
      'proxyOnly': true,
      'service': true,
      'core': true,
      'tun': false,
      'posted': true,
    };
    final l = await start(t, 'ru');
    expect(find.text(l.portsMode), findsOneWidget);
    expect(find.text(l.proxyOnly), findsOneWidget);
    expect(find.text(l.backgroundService), findsNothing);
    expect(find.text(l.backgroundNetwork), findsNothing);
    expect(find.text(l.backgroundRunning), findsNWidgets(2));
    expect(find.text(l.backgroundPosted), findsOneWidget);
    expect(find.text(l.backgroundVpnActive), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
  });

  testWidgets(
    'Latest resume wins and failed settings keep the measured status',
    (t) async {
      final l = await start(t, 'en');
      final old = pending = Completer<Map<String, Object?>>();
      await resume(t);
      pending = null;
      response = {
        'sampledAt': -1,
        'notifications': 'appBlocked',
        'posted': true,
        'core': true,
        'service': true,
        'tun': null,
      };
      await resume(t);
      old.complete({'vpn': true, 'notifications': 'allowed'});
      await t.pumpAndSettle();
      expect(find.textContaining(l.backgroundNotificationsOn), findsNothing);
      expect(find.textContaining(l.backgroundVpnActive), findsNothing);
      expect(find.textContaining(l.backgroundPosted), findsOneWidget);
      expect(find.textContaining(l.backgroundUnknown), findsWidgets);
      expect(key('sampled'), findsNothing);
      final vpn = find.descendant(
        of: key('vpn'),
        matching: find.textContaining(l.backgroundCheckSettings),
      );
      expect(vpn, findsOneWidget);
      openFailure = true;
      await tap(t, find.text(l.notificationTitle));
      expect(find.textContaining(l.linkFailed), findsOneWidget);
      expect(find.textContaining(l.backgroundNotificationsOff), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(Duration.zero);
    },
  );
}
