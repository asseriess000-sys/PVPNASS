import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:pvpnass/data/settings/probe_settings.dart';

/// Только адрес узла. В процесс передаём числовой IP без shell и аргументов
/// из подписки. Код возврата ping.exe сам по себе не доказывает ответ Echo.
class EndpointProbe {
  bool _cancelled = false;
  final _stop = Completer<void>();
  Process? _process;
  ConnectionTask<Socket>? _task;
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _stop.complete();
    _process?.kill();
    _task?.cancel();
  }

  static int? parseReply(String text, {required bool windows}) {
    final pattern = windows
        ? RegExp(
            r'[=<](\d+)\s*[^0-9=\s]+(?:\s+TTL=\d+)?\s*$',
            caseSensitive: false,
          )
        : RegExp(r'time[=<]\s*(\d+(?:[.,]\d+)?)\s*ms', caseSensitive: false);
    for (final line in const LineSplitter().convert(text)) {
      if (windows && (!line.contains(':') || line.contains(','))) continue;
      final match = pattern.firstMatch(line);
      if (match != null) {
        return max(1, double.parse(match[1]!.replaceAll(',', '.')).round());
      }
    }
    return null;
  }

  // Только первый замер выбирает IP. Сохраняем приоритет ОС, но оставляем
  // время для другой семьи адресов, если первая недоступна (например, IPv6).
  // Никогда не смешиваем образцы двух разных адресов в одной медиане.
  Future<int?> collect(
    List<InternetAddress> addresses,
    ProbeOptions options,
    Stopwatch clock,
    Future<int?> Function(InternetAddress, Duration) sample,
  ) async {
    if (addresses.isEmpty || _cancelled) return null;
    final candidates = addresses.toSet().toList();
    final other = candidates.indexWhere((v) => v.type != candidates.first.type);
    if (other > 1) candidates.insert(1, candidates.removeAt(other));
    final limit = min(4, candidates.length);
    final budget = Duration(seconds: options.timeout);
    for (var index = 0; index < limit; index++) {
      final values = <int>[];
      while (values.length < options.samples) {
        final remaining = budget - clock.elapsed;
        if (_cancelled || remaining <= Duration.zero) return null;
        final slice = values.isEmpty && index + 1 < limit
            ? remaining ~/ min(3, limit - index)
            : remaining;
        int? value;
        try {
          value = await Future.any<int?>([
            sample(candidates[index], slice),
            _stop.future.then<int?>((_) => null),
          ]);
        } on IOException {
          value = null;
        } on TimeoutException {
          value = null;
        }
        if (_cancelled || clock.elapsed > budget) return null;
        if (value == null || value < 1) {
          if (values.isNotEmpty) return null;
          break;
        }
        values.add(value);
      }
      if (values.isNotEmpty) {
        values.sort();
        return values[values.length ~/ 2];
      }
    }
    return null;
  }

  Future<int?> run(String host, int port, ProbeOptions options) async {
    final budget = Duration(seconds: options.timeout);
    final timer = Timer(budget, cancel);
    final clock = Stopwatch()..start();
    try {
      final ip = InternetAddress.tryParse(host);
      final addresses = ip != null
          ? [ip]
          : await Future.any([
              InternetAddress.lookup(host),
              _stop.future.then((_) => <InternetAddress>[]),
            ]);
      return await collect(
        addresses,
        options,
        clock,
        (address, slice) => options.method == 'TCP'
            ? _tcp(address, port, slice)
            : _icmp(address, slice),
      );
    } finally {
      timer.cancel();
      cancel();
    }
  }

  Future<int?> _tcp(InternetAddress address, int port, Duration slice) async {
    final watch = Stopwatch()..start();
    final task = _task = await Socket.startConnect(address, port);
    try {
      if (_cancelled) {
        task.cancel();
        return null;
      }
      final socket = await task.socket.timeout(
        slice,
        onTimeout: () {
          task.cancel();
          throw TimeoutException('TCP');
        },
      );
      watch.stop();
      socket.destroy();
      return max(1, (watch.elapsedMicroseconds / 1000).round());
    } finally {
      _task = null;
    }
  }

  Future<int?> _icmp(InternetAddress address, Duration slice) async {
    final win = Platform.isWindows;
    final v6 = address.type == InternetAddressType.IPv6;
    final executable = win
        ? '${Platform.environment['SystemRoot']}\\System32\\PING.EXE'
        : Platform.isLinux
        ? '/usr/bin/ping'
        : (v6 ? '/system/bin/ping6' : '/system/bin/ping');
    final process = _process = await Process.start(executable, [
      if (win) ...[
        '-n',
        '1',
        '-w',
        max(1, slice.inMilliseconds).toString(),
      ] else ...[
        if (Platform.isLinux && v6) '-6',
        if (Platform.isLinux && !v6) '-4',
        '-n',
        '-c',
        '1',
        '-W',
        max(1, slice.inSeconds).toString(),
      ],
      address.address,
    ], environment: Platform.isLinux ? const {'LC_ALL': 'C'} : null);
    if (_cancelled) process.kill();
    final deadline = Timer(slice, process.kill);
    try {
      unawaited(process.stderr.drain<void>());
      final text = await process.stdout.transform(latin1.decoder).join();
      final code = await process.exitCode;
      return code == 0 ? parseReply(text, windows: win) : null;
    } finally {
      deadline.cancel();
      _process = null;
    }
  }
}
