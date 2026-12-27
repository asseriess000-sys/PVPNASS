import 'dart:io';

/// Для загрузки списков и для адресов, которые предлагает внешний профиль.
/// Не меняет поддержку частных адресов серверов при ручном подключении.
abstract final class PublicIp {
  static bool v4(InternetAddress address) {
    if (address.type != InternetAddressType.IPv4) return false;
    final [a, b, c, _] = address.rawAddress;
    return !(a == 0 ||
        a == 10 ||
        a == 127 ||
        a >= 224 ||
        a == 100 && b >= 64 && b < 128 ||
        a == 169 && b == 254 ||
        a == 172 && b >= 16 && b < 32 ||
        a == 192 &&
            (b == 168 ||
                b == 0 && (c == 0 || c == 2) ||
                b == 31 && c == 196 ||
                b == 52 && c == 193 ||
                b == 88 && c == 99 ||
                b == 175 && c == 48) ||
        a == 198 && (b == 18 || b == 19 || b == 51 && c == 100) ||
        a == 203 && b == 0 && c == 113);
  }

  /// Только литерал адреса. Исключены служебные сети, документация,
  /// переходные механизмы 6to4, IPv4-mapped и адреса с указанием интерфейса.
  static String? literal(String text) {
    if (text.isEmpty ||
        text.length > 39 ||
        !RegExp(r'^[0-9a-fA-F.:]+$').hasMatch(text)) {
      return null;
    }
    final address = InternetAddress.tryParse(text);
    if (address == null) return null;
    final normalized = InternetAddress.fromRawAddress(address.rawAddress)
        .address;
    if (address.type == InternetAddressType.IPv4) {
      return v4(address) && text == normalized ? normalized : null;
    }
    final b = address.rawAddress;
    if (text.contains('.') ||
        b[0] & 0xe0 != 0x20 ||
        b[0] == 0x20 &&
            (b[1] == 2 ||
                b[1] == 1 && (b[2] <= 1 || b[2] == 0xd && b[3] == 0xb8)) ||
        b[0] == 0x3f && b[1] == 0xff && b[2] < 0x10) {
      return null;
    }
    return normalized;
  }
}
