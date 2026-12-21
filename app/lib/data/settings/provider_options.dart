import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/import/manual_profile_codec.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/data/settings/site_selectors.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

part 'provider_routes.dart';

/// У двух одинаковых ссылок могут быть разные настройки. Храним только
/// явные значения по id строки. Остальные каждый раз берём из общих.
abstract final class ProviderOptions {
  static String key(int id) => 'subs.provider.$id';
  static const profile = 'vpn.routingProfile';
  static String detachedKey(int id) => 'subs.routingDetached.$id';
  static final _id = RegExp(r'^subs\.provider\.([1-9][0-9]{0,17})$');
  static int? idFor(String key) {
    final match = _id.firstMatch(key);
    return match == null ? null : int.tryParse(match[1]!);
  }

  static const Set<String> switches = {
    'subs.startup',
    'subs.notify',
    'subs.pingStart',
    'subs.pingRefresh',
    'vpn.autoConnect',
    'ui.hiddenHome',
    'ui.keepExpanded',
    'ui.compactPower',
    ProbeSettings.showTime,
    'vpn.customRouting',
  };

  static const Set<String> fields = {
    ...switches,
    profile,
    'subs.interval',
    'subs.timeout',
    'vpn.startChoice',
    'ping.method',
    'ping.service',
    'ping.display',
    'dns.remote',
  };

  static const Set<String> _affectDelay = {
    profile,
    'ping.method',
    'ping.service',
    'dns.remote',
    'vpn.customRouting',
  };
  static const Set<String> _portable = {
    profile,
    'subs.interval',
    'subs.notify',
    'subs.timeout',
    'ui.hiddenHome',
    'ui.keepExpanded',
    'ui.compactPower',
    'ping.method',
    'ping.service',
    'ping.display',
    ProbeSettings.showTime,
    'vpn.customRouting',
  };

  static bool _number(String text, int min, int max) {
    final n = int.tryParse(text);
    return n != null && n >= min && n <= max && n.toString() == text;
  }

  static bool validDns(String raw) {
    if (raw.isEmpty ||
        raw.length > 8192 ||
        raw.contains(RegExp(r'[\x00-\x09\x0b-\x1f\x7f]'))) {
      return false;
    }
    final entries = raw.split('\n');
    return entries.length <= 16 &&
        entries.every((item) {
          final text = item.trim();
          if (text.isEmpty || text.contains(RegExp(r'[\s\\%@]'))) return false;
          if (InternetAddress.tryParse(text) != null) return true;
          if (RegExp(r'://[^/]*:0*(?:/|$)|/\.{1,2}(?:/|$)').hasMatch(text)) {
            return false;
          }
          final uri = Uri.tryParse(text);
          if (uri == null ||
              !{'https', 'tls', 'tcp', 'udp'}.contains(uri.scheme) ||
              uri.userInfo.isNotEmpty ||
              uri.hasFragment ||
              uri.hasQuery ||
              uri.host.isEmpty ||
              uri.host.length > 253 ||
              (uri.hasPort && (uri.port < 1 || uri.port > 65535)) ||
              (uri.scheme != 'https' && uri.path.isNotEmpty)) {
            return false;
          }
          return InternetAddress.tryParse(uri.host) != null ||
              (uri.host.contains('.') &&
                  !RegExp(r'^[0-9.]+$').hasMatch(uri.host) &&
                  uri.host
                      .split('.')
                      .every(
                        RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$')
                            .hasMatch,
                      ));
        });
  }

  static bool valid(String field, String value) {
    if (switches.contains(field)) return value == 'on' || value == 'off';
    return switch (field) {
      profile => SelectorProfiles.validName(value) && value == value.trim(),
      'subs.interval' =>
        const {'off', 'auto', '30m'}.contains(value) || _number(value, 1, 730),
      'subs.timeout' => _number(value, 5, 60),
      'vpn.startChoice' => const {'last', 'fastest', 'random'}.contains(value),
      'ping.method' => ProbeSettings.methods.contains(value),
      'ping.service' =>
        ProbeSettings.services.contains(value) ||
            ProbeSettings.validTarget(value),
      ProbeSettings.display => ProbeSettings.displays.contains(value),
      'dns.remote' => validDns(value),
      _ => false,
    };
  }

  static Map<String, String> decodeChecked(String? raw) {
    if (raw == null) return {};
    if (raw.length > 16384) throw const FormatException();
    var fields = 0;
    final Object? data = jsonDecode(
      raw,
      reviver: (key, value) {
        if (key is String) fields++;
        return value;
      },
    );
    if (data is! Map<String, Object?> || fields != data.length) {
      throw const FormatException();
    }
    final values = <String, String>{};
    for (final item in data.entries) {
      final value = item.value;
      if (value is! String) throw const FormatException();
      if (item.key == 'dns.remote' && value.trim().isEmpty) continue;
      if (!valid(item.key, value)) throw const FormatException();
      values[item.key] = value;
    }
    return values;
  }

  static Map<String, String> decode(String? raw) {
    try {
      return decodeChecked(raw);
    } on FormatException {
      return {};
    }
  }

  static String encode(Map<String, String> values) =>
      jsonEncode(decodeChecked(jsonEncode(values)));

  static Map<String, String> effective(Map<String, String> settings, int? id) =>
      {...settings, if (id != null) ...decode(settings[key(id)])};

  /// Мастер сохраняет обычный HTTP-сервер в формате Xray JSON. Это
  /// транспортная запись без собственной маршрутизации. Отличаем её по
  /// локальному происхождению, явной метке и точному набору полей.
  static Map<String, String> forNodeConnection(
    Map<String, String> settings,
    int? id,
    ServerNode node,
  ) {
    final manual =
        id == null &&
        node is XrayJsonNode &&
        ManualProfileCodec.simpleHttp(node) != null;
    return forConnection(
      manual ? {...settings, 'vpn.useProfileRules': 'off'} : settings,
      id,
      providerJson: node is XrayJsonNode && !manual,
    );
  }

  /// Настоящее подключение и просмотр конфигурации используют один снимок.
  /// Пинг и оформление не читают и не разбирают библиотеку профилей.
  static Map<String, String> forConnection(
    Map<String, String> settings,
    int? id, {
    required bool providerJson,
  }) {
    final Map<String, String> own;
    try {
      own = id == null ? {} : decodeChecked(settings[key(id)]);
    } on FormatException {
      // Повреждённая привязка не должна включить общий прямой выход.
      return ProviderRoutes.paused(settings);
    }
    final effective = {...settings, ...own};
    if (effective[SelectorPolicies.enabledKey] == 'off') {
      return ProviderRoutes.paused(effective);
    }
    final name = own[profile];
    if (name == null ||
        providerJson && settings['vpn.useProfileRules'] != 'off') {
      return effective;
    }
    final chosen = ProviderRoutes.read(settings, name);
    return {
      ...effective,
      SiteSelector.key: chosen.encoded,
      SelectorPolicies.directKey: chosen.policy.direct ? 'on' : 'off',
      SelectorPolicies.strategyKey: chosen.policy.strategy.name,
    };
  }

  /// Место подписки задаёт sortOrder, а порядок внутри её блока — панель.
  /// При рассинхронизации двух потоков сохраняем ещё не известные узлы.
  static Iterable<T> ordered<T>(
    Iterable<T> items,
    Iterable<SubscriptionRow> sources,
    int? Function(T) id,
  ) sync* {
    final buckets = <int?, List<T>>{};
    for (final item in items) {
      (buckets[id(item)] ??= []).add(item);
    }
    if (buckets.remove(null) case final manual?) yield* manual;
    for (final source in sources) {
      if (buckets.remove(source.id) case final group?) yield* group;
    }
    for (final group in buckets.values) {
      yield* group;
    }
  }

  /// Адреса DNS и проверки, автозапуск, выбор узла и автоматические
  /// запросы остаются локальными. Файл не может включить их на новом ПК.
  static Map<String, String> portable(Map<String, String> values) => {
    for (final entry in values.entries)
      if (_portable.contains(entry.key) &&
          (entry.key != ProbeSettings.service ||
              ProbeSettings.services.contains(entry.value)))
        entry.key: entry.value,
  };

  static Duration? interval(String? value) {
    if (value == '30m') return const Duration(minutes: 30);
    if (value == null || !_number(value, 1, 730)) return null;
    return Duration(hours: int.parse(value));
  }

  static Duration? timeout(Map<String, String> settings, int? id) {
    final seconds = effective(settings, id)['subs.timeout'];
    if (seconds == null || !valid('subs.timeout', seconds)) return null;
    return Duration(seconds: int.parse(seconds));
  }

  /// Даже когда общий режим ручной, отдельный источник может иметь своё
  /// расписание. Окончательная проверка выполняется по каждой живой строке.
  static bool automatic(Map<String, String> settings) =>
      settings['subs.interval'] != 'off' ||
      settings.entries.any(
        (item) =>
            idFor(item.key) != null &&
            (decode(item.value)['subs.interval'] ?? 'off') != 'off',
      );

  static bool onLaunch(Map<String, String> settings) {
    bool check(Map<String, String> prefs) =>
        prefs['subs.interval'] != 'off' && prefs['subs.startup'] == 'on';
    if (check(settings)) return true;
    for (final k in settings.keys) {
      final id = idFor(k);
      if (id != null && check(effective(settings, id))) return true;
    }
    return false;
  }

  static Set<String> _watched(int id) => {
    ...fields,
    key(id),
    detachedKey(id),
    SelectorProfiles.key,
    SelectorPolicies.key,
    SelectorPolicies.strategyKey,
    SiteSelector.key,
    'vpn.routing',
    'vpn.defaultDirect',
    'vpn.useProfileRules',
    'dns.useProfile',
  };

  static Stream<Map<String, String>> watch(AppDatabase db, int id) =>
      (db.select(db.appSettings)..where((item) => item.key.isIn(_watched(id))))
          .watch()
          .map((rows) => {for (final row in rows) row.key: row.value})
          .distinct(mapEquals);

  /// Проверяем, что предпросмотр относится к прежней подписке и значения
  /// не изменились в другом окне. Обновление списка не меняет адрес ссылки.
  static Future<void> save(
    AppDatabase db,
    SubscriptionRow source, {
    required String? previous,
    required Map<String, String> overrides,
    required Future<void> Function() invalidateProfile,
    Map<String, String>? expected,
    ProviderRouteReview? reviewed,
  }) async {
    final next = decodeChecked(jsonEncode(overrides));
    final encoded = next.isEmpty ? null : jsonEncode(next);
    await db.transaction(() async {
      final id = source.id;
      final current = await db.subscriptionsDao.byId(id);
      final raw = await db.settingsDao.get(key(id));
      if (expected != null) {
        final rows = await (db.select(
          db.appSettings,
        )..where((item) => item.key.isIn(_watched(id)))).get();
        if (!mapEquals({
          for (final row in rows) row.key: row.value,
        }, expected)) {
          throw const FormatException();
        }
      }
      if (current == null ||
          current.urlSecretKey != source.urlSecretKey ||
          raw != previous) {
        throw const FormatException();
      }
      if (raw == encoded) return;
      final before = decode(raw);
      final routesChanged =
          before[profile] != next[profile] ||
          before[SelectorPolicies.enabledKey] !=
              next[SelectorPolicies.enabledKey];
      final name = next[profile];
      if (routesChanged &&
          name != null &&
          (before[profile] != name ||
              (next[SelectorPolicies.enabledKey] ??
                      await db.settingsDao.get(SelectorPolicies.enabledKey)) !=
                  'off')) {
        if (reviewed == null || reviewed.name != name) {
          throw const FormatException();
        }
        await reviewed.verify(db);
      }
      if (routesChanged || next.isEmpty) {
        await db.settingsDao.remove(detachedKey(id));
      }
      if (encoded == null) {
        await db.settingsDao.remove(key(id));
      } else {
        await db.settingsDao.put(key(id), encoded);
      }
      final changed = _affectDelay.any((field) => before[field] != next[field]);
      if (changed) await ProviderRoutes.clearDelays(db, id);
      await invalidateProfile();
      if (changed) db.serverNodesDao.invalidateMeasurements(id);
    });
  }
}
