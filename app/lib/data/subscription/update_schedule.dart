import 'package:pvpnass/data/db/app_database.dart';

/// Когда обновлять подписку (план 2.6 — логика без таймеров и платформы).
/// Сам таймер — позже: Windows — пока работает приложение/трей (Этап 5),
/// Android — WorkManager (Этап 4). Они будут спрашивать отсюда «пора?».
abstract final class UpdateSchedule {
  /// Если панель не прислала profile-update-interval.
  static const defaultInterval = Duration(hours: 12);
  static const minInterval = Duration(hours: 1);
  static const maxInterval = Duration(days: 7);

  /// После ошибки не повторяем чаще, чем раз в это время.
  static const retryAfterFailure = Duration(minutes: 30);

  /// Интервал: настройка пользователя → значение панели → по умолчанию.
  static Duration intervalFor(SubscriptionRow row, {Duration? userOverride}) {
    final raw =
        userOverride ??
        (row.updateIntervalHours == null
            ? defaultInterval
            : Duration(hours: row.updateIntervalHours!));
    if (raw < minInterval) return minInterval;
    if (raw > maxInterval) return maxInterval;
    return raw;
  }

  /// Когда следующее обновление; null — «прямо сейчас» (ещё ни разу не было).
  static DateTime? nextUpdateAt(SubscriptionRow row, {Duration? userOverride}) {
    final last = row.lastUpdatedAt;
    var next = last?.add(intervalFor(row, userOverride: userOverride));
    final attempt = row.lastAttemptAt;
    final failedRecently =
        row.lastError != null &&
        attempt != null &&
        (last == null || attempt.isAfter(last));
    if (failedRecently) {
      var retry = retryAfterFailure;
      final interval = intervalFor(row, userOverride: userOverride);
      if (interval < retry) retry = interval;
      final retryAt = attempt.add(retry);
      next = next == null || retryAt.isAfter(next) ? retryAt : next;
    }
    return next;
  }

  static bool isDue(
    SubscriptionRow row,
    DateTime now, {
    Duration? userOverride,
  }) {
    final next = nextUpdateAt(row, userOverride: userOverride);
    return next == null || !now.isBefore(next);
  }
}
