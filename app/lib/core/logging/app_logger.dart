import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:pvpnass/core/logging/rotating_file_output.dart';
import 'package:pvpnass/core/logging/secret_redactor.dart';
import 'package:pvpnass/core/logging/tunnel_event.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

/// Единая точка записи в журнал для всего приложения.
///
/// Почему своя обёртка над пакетом `logger`: здесь гарантированно проходит
/// [SecretRedactor] — по тексту сообщения, ошибке и стеку. Никакой код не
/// может «забыть» замаскировать секрет, потому что в обход этой обёртки
/// писать в журнал нечем.
class AppLogger {
  AppLogger({required List<LogOutput> outputs, Level level = Level.debug})
    : fileOutput = outputs.whereType<RotatingFileOutput>().firstOrNull,
      _filter = _LevelFilter(level) {
    _logger = Logger(
      filter: _filter,
      printer: _LinePrinter(),
      output: MultiOutput(outputs),
    );
  }

  /// Журнал без файлов (для тестов и самого раннего старта).
  factory AppLogger.memory(MemoryOutput sink) => AppLogger(outputs: [sink]);

  final RotatingFileOutput? fileOutput;
  late final Logger _logger;
  final _LevelFilter _filter;
  Future<void> get ready => _logger.init;

  Level get minimumLevel => _filter.min;
  set minimumLevel(Level value) => _filter.min = value;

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
    if (level < minimumLevel) return;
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

/// Наблюдаем смену состояния службы. Собственные запросы не нужны.
/// Номер узла, счётчики и сообщения ядра никогда не попадают в запись.
class TunnelRecorder {
  TunnelRecorder(this._logger, {required bool android})
    : _tag = android ? 'Android VPN' : 'Windows VPN';
  TunnelRecorder.linux(this._logger) : _tag = 'Linux VPN';

  final AppLogger _logger;
  final String _tag;
  int? _waitingAt;

  void record(VpnSession session) {
    final previous = _waitingAt;
    _waitingAt = session.waitingForReply ? session.receivedBytes : null;
    final step = switch (session.phase) {
      VpnPhase.connecting
          when session.error == VpnError.trafficBlocked ||
              session.error == VpnError.switchUnconfirmed =>
        TunnelStep.error,
      VpnPhase.connecting when session.error == VpnError.networkUnavailable =>
        TunnelStep.waiting,
      VpnPhase.connecting when session.error == VpnError.coreRestarting =>
        TunnelStep.recovering,
      VpnPhase.connecting when session.seconds > 0 => TunnelStep.recovering,
      VpnPhase.connecting => TunnelStep.connecting,
      VpnPhase.connected when session.waitingForReply => TunnelStep.waiting,
      // Пропуск одного замера тоже снимает предупреждение на главной.
      // Ответ подтверждён только при фактическом росте счётчика.
      VpnPhase.connected when previous != null =>
        session.hasRateSample && (session.receivedBytes ?? 0) > previous
            ? TunnelStep.response
            : null,
      VpnPhase.connected => TunnelStep.connected,
      VpnPhase.disconnecting => TunnelStep.disconnecting,
      VpnPhase.disconnected => TunnelStep.disconnected,
      VpnPhase.error => TunnelStep.error,
    };
    if (step == null) return;
    final message = [
      step.name,
      if (step == TunnelStep.error) ?session.error?.name,
    ].join(' ');
    _logger._log(step.level, message, tag: _tag);
  }
}

class _LevelFilter extends LogFilter {
  _LevelFilter(this.min);
  Level min;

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
    // Внешний текст с переводом строки не может выдать себя за ещё одну
    // запись с собственными датой и уровнем.
    String indent(Object? text) =>
        text.toString().replaceAll(RegExp(r'\r\n?|\n'), '\n  ');
    final lines = ['$time $label ${indent(event.message)}'];
    if (event.error != null) lines.add('  error: ${indent(event.error)}');
    if (event.stackTrace != null) {
      // Стек тоже проходит через маскировку: в путях бывает имя пользователя ПК.
      final stack = SecretRedactor.redact(
        // Ограничиваем длину: 30 кадров достаточно, чтобы найти причину.
        event.stackTrace
            .toString()
            .split(RegExp(r'\r\n?|\n'))
            .take(30)
            .join('\n'),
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
