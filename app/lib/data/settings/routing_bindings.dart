import 'dart:convert';

import 'package:pvpnass/data/db/app_database.dart';

enum RoutingCheck { current, changed, failed }

/// Открытая часть привязки. Адрес живёт отдельно в SecureStore, в архив он
/// не попадает. Случайный id меняется при каждом новом разрешении.
typedef RoutingBinding = ({
  String name,
  String id,
  int hours,
  int checked,
  RoutingCheck state,
  String? consent,
});

extension RoutingSchedule on RoutingBinding {
  bool get background => consent != null;
  int get next => checked + Duration(hours: hours).inMilliseconds;
}

abstract final class RoutingBindings {
  static const key = 'routing.sources.v1';
  static const retired = 'routing.sources.retired';
  static const intervals = [12, 24, 72, 168];
  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static final _consent = RegExp(r'^[0-9a-f]{64}$');

  static String secret(String id) => 'pvpnass.routing.$id.url';

  static Map<String, RoutingBinding> decode(String? raw) {
    if (raw == null) return {};
    if (raw.length > 8192) throw const FormatException();
    final entries = jsonDecode(raw);
    if (entries is! List<Object?> || entries.length > 12) {
      throw const FormatException();
    }
    final result = <String, RoutingBinding>{};
    final ids = <String>{};
    for (final item in entries) {
      if (item case [
        final String name,
        final String id,
        final int hours,
        final int checked,
        final String state,
        ...final extra,
      ]) {
        final status = RoutingCheck.values
            .where((v) => v.name == state)
            .firstOrNull;
        if (name.isEmpty ||
            name.length > 64 ||
            result.containsKey(name) ||
            !ids.add(id) ||
            !_id.hasMatch(id) ||
            !intervals.contains(hours) ||
            checked < 0 ||
            checked > 8640000000000000 ||
            status == null ||
            extra.isNotEmpty &&
                (extra.length != 1 ||
                    extra.first is! String ||
                    !_consent.hasMatch(extra.first! as String))) {
          throw const FormatException();
        }
        result[name] = (
          name: name,
          id: id,
          hours: hours,
          checked: checked,
          state: status,
          // Старые записи из пяти полей разрешают только открытое окно.
          consent: extra.firstOrNull as String?,
        );
      } else {
        throw const FormatException();
      }
    }
    return result;
  }

  static Future<Map<String, RoutingBinding>> all(AppDatabase db) async =>
      decode(await db.settingsDao.get(key));

  static int nextBackground(Iterable<RoutingBinding> feeds) {
    var next = 0;
    for (final feed in feeds) {
      if (feed.background && (next == 0 || feed.next < next)) next = feed.next;
    }
    return next;
  }

  static Future<void> put(
    AppDatabase db,
    Iterable<RoutingBinding> values,
  ) async {
    if (values.isEmpty) return await db.settingsDao.remove(key);
    final raw = jsonEncode([
      for (final v in values)
        [v.name, v.id, v.hours, v.checked, v.state.name, ?v.consent],
    ]);
    decode(raw);
    await db.settingsDao.put(key, raw);
  }

  static Future<Set<String>> obsolete(AppDatabase db) async {
    final raw = await db.settingsDao.get(retired);
    if (raw == null) return {};
    if (raw.length > 16384) throw const FormatException();
    final ids = raw.split(',');
    if (!ids.every(_id.hasMatch)) throw const FormatException();
    return ids.toSet();
  }

  /// Выполняется в транзакции изменения/удаления набора или восстановления
  /// архива. До фиксации транзакции секрет удалять нельзя из-за отката.
  static Future<void> detach(AppDatabase db, {String? name}) async {
    final index = await all(db);
    if (index.isEmpty || name != null && !index.containsKey(name)) return;
    final pending = await obsolete(db);
    for (final v in index.values) {
      if (name == null || v.name == name) pending.add(v.id);
    }
    await db.settingsDao.put(retired, pending.join(','));
    await put(db, index.values.where((v) => name != null && v.name != name));
  }
}
