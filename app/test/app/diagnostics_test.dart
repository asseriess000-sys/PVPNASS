import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app_updates.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/core/logging/app_logger.dart';
import 'package:pvpnass/core/logging/log_settings.dart';
import 'package:pvpnass/core/logging/rotating_file_output.dart';
import 'package:pvpnass/core/logging/tunnel_event.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/about_panel.dart';
import 'package:pvpnass/features/settings/log_view.dart';
import 'package:pvpnass/features/settings/session_statistics.dart';
import 'package:pvpnass/features/settings/session_timeline.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

const idle = VpnSession(VpnPhase.disconnected);
VpnSession sample(int seconds, {int node = 8, int down = 52}) => VpnSession(
  VpnPhase.connected,
  seconds: seconds,
  nodeId: node,
  downloadKiB: down,
  uploadKiB: 11,
  receivedBytes: 1572864,
  sentBytes: 1024,
);

class _Engine implements VpnEngine {
  @override
  VpnSession current = idle;
  final updates = StreamController<VpnSession>.broadcast();
  @override
  Stream<VpnSession> get changes => updates.stream;
  void emit(VpnSession session) => updates.add(current = session);
  @override
  void connect(int nodeId) => fail('Unexpected connection attempt');
  @override
  void disconnect() => fail('Unexpected disconnection');
}

class _History extends RotatingFileOutput {
  _History() : super(directory: Directory('unused'));
  final rows = [
    '2026-03-10T09:00:00.000 ERROR Example',
    '2026-03-10T08:30:00.000 INFO  Ready',
  ];
  final updates = StreamController<void>.broadcast();
  @override
  Stream<void> get changes => updates.stream;
  @override
  Future<List<String>> readEntries() async => [...rows];
  @override
  Future<List<TunnelEvent>> readTunnel() async =>
      rows.map(TunnelEvent.parse).whereType<TunnelEvent>().toList();
  @override
  Future<void> clearTunnel() async {
    rows.removeWhere((line) => TunnelEvent.parse(line) != null);
  }

  @override
  Future<void> clear() async => rows.clear();
  @override
  List<File> files() => [];
  @override
  void output(OutputEvent event) => fail('Unexpected log event');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final inter = FontLoader('Inter');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      inter.addFont(rootBundle.load('assets/fonts/inter/Inter-$weight.ttf'));
    }
    await inter.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  test('timeline keeps a moving window, handles repeats and forgets a closed session', () {
    var clock = DateTime.utc(2026, 3, 10, 11, 12, 13);
    final history = SessionTimeline(clock: () => clock)..record(sample(7));
    final start = clock.subtract(const Duration(seconds: 7));
    expect(history.startedAt, start);
    history.record(sample(7, down: 231));
    expect(history.window(60).single.down, 231);
    history.record(const VpnSession(VpnPhase.connected, seconds: 8, nodeId: 8));
    expect(history.window(60).single.second, 7);
    history.record(sample(9));
    expect(history.window(60).last.gap, isTrue);
    clock = clock.add(const Duration(hours: 2));
    for (var i = 9; i <= 5000; i++) {
      history.record(sample(i));
    }
    expect(history.startedAt, start);
    expect(history.window(60).first.second, 4940);
    expect(history.window(3600), hasLength(901));
    history.record(sample(5001, node: 10));
    expect(history.window(60).single.second, 5001);
    history.record(sample(3, node: 10));
    expect(history.window(60).single.second, 3);
    history.record(idle);
    expect(history.window(60), isEmpty);
    expect(history.startedAt, isNull);
  });

  test(
    'network handover keeps the history and inserts a gap, restart clears it',
    () {
      final history = SessionTimeline()..record(sample(10));
      final start = history.startedAt;
      history
        ..record(const VpnSession(VpnPhase.connecting, nodeId: 8, seconds: 11))
        ..record(
          const VpnSession(
            VpnPhase.connected,
            nodeId: 8,
            seconds: 12,
            sentBytes: 1024,
            receivedBytes: 1572864,
            hasRateSample: false,
          ),
        )
        ..record(sample(13));
      expect(history.startedAt, start);
      final samples = history.window(60);
      expect(samples.map((e) => e.second), [10, 13]);
      expect(samples.last.gap, isTrue);
      history.record(const VpnSession(VpnPhase.connecting, nodeId: 8));
      expect(history.window(60), isEmpty);
      expect(history.startedAt, isNull);
    },
  );

  late AppDatabase db;
  late _Engine engine;
  late _History out;
  late AppLogger logger;
  setUp(() {
    engine = _Engine();
  });
  tearDown(() => engine.updates.close());

  Future<void> start(
    WidgetTester t,
    Widget page, {
    String lang = 'en',
    bool matte = false,
    double scale = 1,
    Size size = const Size(390, 844),
  }) async {
    // Logger creates the file operation queue in its constructor. Keep its
    // entire lifetime inside the widget tester's virtual clock.
    db = AppDatabase(NativeDatabase.memory());
    await db.settingsDao.put('ui.motion', 'off');
    out = _History();
    logger = AppLogger(outputs: [out]);
    await logger.ready;
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(t.view.reset);
    final style = {...auraStyle, if (matte) 'card': 'matte'};
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          appLoggerProvider.overrideWithValue(logger),
          studioProvider.overrideWithValue(style),
          vpnEngineProvider.overrideWithValue(engine),
          releasesProvider.overrideWithValue((_) => fail('Unexpected request')),
        ],
        child: MaterialApp(
          locale: Locale(lang),
          theme: matte ? AppTheme.light(style) : AppTheme.dark(style),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: page,
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> stop(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
    await out.updates.close();
    await logger.close();
    await db.close();
    await t.pump(Duration.zero);
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Finder by(String id) => find.byKey(Key(id));

  testWidgets('about page opens diagnostics screens without connecting', (
    t,
  ) async {
    await start(
      t,
      const Scaffold(body: SingleChildScrollView(child: AboutPanel())),
    );
    try {
      await tap(t, by('session-statistics'));
      expect(find.byType(SessionStatistics), findsOneWidget);
      expect(find.textContaining('Connect to see'), findsOneWidget);
      expect(by('stats-graph'), findsNothing);
      await tap(t, find.byType(BackButton));
      await tap(t, by('tunnel-log'));
      expect(find.text('Tunnel log'), findsOneWidget);
      expect(by('log-filter-DEBUG'), findsNothing);
      expect(t.widget<IconButton>(by('clear-logs')).onPressed, isNull);
      await tap(t, find.byType(BackButton));
      await tap(t, find.byIcon(Icons.description_outlined));
      expect(find.byType(LogView), findsOneWidget);
      expect(by('log-settings'), findsOneWidget);
    } finally {
      await stop(t);
    }
  });

  testWidgets('tunnel events use local labels and clear separately', (t) async {
    await start(t, const LogView(tunnelOnly: true), lang: 'ru');
    try {
      final l = AppLocalizations.of(t.element(find.byType(LogView)));
      out.rows.insertAll(0, [
        '2026-03-10T09:10:01.000 ERROR [Android VPN] error connectionLost',
        '2026-03-10T09:10:00.000 WARN  [Android VPN] waiting',
        '2026-03-10T09:09:59.000 INFO  [Android VPN] connected',
        '2026-03-10T09:09:58.000 INFO  [Android VPN] connected\n  private',
      ]);
      out.updates.add(null);
      await t.pump();
      await t.pump(const Duration(milliseconds: 650));
      await t.pumpAndSettle();
      expect(find.text(l.statsCount(3, 3)), findsOneWidget);
      expect(find.text(l.statusLost), findsOneWidget);
      expect(find.textContaining('private'), findsNothing);
      expect(find.textContaining('Ready'), findsNothing);
      await tap(t, by('log-filter-WARN'));
      await t.enterText(find.byType(TextField), 'ОТВЕТ');
      await t.pumpAndSettle();
      expect(find.text(l.statsCount(1, 3)), findsOneWidget);
      await tap(t, by('export-logs'));
      expect(find.textContaining(l.statsTunnelWaiting), findsOneWidget);
      expect(find.textContaining(l.statusLost), findsNothing);
      expect(find.textContaining('Android VPN'), findsNothing);
      await tap(t, find.byType(BackButton));
      await tap(t, by('clear-logs'));
      expect(find.text(l.statsTunnelClear), findsOneWidget);
      await tap(t, by('log-cancel-removal'));
      expect(out.rows, hasLength(6));
      await tap(t, by('clear-logs'));
      await tap(t, by('log-confirm-removal'));
      expect(out.rows, hasLength(3));
      expect(await out.readTunnel(), isEmpty);
      expect(out.rows.last, endsWith('Ready'));
      expect(t.widget<IconButton>(by('export-logs')).onPressed, isNull);
    } finally {
      await stop(t);
    }
  });

  testWidgets('chart follows existing stream, inspects a sample and resets', (
    t,
  ) async {
    engine.current = sample(3603);
    await start(t, const SessionStatistics());
    try {
      expect(find.text('01:00:03'), findsOneWidget);
      expect(find.text('1.5 MiB'), findsOneWidget);
      expect(find.text('1 KiB'), findsOneWidget);
      for (var i = 1; i <= 30; i++) {
        engine.emit(sample(3603 + i, down: 52 + i));
      }
      await t.pumpAndSettle();
      expect(find.text('01:00:33'), findsOneWidget);
      final chart = by('stats-graph');
      await t.ensureVisible(chart);
      await t.pumpAndSettle();
      Semantics accessibleChart() => t.widget<Semantics>(
        find.ancestor(of: chart, matching: find.byType(Semantics)).first,
      );
      accessibleChart().properties.onDecrease!();
      await t.pumpAndSettle();
      expect(t.widget<Text>(by('stats-point')).data, '01:00:32');
      accessibleChart().properties.onIncrease!();
      await t.pumpAndSettle();
      expect(t.widget<Text>(by('stats-point')).data, '01:00:33');
      await t.tapAt(t.getTopLeft(chart) + const Offset(2, 20));
      await t.pumpAndSettle();
      expect(t.widget<Text>(by('stats-point')).data, '01:00:03');
      expect(find.text('52 KiB/s'), findsOneWidget);
      await t.drag(chart, const Offset(140, 0));
      await t.pumpAndSettle();
      expect(t.widget<Text>(by('stats-point')).data, isNot('01:00:03'));
      await tap(t, find.text('Back to live values'));
      expect(by('stats-point'), findsNothing);
      for (final m in [5, 15, 1]) {
        await tap(t, by('stats-period-$m'));
        expect(t.widget<ChoiceChip>(by('stats-period-$m')).selected, isTrue);
      }
      engine.emit(
        const VpnSession(
          VpnPhase.connecting,
          nodeId: 8,
          seconds: 3634,
          sentBytes: 1024,
          receivedBytes: 1572864,
        ),
      );
      await t.pumpAndSettle();
      expect(chart, findsOneWidget);
      expect(find.text('No data'), findsNWidgets(2));
      expect(find.text('1.5 MiB'), findsOneWidget);
      engine.emit(sample(3636));
      await t.pumpAndSettle();
      expect(find.text('No data'), findsNothing);
      engine.emit(idle);
      await t.pumpAndSettle();
      expect(chart, findsNothing);
      expect(find.textContaining('Connect to see'), findsOneWidget);
      engine.emit(const VpnSession(VpnPhase.connected, nodeId: 8, seconds: 1));
      await t.pumpAndSettle();
      expect(chart, findsNothing);
      expect(find.text('No data'), findsWidgets);
    } finally {
      await stop(t);
    }
  });

  testWidgets(
    'log recording and shorter retention persist only after consent',
    (t) async {
      await start(t, const LogView(), lang: 'ru');
      try {
        Future<void> setOptions() async {
          await tap(t, by('log-settings'));
          expect(find.byType(SurfaceAlert), findsOneWidget);
          await tap(t, by('record-off'));
          await tap(t, by('keep-hour'));
          await tap(t, by('save-log-settings'));
        }

        await setOptions();
        await tap(t, by('log-cancel-removal'));
        expect(logger.minimumLevel, Level.debug);
        expect(out.retention, LogRetention.bounded);
        expect(await db.settingsDao.get(LogSettings.levelKey), isNull);
        await setOptions();
        await tap(t, by('log-confirm-removal'));
        expect(logger.minimumLevel, Level.off);
        expect(out.retention, LogRetention.hour);
        final restored = await LogSettings.load(db.settingsDao.get);
        expect(restored.level, Level.off);
        expect(restored.retention, LogRetention.hour);
        expect(find.textContaining('Запись выключена'), findsOneWidget);
        await tap(t, by('log-settings'));
        await tap(t, by('record-warning'));
        await tap(t, by('keep-day'));
        await tap(t, by('save-log-settings'));
        expect(find.byType(SurfaceAlert), findsNothing);
        expect(logger.minimumLevel, Level.warning);
        expect(out.retention, LogRetention.day);
      } finally {
        await stop(t);
      }
    },
  );

  testWidgets(
    'new entries appear, clearing all requires confirmation even with a filter',
    (t) async {
      await start(t, const LogView(), matte: true);
      try {
        out.rows.insert(0, '2026-03-10T11:00:00.000 WARN  New entry');
        out.updates.add(null);
        await t.pump();
        await t.pump(const Duration(milliseconds: 650));
        await t.pumpAndSettle();
        expect(find.textContaining('New entry'), findsOneWidget);
        await tap(t, by('log-filter-ERROR'));
        expect(find.textContaining('Example'), findsOneWidget);
        expect(find.textContaining('New entry'), findsNothing);
        await tap(t, by('clear-logs'));
        await tap(t, by('log-cancel-removal'));
        expect(out.rows, hasLength(3));
        await t.enterText(find.byType(TextField), 'absent');
        await t.pumpAndSettle();
        await tap(t, by('clear-logs'));
        await tap(t, by('log-confirm-removal'));
        expect(out.rows, isEmpty);
        expect(
          t.widget<TextField>(find.byType(TextField)).controller!.text,
          isEmpty,
        );
        expect(t.widget<ChoiceChip>(by('log-filter-')).selected, isTrue);
        expect(t.widget<IconButton>(by('clear-logs')).onPressed, isNull);
        expect(t.widget<IconButton>(by('copy-logs')).onPressed, isNull);
      } finally {
        await stop(t);
      }
    },
  );

  for (final (lang, matte) in [('en', true), ('ru', false)]) {
    testWidgets('small phone, 200% font, $lang, matte=$matte', (t) async {
      const size = Size(320, 480);
      engine.current = sample(45299);
      await start(
        t,
        const SessionStatistics(),
        lang: lang,
        matte: matte,
        scale: 2,
        size: size,
      );
      try {
        await tap(t, by('stats-period-15'));
        await t.ensureVisible(by('stats-graph'));
        await t.pumpAndSettle();
        await t.drag(find.byType(CustomScrollView), const Offset(0, -900));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      } finally {
        await stop(t);
      }
      await start(
        t,
        const LogView(tunnelOnly: true),
        lang: lang,
        matte: matte,
        scale: 2,
        size: size,
      );
      try {
        out.rows.add('2026-03-10T09:10:00.000 WARN  [Android VPN] waiting');
        out.updates.add(null);
        await t.pump();
        await t.pump(const Duration(milliseconds: 650));
        await t.pumpAndSettle();
        await tap(t, by('clear-logs'));
        await tap(t, by('log-cancel-removal'));
        expect(await out.readTunnel(), hasLength(1));
        expect(t.takeException(), isNull);
      } finally {
        await stop(t);
      }
      await start(
        t,
        const LogView(),
        lang: lang,
        matte: matte,
        scale: 2,
        size: size,
      );
      try {
        await tap(t, by('log-settings'));
        await tap(t, by('keep-week'));
        await tap(t, by('save-log-settings'));
        await tap(t, by('log-confirm-removal'));
        expect(out.retention, LogRetention.week);
        await tap(t, by('copy-logs'));
        expect(by('confirm-report'), findsOneWidget);
        expect(t.takeException(), isNull);
      } finally {
        await stop(t);
      }
    });
  }
}
