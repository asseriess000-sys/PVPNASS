import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:logger/logger.dart';
import 'package:path/path.dart' as p;
import 'package:pvpnass/core/logging/log_archive.dart';
import 'package:pvpnass/core/logging/log_settings.dart';
import 'package:pvpnass/core/logging/tunnel_event.dart';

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
    this._retention = LogRetention.bounded,
    this.clock = DateTime.now,
  }) : assert(maxFiles >= 1, 'нужен хотя бы один файл'),
       assert(maxBytes > 0, 'maxBytes must be positive');

  final Directory directory;
  final String baseName;
  final int maxBytes;

  /// Сколько файлов хранить всего, включая текущий.
  final int maxFiles;
  final DateTime Function() clock;

  RandomAccessFile? _file;
  int _size = 0;
  LogRetention _retention;
  LogRetention get retention => _retention;
  Timer? _timer;
  Future<void> _tail = Future.value();
  bool _closed = false;
  final _changes = StreamController<void>.broadcast();
  Stream<void> get changes => _changes.stream;
  bool _compacting = false;
  final _pending = Queue<List<int>>();
  int _pendingBytes = 0;

  File get currentFile => File(p.join(directory.path, '$baseName.log'));

  File _archive(int index) =>
      File(p.join(directory.path, '$baseName.$index.log'));

  @override
  Future<void> init() async {
    // При выключенной записи пустого файла не создаём. Ранее сохранённый
    // срок учитываем и после запуска, даже если новых сообщений нет.
    if (_retention.age != null) await prune();
  }

  void _open() {
    directory.createSync(recursive: true);
    final file = currentFile;
    _file = file.openSync(mode: FileMode.append);
    _size = _file!.lengthSync();
  }

  @override
  void output(OutputEvent event) {
    if (_closed) return;
    // Считаем именно байты UTF-8: русская буква занимает 2 байта, а не 1 символ.
    List<int> bytes = utf8.encode('${event.lines.join('\n')}\n');
    if (bytes.length > maxBytes) {
      // Очень длинное исключение не должно обходить лимит целого файла.
      var end = maxBytes - 1;
      while (end > 0 && bytes[end] & 0xC0 == 0x80) {
        end--;
      }
      bytes = [...bytes.take(end), 10];
    }
    if (_compacting) {
      // Во время перезаписи архива дескриптор закрыт. Буфер ограничен
      // тем же размером, что и сама история, и содержит очищенный текст.
      _pending.add(bytes);
      _pendingBytes += bytes.length;
      while (_pendingBytes > maxBytes * maxFiles) {
        _pendingBytes -= _pending.removeFirst().length;
      }
      return;
    }
    _append(bytes);
  }

  void _append(List<int> bytes) {
    if (_file == null) _open();
    if (_size > 0 && _size + bytes.length > maxBytes) _rotate();
    _file!.writeFromSync(bytes);
    _size += bytes.length;
    if (_changes.hasListener) _changes.add(null);
    if (_timer == null && _retention.age != null) _schedule(clock());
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

  void _closeFile() {
    _file?.closeSync();
    _file = null;
    _size = 0;
  }

  Future<void> _serial(Future<void> Function() work) {
    final task = _tail.then((_) => work());
    // Ошибку получает вызывающий код. Одна неудача не блокирует очистку.
    _tail = task.catchError((Object _) {});
    return task;
  }

  void _schedule(DateTime oldest) {
    final period = _retention.age;
    if (_closed || period == null) return;
    final delay = oldest.add(period).difference(clock());
    _timer?.cancel();
    _timer = Timer(
      // При большом числе записей не переписываем мегабайты каждую секунду.
      delay < const Duration(seconds: 30) ? const Duration(seconds: 30) : delay,
      () => unawaited(
        prune().catchError((Object _) {
          // Если файл был занят, попробуем ещё раз без записи ошибки в него.
          _schedule(clock().subtract(period).add(const Duration(minutes: 1)));
        }),
      ),
    );
  }

  Future<void> setRetention(LogRetention value) => _serial(() async {
    final previous = _retention;
    _retention = value;
    // Увеличение срока не должно вернуть записи, истёкшие во время сна
    // телефона или между двумя фоновыми очистками.
    await _prune(previous.shorterThan(value) ? previous.age : value.age);
  });

  Future<void> prune() => _serial(() => _prune(_retention.age));

  Future<void> clearTunnel() =>
      _serial(() => _prune(_retention.age, removeTunnel: true));

  Future<void> _prune(Duration? period, {bool removeTunnel = false}) async {
    _timer?.cancel();
    _timer = null;
    if (_closed || (period == null && !removeTunnel)) return;
    _closeFile();
    final paths = files().map((file) => file.path).toList();
    if (paths.isEmpty) return;
    _compacting = true;
    try {
      final oldest = await LogArchive.prune(
        paths,
        period == null ? null : clock().subtract(period),
        removeTunnel: removeTunnel,
      );
      if (oldest != null) _schedule(oldest);
      if (_changes.hasListener) _changes.add(null);
    } finally {
      _compacting = false;
      while (_pending.isNotEmpty) {
        final bytes = _pending.removeFirst();
        _pendingBytes -= bytes.length;
        _append(bytes);
      }
    }
  }

  Future<List<String>> readEntries() async {
    await _tail;
    final paths = files().map((file) => file.path).toList();
    if (paths.isEmpty) return [];
    final age = _retention.age;
    return await LogArchive.read(
      paths,
      age == null ? null : clock().subtract(age),
    );
  }

  Future<List<TunnelEvent>> readTunnel() async {
    await _tail;
    final paths = files().map((file) => file.path).toList();
    if (paths.isEmpty) return [];
    final age = _retention.age;
    return await LogArchive.readTunnel(
      paths,
      age == null ? null : clock().subtract(age),
    );
  }

  Future<void> clear() => _serial(() async {
    _timer?.cancel();
    _timer = null;
    _closeFile();
    _pending.clear();
    _pendingBytes = 0;
    for (final file in files()) {
      file.deleteSync();
    }
    if (_changes.hasListener) _changes.add(null);
  });

  @override
  Future<void> destroy() async {
    _closed = true;
    await _tail;
    _timer?.cancel();
    _closeFile();
    await _changes.close();
  }

  /// Все файлы журнала, от свежего к старому — для экрана логов и экспорта.
  List<File> files() => [
    currentFile,
    for (var i = 1; i < maxFiles; i++) _archive(i),
  ].where((f) => f.existsSync()).toList();
}
