import 'dart:async';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale, WidgetsFlutterBinding;
import 'package:pvpnass/app/routing_worker.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/routing_feeds.dart';
import 'package:pvpnass/data/subscription/ok_http_adapter.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/subscription/subscription_schedule.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

/// Одно задание на ближайший срок. В JobScheduler не попадают идентификаторы
/// подписок, содержимое базы, названия, пароли и командные строки.
abstract final class SubscriptionJobs {
  static const channel = MethodChannel('pvpnass/subscription-jobs');

  static Map<String, Object> plan(Map<String, String> values, DateTime? next) =>
      {
        'due': values[SubscriptionSchedule.background] == 'on'
            ? next?.millisecondsSinceEpoch ?? 0
            : 0,
        'unmetered': values[SubscriptionSchedule.unmetered] == 'on',
      };

  static Future<bool> schedule(
    Map<String, String> values,
    DateTime? next,
  ) async {
    try {
      return await channel.invokeMethod<bool>('schedule', plan(values, next)) ==
          true;
    } on Object {
      return false;
    }
  }

  static Future<bool> allowed({required bool unmetered}) async =>
      await channel.invokeMethod<bool>('allowed', unmetered) == true;

  static Future<bool> invalidate(Set<int> stale) async =>
      await channel.invokeMethod<bool>('invalidate', stale.toList()) == true;

  static String _language(Map<String, String> values) =>
      switch (values['ui.language']) {
        'russian' => 'ru',
        'english' => 'en',
        _ =>
          PlatformDispatcher.instance.locale.languageCode == 'ru' ? 'ru' : 'en',
      };

  static Set<DateTime> expirations(Iterable<SubscriptionRow> rows) => {
    for (final row in rows)
      if (!row.neverExpires && row.expiresAt != null) row.expiresAt!,
  };

  /// Передаём только сохранённые сроки. Уведомление не получает содержимое
  /// подписки и не создаёт право на сетевое обновление.
  static Future<bool> expiry(
    Map<String, String> values,
    Iterable<DateTime> expirations,
    DateTime now,
  ) async {
    final dates = <int>{
      if (values[SubscriptionSchedule.expiryReminder] == 'on')
        for (final date in expirations)
          if (date.isAfter(now)) date.millisecondsSinceEpoch,
    }.toList()..sort();
    try {
      return await channel.invokeMethod<bool>('expiry', {
            'language': _language(values),
            'dates': dates.take(4096).toList(),
          }) ==
          true;
    } on Object {
      return false;
    }
  }

  static Future<void> notify(
    Map<String, String> values,
    int count, {
    bool newNotice = false,
  }) async {
    if (count < 1) return;
    final code = _language(values);
    final l = lookupAppLocalizations(Locale(code));
    try {
      await const MethodChannel('pvpnass/preferences')
          .invokeMethod<bool>('refreshed', {
            'title': l.providerReminder,
            'message': [
              l.providerRefreshDone(count),
              if (newNotice) l.providerBannerNew,
            ].join('\n'),
          });
    } on Object {
      // Нет разрешения на уведомления. Само обновление уже зафиксировано.
    }
  }
}

/// Метод работает как при свёрнутом окне, так и с отдельным движком.
/// Не содержит перехода на главный экран, подключения VPN и замера пинга.
class SubscriptionWorker {
  SubscriptionWorker(this.db, this.repo, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now;
  final AppDatabase db;
  final SubscriptionRepository repo;
  final DateTime Function() clock;
  final _batch = RefreshBatch();

  void stop() => _batch.stop();

  Future<Map<String, Object>?> run({bool updateExpiry = true}) async {
    final values = await SubscriptionSchedule.read(db);
    if (values[SubscriptionSchedule.background] != 'on') {
      return SubscriptionJobs.plan(values, null);
    }
    final rows = await db.subscriptionsDao.all();
    final now = clock();
    // Сначала самые старые. Если бюджет системы закончится в середине,
    // в следующий раз начнём с тех, кто ещё ждёт обновления.
    final due =
        rows
            .map((r) => SubscriptionDue(r, values))
            .where((entry) => entry.dueAt(now))
            .toList()
          ..sort(
            (a, b) => (a.next?.millisecondsSinceEpoch ?? 0).compareTo(
              b.next?.millisecondsSinceEpoch ?? 0,
            ),
          );
    bool active() => !_batch.stopped;
    Future<bool> allowed() async {
      if (!active() ||
          !await SubscriptionJobs.allowed(
            unmetered: values[SubscriptionSchedule.unmetered] == 'on',
          )) {
        return false;
      }
      return await SubscriptionSchedule.permitted(db, values) && active();
    }

    if (due.isNotEmpty) {
      await _batch.run(
        repo,
        due.map((d) => d.row),
        scheduled: true,
        idle: active,
        allowed: allowed,
        invalidate: SubscriptionJobs.invalidate,
      );
    }
    if (!active()) return null;
    final settings = await SubscriptionSchedule.read(db);
    final fresh = await db.subscriptionsDao.all();
    if (updateExpiry &&
        active() &&
        settings[SubscriptionSchedule.expiryReminder] == 'on') {
      await SubscriptionJobs.expiry(
        settings,
        SubscriptionJobs.expirations(fresh),
        clock(),
      );
    }
    var newNotice = false;
    var count = 0;
    for (final row in fresh) {
      if (!_batch.success.contains(row.id)) continue;
      final changed = repo.takeNewNotice(row.id);
      if (!SubscriptionDue(row, settings).notify) continue;
      newNotice = newNotice || changed;
      count++;
    }
    if (active() && count > 0) {
      await SubscriptionJobs.notify(settings, count, newNotice: newNotice);
    }
    return active()
        ? SubscriptionJobs.plan(
            settings,
            SubscriptionSchedule.next(fresh, settings, clock()),
          )
        : null;
  }
}

/// На холодном старте окно ждёт, пока фоновая задача закроет свою БД.
/// При свёрнутом приложении Android использует уже открытый экземпляр.
Future<void> awaitSubscriptionWorker() async {
  if (!Platform.isAndroid) return;
  try {
    await SubscriptionJobs.channel.invokeMethod<void>('join');
  } on MissingPluginException {
    // Только окружения без нативного планировщика.
  }
}

/// Вызывается исключительно из Android JobService без bootstrap и Activity.
Future<void> subscriptionWorker() async {
  if (!Platform.isAndroid) return;
  WidgetsFlutterBinding.ensureInitialized();
  // В фоне нет UI или журнала. Даже необработанная ошибка HTTP не должна
  // передавать в logcat запрос или содержимое ответа.
  FlutterError.onError = (_) {};
  PlatformDispatcher.instance.onError = (_, _) => true;
  const channel = SubscriptionJobs.channel;
  SubscriptionWorker? worker;
  RoutingWorker? routing;
  AppDatabase? db;
  var stopped = false;
  Map<String, Object>? result;
  channel.setMethodCallHandler((call) async {
    if (call.method != 'stop') throw MissingPluginException();
    stopped = true;
    worker?.stop();
    routing?.stop();
  });
  try {
    final info = await channel.invokeMapMethod<String, String>('start');
    if (info == null || stopped) return;
    if (info['mode'] == 'routing') {
      db = AppDatabase.open();
      final job = routing = RoutingWorker(
        RoutingFeeds(db, PlatformSecureStore()),
      );
      result = await job.run();
      return;
    }
    final version = info['app'];
    if (version == null || version.isEmpty) return;
    db = AppDatabase.open();
    final secrets = PlatformSecureStore();
    final hwid = HwidService(AndroidDeviceInfoSource(info), secrets);
    final okHttp = await db.settingsDao.get('subs.okHttp') == 'on';
    if (stopped) return;
    final repo = SubscriptionRepository(
      db: db,
      secrets: secrets,
      client: SubscriptionClient(
        appVersion: version,
        identity: hwid.identity,
        osName: 'Android',
        acquireRoute: (uri) =>
            AndroidSubscriptionRoute.acquire(uri, compatibility: okHttp),
      ),
      invalidateProfile: () async {
        if (!await SubscriptionJobs.invalidate({})) {
          throw StateError('cancelled');
        }
      },
    );
    final job = worker = SubscriptionWorker(db, repo);
    result = await job.run();
  } on Object {
    // null просит ОС повторить позже, не меняя настройки и список серверов.
  } finally {
    try {
      await db?.close();
    } on Object {
      result = null;
    }
    try {
      await channel.invokeMethod<void>('finish', stopped ? null : result);
    } on Object {
      // Система уже завершила задание.
    }
  }
}
