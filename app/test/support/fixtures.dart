import 'dart:io';

import 'package:path/path.dart' as p;

/// Доступ к обезличенным образцам из папки `fixtures/` в корне репозитория.
/// Тесты запускаются из папки `app/`, поэтому путь — на уровень выше.
abstract final class Fixtures {
  static final String root = p.normalize(
    p.join(Directory.current.path, '..', 'fixtures'),
  );

  static String read(String relative) =>
      File(p.join(root, relative)).readAsStringSync();

  /// Строки файла без пустых.
  static List<String> lines(String relative) =>
      read(relative)
          .split(RegExp(r'\r?\n'))
          .where((l) => l.trim().isNotEmpty)
          .toList();

  /// Заголовки из файла вида `HTTP/2 200` + `имя: значение` по строкам.
  static Map<String, String> headers(String relative) {
    final result = <String, String>{};
    for (final line in lines(relative)) {
      final colon = line.indexOf(':');
      if (line.startsWith('HTTP/') || colon <= 0) continue;
      result[line.substring(0, colon).trim().toLowerCase()] = line
          .substring(colon + 1)
          .trim();
    }
    return result;
  }
}
