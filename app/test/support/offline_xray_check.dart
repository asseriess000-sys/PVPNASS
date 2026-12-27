import 'package:pvpnass/data/parsers/json_utils.dart';

/// Выбор команды зависит от итогового конфига, включая дополнительные выходы
/// панели. Загрузка TUN или WireGuard через run -test может создать адаптер.
List<String> offlineXrayCheck(Map<String, Object?> config, String path) {
  for (final section in ['inbounds', 'outbounds']) {
    for (final entry in Json.list(config[section]) ?? const <Object?>[]) {
      final protocol = Json.string(Json.map(entry)?['protocol'])?.toLowerCase();
      if (protocol == 'tun' || protocol == 'wireguard') {
        return ['convert', 'pb', '-outpbfile', '$path.pb', path];
      }
    }
  }
  return ['run', '-test', '-c', path];
}
