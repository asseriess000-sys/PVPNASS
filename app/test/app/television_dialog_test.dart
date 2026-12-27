import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart' show MethodCall, MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/features/subscriptions/provider_share.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

const _primary = 'https://panel.invalid/path?token=fixture';
const _code = 'PQRSTU23';

class _Store extends InMemorySecureStore {
  int reads = 0;
  Completer<String?>? pending;

  @override
  Future<String?> read(String key) {
    reads++;
    return pending?.future ?? super.read(key);
  }
}

class _Share extends SubscriptionShare {
  bool enabled = true;

  @override
  bool get available => true;

  @override
  bool get canSaveProfiles => true;

  @override
  bool get canSendTelevision => enabled;

  @override
  Future<void> share(String link) async => fail('No other sharing service');
}

void main() {
  const tv = MethodChannel('pvpnass/tv');
  const shield = MethodChannel('pvpnass/private-display');
  final calls = <MethodCall>[];
  late AppDatabase db;
  late _Store store;
  late SubscriptionRepository repository;
  late SubscriptionRow source;
  late _Share share;
  late bool protected;
  late Future<String> Function() open;
  late Future<String> Function() send;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    calls.clear();
    store = _Store();
    share = _Share();
    protected = true;
    open = () async => 'ready';
    send = () async => 'accepted';
    repository = SubscriptionRepository(
      db: db,
      secrets: store,
      client: SubscriptionClient(
        appVersion: 'test',
        osName: 'Android',
        identity: () async => fail('No requests'),
        directAdapter: (_) => fail('No HTTP'),
      ),
    );
    final id = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(
        name: 'Private provider name',
        urlSecretKey: 'fixture.source',
      ),
    );
    source = (await db.subscriptionsDao.byId(id))!;
    await store.write(
      source.urlSecretKey,
      '$_primary#title?fallback-url=https://second.invalid/',
    );
  });

  Iterable<String> methods() => calls.map((item) => item.method);

  void checkDialog(String name, WidgetTesterCallback body) {
    testWidgets(name, (t) async {
      try {
        await body(t);
      } finally {
        // Drift closes watched queries on its next timer tick.
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(Duration.zero);
      }
    });
  }

  Future<void> tap(WidgetTester t, String key) async {
    final finder = find.byKey(Key(key));
    await t.ensureVisible(finder);
    await t.pumpAndSettle();
    await t.tap(finder);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  Future<AppLocalizations> mount(
    WidgetTester t, {
    bool narrow = false,
    bool menuOnly = false,
  }) async {
    final messenger = t.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(shield, (_) async => protected)
      ..setMockMethodCallHandler(tv, (call) async {
        calls.add(call);
        return switch (call.method) {
          'open' => open(),
          'send' => send(),
          'cancel' => 'cancelled',
          _ => fail('Unknown method'),
        };
      });
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(tv, null)
        ..setMockMethodCallHandler(shield, null);
    });
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = narrow ? const Size(320, 568) : const Size(412, 915);
    addTearDown(t.view.reset);
    final locale = Locale(narrow ? 'ru' : 'en');
    final l = await AppLocalizations.delegate.load(locale);
    final style = {...auraStyle, 'card': narrow ? 'liquid' : 'matte'};
    final theme = narrow ? AppTheme.dark(style) : AppTheme.light(style);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          subscriptionRepositoryProvider.overrideWithValue(repository),
          studioProvider.overrideWithValue(style),
        ],
        child: MaterialApp(
          locale: locale,
          theme: theme.copyWith(platform: TargetPlatform.android),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, body) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(narrow ? 1.65 : 1)),
            child: body!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                key: const Key('share'),
                onPressed: () => shareSubscription(
                  context,
                  source,
                  repository,
                  sharing: share,
                ),
                child: const Text('Share'),
              ),
            ),
          ),
        ),
      ),
    );
    await tap(t, 'share');
    if (!menuOnly) await tap(t, 'provider-share-television');
    return l;
  }

  Future<void> submitCode(WidgetTester t) async {
    final field = find.byKey(const Key('television-code'));
    await t.ensureVisible(field);
    await t.enterText(field, _code);
    await t.pumpAndSettle();
    await tap(t, 'television-open');
    expect(store.reads, 0);
  }

  Future<void> confirm(WidgetTester t) async {
    await tap(t, 'television-confirm');
    expect(store.reads, 0);
    await tap(t, 'television-send');
  }

  for (final narrow in [true, false]) {
    checkDialog('review then one private transfer, narrow=$narrow', (t) async {
      final l = await mount(t, narrow: narrow);
      final field = find.byKey(const Key('television-code'));
      expect(t.widget<TextField>(field).obscureText, isTrue);
      expect(find.text(l.televisionPrivacy), findsOneWidget);
      expect(find.text('Private provider name'), findsNothing);
      expect(store.reads, 0);
      for (final bad in ['ABCD1234', 'ABCDEFG', 'ABCDEFGHI']) {
        await t.ensureVisible(field);
        await t.enterText(field, bad);
        await t.pumpAndSettle();
        expect(
          t
              .widget<FilledButton>(find.byKey(const Key('television-open')))
              .onPressed,
          isNull,
        );
      }
      expect(calls, isEmpty);
      await submitCode(t);
      final id = (calls.single.arguments as Map)['id'];
      expect(calls.single.arguments, {'id': id, 'code': _code});
      expect(find.text(l.televisionPayload), findsOneWidget);
      expect(find.text(l.televisionReview), findsOneWidget);
      expect(field, findsNothing);
      expect(
        t
            .widget<FilledButton>(find.byKey(const Key('television-send')))
            .onPressed,
        isNull,
      );
      await confirm(t);
      expect(methods(), ['open', 'send']);
      expect(calls.last.arguments, {'id': id, 'link': _primary});
      expect(store.reads, 1);
      expect(find.textContaining('fixture'), findsNothing);
      expect(find.text(l.televisionAccepted), findsOneWidget);
      expect(find.byKey(const Key('television-send')), findsNothing);
      await tap(t, 'television-close');
      expect(methods(), ['open', 'send']);
    });
  }

  checkDialog('one-time reveal of hidden subscription cannot enable INCY', (
    t,
  ) async {
    await db.settingsDao.put(SubscriptionHeaders.hideUrlKey(source.id), 'on');
    await mount(t, menuOnly: true);
    await tap(t, 'provider-private-once');
    expect(find.byKey(const Key('provider-share-television')), findsNothing);
    expect(find.byKey(const Key('provider-share-qr')), findsOneWidget);
    expect(calls, isEmpty);
    expect(store.reads, 0);
  });

  checkDialog('other platforms keep the existing QR option', (t) async {
    share.enabled = false;
    await mount(t, menuOnly: true);
    expect(find.byKey(const Key('provider-share-television')), findsNothing);
    expect(find.byKey(const Key('provider-share-qr')), findsOneWidget);
    expect(calls, isEmpty);
    expect(store.reads, 0);
  });

  checkDialog('hide while choosing a transfer blocks even code entry', (
    t,
  ) async {
    final l = await mount(t, menuOnly: true);
    await db.settingsDao.put(SubscriptionHeaders.hideUrlKey(source.id), 'on');
    await tap(t, 'provider-share-television');
    expect(find.text(l.televisionSourceChanged), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(calls, isEmpty);
    expect(store.reads, 0);
  });

  checkDialog('mask required before entering any code', (t) async {
    protected = false;
    final l = await mount(t);
    expect(find.text(l.pairNotAvailable), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(calls, isEmpty);
    await tap(t, 'television-close');
  });

  checkDialog('no active VPN is explained without reading or retrying', (
    t,
  ) async {
    open = () async => 'changed';
    final l = await mount(t);
    await submitCode(t);
    expect(find.text(l.televisionChanged), findsOneWidget);
    expect(find.text(l.televisionAlternative), findsOneWidget);
    expect(methods(), ['open', 'cancel']);
    expect(store.reads, 0);
    await tap(t, 'television-close');
  });

  for (final event in ['hide', 'replace', 'delete']) {
    checkDialog('$event invalidates an open session before reading', (t) async {
      final l = await mount(t);
      await submitCode(t);
      await tap(t, 'television-confirm');
      switch (event) {
        case 'hide':
          await db.settingsDao.put(
            SubscriptionHeaders.hideUrlKey(source.id),
            'on',
          );
        case 'replace':
          await db.subscriptionsDao.patch(
            source.id,
            const SubscriptionsCompanion(urlSecretKey: Value('next.fixture')),
          );
        default:
          await db.subscriptionsDao.remove(source.id);
      }
      await t.pumpAndSettle();
      expect(find.text(l.televisionSourceChanged), findsOneWidget);
      expect(find.byKey(const Key('television-send')), findsNothing);
      expect(methods(), ['open', 'cancel']);
      expect(store.reads, 0);
      await tap(t, 'television-close');
    });
  }

  checkDialog('hiding the address during a delayed vault read prevents send', (
    t,
  ) async {
    final l = await mount(t);
    await submitCode(t);
    store.pending = Completer<String?>();
    await confirm(t);
    expect(store.reads, 1);
    await db.settingsDao.put(SubscriptionHeaders.hideUrlKey(source.id), 'on');
    await t.pumpAndSettle();
    store.pending!.complete(_primary);
    await t.pumpAndSettle();
    expect(methods(), ['open', 'cancel']);
    expect(find.text(l.televisionSourceChanged), findsOneWidget);
    await tap(t, 'television-close');
  });

  for (final event in ['back', 'background', 'covered']) {
    checkDialog('$event cancels pending open and ignores late replies', (
      t,
    ) async {
      final response = Completer<String>();
      open = () => response.future;
      final l = await mount(t);
      await submitCode(t);
      expect(find.text(l.televisionOpening), findsOneWidget);
      switch (event) {
        case 'back':
          await t.binding.handlePopRoute();
        case 'background':
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        default:
          t
              .state<NavigatorState>(find.byType(Navigator))
              .push(
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(body: Text('Other screen')),
                ),
              );
      }
      await t.pumpAndSettle();
      expect(methods(), ['open', 'cancel']);
      response.complete('ready');
      await t.pumpAndSettle();
      expect(find.byKey(const Key('television-send')), findsNothing);
      expect(store.reads, 0);
      if (event == 'covered') {
        expect(find.text('Other screen'), findsOneWidget);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(find.byKey(const Key('television-code')), findsNothing);
      }
    });
  }

  checkDialog('idle code entry closes without contacting the service', (
    t,
  ) async {
    await mount(t);
    final field = find.byKey(const Key('television-code'));
    await t.ensureVisible(field);
    await t.enterText(field, _code);
    await t.pump(const Duration(minutes: 2));
    await t.pumpAndSettle();
    expect(field, findsNothing);
    expect(store.reads, 0);
    expect(calls, isEmpty);
  });

  for (final stage in ['read', 'send']) {
    checkDialog('background during $stage cannot resume this transfer', (
      t,
    ) async {
      final result = Completer<String>();
      await mount(t);
      await submitCode(t);
      if (stage == 'read') {
        store.pending = result;
      } else {
        send = () => result.future;
      }
      await confirm(t);
      expect(store.reads, 1);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      result.complete(stage == 'read' ? _primary : 'accepted');
      await t.pumpAndSettle();
      expect(methods(), ['open', if (stage == 'send') 'send', 'cancel']);
      expect(find.byKey(const Key('television-send')), findsNothing);
      expect(find.byKey(const Key('share')), findsOneWidget);
    });
  }

  checkDialog('unknown delivery warns and cannot retry automatically', (
    t,
  ) async {
    send = () async => 'unknown';
    final l = await mount(t);
    await submitCode(t);
    await confirm(t);
    expect(find.text(l.televisionUnknown), findsOneWidget);
    expect(find.byKey(const Key('television-send')), findsNothing);
    expect(find.byKey(const Key('television-open')), findsNothing);
    await tap(t, 'television-close');
    expect(methods(), ['open', 'send', 'cancel']);
    expect(store.reads, 1);
  });
}
