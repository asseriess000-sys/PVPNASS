import 'package:dio/dio.dart' show CancelToken;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/subscription_refresh.dart';
import 'package:pvpnass/app/subscription_worker.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/subscription/subscription_schedule.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/features/subscriptions/subscription_schedule_screen.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class _Repository implements SubscriptionRepository {
  final requests = <int>[];
  bool hold = false;
  @override
  Future<bool> refreshManaged(
    SubscriptionRow source, {
    required bool scheduled,
    required CancelToken cancel,
    required bool Function() idle,
    Future<bool> Function()? allowed,
    Future<bool> Function(Set<int> stale)? invalidate,
  }) async {
    expect(scheduled, isFalse);
    expect(idle(), isTrue);
    requests.add(source.id);
    if (hold) {
      await cancel.whenCancel;
      throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
    }
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final start = DateTime(2026, 12, 21, 15);
  late AppDatabase db;
  late _Repository repo;
  late int first;
  late int second;
  late int third;
  final jobs = <Map<Object?, Object?>>[];
  var works = true;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    repo = _Repository();
    first = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(
        name: 'Provider one · A long name for a small phone',
        urlSecretKey: 'one',
        lastUpdatedAt: Value(start.subtract(const Duration(hours: 8))),
      ),
    );
    second = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(
        name: 'Provider two',
        urlSecretKey: 'two',
        lastUpdatedAt: Value(start.subtract(const Duration(hours: 9))),
        lastAttemptAt: Value(start.subtract(const Duration(minutes: 5))),
        lastError: const Value('timeout'),
      ),
    );
    third = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(
        name: 'Manual source',
        urlSecretKey: 'manual',
      ),
    );
    await db.settingsDao.put('subs.interval', '6');
    await db.settingsDao.put(
      ProviderOptions.key(third),
      '{"subs.interval":"off"}',
    );
    await db.settingsDao.put('ui.motion', 'off');
    await db.settingsDao.put('ui.season', 'off');
    await db.settingsDao.put('ui.glass', 'high');
    works = true;
    jobs.clear();
    final bridge =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(SubscriptionJobs.channel, (call) async {
            expect(call.method, 'schedule');
            jobs.add(call.arguments as Map<Object?, Object?>);
            return works;
          });
    addTearDown(
      () => bridge.setMockMethodCallHandler(SubscriptionJobs.channel, null),
    );
  });

  Future<AppLocalizations> mount(
    WidgetTester t, {
    bool matte = false,
    bool mobile = true,
    bool wide = false,
  }) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = wide ? const Size(720, 1240) : const Size(320, 568);
    addTearDown(t.view.reset);
    final locale = Locale(matte ? 'en' : 'ru');
    final l = await AppLocalizations.delegate.load(locale);
    final style = {...auraStyle, 'card': matte ? 'matte' : 'liquid'};
    final theme = matte ? AppTheme.light(style) : AppTheme.dark(style);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          subscriptionRepositoryProvider.overrideWithValue(repo),
          subscriptionClockProvider.overrideWithValue(() => start),
          studioProvider.overrideWithValue(style),
        ],
        child: MaterialApp(
          locale: locale,
          theme: theme.copyWith(
            platform: mobile ? TargetPlatform.android : TargetPlatform.windows,
          ),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, body) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(wide ? 1 : 1.6)),
            child: body!,
          ),
          home: const Scaffold(body: SubscriptionScheduleTile()),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('subscription-schedule')));
    await t.pumpAndSettle();
    return l;
  }

  Finder key(String value) => find.byKey(Key(value));
  Future<void> tap(WidgetTester t, String value) async {
    final widget = key(value);
    await t.ensureVisible(widget);
    await t.pumpAndSettle();
    await t.tap(widget);
    await t.pumpAndSettle();
  }

  void testScreen(String title, Future<void> Function(WidgetTester) run) =>
      testWidgets(title, (t) async {
        try {
          await run(t);
          expect(t.takeException(), isNull);
        } finally {
          await t.pumpWidget(const SizedBox.shrink());
          await t.pump(Duration.zero);
        }
      });

  for (final matte in [false, true]) {
    testScreen(
      'phone consent, unmetered requirement, due selection and manual confirmation, matte=$matte',
      (t) async {
        final l = await mount(t, matte: matte);
        expect(find.byType(Frost), findsWidgets);
        expect(jobs, isEmpty);
        expect(repo.requests, isEmpty);
        await tap(t, 'schedule-background');
        expect(find.byType(SurfaceAlert), findsOneWidget);
        expect(jobs, isEmpty);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(
          await db.settingsDao.get(SubscriptionSchedule.background),
          isNull,
        );
        await tap(t, 'schedule-background');
        await tap(t, 'schedule-confirm');
        expect(jobs.single, {
          'due': start.millisecondsSinceEpoch,
          'unmetered': false,
        });
        await tap(t, 'schedule-unmetered');
        expect(jobs.last['unmetered'], isTrue);
        await tap(t, 'schedule-due');
        expect(find.text(l.scheduleRefresh(1)), findsOneWidget);
        await tap(t, 'schedule-update');
        expect(repo.requests, isEmpty);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(repo.requests, isEmpty);
        await tap(t, 'schedule-update');
        await tap(t, 'schedule-confirm');
        expect(repo.requests, [first]);
        expect(find.text(l.scheduleResults(1, 0, 0)), findsOneWidget);
        await tap(t, 'schedule-errors');
        await tap(t, 'schedule-update');
        await tap(t, 'schedule-confirm');
        expect(repo.requests, [first, second]);
        await tap(t, 'schedule-background');
        expect(jobs.last['due'], 0);
      },
    );
  }

  testScreen('system rejection, visible reason, no automatic request', (
    t,
  ) async {
    works = false;
    final l = await mount(t, wide: true);
    await tap(t, 'schedule-background');
    await tap(t, 'schedule-confirm');
    expect(find.text(l.scheduleUnavailable), findsOneWidget);
    expect(await db.settingsDao.get(SubscriptionSchedule.background), 'off');
    expect(key('schedule-unmetered'), findsNothing);
    expect(repo.requests, isEmpty);
  });

  testScreen(
    'desktop skips Android controls, reports retries and permits cancellation',
    (t) async {
      final l = await mount(t, wide: true, mobile: false);
      expect(key('schedule-background'), findsNothing);
      expect(find.text(l.failSubTimeoutTitle), findsOneWidget);
      expect(find.text(l.refreshOff), findsOneWidget);
      expect(find.text(l.scheduleRecheck), findsNothing);
      repo.hold = true;
      await tap(t, 'schedule-all');
      await tap(t, 'schedule-update');
      await tap(t, 'schedule-confirm');
      expect(repo.requests, [first]);
      await tap(t, 'schedule-stop');
      expect(repo.requests, [first]);
      expect(find.text(l.scheduleStopped), findsOneWidget);
      expect(find.text(l.scheduleResults(0, 0, 3)), findsOneWidget);
      await tap(t, 'schedule-clear');
      await tap(t, 'schedule-options-$second');
      expect(find.text(l.providerOptionsTitle), findsOneWidget);
      expect(jobs, isEmpty);
    },
  );

  testScreen('closing the screen cancels a held queue', (t) async {
    await mount(t, wide: true, mobile: false);
    repo.hold = true;
    await tap(t, 'schedule-all');
    await tap(t, 'schedule-update');
    await tap(t, 'schedule-confirm');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(repo.requests, [first]);
  });
}
