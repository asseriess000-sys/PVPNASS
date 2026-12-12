import 'package:pvpnass/data/db/app_database.dart';

/// Сохраняем один набор условий для всех строк. Сравнивать времена
/// первого запроса с прогретыми соединениями в рекомендациях нельзя.
abstract final class ProbeSettings {
  static const mode = 'ping.mode';
  static const samples = 'ping.samples';
  static const timeout = 'ping.timeout';
  static const Set<String> keys = {mode, samples, timeout};
  static const counts = [1, 3, 5];
  static const seconds = [5, 10, 20];

  static Future<({String mode, int samples, int timeout})> read(
    AppDatabase db,
  ) async {
    final values = await db.settingsDao.all();
    int pick(String key, List<int> options) {
      final n = int.tryParse(values[key] ?? '');
      return n != null && options.contains(n) ? n : options[1];
    }

    return (
      mode: values[mode] == 'fresh' ? 'fresh' : 'keepAlive',
      samples: pick(samples, counts),
      timeout: pick(timeout, seconds),
    );
  }

  static Future<void> save(AppDatabase db, String key, String value) =>
      db.transaction(() async {
        if (await db.settingsDao.get(key) == value) return;
        await db.settingsDao.put(key, value);
        await db.serverNodesDao.clearDelays();
      });
}
