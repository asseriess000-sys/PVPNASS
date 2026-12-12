import 'dart:convert';
import 'dart:io';

import 'package:logger/logger.dart';
import 'package:path/path.dart' as p;

/// Пишет журнал в файл и «вращает» его: когда файл вырос до [maxBytes],
/// он переименовывается в `<имя>.1.log`, прошлый `.1` — в `.2` и т.д.,
/// а самые старые удаляются. Так журнал не съест диск, но свежая история есть.
///
/// Пишем синхронно и сразу на диск: если приложение упадёт, последние строки
/// (как раз самые важные) уже будут в файле.
class RotatingFileOutput extends LogOutput {
  RotatingFileOutput({
    required this.directory,
    this.baseName = 'pvpnass',
    this.maxBytes = 1024 * 1024,
    this.maxFiles = 3,
  }) : assert(maxFiles >= 1, 'нужен хотя бы один файл');

  final Directory directory;
  final String baseName;
  final int maxBytes;

  /// Сколько файлов хранить всего, включая текущий.
  final int maxFiles;

  RandomAccessFile? _file;
  int _size = 0;

  File get currentFile => File(p.join(directory.path, '$baseName.log'));

  File _archive(int index) =>
      File(p.join(directory.path, '$baseName.$index.log'));

  @override
  Future<void> init() async {
    _open();
  }

  void _open() {
    directory.createSync(recursive: true);
    final file = currentFile;
    _file = file.openSync(mode: FileMode.append);
    _size = _file!.lengthSync();
  }

  @override
  void output(OutputEvent event) {
    if (_file == null) _open();
    // Считаем именно байты UTF-8: русская буква занимает 2 байта, а не 1 символ.
    final bytes = utf8.encode('${event.lines.join('\n')}\n');
    if (_size > 0 && _size + bytes.length > maxBytes) _rotate();
    _file!.writeFromSync(bytes);
    _size += bytes.length;
  }

  void _rotate() {
    _file?.closeSync();
    _file = null;
    // Сдвигаем архивы с конца, чтобы ничего не перезаписать: .2 → .3, .1 → .2 ...
    for (var i = maxFiles - 1; i >= 1; i--) {
      final from = i == 1 ? currentFile : _archive(i - 1);
      final to = _archive(i);
      if (i == maxFiles - 1 && to.existsSync()) to.deleteSync();
      if (from.existsSync()) from.renameSync(to.path);
    }
    if (maxFiles == 1 && currentFile.existsSync()) currentFile.deleteSync();
    _open();
  }

  @override
  Future<void> destroy() async {
    _file?.closeSync();
    _file = null;
  }

  /// Все файлы журнала, от свежего к старому — для экрана логов и экспорта.
  List<File> files() => [
    currentFile,
    for (var i = 1; i < maxFiles; i++) _archive(i),
  ].where((f) => f.existsSync()).toList();
}
