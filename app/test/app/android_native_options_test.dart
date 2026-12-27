import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/core/logging/secret_redactor.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/data/vpn/android_runtime.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/android_automation.dart';
import 'package:pvpnass/features/settings/android_native_options.dart';
import 'package:pvpnass/features/settings/app_commands.dart';
import 'package:pvpnass/features/settings/ok_http_tile.dart';
import 'package:pvpnass/features/settings/proxy_access.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class _Engine implements AndroidVpnEngine {
  _Engine(this.sdk);
  final int sdk;
  @override
  Map<String, String> get device => {'sdk': '$sdk'};
  @override
  bool get hasLocalProxy => true;
  @override
  String get sessionMode => 'android';
  @override
  VpnSession get current => const VpnSession(VpnPhase.connected);
  @override
  Stream<VpnSession> get changes => const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('signed Tasker links cannot run as regular commands or enter logs', () {
    for (final name in ['connect', 'disconnect', 'toggle', 'open', 'close']) {
      final raw = 'pvpnass://${name}_without_ui#${'f' * 64}';
      expect(AppCommand.parse(Uri.parse(raw)), isNull);
      expect(SecretRedactor.redact(raw), 'pvpnass://***');
    }
  });

  test('numeric addresses stay exact, malformed and reserved routes fail', () {
    expect(
      AndroidRuntime.parseRoutes(
        '192.0.2.1\n192.0.2.1/32\n 2001:DB8::/32\n2001:db8::1\n',
      ),
      ['192.0.2.1/32', '2001:db8::/32', '2001:db8::1/128'],
    );
    for (final raw in [
      'example.invalid',
      '::ffff:192.0.2.1',
      'fe80::1%net',
      '172.19.0.0/30',
      '172.19.0.2',
      'fdfe:dcba:9876::1',
      '2001:db8::2/32',
      '192.0.2.7/24',
      '127.0.0.1',
      '10.0.0.1/33',
      '00.0.0.0/0',
      '10.0.0.1/08',
      '192.168.01.1',
      '::/0',
      '::',
      List.generate(33, (i) => '192.0.2.$i').join('\n'),
    ]) {
      expect(() => AndroidRuntime.parseRoutes(raw), throwsFormatException);
    }
  });

  test('VPN-only options do not cross into proxy sessions', () {
    const prefs = {
      AndroidRuntime.memory: '80',
      AndroidRuntime.tcp: '256',
      AndroidRuntime.udp: '128',
      AndroidRuntime.lan: 'on',
      AndroidRuntime.routes: '192.0.2.0/24',
      AndroidRuntime.wake: 'on',
    };
    final vpn = AndroidRuntime.arguments(prefs, proxyOnly: false);
    expect(vpn['udpLimit'], 128);
    expect(vpn['excludedRoutes'], ['192.0.2.0/24']);
    expect(vpn['excludeLan'], true);
    expect(vpn['wake'], true);
    expect(vpn['screenStop'], false);
    expect(AndroidRuntime.arguments(prefs, proxyOnly: true), {
      'memoryLimit': 80,
      'tcpLimit': 256,
      'udpLimit': 0,
    });
    for (final invalid in [
      {AndroidRuntime.memory: '100000'},
      {AndroidRuntime.screenStop: 'on'},
      {AndroidRuntime.tcp: '0001'},
      {AndroidRuntime.tcp: '65536'},
      {AndroidRuntime.udp: '-1'},
      {AndroidRuntime.routes: 'example.invalid'},
    ]) {
      expect(
        () =>
            AndroidRuntime.arguments({...prefs, ...invalid}, proxyOnly: false),
        throwsFormatException,
      );
    }
  });

  late AppDatabase db;
  late AppLocalizations l;
  late List<MethodCall> calls;
  var denyLegacy = false;
  var rejectTile = false;
  var shared = false;
  var http = false;
  var autoEnabled = false;
  var rejectCopy = false;
  Future<void> start(
    WidgetTester t,
    Widget child, {
    int sdk = 35,
    bool compact = false,
    bool proxy = false,
  }) async {
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('ui.motion', 'off');
    if (proxy) await db.settingsDao.put(AndroidProxy.modeKey, 'proxy');
    addTearDown(db.close);
    calls = [];
    denyLegacy = false;
    rejectTile = false;
    shared = false;
    http = false;
    autoEnabled = false;
    rejectCopy = false;
    final messenger = t.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'automationState':
            return autoEnabled;
          case 'automationEnable':
          case 'automationRotate':
          case 'automationRevoke':
            autoEnabled = call.method != 'automationRevoke';
            return true;
          case 'automationCopy':
            return autoEnabled && !rejectCopy;
          case 'coreStats':
            return {'memoryMiB': 49, 'tcp': 7, 'udp': 2};
          case 'clearProfile':
            return null;
          case 'checkRoutes':
            return !denyLegacy;
          case 'notification':
            if (rejectTile) throw PlatformException(code: 'storage');
            return null;
          case 'requestTile':
            return 'added';
          case 'proxyAccess':
            return {
              'user': 'demo',
              'password': 'X' * 16,
              'session': 123,
              'socksPort': 10808,
              if (http) 'httpPort': 10809,
            };
          case 'proxyShare':
          case 'proxyShareInfo':
            if (call.method == 'proxyShare') {
              final args = call.arguments as Map<Object?, Object?>;
              shared = args['enabled'] == true;
            }
            if (!shared) return <String, Object>{};
            return {
              'host': '192.168.43.1',
              'hotspot': true,
              'peer': '192.168.43.12',
              'socksPort': 11080,
              if (http) 'httpPort': 18080,
              'seconds': 899,
            };
        }
        throw StateError(call.method);
      });
    addTearDown(
      () => messenger.setMockMethodCallHandler(AndroidVpnEngine.channel, null),
    );
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = compact ? const Size(320, 568) : const Size(480, 880);
    addTearDown(t.view.reset);
    if (compact) {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    }
    final locale = Locale(compact ? 'ru' : 'en');
    l = await AppLocalizations.delegate.load(locale);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          vpnEngineProvider.overrideWithValue(_Engine(sdk)),
        ],
        child: MaterialApp(
          locale: locale,
          theme: compact ? AppTheme.dark() : AppTheme.light(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ListView(children: [child])),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, Finder finder) async {
    // Let the keyboard finish scrolling the edited field into view first.
    await t.pumpAndSettle();
    await t.ensureVisible(finder);
    await t.pumpAndSettle();
    await t.tap(finder);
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

  runs('OkHttp is opt-in and does not change the active VPN', (t) async {
    await start(t, const OkHttpTile(), compact: true);
    expect(find.text(l.okHttpHint), findsOneWidget);
    expect(await db.settingsDao.get('subs.okHttp'), isNull);
    await tap(t, find.text(l.okHttpLabel));
    expect(await db.settingsDao.get('subs.okHttp'), 'on');
    await tap(t, find.text(l.okHttpLabel));
    expect(await db.settingsDao.get('subs.okHttp'), 'off');
    expect(calls, isEmpty);
  });

  runs('custom routes require validation and invalidate the saved tile', (
    t,
  ) async {
    await start(t, const AndroidExcludedRoutesTile(), compact: true, sdk: 32);
    await tap(t, find.text(l.nativeRoutes));
    await tap(t, find.text(l.nativeLan));
    final field = find.byType(TextFormField);
    await t.enterText(field, '192.0.2.1\ninvalid');
    await tap(t, find.text(l.saveAction));
    expect(find.text(l.nativeRouteError(2)), findsOneWidget);
    expect(calls, isEmpty);
    await t.enterText(field, '192.0.2.1\n2001:db8::/32');
    denyLegacy = true;
    await tap(t, find.text(l.saveAction));
    expect(find.text(l.nativeLegacyRoutes), findsOneWidget);
    expect(await db.settingsDao.get(AndroidRuntime.routes), isNull);
    denyLegacy = false;
    await tap(t, find.text(l.saveAction));
    expect(
      await db.settingsDao.get(AndroidRuntime.routes),
      '192.0.2.1/32\n2001:db8::/32',
    );
    expect(await db.settingsDao.get(AndroidRuntime.lan), 'on');
    expect(calls.last.method, 'clearProfile');
    await tap(t, find.text(l.nativeRoutes));
    await tap(t, find.text(l.resetValue));
    await tap(t, find.text(l.saveAction));
    expect(await db.settingsDao.get(AndroidRuntime.lan), 'off');
    expect(await db.settingsDao.get(AndroidRuntime.routes), isEmpty);
  });

  runs('an old OS cannot silently bypass a lockdown', (t) async {
    await start(t, const AndroidExcludedRoutesTile(), sdk: 28);
    expect(find.text(l.nativeAndroid10), findsOneWidget);
    expect(t.widget<ListTile>(find.byType(ListTile)).onTap, isNull);
    expect(calls, isEmpty);
  });

  runs('Tasker needs consent and only sends operation names to Android', (
    t,
  ) async {
    await start(t, const AndroidAutomationTile(), compact: true);
    expect(calls, isEmpty);
    await tap(t, find.text(l.nativeAutomation));
    expect(calls.single.method, 'automationState');
    final toggle = find.byKey(const Key('native-automation-switch'));
    final confirm = find.byKey(const Key('native-automation-confirm'));
    expect(find.text('connect_without_ui'), findsNothing);
    await tap(t, toggle);
    expect(find.text(l.nativeAutomationWarning), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(autoEnabled, isFalse);
    expect(calls.length, 1);
    await tap(t, toggle);
    await tap(t, confirm);
    expect(calls.last.method, 'automationEnable');
    for (final name in ['connect', 'disconnect', 'toggle', 'open', 'close']) {
      final op = '${name}_without_ui';
      await tap(t, find.byKey(Key(op)));
      expect(calls.last.method, 'automationCopy');
      expect(calls.last.arguments, op);
      expect(find.text(l.commandsCopied), findsOneWidget);
    }
    rejectCopy = true;
    await tap(t, find.byKey(const Key('open_without_ui')));
    expect(find.text(l.commandsCopied), findsNothing);
    expect(find.text(l.nativeAutomationError), findsOneWidget);
    await tap(t, find.byKey(const Key('native-automation-rotate')));
    expect(find.text(l.nativeAutomationRotateHint), findsOneWidget);
    expect(calls.last.method, 'automationCopy');
    await tap(t, confirm);
    expect(calls.last.method, 'automationRotate');
    expect(find.text(l.nativeAutomationRotated), findsOneWidget);
    await tap(t, find.byKey(const Key('native-automation-revoke')));
    expect(calls.last.method, 'automationRevoke');
    expect(find.text(l.nativeAutomationRevoked), findsOneWidget);
    expect(find.text('toggle_without_ui'), findsNothing);
    expect(autoEnabled, isFalse);
  });

  runs('Tasker stays disabled without Android lockdown API', (t) async {
    await start(t, const AndroidAutomationTile(), sdk: 28);
    expect(t.widget<ListTile>(find.byType(ListTile)).onTap, isNull);
    expect(find.text(l.nativeAndroid10), findsOneWidget);
    expect(calls, isEmpty);
  });

  runs('proxy-only mode keeps only the action to revoke Tasker access', (
    t,
  ) async {
    await start(t, const AndroidAutomationTile(), proxy: true);
    autoEnabled = true;
    await tap(t, find.text(l.nativeAutomation));
    expect(
      find.descendant(
        of: find.byType(SurfaceAlert),
        matching: find.text(l.nativeAutomationVpnOnly),
      ),
      findsOneWidget,
    );
    expect(find.text('toggle_without_ui'), findsNothing);
    expect(find.byKey(const Key('native-automation-rotate')), findsNothing);
    await tap(t, find.byKey(const Key('native-automation-revoke')));
    expect(calls.last.method, 'automationRevoke');
    expect(autoEnabled, isFalse);
    expect(
      t.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
      isNull,
    );
  });

  runs('memory preset and validated flow counts fit on compact screens', (
    t,
  ) async {
    await start(t, const AndroidMemoryTile(), compact: true);
    await tap(t, find.text(l.nativeMemory));
    expect(find.text(l.nativeStats(49, 7, 2)), findsOneWidget);
    await tap(t, find.byKey(const Key('native-mib-60')));
    final fields = find.byType(TextFormField);
    await t.enterText(fields.first, '256');
    await t.enterText(fields.last, '65536');
    await tap(t, find.text(l.saveAction));
    expect(find.text(l.nativeFlowError), findsOneWidget);
    await t.enterText(fields.last, '128');
    await tap(t, find.text(l.saveAction));
    expect(await db.settingsDao.get(AndroidRuntime.memory), '60');
    expect(await db.settingsDao.get(AndroidRuntime.tcp), '256');
    expect(await db.settingsDao.get(AndroidRuntime.udp), '128');
    expect(calls.last.method, 'clearProfile');
  });

  runs('UDP settings stay hidden and untouched for a TCP-only proxy', (
    t,
  ) async {
    await start(t, const AndroidMemoryTile(), proxy: true);
    await db.settingsDao.put(AndroidRuntime.udp, '128');
    await tap(t, find.text(l.nativeMemory));
    expect(find.text(l.nativeUdp), findsNothing);
    await tap(t, find.byKey(const Key('native-mib-80')));
    await tap(t, find.text(l.saveAction));
    expect(await db.settingsDao.get(AndroidRuntime.udp), '128');
  });

  runs('power options never activate without consent and cannot conflict', (
    t,
  ) async {
    await start(t, const AndroidWakeLockTile());
    await tap(t, find.text(l.nativeWake));
    expect(find.textContaining(l.nativeWakeHint), findsOneWidget);
    await tap(t, find.text('Cancel'));
    expect(calls, isEmpty);
    await tap(t, find.text(l.nativeWake));
    await tap(t, find.text(l.nativeConfirm));
    expect(await db.settingsDao.get(AndroidRuntime.wake), 'on');
    await tap(t, find.text(l.nativeScreenStop));
    expect(
      find.textContaining(l.nativeExclusive(l.nativeWake)),
      findsOneWidget,
    );
    await tap(t, find.text(l.nativeConfirm));
    expect(await db.settingsDao.get(AndroidRuntime.wake), 'off');
    expect(await db.settingsDao.get(AndroidRuntime.screenStop), 'on');
  });

  runs('tile request is explicit and rejected settings roll back', (t) async {
    await start(t, const AndroidTileOptions());
    expect(calls, isEmpty);
    await tap(t, find.text(l.nativeTileAdd));
    expect(calls.last.method, 'requestTile');
    expect(find.text(l.nativeTileDone), findsOneWidget);
    rejectTile = true;
    await tap(t, find.text(l.nativeTileDetails));
    expect(await db.settingsDao.get(AndroidRuntime.tileDetails), isNull);
    rejectTile = false;
    await tap(t, find.text(l.nativeTileDetails));
    expect(await db.settingsDao.get(AndroidRuntime.tileDetails), 'on');
    expect(calls.last.arguments, {
      'key': AndroidRuntime.tileDetails,
      'enabled': true,
    });
  });

  runs('mixed mode hotspot binds a session and tolerates disabled HTTP', (
    t,
  ) async {
    await start(t, const ProxyAccessButton(), compact: true);
    await tap(t, find.byKey(const Key('proxy-access')));
    expect(find.byType(SurfaceAlert), findsOneWidget);
    expect(
      find.text(l.nativeSingleEndpoint('127.0.0.1', 10808)),
      findsOneWidget,
    );
    expect(find.text('X' * 16), findsNothing);
    await tap(t, find.byKey(const Key('native-hotspot')));
    await t.enterText(find.byKey(const Key('native-gateway')), '192.168.43.1');
    await t.enterText(find.byKey(const Key('native-peer')), '192.168.43.12');
    await tap(t, find.byKey(const Key('native-share')));
    expect(calls.last.method, 'proxyShare');
    expect(calls.last.arguments, {
      'enabled': true,
      'session': 123,
      'gateway': '192.168.43.1',
      'peer': '192.168.43.12',
    });
    expect(find.text(l.nativeShareTime('14:59')), findsOneWidget);
    expect(
      find.text(l.nativeSingleEndpoint('192.168.43.1', 11080)),
      findsOneWidget,
    );
    await tap(t, find.byKey(const Key('native-stop-share')));
    expect(calls.last.arguments, {'enabled': false});
    expect(shared, isFalse);
    http = true;
    await tap(t, find.byKey(const Key('native-share')));
    expect(
      find.text(l.proxyEndpoint('192.168.43.1', 11080, 18080)),
      findsOneWidget,
    );
    await tap(t, find.byKey(const Key('native-stop-share')));
  });
}
