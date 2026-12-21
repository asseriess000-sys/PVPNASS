import 'dart:io';

/// Параметры на границе Flutter и службы Android. Они не могут прийти
/// с подпиской или быть заменены настройками из её JSON.
abstract final class AndroidRuntime {
  static const memory = 'android.memory';
  static const tcp = 'android.tcp';
  static const udp = 'android.udp';
  static const routes = 'android.excludedRoutes';
  static const lan = 'android.excludeLan';
  static const wake = 'android.wake';
  static const screenStop = 'android.screenStop';
  static const tileDetails = 'android.tileDetails';
  static const memoryOptions = [0, 40, 60, 80, 100, 150];
  static const maxRoutes = 32;

  static int? parseFlowLimit(String raw) {
    if (!RegExp(r'^(0|[1-9][0-9]{0,4})$').hasMatch(raw)) return null;
    final value = int.parse(raw);
    return value <= 65535 ? value : null;
  }

  static List<String> parseRoutes(String raw) {
    final result = <String>{};
    var line = 0;
    for (final item in raw.split('\n')) {
      line++;
      final text = item.trim();
      if (text.isEmpty) continue;
      final route = _route(text);
      if (route == null) throw FormatException('route', null, line);
      result.add(route);
      if (result.length > maxRoutes) throw const FormatException('count');
    }
    return result.toList(growable: false);
  }

  static String? _route(String raw) {
    if (raw.length > 43) return null;
    final parts = raw.split('/');
    if (parts.length > 2) return null;
    final host = parts.first;
    final v6 = host.contains(':');
    if (v6) {
      if (!RegExp(r'^[0-9a-fA-F:]+$').hasMatch(host)) return null;
    } else {
      final octets = host.split('.');
      if (octets.length != 4 ||
          octets.any((s) => !RegExp(r'^(0|[1-9][0-9]{0,2})$').hasMatch(s))) {
        return null;
      }
    }
    final address = InternetAddress.tryParse(host);
    if (address == null) return null;
    final bytes = address.rawAddress;
    if ((bytes.length == 16) != v6 ||
        bytes.first == 0 ||
        (v6 ? bytes.first == 255 : bytes.first == 127 || bytes.first >= 224)) {
      return null;
    }
    final max = bytes.length * 8;
    final mask = parts.length == 1 ? '$max' : parts.last;
    final n = int.tryParse(mask);
    if (n == null || n < 8 || n > max || mask != '$n') return null;
    for (var i = n; i < max; i++) {
      if (bytes[i ~/ 8] & (128 >> (i % 8)) != 0) return null;
    }
    if (n >= max - 2) {
      final reserved = InternetAddress(v6 ? 'fdfe:dcba:9876::' : '172.19.0.0')
          .rawAddress;
      var overlap = bytes.last < 4;
      for (var i = 0; i < bytes.length - 1 && overlap; i++) {
        overlap = bytes[i] == reserved[i];
      }
      if (overlap) return null;
    }
    return '${InternetAddress.fromRawAddress(bytes).address}/$n';
  }

  static Map<String, Object> arguments(
    Map<String, String> settings, {
    required bool proxyOnly,
  }) {
    final mib = int.tryParse(settings[memory] ?? '0');
    final streams = parseFlowLimit(settings[tcp] ?? '0');
    final flows = parseFlowLimit(settings[udp] ?? '0');
    if (mib == null ||
        !memoryOptions.contains(mib) ||
        streams == null ||
        flows == null) {
      throw const FormatException();
    }
    final awake = settings[wake] == 'on';
    final stop = settings[screenStop] == 'on';
    if (!proxyOnly && awake && stop) throw const FormatException();
    return {
      'memoryLimit': mib,
      'tcpLimit': streams,
      'udpLimit': proxyOnly ? 0 : flows,
      if (!proxyOnly) ...{
        'wake': awake,
        'screenStop': stop,
        'excludeLan': settings[lan] == 'on',
        'excludedRoutes': parseRoutes(settings[routes] ?? ''),
      },
    };
  }
}
