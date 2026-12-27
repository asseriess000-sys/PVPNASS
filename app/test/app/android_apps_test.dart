import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/routing_refresh.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/routing_source.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/android_apps.dart';
import 'package:pvpnass/features/settings/settings_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';

class _Android implements AndroidVpnEngine {
  @override
  VpnSession current = const VpnSession(VpnPhase.disconnected);
  @override
  Stream<VpnSession> changes = const Stream.empty();
  @override
  String sessionMode = 'android';
  @override
  Map<String, String> get device => const {'sdk': '35'};
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Download extends RoutingRequest {
  int calls = 0;
  @override
  Future<String> loadPackages(RoutingSource source) async {
    calls++;
    return 'test.second';
  }
}

void main() {
  late AppDatabase db;
  late AppLocalizations l;
  late List<String> calls;
  late _Download download;
  var failLoad = false;
  var failSave = false;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('ui.motion', 'off');
    calls = [];
    download = _Download();
    failLoad = false;
    failSave = false;
  });
  tearDown(() => db.close());

  Future<void> start(
    WidgetTester t, {
    bool compact = false,
    _Android? engine,
    Future<Object?> Function(MethodCall)? protection,
  }) async {
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = compact ? const Size(320, 568) : const Size(410, 840);
    addTearDown(t.view.reset);
    if (compact) {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    }
    final messenger = t.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
        calls.add(call.method);
        if (call.method == 'appProtection') return await protection!(call);
        if (call.method == 'vpnSettings') return true;
        if (call.method == 'clearProfile') {
          if (failSave) throw PlatformException(code: 'save');
          return null;
        }
        expect(call.method, 'apps');
        if (failLoad) return null;
        return [
          for (final (name, system) in [
            ('First', false),
            ('Second', false),
            ('System', true),
          ])
            {
              'id': 'test.${name.toLowerCase()}',
              'name': name,
              'system': system,
            },
        ];
      });
    addTearDown(
      () => messenger.setMockMethodCallHandler(AndroidVpnEngine.channel, null),
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          if (engine != null) vpnEngineProvider.overrideWithValue(engine),
          routingOnlineProvider.overrideWithValue(true),
          routingRequestProvider.overrideWithValue(() => download),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: Locale(compact ? 'ru' : 'en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: AndroidApps()),
        ),
      ),
    );
    await t.pumpAndSettle();
    l = AppLocalizations.of(t.element(find.byType(AndroidApps)));
    await tap(t, find.text(l.androidApps));
  }

  void testPicker(String name, WidgetTesterCallback body) {
    testWidgets(name, (t) async {
      try {
        await body(t);
      } finally {
        await end(t);
      }
    });
  }

  const active = VpnSession(VpnPhase.connected, nodeId: 7);
  const checkProtection = Key('android-app-protection');
  const report = <String, Object>{
    'mode': 'deny',
    'count': 1,
    'sameSelection': false,
    'alwaysOn': true,
    'lockdown': true,
  };

  testPicker('a draft never substitutes for the active Android policy', (
    t,
  ) async {
    await db.settingsDao.put('android.mode', 'deny');
    await db.settingsDao.put('android.apps', 'test.first');
    final requests = <Object?>[];
    await start(
      t,
      engine: _Android()..current = active,
      protection: (call) async {
        requests.add(call.arguments);
        return report;
      },
    );
    expect(find.text(l.androidAppsOutsideSelected), findsOneWidget);
    await tap(t, find.text('First'));
    await tap(t, find.text('Second'));
    await tap(t, find.byKey(checkProtection));
    expect(requests, [
      {
        'mode': 'deny',
        'packages': ['test.second'],
        'node': 7,
      },
    ]);
    expect(find.text('${l.androidExcept} · 1'), findsOneWidget);
    expect(find.byKey(const Key('app-policy-changed')), findsOneWidget);
    expect(find.text(l.androidProtectionLocked), findsOneWidget);
    expect(find.text(l.androidProtectionWarning), findsOneWidget);
    expect(await db.settingsDao.get('android.apps'), 'test.first');
    expect(calls, ['apps', 'appProtection']);
  });

  testPicker(
    'refresh after Android settings discards old lockdown and a late reply',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final events = StreamController<VpnSession>.broadcast();
      addTearDown(events.close);
      final engine = _Android()
        ..current = active
        ..changes = events.stream;
      final pending = Completer<Object?>();
      var reads = 0;
      await start(
        t,
        engine: engine,
        protection: (call) async {
          expect(call.arguments, {
            'mode': 'all',
            'packages': <String>[],
            'node': 7,
          });
          return switch (++reads) {
            1 => report,
            2 => {...report, 'lockdown': false},
            _ => pending.future,
          };
        },
      );
      await tap(t, find.byKey(checkProtection));
      expect(find.text(l.androidProtectionLocked), findsOneWidget);
      await tap(t, find.text(l.sysVpn));
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(find.text(l.androidProtectionAlways), findsOneWidget);
      expect(find.text(l.androidProtectionLocked), findsNothing);
      await t.tap(find.text(l.refreshAction));
      await t.pump();
      expect(find.text(l.androidProtectionAlways), findsNothing);
      engine.current = const VpnSession(VpnPhase.disconnecting);
      events.add(engine.current);
      await t.pump();
      pending.complete(report);
      await t.pumpAndSettle();
      expect(find.text(l.androidProtectionUnknown), findsOneWidget);
      expect(find.text(l.androidProtectionLocked), findsNothing);
      expect(calls, [
        'appProtection',
        'vpnSettings',
        'appProtection',
        'appProtection',
      ]);
    },
  );

  testPicker('proxy-only mode leaves protection unknown in a compact dialog', (
    t,
  ) async {
    await db.settingsDao.put('android.mode', 'allow');
    await start(
      t,
      compact: true,
      engine: _Android()
        ..current = active
        ..sessionMode = 'proxyOnly',
    );
    expect(find.text(l.androidAppsOutsideOthers), findsOneWidget);
    await tap(t, find.byKey(checkProtection));
    expect(find.text(l.androidProtectionUnknown), findsOneWidget);
    await tap(t, find.text(l.sysVpn));
    expect(calls, ['apps', 'vpnSettings']);
    expect(t.takeException(), isNull);
  });

  testPicker(
    'a disconnected picker allows system settings without reading the service',
    (t) async {
      await start(t, engine: _Android());
      await tap(t, find.byKey(checkProtection));
      expect(find.text(l.androidAppsNoSession), findsOneWidget);
      expect(find.text(l.androidAppsLockHint), findsOneWidget);
      await tap(t, find.text(l.refreshAction));
      await tap(t, find.text(l.sysVpn));
      expect(calls, ['vpnSettings']);
    },
  );

  testPicker(
    'all ignores saved exclusions and old Android never inherits system protection',
    (t) async {
      await db.settingsDao.put('android.mode', 'all');
      await db.settingsDao.put('android.apps', 'test.first');
      await start(
        t,
        engine: _Android()..current = active,
        protection: (call) async {
          expect(call.arguments, {
            'mode': 'all',
            'packages': <String>[],
            'node': 7,
          });
          return {
            'mode': 'all',
            'count': 0,
            'sameSelection': true,
            'alwaysOn': null,
            'lockdown': null,
          };
        },
      );
      await tap(t, find.byKey(checkProtection));
      expect(find.text(l.androidAppsActive), findsOneWidget);
      expect(find.text(l.androidAppsMatched), findsOneWidget);
      expect(find.text(l.androidAppsShared), findsOneWidget);
      expect(find.text(l.androidProtectionUnknown), findsOneWidget);
      expect(find.text(l.androidProtectionWarning), findsNothing);
      expect(calls, ['appProtection']);
      expect(await db.settingsDao.get('android.apps'), 'test.first');
    },
  );

  testPicker('missing, corrupt or inconsistent policy cannot imply lockdown', (
    t,
  ) async {
    final replies = <Object?>[
      null,
      {...report, 'mode': 'proxy'},
      {...report, 'mode': 'allow', 'count': 0},
      {...report, 'count': '1'},
      {...report, 'sameSelection': true},
      {...report, 'alwaysOn': false},
      {...report, 'lockdown': null},
      {...report, 'alwaysOn': false, 'lockdown': false},
    ];
    await start(
      t,
      engine: _Android()..current = active,
      protection: (_) async => replies.removeAt(0),
    );
    await tap(t, find.byKey(checkProtection));
    while (replies.isNotEmpty) {
      expect(find.text(l.androidProtectionUnknown), findsOneWidget);
      expect(find.text(l.androidProtectionLocked), findsNothing);
      await tap(t, find.text(l.refreshAction));
    }
    expect(find.text(l.androidProtectionOff), findsOneWidget);
  });

  testPicker(
    'import starts with a draft, respects the current VPN mode and confirms changes',
    (t) async {
      await db.settingsDao.put('android.mode', 'deny');
      await db.settingsDao.put('android.apps', 'test.first');
      await start(t);
      await tap(t, find.byKey(const Key('app-list-open')));
      final input = find.byKey(const Key('app-list-input'));
      final check = find.byKey(const Key('app-list-preview'));
      await t.enterText(
        input,
        'per-app-proxy-mode: on\nper-app-proxy-list: test.second',
      );
      await tap(t, check);
      expect(find.text(l.androidListBad), findsOneWidget);
      await t.enterText(input, 'test.second,absent.other');
      await tap(t, check);
      expect(find.text(l.androidListMissing), findsOneWidget);
      await t.enterText(input, 'test.second');
      await tap(t, check);
      expect(find.text(l.androidListDeny), findsOneWidget);
      expect(find.text(l.androidListTotal('2', '0')), findsOneWidget);
      await tap(t, find.byKey(const Key('app-list-invert')));
      expect(find.text(l.androidListTotal('2', '1')), findsOneWidget);
      await tap(t, find.byKey(const Key('app-list-replace')));
      expect(find.text(l.androidListTotal('1', '0')), findsOneWidget);
      await tap(t, find.byKey(const Key('app-list-confirm')));
      expect(await db.settingsDao.get('android.apps'), 'test.first');
      expect(calls, ['apps']);
      await tap(t, find.byKey(const Key('save-android-apps')));
      expect(await db.settingsDao.get('android.apps'), 'test.second');
      expect(await db.settingsDao.get('android.mode'), 'deny');
      expect(calls, ['apps', 'apps', 'clearProfile']);
    },
  );

  testPicker(
    'URL requires explicit approval and cancel retains the current draft',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await db.settingsDao.put('android.mode', 'allow');
      await db.settingsDao.put('android.apps', 'test.first');
      await start(t);
      await tap(t, find.byKey(const Key('app-list-open')));
      await t.enterText(
        find.byKey(const Key('app-list-input')),
        'https://rules.example.org/private/demo.txt',
      );
      await tap(t, find.byKey(const Key('app-list-preview')));
      expect(download.calls, 0);
      expect(find.textContaining('private/demo.txt'), findsNothing);
      expect(
        find.text(l.androidListDownload('rules.example.org')),
        findsOneWidget,
      );
      await tap(t, find.byKey(const Key('app-list-download')));
      expect(download.calls, 1);
      expect(find.text(l.androidListAllow), findsOneWidget);
      await tap(t, find.byKey(const Key('app-list-cancel')));
      expect(
        t.widget<CheckboxListTile>(find.byKey(const Key('test.second'))).value,
        isFalse,
      );
      expect(await db.settingsDao.get('android.apps'), 'test.first');
      expect(calls, ['apps']);
    },
  );

  testPicker('a concurrent change cannot be overwritten by a stale picker', (
    t,
  ) async {
    await db.settingsDao.put('android.mode', 'deny');
    await start(t);
    await tap(t, find.text('First'));
    await db.settingsDao.put('android.apps', 'test.second');
    await tap(t, find.byKey(const Key('save-android-apps')));
    expect(await db.settingsDao.get('android.apps'), 'test.second');
    expect(calls, ['apps']);
  });

  testPicker(
    'Android direct DNS distinguishes an explicit address from automatic reset',
    (t) async {
      final messenger = t.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
          calls.add(call.method);
          return null;
        });
      addTearDown(
        () =>
            messenger.setMockMethodCallHandler(AndroidVpnEngine.channel, null),
      );
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(460, 1100);
      addTearDown(t.view.reset);
      const locale = Locale('ru');
      final strings = await AppLocalizations.delegate.load(locale);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            vpnEngineProvider.overrideWithValue(_Android()),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SettingsView(
                initialSection: strings.dnsSettings,
                onBack: () {},
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final field = find.text(strings.directDns);
      final automatic = find.descendant(
        of: find.ancestor(of: field, matching: find.byType(ListTile)),
        matching: find.text(strings.androidDnsAutomatic),
      );
      expect(automatic, findsOneWidget);
      final save = find.widgetWithText(FilledButton, strings.saveAction);
      await tap(t, field);
      await t.enterText(find.byType(TextFormField), '77.88.8.8');
      await tap(t, save);
      expect(await db.settingsDao.get('dns.direct'), '77.88.8.8');
      expect(find.text(strings.androidDnsResetHint), findsOneWidget);
      await tap(t, field);
      await tap(t, find.widgetWithText(TextButton, strings.resetValue));
      await tap(t, save);
      expect(await db.settingsDao.get('dns.direct'), isNull);
      expect(automatic, findsOneWidget);
      expect(calls, ['clearProfile', 'clearProfile']);
    },
  );

  testPicker('system switches send the expected settings to Android', (
    t,
  ) async {
    final commands = <MethodCall>[];
    final messenger = t.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
        commands.add(call);
        if (call.method == 'openBackground' && call.arguments == 'battery') {
          throw PlatformException(code: 'missing');
        }
        return call.method == 'vpnSettings' ? true : null;
      });
    addTearDown(
      () => messenger.setMockMethodCallHandler(AndroidVpnEngine.channel, null),
    );
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 568);
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    const locale = Locale('ru');
    final strings = await AppLocalizations.delegate.load(locale);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          vpnEngineProvider.overrideWithValue(_Android()),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SettingsView(
              initialSection: strings.settingsSystemTitle,
              onBack: () {},
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    for (final (label, key, enable) in [
      (strings.serverList, 'android.widgetServers', true),
      (strings.showServer, 'android.showServer', false),
      (strings.showSpeed, 'android.showSpeed', false),
      (strings.alertLatency, 'android.showDelay', true),
      (strings.alertSwitch, 'android.showSwitch', false),
      (strings.androidBoot, 'android.boot', true),
    ]) {
      await tap(t, find.text(label));
      expect(await db.settingsDao.get(key), enable ? 'on' : 'off');
      final boot = key == 'android.boot';
      expect(commands.last.method, boot ? 'boot' : 'notification');
      expect(
        commands.last.arguments,
        boot ? enable : {'key': key, 'enabled': enable},
      );
    }
    await tap(t, find.text(strings.sysVpn));
    expect(commands.last.method, 'vpnSettings');
    await tap(t, find.text(strings.backgroundWorkTitle));
    expect(commands.last.method, 'backgroundStatus');
    await tap(t, find.text(strings.batteryPage));
    expect(commands.last.method, 'openBackground');
    expect(commands.last.arguments, 'battery');
    expect(find.text(strings.linkFailed), findsOneWidget);
  });

  testPicker('large type and keyboard allow scrolling to the last package', (
    t,
  ) async {
    await db.settingsDao.put('android.mode', 'deny');
    await start(t, compact: true);
    expect(find.byType(GlowBackground), findsOneWidget);
    final field = find.byType(TextField);
    await t.ensureVisible(field);
    await t.showKeyboard(field);
    t.view.viewInsets = const FakeViewPadding(bottom: 267);
    await t.pumpAndSettle();
    await t.enterText(field, 'test.second');
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('Second'),
      120,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tap(t, find.text('Second'));
    t.view.viewInsets = FakeViewPadding.zero;
    await t.pumpAndSettle();
    await tap(t, find.byKey(const Key('save-android-apps')));
    expect(await db.settingsDao.get('android.apps'), 'test.second');
    expect(await db.settingsDao.get('android.mode'), 'deny');
    expect(calls, ['apps', 'clearProfile']);
  });

  testPicker('selection persists with search, mode change, save and reopen', (
    t,
  ) async {
    await start(t);
    await tap(t, find.text(l.androidOnly));
    await tap(t, find.byKey(const Key('save-android-apps')));
    expect(find.text(l.androidEmpty), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
    final field = find.byType(TextField);
    await t.enterText(field, 'missing');
    await t.pumpAndSettle();
    expect(find.text(l.androidAppsNoMatches), findsOneWidget);
    await t.enterText(field, 'second');
    await t.pumpAndSettle();
    await tap(t, find.text('Second'));
    await tap(t, find.text(l.androidAll));
    await tap(t, find.text(l.androidOnly));
    expect(find.text('First'), findsOneWidget);
    expect(find.text('System'), findsNothing);
    await tap(t, find.text(l.androidSystem));
    await tap(t, find.text('System'));
    await tap(t, find.byKey(const Key('save-android-apps')));
    expect(
      await db.settingsDao.get('android.apps'),
      'test.second\ntest.system',
    );
    expect(await db.settingsDao.get('android.mode'), 'allow');
    await end(t);
    await start(t);
    final selected = t
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .where((e) => e.value!);
    expect(selected, hasLength(2));
    await tap(t, find.text(l.androidAll));
    await t.pageBack();
    await t.pumpAndSettle();
    expect(await db.settingsDao.get('android.mode'), 'allow');
    expect(calls, ['apps', 'clearProfile', 'apps']);
  });

  testPicker(
    'missing apps require a decision and a failed save keeps the rule',
    (t) async {
      await db.settingsDao.put('android.mode', 'deny');
      await db.settingsDao.put('android.apps', 'test.missing');
      failLoad = true;
      await start(t);
      expect(find.text(l.androidAppsUnavailable), findsOneWidget);
      failLoad = false;
      await tap(t, find.text(l.refreshAction));
      expect(find.text(l.androidAppsMissing), findsOneWidget);
      final save = find.byKey(const Key('save-android-apps'));
      expect(t.widget<FilledButton>(save).onPressed, isNull);
      await tap(t, find.text('test.missing'));
      await tap(t, find.text('First'));
      failSave = true;
      await tap(t, save);
      expect(find.text(l.storageFailed), findsOneWidget);
      expect(await db.settingsDao.get('android.apps'), 'test.missing');
      expect(calls, ['apps', 'apps', 'clearProfile']);
    },
  );
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox.shrink());
  await t.pump(Duration.zero);
}
