import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pvpnass/app/routing_worker.dart';
import 'package:pvpnass/app/subscription_worker.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/routing_feeds.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/subscription/subscription_schedule.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';

export 'package:pvpnass/app/subscription_worker.dart'
    show awaitSubscriptionWorker, subscriptionWorker;

final subscriptionClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Ссылка или отправка стикера открывает конкретное действие. Обычное
/// расписание остаётся, но запуск не добавляет проверку всех серверов.
final runLaunchActionsProvider = Provider<bool>((ref) => true);

/// Таймер создаётся ровно до ближайшего обновления. Вместо опроса всей базы
/// при простое слушаем изменения источников, расписания и состояния VPN.
final Provider<void> subscriptionRefreshProvider = Provider.autoDispose<void>((
  ref,
) {
  final logger = ref.watch(appLoggerProvider);
  final planner = SubscriptionPlanner(
    ref.watch(appDatabaseProvider),
    ref.watch(subscriptionRepositoryProvider),
    ref.watch(vpnEngineProvider),
    android: Platform.isAndroid,
    routing: Platform.isAndroid && ref.read(runLaunchActionsProvider)
        ? () => RoutingWorker(
            RoutingFeeds(
              ref.read(appDatabaseProvider),
              ref.read(secureStoreProvider),
            ),
          )
        : null,
    clock: ref.watch(subscriptionClockProvider),
    startupPing: () {
      if (ref.mounted) ref.read(subscriptionEventsProvider).add(0);
    },
    warning: () =>
        logger.warning('Не удалось обновить подписки', tag: 'subscriptions'),
  )..start(launchActions: ref.read(runLaunchActionsProvider));
  ref.onDispose(planner.dispose);
});

class SubscriptionPlanner with WidgetsBindingObserver {
  SubscriptionPlanner(
    this.db,
    this.repo,
    this.engine, {
    required this.android,
    required this.clock,
    required this.startupPing,
    required this.warning,
    this.routing,
  });
  final AppDatabase db;
  final SubscriptionRepository repo;
  final VpnEngine engine;
  final bool android;
  final DateTime Function() clock;
  final void Function() startupPing;
  final void Function() warning;
  final RoutingWorker Function()? routing;
  final _listeners = <StreamSubscription<Object?>>[];
  Timer? _timer;
  SubscriptionWorker? _job;
  RoutingWorker? _routingJob;
  bool _active = true;
  bool _checking = false;
  bool _again = false;
  bool _first = true;
  bool _disposed = false;
  Map<String, String>? _observed;
  Set<DateTime>? _expirations;
  Map<String, Object>? _lastPlan;

  bool get _idle =>
      !_disposed && _active && canServiceSubscriptions(engine.current);

  void start({bool launchActions = true}) {
    _first = launchActions;
    WidgetsBinding.instance.addObserver(this);
    if (android) {
      final state = WidgetsBinding.instance.lifecycleState;
      _active = state == null || state == AppLifecycleState.resumed;
      SubscriptionJobs.channel.setMethodCallHandler(_command);
    }
    _listeners.addAll([
      db.subscriptionsDao.watchAll().listen((rows) {
        if (android) {
          _expirations = SubscriptionJobs.expirations(rows);
          _remind();
        }
        _check();
      }, onError: (Object _) => _failed()),
      SubscriptionSchedule.watch(db).listen((values) {
        final before = _observed;
        _observed = values;
        if (android) {
          _remind();
          // Изменение напоминания не должно прерывать обновление.
          const reminder = SubscriptionSchedule.expiryReminder;
          if (before != null &&
              before[reminder] != values[reminder] &&
              mapEquals(
                {...before}..remove(reminder),
                {...values}..remove(reminder),
              )) {
            return;
          }
        }
        if (before != null) {
          if (_checking) repo.cancelAutomatic();
          _job?.stop();
        }
        _check();
      }, onError: (Object _) => _failed()),
      engine.changes.map(canServiceSubscriptions).distinct().listen((idle) {
        if (!idle) {
          _timer?.cancel();
          if (_checking) repo.cancelAutomatic();
          _job?.stop();
          _routingJob?.stop();
        } else {
          _check();
        }
      }, onError: (Object _) => _failed()),
    ]);
  }

  /// Пока окно свёрнуто, право на выполнение даёт только JobScheduler.
  void _remind() {
    final values = _observed;
    final dates = _expirations;
    if (_disposed || values == null || dates == null) return;
    unawaited(
      SubscriptionJobs.expiry(values, dates, clock()).then((ok) {
        if (!ok &&
            !_disposed &&
            identical(_observed, values) &&
            values[SubscriptionSchedule.expiryReminder] == 'on') {
          warning();
        }
      }),
    );
  }

  /// Повторное открытие и остановка VPN вызывают пересчёт пропущенных сроков.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    if (android) {
      _active = state == AppLifecycleState.resumed;
      if (!_active) {
        _timer?.cancel();
        if (_checking) repo.cancelAutomatic();
        return;
      }
    }
    if (state == AppLifecycleState.resumed) {
      _routingJob?.stop();
      if (android) _remind();
      _check();
    }
  }

  Future<Object?> _command(MethodCall call) async {
    if (call.method == 'stop') {
      _job?.stop();
      _routingJob?.stop();
      return null;
    }
    if (call.method == 'runRouting') {
      final create = routing;
      final session = engine.current;
      if (_disposed ||
          _active ||
          _job != null ||
          _routingJob != null ||
          create == null ||
          session.phase != VpnPhase.disconnected ||
          session.alwaysOn ||
          session.error != null) {
        return null;
      }
      final job = _routingJob = create();
      try {
        return await job.run();
      } on Object {
        return null;
      } finally {
        _routingJob = null;
      }
    }
    if (call.method != 'run') throw MissingPluginException();
    if (_disposed ||
        _checking ||
        _job != null ||
        _routingJob != null ||
        !canServiceSubscriptions(engine.current)) {
      return null;
    }
    final job = _job = SubscriptionWorker(db, repo, clock: clock);
    _timer?.cancel();
    try {
      // Напоминания уже синхронизируются наблюдателями открытой БД.
      return await job.run(updateExpiry: false);
    } on Object {
      warning();
      return null;
    } finally {
      _job = null;
      _lastPlan = null;
      _check();
    }
  }

  void _failed() {
    if (_disposed) return;
    warning();
    _timer?.cancel();
    if (_active) _timer = Timer(const Duration(minutes: 5), _check);
  }

  void _check() {
    if (_disposed) return;
    if (_checking || _job != null) {
      _again = true;
      return;
    }
    _checking = true;
    _timer?.cancel();
    unawaited(
      _run().catchError((Object _) => _failed()).whenComplete(() {
        _checking = false;
        if (_again && !_disposed) {
          _again = false;
          _check();
        }
      }),
    );
  }

  Future<void> _run() async {
    var values = await SubscriptionSchedule.read(db);
    if (_disposed) return;
    final now = clock();
    final rows = await db.subscriptionsDao.all();
    if (_disposed) return;
    var next = SubscriptionSchedule.next(rows, values, now);
    final starting = _first;
    if (_idle && (starting || next != null && !next.isAfter(now))) {
      _first = false;
      if (ProviderOptions.automatic(values)) {
        if (starting && ProviderOptions.onLaunch(values)) {
          await repo.refreshOnStart(() => _idle);
        } else {
          await repo.refreshDue(
            userInterval: ProviderOptions.interval(values['subs.interval']),
            canRefresh: () => _idle,
            recoverProfiles: starting,
          );
        }
      }
      if (_disposed) return;
      if (starting &&
          engine is AndroidVpnEngine &&
          _idle &&
          (values['subs.pingStart'] == 'on' ||
              values.entries.any(
                (item) =>
                    ProviderOptions.idFor(item.key) != null &&
                    ProviderOptions.decode(item.value)['subs.pingStart'] ==
                        'on',
              ))) {
        startupPing();
      }
      values = await SubscriptionSchedule.read(db);
      next = SubscriptionSchedule.next(
        await db.subscriptionsDao.all(),
        values,
        clock(),
      );
    }
    if (_disposed) return;
    if (_idle && next != null) {
      final delay = next.difference(clock());
      _timer = Timer(
        delay <= Duration.zero ? const Duration(minutes: 5) : delay,
        _check,
      );
    }
    if (android) {
      final plan = SubscriptionJobs.plan(values, next);
      if (!mapEquals(_lastPlan, plan)) {
        if (await SubscriptionJobs.schedule(values, next)) {
          _lastPlan = plan;
        } else {
          _lastPlan = null;
          if (plan['due'] != 0 && !_disposed) warning();
        }
      }
    }
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    if (_checking) repo.cancelAutomatic();
    _job?.stop();
    _routingJob?.stop();
    WidgetsBinding.instance.removeObserver(this);
    if (android) SubscriptionJobs.channel.setMethodCallHandler(null);
    for (final listener in _listeners) {
      unawaited(listener.cancel());
    }
  }
}
