import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/android_dns.dart';
import 'package:pvpnass/data/settings/routing_bindings.dart';
import 'package:pvpnass/data/settings/routing_import.dart';
import 'package:pvpnass/data/settings/routing_source.dart';
import 'package:pvpnass/domain/config/site_selector.dart';

/// Фоновая проверка меняет только отметку в списке. Подменить активные
/// правила или отвязать провайдера может исключительно подтверждённый save.
final class RoutingFeeds {
  const RoutingFeeds(this.db, this.store);
  final AppDatabase db;
  final SecureStore store;

  static String _newId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  static bool due(RoutingBinding feed, DateTime now) {
    final elapsed = now.millisecondsSinceEpoch - feed.checked;
    return elapsed >= Duration(hours: feed.hours).inMilliseconds;
  }

  Future<void> _ensure(RoutingBinding feed) async {
    if ((await RoutingBindings.all(db))[feed.name]?.id != feed.id) {
      throw RoutingImportIssue.outdated;
    }
  }

  Future<RoutingSource> source(RoutingBinding feed) async {
    await _ensure(feed);
    final raw = await store.read(RoutingBindings.secret(feed.id));
    final result = raw == null ? null : RoutingSource.parse(raw);
    if (result == null ||
        result.uri.toString() != raw ||
        feed.background && feed.consent != _consent(feed, result)) {
      throw RoutingImportIssue.storage;
    }
    await _ensure(feed);
    return result;
  }

  // Отпечаток разрешения связывает проверенный адрес из Keystore с точной
  // версией привязки. Заменённый секрет не становится новым получателем.
  static String _consent(RoutingBinding feed, RoutingSource source) => sha256
      .convert(
        utf8.encode(
          jsonEncode([feed.id, feed.name, feed.hours, source.uri.toString()]),
        ),
      )
      .toString();

  Future<void> background(
    RoutingBinding feed, {
    required RoutingSource? approved,
    required Future<bool> Function(int due) schedule,
  }) async {
    if (approved != null && (await source(feed)).uri != approved.uri) {
      throw RoutingImportIssue.outdated;
    }
    await db.transaction(() async {
      final all = await RoutingBindings.all(db);
      final current = all[feed.name];
      if (current == null ||
          current.id != feed.id ||
          current.hours != feed.hours ||
          current.consent != feed.consent) {
        throw RoutingImportIssue.outdated;
      }
      all[feed.name] = (
        name: current.name,
        id: current.id,
        hours: current.hours,
        checked: current.checked,
        state: current.state,
        consent: approved == null ? null : _consent(current, approved),
      );
      await RoutingBindings.put(db, all.values);
      // Без подтверждения Android разрешение не сохраняем. Для отзыва
      // достаточно самой БД, даже если ОС отказала в снятии задания.
      final due = RoutingBindings.nextBackground(all.values);
      var scheduled = false;
      try {
        scheduled = await schedule(due);
      } on Object {
        // Отзыв остаётся в силе даже без платформенного обработчика.
      }
      if (approved != null && !scheduled) throw RoutingImportIssue.storage;
    });
  }

  /// Согласие и сохранение правил — единое действие. После ошибки отката
  /// остаётся прежний указатель, новый секрет недоступен планировщику.
  Future<void> save(
    RoutingPlan plan,
    RoutingSource from, {
    required int hours,
    required RoutingBinding? expected,
    required bool replace,
    required bool apply,
    required Future<void> Function() invalidateProfile,
    required DateTime now,
    bool? applyAndroidDns,
  }) async {
    final name = replace ? plan.update?.name : plan.name;
    if (name == null ||
        name.toLowerCase() != plan.source.name?.toLowerCase() ||
        !RoutingBindings.intervals.contains(hours)) {
      throw RoutingImportIssue.invalid;
    }
    final id = _newId();
    final secret = RoutingBindings.secret(id);
    if (await store.contains(secret)) throw RoutingImportIssue.storage;
    try {
      await store.write(secret, from.uri.toString());
      if (await store.read(secret) != from.uri.toString()) {
        throw RoutingImportIssue.storage;
      }
      await db.transaction(() async {
        if ((await RoutingBindings.all(db))[name]?.id != expected?.id) {
          throw RoutingImportIssue.outdated;
        }
        await plan.save(
          db,
          apply: apply,
          applyAndroidDns: applyAndroidDns,
          replace: replace,
          invalidateProfile: invalidateProfile,
        );
        await RoutingBindings.detach(db, name: name);
        final current = await RoutingBindings.all(db);
        current[name] = (
          name: name,
          id: id,
          hours: hours,
          checked: now.millisecondsSinceEpoch,
          state: RoutingCheck.current,
          consent: null,
        );
        await RoutingBindings.put(db, current.values);
      });
    } on Object {
      try {
        await store.delete(secret);
      } on Object {
        // Без подтверждённой строки в БД по этому ключу нет запросов.
      }
      rethrow;
    }
    await collect();
  }

  Future<void> remove(RoutingBinding feed) async {
    await db.transaction(() async {
      await _ensure(feed);
      await RoutingBindings.detach(db, name: feed.name);
    });
    await collect();
  }

  /// При ошибке Keyring/Keystore повторяем удаление при следующем запуске.
  /// Удаляются только ключи выгруженных профилей, помеченные транзакцией.
  Future<void> collect() async {
    try {
      final pending = await RoutingBindings.obsolete(db);
      if (pending.isEmpty) return;
      final active = (await RoutingBindings.all(db)).values
          .map((v) => v.id)
          .toSet();
      final removed = <String>{};
      for (final id in pending.difference(active)) {
        await store.delete(RoutingBindings.secret(id));
        removed.add(id);
      }
      if (removed.isEmpty) return;
      await db.transaction(() async {
        final rest = (await RoutingBindings.obsolete(db))..removeAll(removed);
        if (rest.isEmpty) {
          await db.settingsDao.remove(RoutingBindings.retired);
        } else {
          await db.settingsDao.put(RoutingBindings.retired, rest.join(','));
        }
      });
    } on Object {
      // Не выдаём ошибку очистки за откат уже сохранённых правил.
    }
  }

  Future<void> check(
    RoutingBinding feed,
    RoutingRequest request, {
    required DateTime now,
    required bool Function() allowed,
    Future<bool> Function()? stillAllowed,
  }) async {
    if (!due(feed, now) || !allowed() || request.cancelled) return;
    var state = RoutingCheck.failed;
    try {
      final from = await source(feed);
      if (stillAllowed != null && !await stillAllowed() ||
          (await RoutingBindings.all(db))[feed.name] != feed ||
          !allowed() ||
          request.cancelled) {
        return;
      }
      final parsed = await request.load(from);
      if (!allowed() || request.cancelled) return;
      final preview = await RoutingPlan.preview(
        db,
        parsed,
        defaultName: feed.name,
        beforeName: feed.name,
        label: (_, i) => '$i',
      );
      final update = preview.update;
      if (update != null && update.name == feed.name) {
        final settings = await db.settingsDao.all();
        final dnsChanged =
            settings[SiteSelector.key] ==
                SiteSelector.encode(update.previous) &&
            AndroidDnsSettings.current(settings) != null &&
            parsed.androidDns?.bind(settings) !=
                settings[AndroidDnsSettings.imported];
        state = update.unchanged && !dnsChanged
            ? RoutingCheck.current
            : RoutingCheck.changed;
      }
    } on Object {
      // Только нейтральное состояние в БД. Причина может содержать URL.
    }
    if (!allowed() ||
        request.cancelled ||
        stillAllowed != null && !await stillAllowed()) {
      return;
    }
    await db.transaction(() async {
      final all = await RoutingBindings.all(db);
      if (all[feed.name] != feed || !allowed() || request.cancelled) return;
      all[feed.name] = (
        name: feed.name,
        id: feed.id,
        hours: feed.hours,
        checked: now.millisecondsSinceEpoch,
        state: state,
        consent: feed.consent,
      );
      await RoutingBindings.put(db, all.values);
    });
  }
}
