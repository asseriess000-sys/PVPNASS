import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:pvpnass/core/logging/secret_redactor.dart';
import 'package:pvpnass/core/logging/tunnel_event.dart';

/// Чтение и очистка выполняются вне потока интерфейса. В разбор передаются
/// только имена файлов нашего журнала, без базы и настроек пользователя.
abstract final class LogArchive {
  static Future<List<String>> read(List<String> paths, DateTime? cutoff) =>
      Isolate.run(() {
        final rows = <String>[];
        for (final path in paths.reversed) {
          for (final (time, text) in _entries(path)) {
            if (time != null && (cutoff == null || time.isAfter(cutoff))) {
              rows.add(SecretRedactor.redact(text));
            }
          }
        }
        return rows.reversed.toList();
      });

  static Future<List<TunnelEvent>> readTunnel(
    List<String> paths,
    DateTime? cutoff,
  ) => Isolate.run(() {
    final events = <TunnelEvent>[];
    for (final path in paths.reversed) {
      for (final (time, text) in _entries(path)) {
        if (time == null || (cutoff != null && !time.isAfter(cutoff))) continue;
        if (TunnelEvent.parse(text) case final event?) events.add(event);
      }
    }
    return events.reversed.toList();
  });

  static Future<DateTime?> prune(
    List<String> paths,
    DateTime? cutoff, {
    bool removeTunnel = false,
  }) => Isolate.run(() {
    DateTime? oldest;
    for (final path in paths) {
      final keep = StringBuffer();
      var changed = false;
      for (final (time, text) in _entries(path)) {
        if ((cutoff != null && (time == null || !time.isAfter(cutoff))) ||
            (removeTunnel && TunnelEvent.parse(text) != null)) {
          changed = true;
          continue;
        }
        if (time != null && (oldest == null || time.isBefore(oldest))) {
          oldest = time;
        }
        keep.writeln(text);
      }
      final file = File(path);
      if (keep.isEmpty) {
        if (file.existsSync()) file.deleteSync();
      } else if (changed) {
        file.writeAsStringSync(keep.toString(), flush: true);
      }
    }
    return oldest;
  });

  // Стек и описание ошибки хранятся и удаляются вместе с основной строкой.
  static Iterable<(DateTime?, String)> _entries(String path) sync* {
    final file = File(path);
    String raw;
    try {
      raw = utf8.decode(file.readAsBytesSync(), allowMalformed: true);
    } on PathNotFoundException {
      // Пока экран читал историю, текущий файл мог стать архивным.
      return;
    }
    DateTime? start;
    final record = StringBuffer();
    for (final line in const LineSplitter().convert(raw)) {
      if (line.startsWith('  ') && record.isNotEmpty) {
        record
          ..writeln()
          ..write(line);
        continue;
      }
      if (record.isNotEmpty) yield (start, record.toString());
      final end = line.indexOf(' ');
      start = end >= 19 && end <= 32
          ? DateTime.tryParse(line.substring(0, end))
          : null;
      record
        ..clear()
        ..write(line);
    }
    if (record.isNotEmpty) yield (start, record.toString());
  }
}
