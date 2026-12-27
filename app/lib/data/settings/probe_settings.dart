import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/provider_options.dart';

typedef ProbeOptions = ({
  String method,
  String service,
  String mode,
  int samples,
  int timeout,
});

/// Метод и адрес можно изменить для отдельной подписки. Число проб и
/// использование прогретого соединения остаются общими для всех строк.
abstract final class ProbeSettings {
  static const method = 'ping.method';
  static const service = 'ping.service';
  // Пятый пункт Android меняет только представление полученного GET.
  // В канал измерений это значение передавать нельзя.
  static const httpEstimate = 'httpEstimate';
  static const methods = ['GET', 'HEAD', 'TCP', 'ICMP'];
  static bool validMethod(String value) =>
      methods.contains(value) ||
      value == httpEstimate && defaultTargetPlatform == TargetPlatform.android;
  static const services = ['google', 'cloudflare', 'apple'];
  static const modes = ['keepAlive', 'fresh', 'double'];
  static const mode = 'ping.mode';
  static const samples = 'ping.samples';
  static const timeout = 'ping.timeout';
  static const display = 'ping.display';
  static const displays = ['time', 'bars', 'both', 'dot', 'check'];
  static const showTime = 'ping.showTime';
  static bool validTarget(String text) {
    if (text.length > 512 ||
        !text.startsWith('https://') ||
        !RegExp(r'^https://[a-z0-9.-]+(?:/[a-zA-Z0-9/._~-]*)?$')
            .hasMatch(text)) {
      return false;
    }
    final host = Uri.tryParse(text)?.host;
    return host != null &&
        host.length <= 253 &&
        RegExp(r'^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$')
            .hasMatch(host) &&
        ![
          '.local',
          '.lan',
          '.internal',
          '.localhost',
          '.home.arpa',
        ].any(host.endsWith);
  }

  // Смена внешнего вида не должна стирать замер или прерывать текущую серию.
  static const Set<String> keys = {method, service, mode, samples, timeout};
  static const counts = [1, 3, 5];
  static const seconds = [5, 10, 20];

  static Future<ProbeOptions> read(
    AppDatabase db, {
    int? subscriptionId,
  }) async => (await selection(db, subscriptionId: subscriptionId)).request;

  /// Снимок для проверки отмены. Переключение между GET и оценкой
  /// инвалидирует результат даже при одинаковых параметрах запроса.
  static Future<({ProbeOptions request, bool estimate})> selection(
    AppDatabase db, {
    int? subscriptionId,
  }) async {
    // У каждой пробы два чтения. Не загружаем многомегабайтные наборы
    // маршрутов, оформление и параметры соседних подписок.
    final relevant = {
      ...keys,
      if (subscriptionId != null) ProviderOptions.key(subscriptionId),
    };
    final rows = await (db.select(
      db.appSettings,
    )..where((s) => s.key.isIn(relevant))).get();
    final values = ProviderOptions.effective({
      for (final row in rows) row.key: row.value,
    }, subscriptionId);
    int pick(String key, List<int> options) {
      final n = int.tryParse(values[key] ?? '');
      return n != null && options.contains(n) ? n : options[1];
    }

    final target = values[service] ?? '';
    final budget = int.tryParse(values[timeout] ?? '') ?? 10;
    final chosen = values[method];
    final estimate = chosen == httpEstimate && validMethod(httpEstimate);
    final request = (
      method: estimate
          ? 'GET'
          : methods.where((s) => s == chosen).firstOrNull ?? methods.first,
      service: services.contains(target) || validTarget(target)
          ? target
          : services.first,
      mode: modes.where((s) => s == values[mode]).firstOrNull ?? modes.first,
      samples: pick(samples, counts),
      timeout: budget >= 1 && budget <= 20 ? budget : 10,
    );
    return (request: request, estimate: estimate);
  }

  static Future<void> save(AppDatabase db, String key, String value) =>
      db.transaction(() async {
        if (await db.settingsDao.get(key) == value) return;
        await db.settingsDao.put(key, value);
        await db.serverNodesDao.clearDelays();
      });
}
