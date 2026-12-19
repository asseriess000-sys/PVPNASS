import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:pvpnass/data/settings/probe_settings.dart';

/// Только адрес узла. В процесс передаём числовой IP без shell и аргументов
/// из подписки. Код возврата ping.exe сам по себе не доказывает ответ Echo.
class EndpointProbe {
  bool _cancelled = false;
  Process? _process;
  ConnectionTask<Socket>? _task;
  void cancel() {
    _cancelled = true;
    _process?.kill();
    _task?.cancel();
  }

  static int? parseReply(String text, {required bool windows}) {
    final pattern = windows
        ? RegExp(
            r'[=<](\d+)\s*[^0-9=\s]+(?:\s+TTL=\d+)?\s*$',
            caseSensitive: false,
          )
        : RegExp(r'time[=<]\s*(\d+(?:\.\d+)?)\s*ms', caseSensitive: false);
    for (final line in const LineSplitter().convert(text)) {
      if (windows && (!line.contains(':') || line.contains(','))) continue;
      final match = pattern.firstMatch(line);
      if (match != null) return max(1, double.parse(match[1]!).round());
    }
    return null;
  }

  Future<int?> run(String host, int port, ProbeOptions options) async {
    final budget = Duration(seconds: options.timeout);
    final timer = Timer(budget, cancel);
    final clock = Stopwatch()..start();
    try {
      final addresses = await InternetAddress.lookup(host).timeout(budget);
      final address = addresses.first;
      final values = <int>[];
      for (var i = 0; i < options.samples; i++) {
        if (_cancelled || clock.elapsed >= budget) return null;
        final remaining = budget - clock.elapsed;
        if (options.method == 'TCP') {
          final watch = Stopwatch()..start();
          final task = _task = await Socket.startConnect(address, port);
          if (_cancelled) {
            task.cancel();
            return null;
          }
          final socket = await task.socket;
          watch.stop();
          socket.destroy();
          _task = null;
          values.add(max(1, (watch.elapsedMicroseconds / 1000).round()));
        } else {
          final win = Platform.isWindows;
          final v6 = address.type == InternetAddressType.IPv6;
          final executable = win
              ? '${Platform.environment['SystemRoot']}\\System32\\PING.EXE'
              : (v6 ? '/system/bin/ping6' : '/system/bin/ping');
          final process = _process = await Process.start(executable, [
            if (win) ...[
              '-n',
              '1',
              '-w',
              remaining.inMilliseconds.toString(),
            ] else ...[
              '-n',
              '-c',
              '1',
              '-W',
              max(1, remaining.inSeconds).toString(),
            ],
            address.address,
          ]);
          if (_cancelled) process.kill();
          unawaited(process.stderr.drain<void>());
          final text = await process.stdout.transform(latin1.decoder).join();
          final code = await process.exitCode;
          _process = null;
          final value = parseReply(text, windows: win);
          if (value == null || code != 0) return null;
          values.add(value);
        }
      }
      values.sort();
      return _cancelled || clock.elapsed > budget
          ? null
          : values[values.length ~/ 2];
    } finally {
      timer.cancel();
      cancel();
    }
  }
}
