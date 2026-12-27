import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:path/path.dart' as p;
import 'package:pvpnass/core/logging/app_logger.dart';
import 'package:pvpnass/core/logging/rotating_file_output.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('pvpnass_log_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  OutputEvent event(String line) =>
      OutputEvent(LogEvent(Level.info, line), [line]);

  group('RotatingFileOutput', () {
    test('пишет строки в файл', () async {
      final out = RotatingFileOutput(directory: dir);
      await out.init();
      out
        ..output(event('первая'))
        ..output(event('вторая'));
      await out.destroy();
      expect(File(p.join(dir.path, 'pvpnass.log')).readAsLinesSync(), [
        'первая',
        'вторая',
      ]);
    });

    test('вращает файлы и хранит не больше maxFiles', () async {
      final out = RotatingFileOutput(directory: dir, maxBytes: 100);
      await out.init();
      // 10 строк по ~50 байт → несколько ротаций.
      for (var i = 0; i < 10; i++) {
        out.output(event('строка $i ${'x' * 30}'));
      }
      await out.destroy();

      final names = dir.listSync().map((e) => p.basename(e.path)).toList()
        ..sort();
      expect(names, ['pvpnass.1.log', 'pvpnass.2.log', 'pvpnass.log']);
      for (final f in out.files()) {
        expect(f.lengthSync(), lessThanOrEqualTo(100));
      }
      // В текущем файле — самая свежая строка.
      expect(out.files().first.readAsStringSync(), contains('строка 9'));
    });

    test('размер считается в байтах UTF-8, а не в символах', () async {
      final out = RotatingFileOutput(directory: dir, maxBytes: 60);
      await out.init();
      // 20 русских букв = 40 байт; две такие строки уже не влезают в 60 байт.
      out
        ..output(event('я' * 20))
        ..output(event('ю' * 20));
      await out.destroy();
      expect(out.files(), hasLength(2));
    });

    test('продолжает существующий файл после перезапуска', () async {
      final first = RotatingFileOutput(directory: dir);
      await first.init();
      first.output(event('до перезапуска'));
      await first.destroy();

      final second = RotatingFileOutput(directory: dir);
      await second.init();
      second.output(event('после'));
      await second.destroy();

      expect(second.currentFile.readAsLinesSync(), ['до перезапуска', 'после']);
    });
  });

  group('AppLogger', () {
    test('маскирует секреты в сообщении, ошибке и стеке', () {
      final sink = MemoryOutput();
      AppLogger.memory(sink).error(
        'не скачалась https://sub.example.com/SECRET_TOKEN',
        tag: 'sub',
        error: Exception('vless://3f1c2b9a-7d4e-4c1a-9b2e-0a1b2c3d4e5f@h:1'),
        stackTrace: StackTrace.fromString(
          '#0 main (file:///C:/Users/Ivan/x.dart:1)',
        ),
      );
      final text = sink.buffer.expand((e) => e.lines).join('\n');
      expect(
        text,
        contains('ERROR [sub] не скачалась https://sub.example.com/***'),
      );
      expect(text, contains('vless://***'));
      expect(text, isNot(contains('SECRET_TOKEN')));
      expect(text, isNot(contains('3f1c2b9a')));
    });

    test('не пишет записи ниже заданного уровня', () {
      final sink = MemoryOutput();
      AppLogger(outputs: [sink], level: Level.warning)
        ..debug('отладка')
        ..info('инфо')
        ..warning('внимание');
      final lines = sink.buffer.expand((e) => e.lines).toList();
      expect(lines, hasLength(1));
      expect(lines.single, contains('WARN'));
    });
  });
}
