import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/proxy_account.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/android_native_options.dart';
import 'package:pvpnass/features/settings/proxy_access.dart';
import 'package:pvpnass/features/settings/proxy_credentials.dart';
import 'package:pvpnass/features/settings/settings_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';

class _Phone implements AndroidVpnEngine {
  int sdk = 35;
  @override
  Map<String, String> get device => {'sdk': '$sdk'};
  @override
  VpnSession current = const VpnSession(VpnPhase.disconnected);
  @override
  Stream<VpnSession> get changes => const Stream.empty();
  @override
  bool get hasLocalProxy => true;
  @override
  String get sessionMode => 'android';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late AppDatabase db;
  late InMemorySecureStore secrets;
  late _Phone phone;
  late AppLocalizations l;
  final calls = <MethodCall>[];
  var httpOnly = false;
  var pinSupported = true;
  var declineClear = false;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('ui.motion', 'off');
    await db.settingsDao.put(AndroidProxy.modeKey, AndroidProxy.combined);
    l = await AppLocalizations.delegate.load(const Locale('ru'));
    secrets = InMemorySecureStore();
    phone = _Phone();
    calls.clear();
    httpOnly = false;
    pinSupported = true;
    declineClear = false;
  });
  tearDown(() => db.close());

  Future<void> start(
    WidgetTester t,
    Widget child, {
    bool compact = false,
  }) async {
    final messenger = t.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'pinWidget':
            return pinSupported;
          case 'clearProfile':
            if (declineClear) throw PlatformException(code: 'failed');
            return null;
          case 'proxyAccess':
            return {
              'session': 1,
              if (!httpOnly) ...{
                'socksPort': 10808,
                'user': 'first',
                'password': 'X' * 16,
              },
              'httpPort': 10809,
              'httpUser': 'second',
              'httpPassword': 'Y' * 16,
            };
          default:
            return null;
        }
      });
    addTearDown(
      () => messenger.setMockMethodCallHandler(AndroidVpnEngine.channel, null),
    );
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = compact ? const Size(320, 568) : const Size(430, 950);
    addTearDown(t.view.reset);
    if (compact) {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    }
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(secrets),
          vpnEngineProvider.overrideWithValue(phone),
        ],
        child: MaterialApp(
          locale: const Locale('ru'),
          theme: compact ? AppTheme.dark() : AppTheme.light(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: child is SettingsView ? child : ListView(children: [child]),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  void runs(String name, WidgetTesterCallback test) {
    testWidgets(name, (t) async {
      try {
        await test(t);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(Duration.zero);
      }
    });
  }

  Future<void> tap(WidgetTester t, Finder target) async {
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    await t.tap(target);
    await t.pumpAndSettle();
  }

  runs('the last port stays enabled and is the only one sent to Xray', (
    t,
  ) async {
    await start(t, SettingsView(initialSection: l.connectionSettings));
    await tap(t, find.text(l.nativeSocksEnabled));
    expect(await db.settingsDao.get(AndroidProxy.socksEnabled), 'off');
    expect(find.text(l.proxySocks), findsNothing);
    expect(find.text(l.proxyHttp), findsOneWidget);
    await tap(t, find.text(l.httpEnabled));
    expect(find.text(l.nativeKeepPort), findsOneWidget);
    expect(await db.settingsDao.get(AndroidProxy.httpEnabled), isNull);
    expect(calls.where((c) => c.method == 'clearProfile'), hasLength(1));
    await tap(t, find.text(l.nativeSocksEnabled));
    await tap(t, find.text(l.httpEnabled));
    expect(await db.settingsDao.get(AndroidProxy.httpEnabled), 'off');
    expect(find.text(l.proxyHttp), findsNothing);
    expect(find.text(l.nativeMixedPort), findsOneWidget);
  });

  runs(
    'manual HTTP and automatic SOCKS save together outside the settings DB',
    (t) async {
      await start(t, const ProxyCredentials());
      await tap(t, find.byKey(const Key('proxy-separate')));
      await tap(t, find.byKey(const Key('proxy-http-manual')));
      await tap(t, find.byKey(const Key('generate-proxy-credentials')));
      await tap(t, find.text(l.saveAction).last);
      expect(await secrets.keys(), isEmpty);
      await tap(t, find.byKey(const Key('proxy-save-separate')));
      final pair = await ProxyAccount.readSplit(secrets);
      expect(pair.socks, isNull);
      expect(pair.http, isNotNull);
      expect(
        await db.settingsDao.get(ProxyAccount.enabled),
        ProxyAccount.split,
      );
      expect(
        jsonEncode(await db.settingsDao.all()),
        isNot(contains(pair.http!.password)),
      );
      expect(calls.map((c) => c.method), ['clearProfile']);
      await tap(t, find.byKey(const Key('proxy-separate')));
      expect(find.text(l.nativeCommonProxyReset), findsOneWidget);
      await tap(t, find.text(l.resetValue));
      expect(await db.settingsDao.get(ProxyAccount.enabled), isNull);
      expect(await secrets.keys(), isEmpty);
      expect(find.text(l.manualAccess), findsOneWidget);
    },
  );

  runs('a profile invalidation failure preserves previous access', (t) async {
    await start(t, const ProxyCredentials(), compact: true);
    await tap(t, find.byKey(const Key('proxy-separate')));
    declineClear = true;
    await tap(t, find.byKey(const Key('proxy-save-separate')));
    expect(find.text(l.storageFailed), findsOneWidget);
    expect(await secrets.keys(), isEmpty);
    expect(await db.settingsDao.get(ProxyAccount.enabled), isNull);
  });

  for (final http in [true, false]) {
    runs('masked credentials follow actual ports, HTTP-only=$http', (t) async {
      httpOnly = http;
      phone.current = const VpnSession(VpnPhase.connected);
      await start(t, const ProxyAccessButton(), compact: true);
      await tap(t, find.byKey(const Key('proxy-access')));
      expect(
        find.text(
          http
              ? l.nativeHttpEndpoint('127.0.0.1', 10809)
              : l.proxyEndpoint('127.0.0.1', 10808, 10809),
        ),
        findsOneWidget,
      );
      expect(find.text('Y' * 16), findsNothing);
      await tap(t, find.byKey(const Key('proxy-reveal')));
      expect(find.text('Y' * 16), findsOneWidget);
      expect(find.text('X' * 16), http ? findsNothing : findsOneWidget);
      await tap(t, find.byKey(const Key('proxy-reveal')));
      expect(find.text('Y' * 16), findsNothing);
    });
  }

  for (final compact in [false, true]) {
    runs('Notification preview separates icon and text, large font=$compact', (
      t,
    ) async {
      phone.current = VpnSession(
        VpnPhase.connected,
        nodeId: 7,
        alwaysOn: compact,
      );
      await db.settingsDao.put('android.showSpeed', 'off');
      await db.settingsDao.put('android.showSpeedIcon', 'on');
      await start(
        t,
        SettingsView(initialSection: l.settingsSystemTitle),
        compact: compact,
      );
      final preview = find.byKey(const Key('notification-preview'));
      Finder inside(Finder item) =>
          find.descendant(of: preview, matching: item);
      final icon = inside(find.byKey(const Key('notification-speed-icon')));
      final text = inside(find.textContaining(l.sampleTransfer(l.speedUnit)));
      await t.ensureVisible(preview);
      await t.pumpAndSettle();
      expect(t.widget<Text>(icon).data, '2.7\n${l.nativeMiBRate}');
      expect(text, findsNothing);
      expect(
        inside(find.text(compact ? l.sysVpn : l.disconnectAction)),
        findsOneWidget,
      );
      expect(
        inside(find.text(compact ? l.disconnectAction : l.sysVpn)),
        findsNothing,
      );
      expect(t.takeException(), isNull);
      await db.settingsDao.put('android.showSpeed', 'on');
      await db.settingsDao.put('android.showSpeedIcon', 'off');
      await t.pump();
      await t.pumpAndSettle();
      expect(icon, findsNothing);
      expect(text, findsOneWidget);
      expect(inside(find.byIcon(Icons.shield_outlined)), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  for (final sdk in [24, 26, 35]) {
    runs('widget pinning requires an explicit action on API $sdk', (t) async {
      phone.sdk = sdk;
      pinSupported = sdk == 35;
      await start(t, const AndroidTileOptions());
      expect(calls, isEmpty);
      if (sdk >= 26) {
        await tap(t, find.text(l.nativePinWidget));
        expect(calls.single.method, 'pinWidget');
        expect(calls.single.arguments, isNull);
      }
      if (!pinSupported) {
        expect(find.text(l.nativeWidgetManual), findsOneWidget);
      }
      if (sdk < 26) expect(calls, isEmpty);
    });
  }
}
