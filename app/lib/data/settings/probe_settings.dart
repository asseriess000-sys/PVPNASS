import 'package:pvpnass/data/db/app_database.dart';

typedef ProbeOptions = ({
  String method,
  String service,
  String mode,
  int samples,
  int timeout,
});

/// Сохраняем один набор условий для всех строк. Сравнивать времена
/// первого запроса с прогретыми соединениями в рекомендациях нельзя.
abstract final class ProbeSettings {
  static const method = 'ping.method';
  static const service = 'ping.service';
  static const methods = ['GET', 'HEAD', 'TCP', 'ICMP'];
  static const services = ['google', 'cloudflare', 'apple'];
  static const modes = ['keepAlive', 'fresh', 'double'];
  static const mode = 'ping.mode';
  static const samples = 'ping.samples';
  static const timeout = 'ping.timeout';
  static const Set<String> keys = {method, service, mode, samples, timeout};
  static const counts = [1, 3, 5];
  static const seconds = [5, 10, 20];

  static Future<ProbeOptions> read(AppDatabase db) async {
    final values = await db.settingsDao.all();
    int pick(String key, List<int> options) {
      final n = int.tryParse(values[key] ?? '');
      return n != null && options.contains(n) ? n : options[1];
    }

    return (
      method:
          methods.where((s) => s == values[method]).firstOrNull ??
          methods.first,
      service:
          services.where((s) => s == values[service]).firstOrNull ??
          services.first,
      mode: modes.where((s) => s == values[mode]).firstOrNull ?? modes.first,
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
