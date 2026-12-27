import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/android_dns.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/subscription_schedule.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/settings_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';

import '../data/xray/config_builder_golden_test.dart' as fixtures;
import '../support/android_ui_fakes.dart';

typedef _Choices = Map<String, (String, String, String)>;

void main() {
  // Открываем отдельную базу заново. Состояние Riverpod, контроллеры и
  // подставной движок из первой половины теста при этом уничтожаются.
  Future<void> check(
    WidgetTester t,
    String section,
    Map<String, String> switches, [
    _Choices choices = const {},
    Map<String, (String, String)> fields = const {},
  ]) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    final folder = Directory.systemTemp.createTempSync('pvpnass-settings-');
    final file = File('${folder.path}/settings.sqlite');
    addTearDown(() {
      if (file.existsSync()) file.deleteSync();
      folder.deleteSync();
    });
    final messages = <MethodCall>[];
    final messenger = t.binding.defaultBinaryMessenger;
    var permissions = PermissionStatus.denied;
    const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'requestPermissions');
      expect(call.arguments, [Permission.notification.value]);
      messages.add(call);
      return {Permission.notification.value: permissions.index};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    for (final channel in [
      AndroidVpnEngine.channel,
      const MethodChannel('pvpnass/preferences'),
      const MethodChannel('pvpnass/private-display'),
    ]) {
      messenger.setMockMethodCallHandler(channel, (call) async {
        messages.add(call);
        return switch (call.method) {
          'icon' => 0,
          'protect' => true,
          _ => null,
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    }
    Finder control(String label) => find.widgetWithText(GlassSwitch, label);
    Finder chip(String title, String label) {
      final header = find.byWidgetPredicate(
        (w) => w is OptionHelpLabel && w.title == title,
      );
      return find.descendant(
        of: find.ancestor(of: header, matching: find.byType(ListTile)).first,
        matching: find.widgetWithText(ChoiceChip, label),
      );
    }

    Future<void> tap(Finder widget) async {
      await t.ensureVisible(widget);
      await t.pumpAndSettle();
      await t.tap(widget);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }

    final flipped = <String, bool>{};
    for (final reopen in [false, true]) {
      final db = AppDatabase(NativeDatabase(file));
      final engine = RecordingAndroidVpnEngine();
      try {
        if (!reopen) {
          await db.settingsDao.put('ui.motion', 'off');
          // Уведомления об обновлении и напоминания о сроке независимы.
          await db.settingsDao.put('subs.notify', 'on');
        }
        await t.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              vpnEngineProvider.overrideWithValue(engine),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
              subscriptionRepositoryProvider.overrideWithValue(
                RejectedRefreshRepository(),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('ru'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              theme: AppTheme.dark(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  disableAnimations: true,
                  textScaler: TextScaler.linear(reopen ? 1.3 : 1),
                ),
                child: child!,
              ),
              home: Scaffold(
                body: GlowBackground(
                  child: SettingsView(initialSection: section),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        for (final item in switches.entries) {
          final key = item.key;
          final label = item.value;
          final widget = control(label);
          expect(widget, findsOneWidget, reason: key);
          if (!reopen) {
            flipped[key] = !t.widget<GlassSwitch>(widget).value;
            final button = find.descendant(
              of: widget,
              matching: find.byType(Switch),
            );
            await tap(button);
            if (key == SubscriptionSchedule.expiryReminder) {
              final l = AppLocalizations.of(t.element(widget));
              expect(find.text(l.providerDisabledAlerts), findsOneWidget);
              expect(await db.settingsDao.get(key), isNull);
              expect(t.widget<GlassSwitch>(widget).value, isFalse);
              await t.pump(const Duration(seconds: 6));
              await t.pumpAndSettle();
              permissions = PermissionStatus.granted;
              await tap(button);
            }
            if (key == 'vpn.defaultDirect') {
              final l = AppLocalizations.of(t.element(widget));
              expect(find.text(l.routingConfirmDirect), findsOneWidget);
              await t.binding.handlePopRoute();
              await t.pumpAndSettle();
              expect(await db.settingsDao.get(key), isNull);
              expect(t.widget<GlassSwitch>(widget).value, isFalse);
              await tap(button);
              await tap(find.widgetWithText(FilledButton, l.saveAction));
            }
          }
          final on = flipped[key]!;
          final storedOn = key == 'ui.unpinPower' ? !on : on;
          expect(
            await db.settingsDao.get(key),
            storedOn ? 'on' : 'off',
            reason: key,
          );
          expect(t.widget<GlassSwitch>(widget).value, on, reason: key);
        }
        for (final item in choices.entries) {
          final key = item.key;
          final (title, label, value) = item.value;
          final widget = chip(title, label);
          expect(widget, findsOneWidget, reason: key);
          if (!reopen) {
            expect(t.widget<ChoiceChip>(widget).selected, isFalse, reason: key);
            await tap(widget);
          }
          expect(await db.settingsDao.get(key), value, reason: key);
          expect(t.widget<ChoiceChip>(widget).selected, isTrue, reason: key);
        }
        for (final item in fields.entries) {
          final key = item.key;
          final (label, value) = item.value;
          final header = find.byWidgetPredicate(
            (w) => w is OptionHelp && w.title == label,
          );
          final tile = find.descendant(
            of: header,
            matching: find.byType(ListTile),
          );
          expect(tile, findsOneWidget, reason: key);
          if (!reopen) {
            final l = AppLocalizations.of(t.element(tile));
            final field = find.byType(TextFormField);
            final save = find.widgetWithText(FilledButton, l.saveAction);
            await tap(tile);
            await t.enterText(field, '!');
            await tap(save);
            expect(find.text(l.invalidSetting), findsOneWidget, reason: key);
            expect(await db.settingsDao.get(key), isNull, reason: key);
            await t.enterText(field, value);
            await tap(save);
          }
          expect(await db.settingsDao.get(key), value, reason: key);
          expect(
            find.descendant(of: tile, matching: find.text(value)),
            findsOneWidget,
            reason: key,
          );
        }
        if (switches.containsKey('android.boot')) {
          final notification = messages.where(
            (call) => call.method == 'notification',
          );
          expect(notification, hasLength(5));
          for (final message in notification) {
            final options = message.arguments as Map;
            expect(options['enabled'], flipped[options['key']]);
          }
          expect(
            messages.singleWhere((c) => c.method == 'boot').arguments,
            isTrue,
          );
        }
        if (choices.containsKey(ProbeSettings.method)) {
          expect(await ProbeSettings.read(db), (
            method: 'HEAD',
            service: 'cloudflare',
            mode: 'double',
            samples: 5,
            timeout: 20,
          ));
        }
        final saved = await db.settingsDao.all();
        if (switches.containsKey(SubscriptionSchedule.expiryReminder)) {
          final schedule = await SubscriptionSchedule.read(db);
          expect(schedule['subs.notify'], 'off');
          expect(schedule[SubscriptionSchedule.expiryReminder], 'on');
          if (reopen) {
            permissions = PermissionStatus.denied;
            await tap(
              find.descendant(
                of: control(switches[SubscriptionSchedule.expiryReminder]!),
                matching: find.byType(Switch),
              ),
            );
            expect(
              await db.settingsDao.get(SubscriptionSchedule.expiryReminder),
              'off',
            );
          }
          expect(
            messages.where((c) => c.method == 'requestPermissions'),
            hasLength(2),
          );
        }
        if (fields.containsKey('subs.timeout')) {
          expect(
            ProviderOptions.timeout(saved, null),
            const Duration(seconds: 25),
          );
        }
        if (choices.containsKey('ui.glass')) {
          final scope = ProviderScope.containerOf(
            t.element(find.byType(SettingsView)),
            listen: false,
          );
          expect(scope.read(glassQualityProvider), GlassQuality.low);
          expect(scope.read(motionAllowedProvider), isTrue);
        }
        if (choices.containsKey(ServerSort.key)) {
          expect(ServerSort.parse(saved[ServerSort.key]), ServerSort.alphabet);
        }
        // Только строим словарь в памяти, не передаём его ядру.
        if (choices.containsKey('android.mtu')) {
          final config = AndroidProfile.build(fixtures.jsonNode(), saved);
          expect(AndroidProfile.mtu(saved), 1380);
          expect(jsonEncode(config['inbounds']), contains('"mtu":1380'));
          expect(jsonEncode(config['policy']), contains('"connIdle":300'));
          expect(
            config['routing'],
            AndroidProfile.build(fixtures.jsonNode(), {})['routing'],
          );
        }
        if (switches.containsKey('vpn.blockUdp')) {
          final config = AndroidProfile.build(fixtures.jsonNode(), saved);
          final routes = jsonEncode(config['routing']);
          expect(routes, contains('IPOnDemand'));
          expect(routes, contains('geosite:category-ads-all'));
          expect(routes, contains('geoip:ru'));
          expect(jsonEncode(config['inbounds']), contains('"routeOnly":false'));
        }
        if (switches.containsKey('vpn.defaultDirect')) {
          final node = fixtures.link('socks://example.invalid:1080');
          final config = AndroidProfile.build(node, saved);
          expect(jsonEncode(config['inbounds']), isNot(contains('sniffing')));
          final rules =
              (config['routing']! as Map<String, Object?>)['rules']! as List;
          expect(rules.last, containsPair('outboundTag', 'direct'));
        }
        if (switches.containsKey('dns.local')) {
          final config = AndroidProfile.build(
            fixtures.link('socks://example.invalid:1080'),
            saved,
          );
          expect(config['dns'], containsPair('queryStrategy', 'UseIPv4'));
          expect(jsonEncode(config['inbounds']), contains('"port":10852'));
          expect(
            jsonEncode(config['dns']),
            contains('https://1.1.1.1/dns-query'),
          );
        }
        if (switches.containsKey(AndroidDnsSettings.fake)) {
          final config = AndroidProfile.build(
            fixtures.link('socks://example.invalid:1080'),
            saved,
          );
          final dns = config['dns']! as Map<String, Object?>;
          expect(dns['hosts'], containsPair('test.example.invalid', '9.9.9.9'));
          expect(
            jsonEncode(dns['servers']),
            contains('https://9.9.9.9/dns-query'),
          );
          expect(dns['disableFallbackIfMatch'], isTrue);
          expect(dns['servers'], contains('fakedns'));
          expect(config['fakedns'], isNotEmpty);
        }
        if (switches.containsKey('vpn.blockUdp') ||
            switches.containsKey('vpn.defaultDirect') ||
            switches.containsKey('dns.local') ||
            switches.containsKey(AndroidDnsSettings.fake) ||
            switches.containsKey('android.metered')) {
          expect(messages.any((call) => call.method == 'clearProfile'), isTrue);
        }
        expect(engine.opens, isEmpty);
        expect(engine.measured, isEmpty);
        expect(engine.stops, 0);
        expect(t.takeException(), isNull);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
        await t.pumpAndSettle();
        await db.close();
      }
    }
  }

  for (final section in [
    'connection',
    'appearance',
    'ping',
    'routing',
    'policy',
    'dns',
    'android-dns',
    'system',
    'updates',
    'advanced',
  ]) {
    testWidgets('Android settings survive reopening the database / $section', (
      t,
    ) async {
      final l = await AppLocalizations.delegate.load(const Locale('ru'));
      await (switch (section) {
        'connection' => check(
          t,
          l.connectionSettings,
          {
            'vpn.autoConnect': l.autoConnect,
            'vpn.confirmSwitch': l.swapAsk,
            'vpn.restoreSwitch': l.swapRestore,
          },
          {'vpn.startChoice': (l.startChoice, l.startRandom, 'random')},
        ),
        'appearance' => check(
          t,
          l.appearance,
          {
            'ui.amoled': l.styleAmoled,
            'ui.dynamicAccent': l.styleDynamic,
            'ui.haptics': l.hapticLabel,
            'ui.swipeFolders': l.swipeFolders,
            'ui.showSpeed': l.styleLiveRates,
            'ui.keepExpanded': l.providerOptionsExpand,
            'ui.inlineServers': l.styleOnePage,
            'ui.unpinPower': l.stylePin,
            'ui.motion': l.animationsLabel,
          },
          {
            'ui.compactPower': (l.stylePower, l.stylePowerSmall, 'on'),
            'ui.glass': (l.qualityLabel, l.qualityLow, 'low'),
          },
        ),
        'ping' => check(
          t,
          l.pingSettings,
          {
            ProbeSettings.showTime: l.pingV2ShowTime,
            'ui.showCheck': l.activeCheckTitle,
          },
          {
            ProbeSettings.method: (l.pingMethod, l.methodHead, 'HEAD'),
            ProbeSettings.service: (
              l.pingService,
              l.serviceCloudflare,
              'cloudflare',
            ),
            ProbeSettings.mode: (l.pingMode, l.pingDouble, 'double'),
            ProbeSettings.samples: (l.pingSamples, '5', '5'),
            ProbeSettings.timeout: (l.pingTimeout, l.pingSeconds(20), '20'),
            ProbeSettings.display: (l.pingDisplay, l.pingV2Check, 'check'),
          },
        ),
        'routing' => check(
          t,
          l.routingSettings,
          {
            'vpn.useProfileRules': l.useProfileRules,
            'vpn.customRouting': l.routingEnableLocal,
            'vpn.blockAds': l.adFilter,
            'vpn.blockUdp': l.policyUdp,
            'vpn.routeOnly': l.policySniff,
          },
          {
            'vpn.resolveRoutes': (l.resolverMode, l.resolverDemand, 'onDemand'),
            'vpn.routing': (l.routeDefault, l.bypassRoute, 'bypassLanRu'),
            'vpn.lan': (l.policyLan, l.policyLanDirect, 'direct'),
          },
        ),
        'policy' => check(t, l.routingSettings, {
          'vpn.defaultDirect': l.routingDefaultDirect,
          'vpn.detectDomains': l.detectDomains,
        }),
        'dns' => check(
          t,
          l.dnsSettings,
          {'dns.useProfile': l.dnsFromProfile, 'dns.local': l.dnsLoopback},
          {
            'vpn.ipType': (l.policyServerIp, l.policyIp4, 'ipv4'),
            'dns.query': (l.dnsQuery, l.dnsV4, 'useIpv4'),
          },
          {
            'dns.direct': (l.directDns, '9.9.9.9'),
            'dns.remote': (l.vpnDns, 'https://1.1.1.1/dns-query'),
            'dns.localPort': (l.dnsListenPort, '10852'),
          },
        ),
        'android-dns' => check(
          t,
          l.dnsSettings,
          {
            AndroidDnsSettings.split: l.androidDnsSplit,
            AndroidDnsSettings.fake: l.androidDnsFake,
          },
          const {},
          {
            AndroidDnsSettings.bootstrap: (
              l.androidDnsBootstrap,
              'https://9.9.9.9/dns-query',
            ),
            AndroidDnsSettings.hosts: (
              l.androidDnsHosts,
              'test.example.invalid 9.9.9.9',
            ),
          },
        ),
        'system' => check(t, l.settingsSystemTitle, {
          'android.boot': l.androidBoot,
          'android.showServer': l.showServer,
          'android.showSpeed': l.showSpeed,
          'android.showSpeedIcon': l.nativeSpeedIcon,
          'android.showDelay': l.alertLatency,
          'android.showSwitch': l.alertSwitch,
        }),
        'updates' => check(
          t,
          l.updateSettings,
          {
            'subs.startup': l.providerOnStart,
            'subs.notify': l.providerNotice,
            SubscriptionSchedule.expiryReminder: l.expiryReminderSetting,
            'subs.pingStart': l.providerTestStart,
            'subs.pingRefresh': l.providerTestRefresh,
            'subs.allowDuplicates': l.providerAllowCopies,
            'subs.hwid': l.hwidLabel,
          },
          {
            'subs.interval': (l.intervalLabel, l.intervalHours(24), '24'),
            ServerSort.key: (
              l.providerSort,
              l.sortName,
              ServerSort.alphabet.value,
            ),
          },
          {'subs.timeout': (l.timeoutRequest, '25')},
        ),
        _ => check(
          t,
          l.advancedSettings,
          {
            'android.metered': l.meteredVpn,
            'ui.memory': l.tunnelMemory,
            'ui.activeOutbounds': l.nativeActiveOutbounds,
          },
          {'android.mtu': (l.mobileMtu, '1380', '1380')},
          {'vpn.idleTimeout': (l.coreIdle, '300')},
        ),
      });
    });
  }
}
