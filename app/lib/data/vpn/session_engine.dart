import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

abstract interface class SessionEngine implements VpnEngine {
  static const probeLimit = 2;
  String? get sessionMode;
  bool? get profileRules;
  Future<int?> measure(ServerNodeRow row);
  void cancelMeasurements();
}

/// Скорость в КиБ/с округляется до нуля даже при успешном коротком ответе.
/// Смотрим только на накопленные байты текущего запуска. Ничего не посылаем.
class FirstReplyWatch {
  int? _started;
  int _lastSent = 0;
  int _lastSecond = 0;

  void reset() {
    _started = null;
    _lastSent = 0;
    _lastSecond = 0;
  }

  bool sample({
    required int seconds,
    required int? sent,
    required int? received,
  }) {
    if (seconds < 0 || sent == null || sent <= 0 || received != 0) {
      reset();
      return false;
    }
    if (seconds < _lastSecond || sent < _lastSent) reset();
    _lastSecond = seconds;
    _lastSent = sent;
    _started ??= seconds;
    return seconds - _started! >= 8;
  }
}
