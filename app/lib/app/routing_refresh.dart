import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pvpnass/app/routing_worker.dart';
import 'package:pvpnass/app/subscription_refresh.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/settings/routing_bindings.dart';
import 'package:pvpnass/data/settings/routing_feeds.dart';
import 'package:pvpnass/data/settings/routing_source.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';

export 'package:pvpnass/app/routing_worker.dart' show RoutingJobs;

final routingOnlineProvider = Provider<bool>((ref) => Platform.isAndroid);
final routingRequestProvider = Provider<RoutingRequest Function()>(
  (ref) => Platform.isAndroid ? AndroidRoutingRequest.new : RoutingRequest.new,
);
final routingFeedsProvider = Provider<RoutingFeeds>(
  (ref) => RoutingFeeds(
    ref.watch(appDatabaseProvider),
    ref.watch(secureStoreProvider),
  ),
);

bool routingMayConnect(VpnSession session) =>
    session.phase == VpnPhase.disconnected &&
    !session.alwaysOn &&
    WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

final Provider<void> routingRefreshProvider = Provider.autoDispose<void>((ref) {
  if (!ref.watch(routingOnlineProvider) ||
      !ref.read(runLaunchActionsProvider)) {
    return;
  }
  final planner = RoutingPlanner(
    ref.watch(routingFeedsProvider),
    ref.watch(vpnEngineProvider),
    ref.watch(routingRequestProvider),
    ref.watch(subscriptionClockProvider),
    schedule: RoutingJobs.schedule,
  )..start();
  ref.onDispose(planner.dispose);
});

/// Таймер окна работает только при открытом приложении. Для явно разрешённых
/// источников отдельно синхронизируем срок в системном планировщике.
final class RoutingPlanner with WidgetsBindingObserver {
  RoutingPlanner(
    this.feeds,
    this.engine,
    this.request,
    this.now, {
    this.schedule,
  });

  final RoutingFeeds feeds;
  final VpnEngine engine;
  final RoutingRequest Function() request;
  final DateTime Function() now;
  final Future<bool> Function(int)? schedule;
  final listeners = <StreamSubscription<Object?>>[];
  Timer? _timer;
  RoutingRequest? _running;
  RoutingBinding? _current;
  bool _disposed = false;
  bool _busy = false;
  bool _again = false;
  int? _scheduled;

  bool get allowed => !_disposed && routingMayConnect(engine.current);

  void start() {
    WidgetsBinding.instance.addObserver(this);
    listeners.add(
      feeds.db.settingsDao.watch(RoutingBindings.key).distinct().listen((raw) {
        final current = _current;
        try {
          final all = RoutingBindings.decode(raw);
          if (current != null && all[current.name]?.id != current.id) {
            _running?.cancel();
          }
          _sync(RoutingBindings.nextBackground(all.values));
        } on Object {
          _running?.cancel();
          _sync(0);
        }
        _refresh();
      }, onError: (Object _) => _running?.cancel()),
    );
    listeners.add(
      feeds.db.settingsDao.watch(RoutingBindings.retired).distinct().listen((
        raw,
      ) {
        if (!_disposed && raw != null) unawaited(feeds.collect());
      }, onError: (Object _) {}),
    );
    listeners.add(
      engine.changes.map(routingMayConnect).distinct().listen((idle) {
        if (!idle) {
          _timer?.cancel();
          _running?.cancel();
          return;
        }
        _refresh();
      }, onError: (Object _) => _running?.cancel()),
    );
  }

  void _sync(int due) {
    final update = schedule;
    if (_disposed || update == null || _scheduled == due) return;
    _scheduled = due;
    unawaited(
      update(due).then((ok) {
        if (!ok && _scheduled == due) _scheduled = null;
      }),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _refresh();

  void _refresh() {
    _timer?.cancel();
    if (!allowed) {
      _running?.cancel();
      return;
    }
    if (_busy) {
      _again = true;
      return;
    }
    unawaited(_poll());
  }

  Future<void> _poll() async {
    _busy = true;
    try {
      final current = await RoutingBindings.all(feeds.db);
      if (!allowed || current.isEmpty) return;
      _timer = Timer(const Duration(minutes: 30), _refresh);
      for (final feed in current.values) {
        if (!allowed) return;
        final instant = now();
        if (!RoutingFeeds.due(feed, instant)) continue;
        _current = feed;
        final active = _running = request();
        await feeds.check(feed, active, now: instant, allowed: () => allowed);
        _running = null;
        _current = null;
      }
    } on Object {
      // Ошибки хранилища и сети могут содержать адрес, их не журналируем.
    } finally {
      _busy = false;
      _current = null;
      _running = null;
      if (_again) {
        _again = false;
        _refresh();
      }
    }
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _running?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    for (final listener in listeners) {
      unawaited(listener.cancel());
    }
  }
}
