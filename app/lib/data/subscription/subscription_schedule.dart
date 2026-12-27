import 'package:dio/dio.dart' show CancelToken;
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/subscription/update_schedule.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

bool canServiceSubscriptions(VpnSession session) =>
    session.phase == VpnPhase.disconnected ||
    session.phase == VpnPhase.error &&
        session.error != VpnError.cleanupFailed &&
        session.error != VpnError.otherVpn;

/// Время для экрана, активного приложения и системной задачи вычисляется
/// одинаково. Выключенное обновление и ещё не загруженный источник различны.
final class SubscriptionDue {
  SubscriptionDue(this.row, Map<String, String> settings) {
    final local = ProviderOptions.decode(settings[ProviderOptions.key(row.id)]);
    final key = local['subs.interval'] ?? settings['subs.interval'];
    enabled = key != 'off';
    notify = (local['subs.notify'] ?? settings['subs.notify']) == 'on';
    personal = local.containsKey('subs.interval');
    final interval = ProviderOptions.interval(key);
    provider = interval == null && row.updateIntervalHours != null;
    period = UpdateSchedule.intervalFor(row, userOverride: interval);
    next = enabled
        ? UpdateSchedule.nextUpdateAt(row, userOverride: interval)
        : null;
  }

  final SubscriptionRow row;
  late final bool enabled;
  late final bool notify;
  late final bool personal;
  late final bool provider;
  late final Duration period;
  late final DateTime? next;
  bool dueAt(DateTime now) => enabled && !(next?.isAfter(now) ?? false);
}

/// Параметры запроса не требуют чтения JSON маршрутов и оформления.
abstract final class SubscriptionSchedule {
  static const background = 'subs.background';
  static const unmetered = 'subs.unmetered';
  static const expiryReminder = 'subs.expiryReminder';
  static const Set<String> fields = {
    background,
    unmetered,
    'subs.interval',
    'subs.timeout',
    'subs.startup',
    'subs.notify',
    expiryReminder,
    'subs.pingStart',
    'subs.okHttp',
    'ui.language',
  };
  static SimpleSelectStatement<$AppSettingsTable, AppSettingRow> _query(
    AppDatabase db,
  ) =>
      db.select(db.appSettings)
        ..where((s) => s.key.isIn(fields) | s.key.like('subs.provider.%'));

  static Map<String, String> _values(List<AppSettingRow> rows) => {
    for (final row in rows) row.key: row.value,
  };

  static Future<Map<String, String>> read(AppDatabase db) async =>
      _values(await _query(db).get());

  /// Одно согласованное чтение ограничений перед запросом и записью.
  static Future<bool> permitted(
    AppDatabase db,
    Map<String, String> prior,
  ) async {
    const keys = [background, unmetered, 'subs.okHttp'];
    final current = _values(
      await (db.select(db.appSettings)..where((s) => s.key.isIn(keys))).get(),
    );
    return current[background] == 'on' &&
        keys.every((key) => current[key] == prior[key]);
  }

  static Stream<Map<String, String>> watch(AppDatabase db) =>
      _query(db).watch().map(_values).distinct(mapEquals);

  static DateTime? next(
    Iterable<SubscriptionRow> subscriptions,
    Map<String, String> settings,
    DateTime now,
  ) {
    DateTime? earliest;
    for (final row in subscriptions) {
      final item = SubscriptionDue(row, settings);
      if (!item.enabled) continue;
      if (item.dueAt(now)) return now;
      final date = item.next!;
      if (earliest == null || date.isBefore(earliest)) earliest = date;
    }
    return earliest;
  }
}

/// Результат ограничен внутренними id. Он не содержит ссылок и ошибок HTTP.
class RefreshBatch {
  final success = <int>{};
  final failed = <int>{};
  final skipped = <int>{};
  final cancel = CancelToken();
  bool get stopped => cancel.isCancelled;
  int get completed => success.length + failed.length + skipped.length;
  void stop() {
    if (!stopped) cancel.cancel();
  }

  Future<void> run(
    SubscriptionRepository repo,
    Iterable<SubscriptionRow> rows, {
    required bool scheduled,
    required bool Function() idle,
    Future<bool> Function()? allowed,
    Future<bool> Function(Set<int> stale)? invalidate,
    void Function()? progress,
  }) async {
    final seen = <int>{};
    for (final row in rows) {
      if (!seen.add(row.id)) continue;
      if (!idle() || stopped || await allowed?.call() == false) {
        stop();
        break;
      }
      try {
        final saved = await repo.refreshManaged(
          row,
          scheduled: scheduled,
          cancel: cancel,
          idle: idle,
          allowed: allowed,
          invalidate: invalidate,
        );
        (saved ? success : skipped).add(row.id);
      } on SubscriptionFailure catch (failure) {
        if (failure.code == SubscriptionFailureCode.cancelled) {
          if (!idle() || stopped || await allowed?.call() == false) {
            stop();
            break;
          }
          skipped.add(row.id);
        } else {
          failed.add(row.id);
        }
      }
      progress?.call();
    }
  }
}
