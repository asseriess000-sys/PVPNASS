/// Названия режимов также служат ключами предпочтений и резервной копии.
enum DecorScene {
  winter,
  spring,
  summer,
  autumn,
  newYear,
  christmas,
  oldNewYear,
  student,
  hearts,
  defender,
  maslenitsa,
  tulips,
  space,
  easter,
  mayDay,
  victory,
  childhood,
  russia,
  youth,
  family,
  school,
  father,
  unity,
  mother;

  bool get holiday => index >= newYear.index;
  static DecorScene? parse(String? value) =>
      values.where((e) => e.name == value).firstOrNull;
}

enum DecorLevel {
  quiet,
  normal,
  rich;

  static DecorLevel parse(String? value) =>
      values.where((e) => e.name == value).firstOrNull ?? normal;
}

/// Дни месяца берём в часовом поясе устройства. Для вычислений используем
/// UTC без времени, иначе при переводе часов разница дат бывает не кратна суткам.
abstract final class SeasonCalendar {
  static const modeKey = 'ui.season';
  static const levelKey = 'ui.seasonLevel';
  static const motionKey = 'ui.seasonMotion';
  static const skipKey = 'ui.seasonSkip';

  static DecorScene season(DateTime date) => switch (date.month) {
    12 || 1 || 2 => DecorScene.winter,
    3 || 4 || 5 => DecorScene.spring,
    6 || 7 || 8 => DecorScene.summer,
    _ => DecorScene.autumn,
  };

  /// Юлианская пасхалия и переход к гражданскому календарю.
  static DateTime easter(int year) {
    final a = year % 4;
    final b = year % 7;
    final c = year % 19;
    final d = (19 * c + 15) % 30;
    final e = (2 * a + 4 * b - d + 34) % 7;
    final shift = year ~/ 100 - year ~/ 400 - 2;
    return DateTime.utc(year, 3, 22 + d + e + shift);
  }

  static DateTime mothersDay(int year) {
    final last = DateTime.utc(year, 11, 30);
    return DateTime.utc(year, 11, 30 - last.weekday % 7);
  }

  static DateTime youthDay(int year) {
    final last = DateTime.utc(year, 6, 30);
    return DateTime.utc(year, 6, 30 - (last.weekday - DateTime.saturday) % 7);
  }

  static DateTime fathersDay(int year) {
    final first = DateTime.utc(year, 10);
    return DateTime.utc(year, 10, 15 + (DateTime.sunday - first.weekday) % 7);
  }

  static Iterable<DecorScene> holidays(DateTime date) sync* {
    final day = DateTime.utc(date.year, date.month, date.day);
    final untilEaster = easter(date.year).difference(day).inDays;
    if (untilEaster == 0) yield DecorScene.easter;
    if (day == mothersDay(date.year)) yield DecorScene.mother;
    if (day == youthDay(date.year)) yield DecorScene.youth;
    if (day == fathersDay(date.year)) yield DecorScene.father;
    final named = switch ((date.month, date.day)) {
      (1, 6 || 7) => DecorScene.christmas,
      (1, 13 || 14) => DecorScene.oldNewYear,
      (1, 25) => DecorScene.student,
      (2, 14) => DecorScene.hearts,
      (2, 23) => DecorScene.defender,
      (3, 8) => DecorScene.tulips,
      (4, 12) => DecorScene.space,
      (5, 1) => DecorScene.mayDay,
      (5, 9) => DecorScene.victory,
      (6, 1) => DecorScene.childhood,
      (6, 12) => DecorScene.russia,
      (7, 8) => DecorScene.family,
      (9, 1) => DecorScene.school,
      (11, 4) => DecorScene.unity,
      _ => null,
    };
    if (named != null) yield named;
    if (untilEaster >= 49 && untilEaster <= 55) yield DecorScene.maslenitsa;
    if (date.month == 12 && date.day >= 10 ||
        date.month == 1 && date.day <= 14) {
      yield DecorScene.newYear;
    }
  }

  static Set<DecorScene> skipped(String? raw) => (raw ?? '')
      .split(',')
      .map(DecorScene.parse)
      .nonNulls
      .where((e) => e.holiday)
      .toSet();
  static DecorScene? resolve(
    DateTime date, {
    String? mode,
    Set<DecorScene> skip = const {},
  }) {
    if (mode == 'off') return null;
    return DecorScene.parse(mode) ??
        holidays(date).where((scene) => !skip.contains(scene)).firstOrNull ??
        season(date);
  }
}
