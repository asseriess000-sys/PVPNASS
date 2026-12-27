import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:path/path.dart' as p;
import 'package:pvpnass/core/logging/app_logger.dart';
import 'package:pvpnass/core/logging/log_report.dart';
import 'package:pvpnass/core/logging/log_settings.dart';
import 'package:pvpnass/core/logging/rotating_file_output.dart';
import 'package:pvpnass/core/logging/tunnel_event.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

void main() {
  test('level before the first event, including damaged preferences', () async {
    final map = <String, String>{};
    Future<LogSettings> load() => LogSettings.load((k) async => map[k]);
    expect((await load()).level, Level.debug);
    expect((await load()).retention, LogRetention.bounded);
    for (final option in LogSettings.levels) {
      map[LogSettings.levelKey] = option.name;
      expect((await load()).level, option);
    }
    for (final option in LogRetention.values) {
      map[LogSettings.retentionKey] = option.name;
      expect((await load()).retention, option);
    }
    map[LogSettings.levelKey] = 'invalid';
    expect((await load()).level, Level.off);
    final unreadable = await LogSettings.load(
      (_) async => throw StateError('db'),
    );
    expect(unreadable.level, Level.off);
  });

  test('recording level applies to all outputs without restart', () async {
    final sink = MemoryOutput();
    final logger = AppLogger(outputs: [sink], level: Level.off);
    addTearDown(logger.close);
    await logger.ready;
    for (final (minimum, count) in [
      (Level.off, 0),
      (Level.error, 1),
      (Level.warning, 2),
      (Level.info, 3),
      (Level.debug, 4),
      (Level.off, 0),
    ]) {
      final before = sink.buffer.length;
      logger
        ..minimumLevel = minimum
        ..debug('debug')
        ..info('info')
        ..warning('warning')
        ..error('error');
      expect(sink.buffer.length, before + count);
    }
  });

  test('report masks mail, profile, hostnames, file paths and IPs', () {
    const time = '2026-02-13T04:05:06.789Z';
    const row =
        '$time ERROR name@demo.invalid sub.demo.invalid:443 '
        'https://demo.invalid/private 192.0.2.9 [2001:db8::1] '
        'C:/Users/private/file /Users/private/file /home/private/file '
        'file:///cache/private token=private\n  Authorization: Bearer private';
    final text = prepareLogReport([row]).single;
    expect(text, startsWith('$time ERROR'));
    for (final marker in ['name', 'demo', 'private', '192.0.2', '2001:db8']) {
      expect(text, isNot(contains(marker)));
    }
    expect(prepareLogReport(['почта@пример.рф пример.рф']).single, '*** ***');
  });

  test('tunnel history accepts complete, typed connection events only', () {
    const time = '2026-03-10T09:00:00.000Z';
    const legacy = '$time INFO  [Windows VPN] error connectionLost';
    final old = TunnelEvent.parse(legacy)!;
    expect(old.android, isFalse);
    expect(old.time, DateTime.parse(time));
    expect(old.error, VpnError.connectionLost);
    expect(old.step.level, Level.error);
    for (final row in [
      '$legacy extra',
      '$legacy\n  other details',
      ' $legacy',
      '$time INFO  [Android VPN] error invalidReason',
      '$time INFO  [Android VPN] connected connectionLost',
      '$time INFO  [Android VPN] unknown',
      '$time INFO  [Other VPN] connected',
      '$time ERROR [app] [Android VPN] connected',
      '$time INFO  [Android VPN] connected 192.0.2.9',
      'no-time INFO  [Android VPN] connected',
    ]) {
      expect(TunnelEvent.parse(row), isNull, reason: row);
    }
  });

  group('rolling log archive', () {
    late Directory dir;
    late DateTime now;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('pvpnass_history_');
      now = DateTime.utc(2026, 3, 10, 12);
    });
    tearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    String row(DateTime date, String text) =>
        '${date.toIso8601String()} INFO  $text';
    File file(String name) => File(p.join(dir.path, name));
    OutputEvent event(String text) =>
        OutputEvent(LogEvent(Level.info, text), [text]);

    test(
      'only state changes reach the tunnel archive and obey log level',
      () async {
        final out = RotatingFileOutput(directory: dir);
        final logger = AppLogger(outputs: [out]);
        addTearDown(logger.close);
        await logger.ready;
        final journal = TunnelRecorder(logger, android: true);
        const waiting = VpnSession(
          VpnPhase.connected,
          nodeId: 912345678,
          sentBytes: 76543219,
          receivedBytes: 6400,
          waitingForReply: true,
        );
        journal
          ..record(const VpnSession(VpnPhase.connecting, nodeId: 912345678))
          ..record(const VpnSession(VpnPhase.connected, nodeId: 912345678))
          ..record(waiting)
          ..record(const VpnSession(VpnPhase.connected))
          ..record(const VpnSession(VpnPhase.connecting, seconds: 17))
          ..record(const VpnSession(VpnPhase.connected))
          ..record(waiting)
          ..record(
            const VpnSession(
              VpnPhase.connected,
              sentBytes: 76543219,
              receivedBytes: 7400,
            ),
          );
        logger.minimumLevel = Level.error;
        journal
          ..record(const VpnSession(VpnPhase.disconnecting))
          ..record(
            const VpnSession(VpnPhase.error, error: VpnError.connectionLost),
          );
        logger.minimumLevel = Level.off;
        journal.record(
          const VpnSession(VpnPhase.error, error: VpnError.appMissing),
        );
        final history = await out.readTunnel();
        expect(history.every((item) => item.android), isTrue);
        expect(history.first.error, VpnError.connectionLost);
        expect(history.map((item) => item.step), [
          TunnelStep.error,
          TunnelStep.response,
          TunnelStep.waiting,
          TunnelStep.connected,
          TunnelStep.recovering,
          TunnelStep.waiting,
          TunnelStep.connected,
          TunnelStep.connecting,
        ]);
        final raw = out.currentFile.readAsStringSync();
        expect(raw, isNot(contains('912345678')));
        expect(raw, isNot(contains('76543219')));
        expect(raw, contains('WARN  [Android VPN] waiting'));
        expect(raw, contains('ERROR [Android VPN] error connectionLost'));
      },
    );

    test(
      'clearing only tunnel events preserves app records in all files',
      () async {
        final out = RotatingFileOutput(directory: dir, clock: () => now);
        addTearDown(out.destroy);
        final old = row(
          now.subtract(const Duration(hours: 2)),
          '[Windows VPN] connected',
        );
        final fresh = row(now, '[Android VPN] connecting');
        final app = row(now, '[app] regular\n  frame');
        final unrelated = row(now, '[Android VPN] connected\n  other data');
        file('pvpnass.2.log').writeAsStringSync('$old\n$app\n');
        file('pvpnass.1.log').writeAsStringSync('$fresh\n');
        out.currentFile.writeAsStringSync('$fresh\n$unrelated\n');
        expect(await out.readTunnel(), hasLength(3));
        await out.setRetention(LogRetention.hour);
        expect(await out.readTunnel(), hasLength(2));
        await out.clearTunnel();
        expect(await out.readTunnel(), isEmpty);
        expect(await out.readEntries(), [unrelated, app]);
        expect(file('pvpnass.1.log').existsSync(), isFalse);
        out.output(event(fresh));
        expect(await out.readTunnel(), hasLength(1));
        await out.clear();
        expect(await out.readEntries(), isEmpty);
        expect(await out.readTunnel(), isEmpty);
      },
    );

    for (final (retention, hours) in [
      (LogRetention.hour, 1),
      (LogRetention.sixHours, 6),
      (LogRetention.day, 24),
      (LogRetention.week, 168),
    ]) {
      test('prunes all files at exactly $hours h, including stack', () async {
        final cutoff = now.subtract(Duration(hours: hours));
        final expired = row(cutoff, 'expired\n  error: old stack');
        final kept = row(
          cutoff.add(const Duration(seconds: 1)),
          'kept\n  frame',
        );
        final fresh = row(now, 'fresh');
        file('pvpnass.2.log').writeAsStringSync('$expired\n');
        file('pvpnass.1.log').writeAsStringSync('$expired\n$kept\n');
        file('pvpnass.log').writeAsStringSync('$expired\n$fresh\n');
        file('other.log').writeAsStringSync('untouched');
        final out = RotatingFileOutput(
          directory: dir,
          retention: retention,
          clock: () => now,
        );
        addTearDown(out.destroy);
        await out.init();
        expect(await out.readEntries(), [fresh, kept]);
        expect(file('pvpnass.2.log').existsSync(), isFalse);
        expect(file('pvpnass.1.log').readAsStringSync(), '$kept\n');
        expect(out.currentFile.readAsStringSync(), '$fresh\n');
        now = now.add(const Duration(seconds: 1));
        expect(await out.readEntries(), [fresh]);
        await out.prune();
        expect(file('pvpnass.1.log').existsSync(), isFalse);
        expect(file('other.log').readAsStringSync(), 'untouched');
      });
    }

    test('extending retention cannot bring back expired entries', () async {
      final out = RotatingFileOutput(
        directory: dir,
        retention: LogRetention.hour,
        clock: () => now,
      );
      addTearDown(out.destroy);
      final first = row(now, 'first');
      out.currentFile.writeAsStringSync('  old frame\nunknown\n$first\n');
      await out.init();
      expect(out.currentFile.readAsStringSync(), '$first\n');
      now = now.add(const Duration(hours: 2));
      expect(await out.readEntries(), isEmpty);
      await out.setRetention(LogRetention.bounded);
      expect(await out.readEntries(), isEmpty);
      expect(out.files(), isEmpty);
    });

    test(
      'new writes survive compaction, clear works across rotations',
      () async {
        final out = RotatingFileOutput(
          directory: dir,
          maxBytes: 65,
          clock: () => now,
        );
        addTearDown(out.destroy);
        await out.init();
        final old = row(now.subtract(const Duration(days: 30)), 'old');
        final fresh = row(now, 'fresh');
        final latest = row(now, 'latest');
        out
          ..output(event(old))
          ..output(event(fresh));
        expect(await out.readEntries(), [fresh, old]);
        final pruning = out.setRetention(LogRetention.hour);
        await Future<void>.delayed(Duration.zero);
        out.output(event(latest));
        await pruning;
        expect(await out.readEntries(), [latest, fresh]);
        expect(out.files(), hasLength(2));
        file('other.log').writeAsStringSync('untouched');
        await out.clear();
        expect(await out.readEntries(), isEmpty);
        expect(out.files(), isEmpty);
        expect(file('other.log').readAsStringSync(), 'untouched');
        expect(out.retention, LogRetention.hour);
        out.output(event(fresh));
        expect(await out.readEntries(), [fresh]);
      },
    );

    test('oversized UTF-8 events respect the byte cap without splitting a character', () async {
      for (final cap in [59, 60, 61, 62]) {
        final out = RotatingFileOutput(
          directory: dir,
          baseName: 'log-$cap',
          maxBytes: cap,
          maxFiles: 1,
        );
        await out.init();
        try {
          out
            ..output(event(row(now, 'old')))
            ..output(event(row(now, 'Я🚀' * 40)));
          expect(out.files(), hasLength(1));
          final bytes = out.currentFile.readAsBytesSync();
          expect(bytes, hasLength(lessThanOrEqualTo(cap)));
          final text = utf8.decode(bytes);
          expect(text, endsWith('\n'));
          expect(text, contains('Я🚀'));
          expect(text, isNot(contains('old')));
        } finally {
          await out.destroy();
        }
      }
    });

    test(
      'disabled recording creates no file and entries cannot forge timestamps',
      () async {
        final out = RotatingFileOutput(directory: dir);
        final logger = AppLogger(outputs: [out], level: Level.off);
        addTearDown(logger.close);
        await logger.ready;
        logger.error('disabled');
        expect(out.files(), isEmpty);
        logger
          ..minimumLevel = Level.info
          ..error(
            'start\r\n2099-01-01T10:00:00.000 INFO  injected',
            error: 'password=private\r2099-01-01T10:00:00.000 INFO  fake',
            stackTrace: StackTrace.fromString('#0 /home/private/file'),
          );
        final raw = out.currentFile.readAsStringSync();
        expect(raw, isNot(contains('private')));
        expect(raw, isNot(contains('disabled')));
        final record = (await out.readEntries()).single;
        expect(record, contains('ERROR start\n  2099'));
        expect(record, contains('password=***\n  2099'));
        expect(record, contains('/home/<user>/file'));
      },
    );
  });
}
