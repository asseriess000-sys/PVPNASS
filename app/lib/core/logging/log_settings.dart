import 'package:logger/logger.dart';

enum LogRetention {
  hour(Duration(hours: 1)),
  sixHours(Duration(hours: 6)),
  day(Duration(days: 1)),
  week(Duration(days: 7)),
  bounded(null);

  LogRetention(this.age);
  final Duration? age;

  bool shorterThan(LogRetention other) =>
      age != null && (other.age == null || age! < other.age!);
}

/// Отдельно от настроек журнала Xray. Применяется до первой записи
/// приложения, в том числе при запуске с плитки и при восстановлении окна.
class LogSettings {
  const LogSettings({
    this.level = Level.debug,
    this.retention = LogRetention.bounded,
  });

  static const levelKey = 'appLog.level';
  static const retentionKey = 'appLog.retention';
  static const List<Level> levels = [
    Level.off,
    Level.error,
    Level.warning,
    Level.info,
    Level.debug,
  ];

  final Level level;
  final LogRetention retention;

  static Future<LogSettings> load(Future<String?> Function(String) get) async {
    try {
      final (level, retention) = await (get(levelKey), get(retentionKey)).wait;
      return LogSettings(
        // Если чтение сломалось, запись нельзя включать без ведома владельца.
        level: level == null
            ? Level.debug
            : levels.where((v) => v.name == level).firstOrNull ?? Level.off,
        retention:
            LogRetention.values.where((v) => v.name == retention).firstOrNull ??
            LogRetention.bounded,
      );
    } on Object {
      return const LogSettings(level: Level.off);
    }
  }
}
