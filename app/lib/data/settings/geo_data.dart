import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:pvpnass/domain/config/routing_geo_catalog.g.dart';

/// Названия файлов определены кодом. В проверку нельзя передать адрес,
/// имя из импортированного профиля или путь из поля поиска.
enum GeoDatabase {
  ip('geoip.dat', geoipBytes, geoipSha256, 'geoip:'),
  site('geosite.dat', geositeBytes, geositeSha256, 'geosite:');

  GeoDatabase(this.file, this.bytes, this.sha, this.prefix);
  final String file;
  final int bytes;
  final String sha;
  final String prefix;
}

enum GeoHealth { reading, valid, mismatch, failed, pending }

typedef GeoItem = ({GeoDatabase database, bool runtime});

final class GeoReading {
  const GeoReading(this.item, this.health, {this.bytes = 0, this.sha});

  final GeoItem item;
  final GeoHealth health;
  final int bytes;
  final String? sha;

  double get fraction => health == GeoHealth.reading
      ? (bytes / item.database.bytes).clamp(0, 1)
      : 1;
}

abstract final class GeoData {
  static const _events = EventChannel('pvpnass/geodata');

  static List<GeoItem> items({required bool android}) => [
    for (final runtime in [false, if (android) true])
      for (final db in GeoDatabase.values) (database: db, runtime: runtime),
  ];

  /// Проверяем каждую копию отдельно. Отсутствие рабочей копии до первого
  /// запуска на Android не считается ни повреждением, ни успешной проверкой.
  static Stream<GeoReading> check() {
    if (Platform.isAndroid) return android(_events.receiveBroadcastStream());
    if (Platform.isWindows) {
      return desktop(
        Directory(p.join(p.dirname(Platform.resolvedExecutable), 'core')),
      );
    }
    return Stream.fromIterable(
      items(android: false).map((e) => GeoReading(e, GeoHealth.failed)),
    );
  }

  @visibleForTesting
  static Stream<GeoReading> android(Stream<Object?> events) =>
      _decode(events, android: true);

  @visibleForTesting
  static Stream<GeoReading> desktop(Directory directory) =>
      _decode(_desktop(directory), android: false);

  /// Библиотека сохранена в коде и сверена с обоими файлами при сборке.
  /// Поиск показывает точные совпадения раньше совпадений по фрагменту.
  static List<String> find(String query, {GeoDatabase? database}) {
    final value = query.trim().toLowerCase();
    final prefix = database?.prefix;
    final result = <String>[];
    final other = <String>[];
    for (final tag in bundledRouteTags) {
      if (prefix != null && !tag.startsWith(prefix)) continue;
      if (value.isEmpty || tag == value || tag.endsWith(':$value')) {
        result.add(tag);
      } else if (tag.contains(value)) {
        other.add(tag);
      }
    }
    return result..addAll(other);
  }

  static final _hash = RegExp(r'^[0-9a-f]{64}$');
  static Stream<GeoReading> _decode(
    Stream<Object?> events, {
    required bool android,
  }) async* {
    final expected = items(android: android);
    var index = 0;
    var read = 0;
    try {
      await for (final event in events.timeout(const Duration(seconds: 30))) {
        final item = expected[index];
        final db = item.database;
        if (event is! Map ||
            event['file'] != db.file ||
            event['runtime'] != item.runtime ||
            event['bytes'] is! int) {
          throw const FormatException();
        }
        final bytes = event['bytes']! as int;
        final sha = event['sha'];
        if (bytes < 0 || bytes > 64 * 1024 * 1024) {
          throw const FormatException();
        }
        final GeoReading value;
        switch (event['state']) {
          case 'pending' when item.runtime && bytes == 0 && read == 0:
            value = GeoReading(item, GeoHealth.pending);
          case 'failed':
            value = GeoReading(item, GeoHealth.failed);
          case 'size' when bytes != db.bytes:
            value = GeoReading(item, GeoHealth.mismatch, bytes: bytes);
          case 'reading' when bytes >= read:
            read = bytes;
            yield GeoReading(item, GeoHealth.reading, bytes: bytes);
            continue;
          case 'complete'
              when bytes >= read && sha is String && _hash.hasMatch(sha):
            value = GeoReading(
              item,
              bytes == db.bytes && sha == db.sha
                  ? GeoHealth.valid
                  : GeoHealth.mismatch,
              bytes: bytes,
              sha: sha,
            );
          default:
            throw const FormatException();
        }
        index++;
        read = 0;
        yield value;
        if (index == expected.length) return;
      }
    } on Object {
      // Ошибки файловой системы могут содержать имя пользователя или путь.
    }
    for (final item in expected.skip(index)) {
      yield GeoReading(item, GeoHealth.failed);
    }
  }

  /// Многомегабайтный SHA-256 не занимает главный поток. Отмена или закрытие
  /// страницы снимает подписку и завершает отдельный проверяющий изолят.
  static Stream<Object?> _desktop(Directory directory) async* {
    final messages = ReceivePort();
    Isolate? worker;
    try {
      worker = await Isolate.spawn(
        _readFiles,
        (messages.sendPort, directory.path),
        onExit: messages.sendPort,
        onError: messages.sendPort,
      );
      await for (final value in messages) {
        if (value == null) break;
        yield value;
      }
    } finally {
      messages.close();
      worker?.kill(priority: Isolate.immediate);
    }
  }

  static Future<void> _readFiles((SendPort, String) args) async {
    final (port, root) = args;
    for (final db in GeoDatabase.values) {
      void send(String state, {int bytes = 0, String? sha}) {
        port.send({
          'file': db.file,
          'runtime': false,
          'state': state,
          'bytes': bytes,
          'sha': sha,
        });
      }

      try {
        send('reading');
        final file = File(p.join(root, db.file));
        if (FileSystemEntity.typeSync(root, followLinks: false) !=
                FileSystemEntityType.directory ||
            FileSystemEntity.typeSync(file.path, followLinks: false) !=
                FileSystemEntityType.file) {
          send('failed');
          continue;
        }
        final before = file.statSync();
        final size = before.size;
        if (size != db.bytes) {
          if (size > 64 * 1024 * 1024) {
            send('failed');
          } else {
            send('size', bytes: size);
          }
          continue;
        }
        var bytes = 0;
        var sent = 0;
        final chunks = file.openRead(0, db.bytes).map((chunk) {
          bytes += chunk.length;
          if (bytes - sent >= 256 * 1024) {
            send('reading', bytes: bytes);
            sent = bytes;
          }
          return chunk;
        });
        final digest = await sha256.bind(chunks).single;
        final after = file.statSync();
        if (after.size != size || after.modified != before.modified) {
          send('failed');
        } else {
          send('complete', bytes: bytes, sha: digest.toString());
        }
      } on Object {
        send('failed');
      }
    }
  }
}
