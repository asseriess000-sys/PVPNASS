import 'package:flutter/foundation.dart';

/// Язык интерфейса, выбранный пользователем.
enum LanguagePreference {
  /// Как в системе (если язык системы не поддерживается — английский).
  system,
  russian,
  english;

  /// Код языка для Flutter или null, если «как в системе».
  String? get languageCode => switch (this) {
    LanguagePreference.system => null,
    LanguagePreference.russian => 'ru',
    LanguagePreference.english => 'en',
  };
}

/// Тема оформления (D21: тёмная по умолчанию).
enum ThemePreference { dark, light, system, scheduled }

typedef DaySchedule = ({int day, int night});
const DaySchedule defaultSchedule = (day: 420, night: 1140);
DaySchedule readSchedule(String? stored) {
  final parts = stored?.split(',');
  if (parts == null || parts.length != 2) return defaultSchedule;
  final a = int.tryParse(parts[0]);
  final b = int.tryParse(parts[1]);
  if (a == null ||
      b == null ||
      a == b ||
      a < 0 ||
      b < 0 ||
      a >= 1440 ||
      b >= 1440) {
    return defaultSchedule;
  }
  return (day: a, night: b);
}

bool dayAt(DateTime local, [DaySchedule times = defaultSchedule]) {
  final minute = local.hour * 60 + local.minute;
  return times.day < times.night
      ? minute >= times.day && minute < times.night
      : minute >= times.day || minute < times.night;
}

/// Пользовательские настройки внешнего вида. Неизменяемый объект:
/// чтобы поменять настройку, создаём копию через [copyWith].
@immutable
class AppPreferences {
  const AppPreferences({
    this.language = LanguagePreference.system,
    this.theme = ThemePreference.dark,
  });

  final LanguagePreference language;
  final ThemePreference theme;

  AppPreferences copyWith({
    LanguagePreference? language,
    ThemePreference? theme,
  }) => AppPreferences(
    language: language ?? this.language,
    theme: theme ?? this.theme,
  );

  @override
  bool operator ==(Object other) =>
      other is AppPreferences &&
      other.language == language &&
      other.theme == theme;

  @override
  int get hashCode => Object.hash(language, theme);
}
