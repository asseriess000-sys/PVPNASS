import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:pvpnass/data/settings/routing_bindings.dart';
import 'package:pvpnass/data/settings/routing_feeds.dart';
import 'package:pvpnass/data/settings/routing_import.dart';
import 'package:pvpnass/data/settings/routing_source.dart';

/// Задания правил и подписок используют одну точку запуска Flutter и общий
/// барьер перед открытием БД. Сроки и разрешения у них независимы.
abstract final class RoutingJobs {
  static const channel = MethodChannel('pvpnass/subscription-jobs');

  static Map<String, Object> plan(int due) => {'due': due, 'unmetered': true};

  static Future<bool> schedule(int due) async {
    try {
      return await channel.invokeMethod<bool>('scheduleRouting', plan(due)) ==
          true;
    } on Object {
      return false;
    }
  }

  static Future<bool> allowed() async {
    try {
      return await channel.invokeMethod<bool>('allowedRouting') == true;
    } on Object {
      return false;
    }
  }
}

/// Ровно одна загрузка. Android отменяет её при смене поколения VPN,
/// не ожидая публикации нового состояния в интерфейсе Flutter.
final class AndroidRoutingRequest extends RoutingRequest {
  AndroidRoutingRequest({this.background = false});
  final bool background;
  static int _next = 0;
  final int _id = ++_next;
  final _aborted = Completer<void>();
  bool _sent = false;

  @override
  void cancel() {
    if (cancelled) return;
    super.cancel();
    _aborted.complete();
    if (_sent) {
      RoutingJobs.channel.invokeMethod<void>('cancelRouting', _id).ignore();
    }
  }

  @override
  Future<RoutingImport> load(RoutingSource source) async {
    final text = await _download(source, packages: false);
    final parsed = await source.decode(text);
    if (cancelled) throw RoutingImportIssue.outdated;
    return parsed;
  }

  @override
  Future<String> loadPackages(RoutingSource source) =>
      _download(source, packages: true);

  Future<String> _download(
    RoutingSource source, {
    required bool packages,
  }) async {
    if (_sent || cancelled || background && packages) {
      throw RoutingImportIssue.outdated;
    }
    final url = source.uri.toString();
    final parsed = packages
        ? RoutingSource.packageList(url)
        : RoutingSource.parse(url);
    if (parsed?.uri != source.uri) throw RoutingImportIssue.invalid;
    _sent = true;
    try {
      // Не держим фоновый движок и БД открытыми до ответа системного DNS.
      // Остановка Android завершает ожидание даже при запоздалом callback.
      final result =
          await Future.any<Uint8List?>([
            RoutingJobs.channel.invokeMethod<Uint8List>('loadRouting', {
              'id': _id,
              'url': url,
              'host': source.uri.host,
              'packages': packages,
              'background': background,
            }),
            _aborted.future.then<Uint8List?>(
              (_) => throw RoutingImportIssue.outdated,
            ),
          ]).timeout(
            const Duration(seconds: 25),
            onTimeout: () {
              cancel();
              throw RoutingImportIssue.storage;
            },
          );
      if (cancelled) throw RoutingImportIssue.outdated;
      if (result == null ||
          result.length >
              (packages
                  ? RoutingSource.packageLimit
                  : RoutingImport.maxBytes)) {
        throw RoutingImportIssue.storage;
      }
      return utf8.decode(result);
    } on PlatformException catch (error) {
      if (error.code == 'routeChanged') {
        cancel();
        throw RoutingImportIssue.outdated;
      }
      throw RoutingImportIssue.storage;
    } on RoutingImportIssue {
      rethrow;
    } on Object {
      throw RoutingImportIssue.storage;
    }
  }
}

/// Выполняется только по вызову JobScheduler. Не получает репозиторий
/// подписок, HWID, команду подключения или права менять рабочие маршруты.
final class RoutingWorker {
  RoutingWorker(
    this.feeds, {
    RoutingRequest Function()? request,
    DateTime Function()? clock,
    Future<bool> Function()? permit,
  }) : request = request ?? (() => AndroidRoutingRequest(background: true)),
       clock = clock ?? DateTime.now,
       permit = permit ?? RoutingJobs.allowed;

  final RoutingFeeds feeds;
  final RoutingRequest Function() request;
  final DateTime Function() clock;
  final Future<bool> Function() permit;
  RoutingRequest? _running;
  bool _stopped = false;

  void stop() {
    _stopped = true;
    _running?.cancel();
  }

  Future<bool> _allowed() async {
    if (_stopped || !await permit()) stop();
    return !_stopped;
  }

  Future<Map<String, Object>?> run() async {
    final index = await RoutingBindings.all(feeds.db);
    final due =
        index.values
            .where((feed) => feed.background && RoutingFeeds.due(feed, clock()))
            .toList()
          ..sort((a, b) => a.next.compareTo(b.next));
    // У задания ограничен бюджет Android. Остальные просроченные записи
    // останутся в плане, без повторного запроса уже проверенных источников.
    for (final feed in due.take(4)) {
      if (!await _allowed()) return null;
      final current = _running = request();
      final changes = feeds.db.settingsDao
          .watch(RoutingBindings.key)
          .distinct()
          .listen((raw) {
            try {
              final binding = RoutingBindings.decode(raw)[feed.name];
              if (binding?.id != feed.id || binding?.consent != feed.consent) {
                current.cancel();
              }
            } on Object {
              current.cancel();
            }
          }, onError: (Object _) => current.cancel());
      try {
        await feeds.check(
          feed,
          current,
          now: clock(),
          allowed: () => !_stopped,
          stillAllowed: _allowed,
        );
        if (current.cancelled || _stopped) return null;
      } finally {
        // После cancel наблюдатель сразу перестаёт получать события.
        // Завершения внутреннего таймера Drift ждёт закрытие самой БД.
        changes.cancel().ignore();
        _running = null;
      }
    }
    final fresh = await RoutingBindings.all(feeds.db);
    return _stopped
        ? null
        : RoutingJobs.plan(RoutingBindings.nextBackground(fresh.values));
  }
}
