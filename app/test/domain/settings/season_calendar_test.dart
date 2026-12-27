import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/domain/settings/season_calendar.dart';

void main() {
  test(
    'Season boundaries use the civil date including leap day and midnight',
    () {
      for (final entry in {
        DateTime(2026, 12, 9, 23, 59, 59): DecorScene.winter,
        DateTime(2026, 12, 10): DecorScene.newYear,
        DateTime(2026, 12, 31): DecorScene.newYear,
        DateTime(2027): DecorScene.newYear,
        DateTime(2027, 1, 6): DecorScene.christmas,
        DateTime(2027, 1, 7): DecorScene.christmas,
        DateTime(2027, 1, 8): DecorScene.newYear,
        DateTime(2027, 1, 14): DecorScene.oldNewYear,
        DateTime(2027, 1, 15): DecorScene.winter,
        DateTime(2028, 2, 29): DecorScene.winter,
        DateTime(2026, 3): DecorScene.spring,
        DateTime(2026, 6, 2): DecorScene.summer,
        DateTime(2026, 9, 2): DecorScene.autumn,
        DateTime(2026, 12): DecorScene.winter,
      }.entries) {
        expect(
          SeasonCalendar.resolve(entry.key),
          entry.value,
          reason: entry.key.toString(),
        );
      }
    },
  );
  test(
    'Orthodox Easter, Maslenitsa and Mother’s Day are calculated per year',
    () {
      for (final date in [
        DateTime.utc(2024, 5, 5),
        DateTime.utc(2025, 4, 20),
        DateTime.utc(2026, 4, 12),
        DateTime.utc(2027, 5, 2),
        DateTime.utc(2028, 4, 16),
        DateTime.utc(2030, 4, 28),
      ]) {
        expect(SeasonCalendar.easter(date.year), date);
        expect(SeasonCalendar.resolve(date), DecorScene.easter);
        for (var i = 48; i < 57; i++) {
          expect(
            SeasonCalendar.holidays(date.subtract(Duration(days: i)))
                .contains(DecorScene.maslenitsa),
            i >= 49 && i <= 55,
          );
        }
      }
      for (var year = 1990; year <= 2180; year++) {
        final last = SeasonCalendar.mothersDay(year);
        expect(last.weekday, DateTime.sunday);
        expect(last.month, 11);
        expect(last.add(const Duration(days: 7)).month, 12);
        expect(SeasonCalendar.easter(year).weekday, DateTime.sunday);
        final youth = SeasonCalendar.youthDay(year);
        expect(youth.weekday, DateTime.saturday);
        expect(youth.month, 6);
        expect(youth.day, greaterThanOrEqualTo(24));
        final father = SeasonCalendar.fathersDay(year);
        expect(father.weekday, DateTime.sunday);
        expect(father.month, 10);
        expect(father.day, inInclusiveRange(15, 21));
      }
    },
  );
  test(
    'Skipped holiday falls back to the next occasion and then the season',
    () {
      final jan = DateTime(2027, 1, 7);
      expect(
        SeasonCalendar.resolve(jan, skip: {DecorScene.christmas}),
        DecorScene.newYear,
      );
      expect(
        SeasonCalendar.resolve(
          jan,
          skip: {DecorScene.christmas, DecorScene.newYear},
        ),
        DecorScene.winter,
      );
      final apr = DateTime(2026, 4, 12);
      expect(
        SeasonCalendar.resolve(apr, skip: {DecorScene.easter}),
        DecorScene.space,
      );
      expect(
        SeasonCalendar.resolve(
          apr,
          mode: 'bad',
          skip: {DecorScene.easter, DecorScene.space},
        ),
        DecorScene.spring,
      );
      expect(SeasonCalendar.resolve(apr, mode: 'off'), isNull);
      expect(SeasonCalendar.resolve(apr, mode: 'summer'), DecorScene.summer);
      expect(
        SeasonCalendar.resolve(apr, mode: 'space', skip: {DecorScene.space}),
        DecorScene.space,
      );
      expect(SeasonCalendar.skipped('foo,autumn,mother,hearts,hearts'), {
        DecorScene.mother,
        DecorScene.hearts,
      });
      expect(DecorLevel.parse('broken'), DecorLevel.normal);
    },
  );
  test('Every gallery entry can be selected automatically and manually', () {
    final seen = <DecorScene>{};
    for (final year in [2026, 2027]) {
      for (
        var date = DateTime.utc(year);
        date.year == year;
        date = date.add(const Duration(days: 1))
      ) {
        seen.add(SeasonCalendar.resolve(date)!);
      }
    }
    expect(seen, DecorScene.values.toSet());
    for (final item in seen) {
      expect(SeasonCalendar.resolve(DateTime(2026), mode: item.name), item);
    }
  });
}
