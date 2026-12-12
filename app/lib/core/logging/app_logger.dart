import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:pvpnass/core/logging/secret_redactor.dart';

/// Единая точка записи в журнал для всего приложения.
///
/// Почему своя обёртка над пакетом `logger`: здесь гарантированно проходит
/// [SecretRedactor] — по тексту сообщения, ошибке и стеку. Никакой код не
/// может «забыть» замаскировать секрет, потому что в обход этой обёртки
/// писать в журнал нечем.
class AppLogger {
  AppLogger({required List<LogOutput> outputs, Level level = Level.debug})
    : _logger = Logger(
        // Фильтр «пиши всё от level и выше» — и в debug, и в release.
        filter: _LevelFilter(level),
        printer: _LinePrinter(),
        output: MultiOutput(outputs),
        level: level,
      );

  /// Журнал без файлов (для тестов и самого раннего старта).
  factory AppLogger.memory(MemoryOutput sink) => AppLogger(outputs: [sink]);

  final Logger _logger;

  void debug(String message, {String? tag}) =>
      _log(Level.debug, message, tag: tag);

  void info(String message, {String? tag}) =>
      _log(Level.info, message, tag: tag);

  void warning(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) => _log(
    Level.warning,
    message,
    tag: tag,
    error: error,
    stackTrace: stackTrace,
  );

  void error(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) => _log(
    Level.error,
    message,
    tag: tag,
    error: error,
    stackTrace: stackTrace,
  );

  void _log(
    Level level,
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) {
    final text = tag == null ? message : '[$tag] $message';
    _logger.log(
      level,
      SecretRedactor.redact(text),
      error: error == null ? null : SecretRedactor.redact(error.toString()),
      stackTrace: stackTrace,
    );
  }

  Future<void> close() => _logger.close();
}

class _LevelFilter extends LogFilter {
  _LevelFilter(this.min);
  final Level min;

  @override
  bool shouldLog(LogEvent event) => event.level.value >= min.value;
}

/// Одна запись — одна строка (+ стек ниже): так журнал удобно читать и искать.
class _LinePrinter extends LogPrinter {
  static const Map<Level, String> _labels = {
    Level.trace: 'TRACE',
    Level.debug: 'DEBUG',
    Level.info: 'INFO ',
    Level.warning: 'WARN ',
    Level.error: 'ERROR',
    Level.fatal: 'FATAL',
  };

  @override
  List<String> log(LogEvent event) {
    final time = event.time.toIso8601String();
    final label = _labels[event.level] ?? event.level.name.toUpperCase();
    final lines = ['$time $label ${event.message}'];
    if (event.error != null) lines.add('  error: ${event.error}');
    if (event.stackTrace != null) {
      // Стек тоже проходит через маскировку: в путях бывает имя пользователя ПК.
      final stack = SecretRedactor.redact(
        // Ограничиваем длину: 30 кадров достаточно, чтобы найти причину.
        event.stackTrace.toString().split('\n').take(30).join('\n'),
      );
      lines.addAll(stack.split('\n').map((l) => '  $l'));
    }
    return lines;
  }
}

/// Вывод в консоль только в отладочной сборке — в release консоли нет.
class DebugConsoleOutput extends LogOutput {
  @override
  void output(OutputEvent event) {
    if (kDebugMode) event.lines.forEach(debugPrint);
  }
}
