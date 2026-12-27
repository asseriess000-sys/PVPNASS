import 'dart:convert';

import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';

/// Подсказки основной HTTPS-подписки. Храним только порядок и целые часы.
/// Любые сетевые адреса, службы, секреты и разрешения сюда не попадают.
final class ProviderDefaults {
  const ProviderDefaults._(this.sort, this.hours);

  static const prefix = 'provider.defaults.';
  static String key(int id) => '$prefix$id';
  final ServerSort? sort;
  final int? hours;

  static ProviderDefaults? fromHeaders(String? order, String? interval) {
    final sort = ServerSort.fromHeader(order);
    final raw = interval?.trim();
    final count = raw == null ? null : int.tryParse(raw);
    final hours =
        count == null || count.toString() != raw || count < 1 || count > 168
        ? null
        : count;
    return sort == null && hours == null
        ? null
        : ProviderDefaults._(sort, hours);
  }

  String encode() => jsonEncode({
    if (sort != null) 'sort': sort!.value,
    if (hours != null) 'hours': hours,
  });

  static ProviderDefaults? decode(String? value) {
    if (value == null || value.length > 64) return null;
    try {
      final result = jsonDecode(value);
      if (result is! Map<String, Object?>) return null;
      final order = result['sort'];
      final interval = result['hours'];
      final sort = order is String ? ServerSort.parse(order) : null;
      final hours = interval is int && interval > 0 && interval <= 168
          ? interval
          : null;
      if (sort == null && hours == null) return null;
      final checked = ProviderDefaults._(sort, hours);
      return checked.encode() == value ? checked : null;
    } on FormatException {
      return null;
    }
  }

  /// Одно подтверждение относится к одному значению и одному снимку.
  /// Старое окно не меняет обновлённые подсказки или личные настройки.
  Future<void> pin(
    AppDatabase db,
    SubscriptionRow source, {
    required bool interval,
    required Map<String, String> settings,
    required String? personalOrder,
    required String? globalOrder,
  }) => db.transaction(() async {
    final id = source.id;
    final personal = ServerSort.forSubscription(id);
    if (await db.subscriptionsDao.byId(id) != source ||
        await db.settingsDao.get(key(id)) != encode()) {
      throw const FormatException();
    }
    if (!interval) {
      if (sort == null ||
          await db.settingsDao.get(personal) != personalOrder ||
          await db.settingsDao.get(ServerSort.key) != globalOrder) {
        throw const FormatException();
      }
      await db.settingsDao.put(personal, sort!.value);
      return;
    }
    final raw = settings[ProviderOptions.key(id)];
    final own = ProviderOptions.decodeChecked(raw);
    final current = own['subs.interval'] ?? settings['subs.interval'] ?? 'auto';
    if (hours == null ||
        current == 'off' ||
        !ProviderOptions.valid('subs.interval', current)) {
      throw const FormatException();
    }
    await ProviderOptions.save(
      db,
      source,
      expected: settings,
      previous: raw,
      overrides: {...own, 'subs.interval': hours.toString()},
      // Меняется только срок, без переподключения или пересборки VPN.
      invalidateProfile: () async {},
    );
  });
}
