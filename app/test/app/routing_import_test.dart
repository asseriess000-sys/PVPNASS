import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/routing_refresh.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/android_dns.dart';
import 'package:pvpnass/data/settings/routing_bindings.dart';
import 'package:pvpnass/data/settings/routing_import.dart';
import 'package:pvpnass/data/settings/routing_source.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/features/settings/selectors.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

const _source =
    '{"Name":"Office","GlobalProxy":"false","DomainStrategy":"IPIfNonMatch",'
    '"ProxySites":["full:media.test"],"DirectIp":["192.0.2.0/24"],'
    '"Geoipurl":"https://hidden.invalid/secret","FakeDNS":true}';

class _Download extends RoutingRequest {
  int calls = 0;
  Completer<void>? wait;
  @override
  Future<RoutingImport> load(RoutingSource source) async {
    calls++;
    if (wait != null) await wait!.future;
    return await source.decode(_source);
  }
}

class _Files extends RoutingImportFiles {
  String? picked = _source;
  String? written;

  @override
  Future<String?> pick() async => picked;

  @override
  Future<bool> export(RoutingExport profile) async {
    written = utf8.decode(profile.bytes);
    return true;
  }
}

void main() {
  late AppDatabase db;
  late _Files files;
  late String active;
  late InMemorySecureStore secrets;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    files = _Files();
    secrets = InMemorySecureStore();
    addTearDown(db.close);
    active = SiteSelector.encode([
      SiteSelector.parse(
        'Personal',
        null,
        'current.test',
        action: SelectorAction.primary,
      ),
    ]);
    await db.settingsDao.put(SiteSelector.key, active);
    await db.settingsDao.put(SelectorPolicies.enabledKey, 'off');
    await db.settingsDao.put('ui.motion', 'off');
    await db.settingsDao.put('ui.glass', 'high');
  });

  Future<AppLocalizations> start(
    WidgetTester t, {
    bool matte = false,
    bool narrow = false,
    bool profiles = false,
    _Download? download,
    String? initial,
    Future<bool> Function()? stillCurrent,
  }) async {
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = narrow ? const Size(320, 568) : const Size(640, 960);
    addTearDown(t.view.reset);
    final locale = Locale(matte ? 'en' : 'ru');
    final l = await AppLocalizations.delegate.load(locale);
    final style = {...auraStyle, 'card': matte ? 'matte' : 'liquid'};
    final theme = matte ? AppTheme.light(style) : AppTheme.dark(style);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(secrets),
          if (download != null) ...[
            routingOnlineProvider.overrideWithValue(true),
            routingRequestProvider.overrideWithValue(() => download),
          ],
          studioProvider.overrideWithValue(style),
        ],
        child: MaterialApp(
          locale: locale,
          theme: theme.copyWith(
            platform: narrow ? TargetPlatform.android : TargetPlatform.windows,
          ),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, body) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(narrow ? 1.6 : 1)),
            child: body!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                key: const Key('start'),
                onPressed: () async {
                  if (initial != null) {
                    await openRoutingImport(
                      context,
                      initial: initial,
                      stillCurrent: stillCurrent,
                    );
                    return;
                  }
                  await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => profiles
                          ? SelectorProfilesPage(
                              current: active,
                              servers: const {},
                              providerRules: false,
                              compatible: files,
                            )
                          : RoutingImportScreen(files: files),
                    ),
                  );
                },
                child: Text(l.routingImportTitle),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('start')));
    await t.pumpAndSettle();
    return l;
  }

  Future<void> tap(WidgetTester t, Finder target) async {
    if (target.evaluate().isEmpty) {
      await t.scrollUntilVisible(
        target,
        220,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    await t.tap(target);
    await t.pumpAndSettle();
  }

  Future<void> finish(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
  }

  const command =
      'incy://autorouting/onadd/https://github.com/account/repo/blob/main/private/rules.json';
  Finder confirm() => find.descendant(
    of: find.byType(SurfaceAlert),
    matching: find.byType(FilledButton),
  );

  for (final english in [true, false]) {
    testWidgets(
      'Android DNS requires a second review and explicit activation ($english)',
      (t) async {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        final request = _Download();
        final l = await start(
          t,
          narrow: true,
          matte: english,
          download: request,
          initial: jsonEncode({
            'Name': 'Travel',
            'ProxySites': ['full:media.test'],
            'RemoteDns': '9.9.9.9',
            'DomesticDns': '8.8.8.8',
            'DnsHosts': {'demo.example.invalid': '1.1.1.1'},
            'FakeDNS': 'false',
          }),
        );
        try {
          final toggle = find.byKey(const Key('routing-import-dns'));
          await tap(t, toggle);
          expect(find.textContaining('demo.example.invalid'), findsWidgets);
          await tap(t, find.byKey(const Key('routing-apply')));
          expect(find.textContaining(l.androidDnsConsent), findsWidgets);
          expect(await db.settingsDao.get(AndroidDnsSettings.imported), isNull);
          await tap(
            t,
            find.descendant(
              of: find.byType(SurfaceAlert),
              matching: find.byType(TextButton),
            ),
          );
          expect(await db.settingsDao.get(SiteSelector.key), active);
          expect(await db.settingsDao.get(AndroidDnsSettings.imported), isNull);
          await tap(t, find.byKey(const Key('routing-apply')));
          await tap(t, confirm());
          expect(
            AndroidDnsSettings.current(await db.settingsDao.all())?.remote,
            '9.9.9.9',
          );
          expect(request.calls, 0);
          expect(t.takeException(), isNull);
        } finally {
          await finish(t);
        }
      },
    );
  }

  for (final outdated in [1, 2, 3]) {
    testWidgets('a changed provider offer stops at consent check $outdated', (
      t,
    ) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final request = _Download();
      var checks = 0;
      final l = await start(
        t,
        initial: command,
        download: request,
        stillCurrent: () async => ++checks < outdated,
      );
      try {
        expect(request.calls, 0);
        expect(checks, 0);
        expect(find.textContaining('private/rules.json'), findsNothing);
        await tap(t, confirm());
        expect(request.calls, outdated == 1 ? 0 : 1);
        if (outdated == 3) {
          await tap(t, find.byKey(const Key('routing-store')));
          await tap(t, confirm());
        }
        expect(checks, outdated);
        expect(find.text(l.selOutdated), findsOneWidget);
        expect(await RoutingBindings.all(db), isEmpty);
        expect(await secrets.keys(), isEmpty);
        expect(await db.settingsDao.get(SiteSelector.key), active);
      } finally {
        await finish(t);
      }
    });
  }

  testWidgets(
    'rejecting the external command opens no connection or schedule',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final request = _Download();
      final l = await start(t, initial: command, download: request);
      try {
        expect(
          find.text(l.routingSourceAsk('raw.githubusercontent.com')),
          findsOneWidget,
        );
        expect(find.textContaining('private/rules.json'), findsNothing);
        expect(request.calls, 0);
        await tap(
          t,
          find.descendant(
            of: find.byType(SurfaceAlert),
            matching: find.byType(TextButton),
          ),
        );
        expect(request.calls, 0);
        expect(await RoutingBindings.all(db), isEmpty);
        expect(await db.settingsDao.get(SiteSelector.key), active);
      } finally {
        await finish(t);
      }
    },
  );

  testWidgets(
    'HTTPS review, explicit interval and unlink leave active rules alone',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final request = _Download();
      final l = await start(t, download: request, matte: true);
      try {
        await t.enterText(find.byKey(const Key('routing-input')), command);
        await tap(t, find.byKey(const Key('routing-preview')));
        expect(request.calls, 0);
        expect(
          t
              .widget<TextField>(
                find.byKey(const Key('routing-input'), skipOffstage: false),
              )
              .controller!
              .text,
          isEmpty,
        );
        await tap(t, confirm());
        expect(request.calls, 1);
        expect(find.text(l.routingSourceAuto), findsOneWidget);
        expect(
          t
              .widget<ChoiceChip>(
                find.byKey(const ValueKey('routing-interval-null')),
              )
              .selected,
          isTrue,
        );
        expect(await secrets.keys(), isEmpty);
        await tap(t, find.byKey(const ValueKey('routing-interval-24')));
        await tap(t, find.byKey(const Key('routing-store')));
        expect(find.textContaining('raw.githubusercontent.com'), findsWidgets);
        expect(await secrets.keys(), isEmpty);
        await tap(t, confirm());
        final binding = (await RoutingBindings.all(db)).values.single;
        expect(binding.hours, 24);
        expect(
          (await db.settingsDao.all()).toString(),
          isNot(contains('private/rules')),
        );
        final before = await SelectorProfiles.revision(db);
        expect(before.groups, active);
        await tap(t, find.byKey(const Key('start')));
        final bridge =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        final scheduled = <Map<Object?, Object?>>[];
        bridge.setMockMethodCallHandler(RoutingJobs.channel, (call) async {
          expect(call.method, 'scheduleRouting');
          scheduled.add(call.arguments as Map<Object?, Object?>);
          return true;
        });
        addTearDown(
          () => bridge.setMockMethodCallHandler(RoutingJobs.channel, null),
        );
        final toggle = find.byKey(const ValueKey('routing-background-Office'));
        await tap(t, toggle);
        expect(find.textContaining('raw.githubusercontent.com'), findsWidgets);
        expect(find.textContaining('private/rules'), findsNothing);
        expect(scheduled, isEmpty);
        await tap(t, confirm());
        expect(
          (await RoutingBindings.all(db)).values.single.background,
          isTrue,
        );
        expect(scheduled.single, {
          'due': binding.checked + const Duration(hours: 24).inMilliseconds,
          'unmetered': true,
        });
        await tap(t, toggle);
        expect(
          (await RoutingBindings.all(db)).values.single.background,
          isFalse,
        );
        expect(scheduled.last, {'due': 0, 'unmetered': true});
        expect(await SelectorProfiles.revision(db), before);
        await tap(t, find.byKey(const ValueKey('routing-unlink-Office')));
        expect(await secrets.keys(), isNotEmpty);
        await tap(t, confirm());
        expect(await secrets.keys(), isEmpty);
        expect(await RoutingBindings.all(db), isEmpty);
        expect(await SelectorProfiles.revision(db), before);
        expect(request.calls, 1);
      } finally {
        await finish(t);
      }
    },
  );

  testWidgets(
    'background interrupts the download, ignores a late reply and preserves rules',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final request = _Download()..wait = Completer<void>();
      await start(t, download: request);
      try {
        await t.enterText(find.byKey(const Key('routing-input')), command);
        await tap(t, find.byKey(const Key('routing-preview')));
        await t.tap(confirm());
        await t.pump(const Duration(milliseconds: 500));
        expect(request.calls, 1);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        expect(request.cancelled, isTrue);
        request.wait!.complete();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
        expect(await RoutingBindings.all(db), isEmpty);
        expect(await db.settingsDao.get(SiteSelector.key), active);
        expect(find.byKey(const Key('routing-input')), findsOneWidget);
      } finally {
        await finish(t);
      }
    },
  );

  for (final matte in [false, true]) {
    testWidgets(
      'onadd on narrow display requires an explicit confirmation, matte=$matte',
      (t) async {
        final link =
            'incy://routing/onadd/${base64Url.encode(utf8.encode(_source))}';
        final l = await start(t, matte: matte, narrow: true, initial: link);
        try {
          expect(find.text(l.routingImportOnAdd), findsOneWidget);
          expect(find.byType(Frost), findsWidgets);
          expect(find.byType(Card), findsNothing);
          expect(find.textContaining('hidden.invalid'), findsNothing);
          expect(await db.settingsDao.get(SiteSelector.key), active);
          expect(await db.settingsDao.get(SelectorProfiles.key), isNull);
          final apply = find.byKey(const Key('routing-apply'));
          await tap(t, apply);
          expect(find.byType(SurfaceAlert), findsOneWidget);
          expect(find.textContaining(l.routingImportBypass), findsWidgets);
          final cancel = find.descendant(
            of: find.byType(SurfaceAlert),
            matching: find.byType(TextButton),
          );
          await tap(t, cancel);
          expect(await db.settingsDao.get(SiteSelector.key), active);
          expect(await db.settingsDao.get(SelectorProfiles.key), isNull);
          await tap(t, apply);
          await tap(
            t,
            find.descendant(
              of: find.byType(SurfaceAlert),
              matching: find.byType(FilledButton),
            ),
          );
          final revision = await SelectorProfiles.revision(db);
          expect(revision.enabled, isTrue);
          expect(revision.active, (
            direct: true,
            strategy: RouteResolution.ifNoMatch,
          ));
          expect(SelectorProfiles.read(revision.saved).keys, [
            l.routingImportPrevious,
            'Office',
          ]);
          expect(find.byType(RoutingImportScreen), findsNothing);
          expect(t.takeException(), isNull);
        } finally {
          await finish(t);
        }
      },
    );
  }

  testWidgets(
    'Invalid input stays editable and a valid file can be saved without activation',
    (t) async {
      final l = await start(t);
      try {
        await t.enterText(
          find.byKey(const Key('routing-input')),
          '{"ProxyIp":["example.test"]}',
        );
        await tap(t, find.byKey(const Key('routing-preview')));
        expect(find.text(l.routingImportUnsupported), findsOneWidget);
        expect(await db.settingsDao.get(SelectorProfiles.key), isNull);
        await tap(t, find.byKey(const Key('routing-file')));
        expect(
          find.text(l.routingImportIgnored('Geoipurl, FakeDNS')),
          findsOneWidget,
        );
        expect(find.textContaining('hidden.invalid'), findsNothing);
        await tap(t, find.byKey(const PageStorageKey('routing-group-1')));
        expect(find.text('192.0.2.0/24'), findsOneWidget);
        await tap(t, find.byKey(const Key('routing-store')));
        expect(find.text(l.routingImportStoreDetail('Office')), findsOneWidget);
        await tap(
          t,
          find.descendant(
            of: find.byType(SurfaceAlert),
            matching: find.byType(FilledButton),
          ),
        );
        final revision = await SelectorProfiles.revision(db);
        expect(revision.groups, active);
        expect(revision.enabled, isFalse);
        expect(SelectorProfiles.read(revision.saved).keys, ['Office']);
        expect(
          SelectorPolicies.decode(revision.policies)['Office']?.direct,
          isTrue,
        );
      } finally {
        await finish(t);
      }
    },
  );

  testWidgets(
    'A locally saved set restores both policy fields and re-enables local routing',
    (t) async {
      final plan = await RoutingPlan.preview(
        db,
        RoutingImport.parse(_source),
        defaultName: 'Work',
        beforeName: 'Current',
        label: (action, i) => '$i ${action.name}',
      );
      await plan.save(db, apply: false, invalidateProfile: () async {});
      final l = await start(t, profiles: true, matte: true);
      try {
        await tap(t, find.text('Office'));
        expect(find.text(l.routingImportBypass), findsOneWidget);
        expect(find.text(l.routingImportEnable), findsOneWidget);
        await tap(t, find.byKey(const Key('apply-selector-profile')));
        expect(find.byType(SurfaceAlert), findsOneWidget);
        await tap(
          t,
          find.descendant(
            of: find.byType(SurfaceAlert),
            matching: find.byType(FilledButton),
          ),
        );
        final revision = await SelectorProfiles.revision(db);
        expect(revision.active, plan.source.policy);
        expect(revision.enabled, isTrue);
        expect(revision.groups, SiteSelector.encode(plan.groups));
      } finally {
        await finish(t);
      }
    },
  );

  testWidgets(
    'Export is deliberate, uses add only and does not expose a group name',
    (t) async {
      final l = await start(t, profiles: true, matte: true);
      String? clipboard;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
              if (call.method == 'Clipboard.setData') {
                clipboard =
                    (call.arguments as Map<Object?, Object?>)['text']!
                        as String;
              }
              return null;
            });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      try {
        final share = find.byKey(const Key('routing-profiles-export'));
        await tap(t, share);
        expect(find.text(l.routingExportWhat), findsOneWidget);
        expect(files.written, isNull);
        expect(clipboard, isNull);
        await tap(t, find.byKey(const Key('routing-export-json')));
        expect(files.written, isNot(contains('Personal')));
        expect(
          RoutingImport.parse(files.written!).groups.single.entries,
          'current.test',
        );
        await tap(t, share);
        await tap(t, find.byKey(const ValueKey('routing-copy-happ')));
        expect(clipboard, startsWith('happ://routing/add/'));
        expect(
          RoutingImport.parse(clipboard!).groups.single.entries,
          'current.test',
        );
        expect(t.takeException(), isNull);
      } finally {
        await finish(t);
      }
    },
  );
}
