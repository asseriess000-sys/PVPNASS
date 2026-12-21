import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pvpnass/domain/settings/season_calendar.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

/// Одно событие на полночь где бы пользователь ни находился. Время следующей
/// полуночи берём из местного календаря, так как сутки бывают длиннее 24 часов.
final Provider<DateTime> calendarDateProvider = Provider.autoDispose<DateTime>((
  ref,
) {
  final now = DateTime.now();
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final elapsed = Timer(tomorrow.difference(now), ref.invalidateSelf);
  final lifecycle = AppLifecycleListener(
    onResume: () {
      if (ref.mounted) ref.invalidateSelf();
    },
  );
  ref.onDispose(() {
    elapsed.cancel();
    lifecycle.dispose();
  });
  return now;
});

typedef SeasonLook = ({DecorScene? scene, DecorLevel level, bool animated});
final Provider<SeasonLook> seasonalLookProvider =
    Provider.autoDispose<SeasonLook>((ref) {
      final mode = ref.watch(optionProvider(SeasonCalendar.modeKey));
      if (!mode.hasValue || mode.value == 'off') {
        return (scene: null, level: DecorLevel.quiet, animated: false);
      }
      final manual = DecorScene.parse(mode.value);
      final scene =
          manual ??
          SeasonCalendar.resolve(
            ref.watch(calendarDateProvider),
            skip: SeasonCalendar.skipped(
              ref.watch(optionProvider(SeasonCalendar.skipKey)).value,
            ),
          );
      return (
        scene: scene,
        level: DecorLevel.parse(
          ref.watch(optionProvider(SeasonCalendar.levelKey)).value,
        ),
        animated:
            ref.watch(optionProvider(SeasonCalendar.motionKey)).value != 'off',
      );
    });
