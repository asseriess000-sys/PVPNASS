import 'dart:convert';
import 'dart:typed_data';

/// Не подставляем U+FFFD вместо повреждённого байта в адресе или пароле.
abstract final class SubscriptionText {
  static String decode(Uint8List bytes, {String? charset}) {
    final encoding = charset?.trim().toLowerCase().replaceAll('_', '-');
    if (bytes.length >= 2) {
      final bom = (bytes[0] << 8) | bytes[1];
      if (bom == 0xfffe || bom == 0xfeff) {
        return _utf16(bytes, 2, bom == 0xfffe);
      }
    }
    if (encoding == 'utf-16le' || encoding == 'utf-16be') {
      return _utf16(bytes, 0, encoding == 'utf-16le');
    }
    if (encoding == 'iso-8859-1' || encoding == 'latin1') {
      // Многие серверы по умолчанию объявляют Latin-1 даже для UTF-8.
      try {
        return utf8.decode(bytes);
      } on FormatException {
        return latin1.decode(bytes);
      }
    }
    return utf8.decode(bytes);
  }

  static String _utf16(Uint8List bytes, int offset, bool little) {
    if (bytes.length.isOdd) throw const FormatException();
    final data = ByteData.sublistView(bytes);
    final units = Uint16List((bytes.length - offset) ~/ 2);
    var pair = false;
    for (var i = 0; i < units.length; i++) {
      final unit = data.getUint16(
        offset + 2 * i,
        little ? Endian.little : Endian.big,
      );
      if (pair != (unit >= 0xdc00 && unit <= 0xdfff)) {
        throw const FormatException();
      }
      pair = unit >= 0xd800 && unit <= 0xdbff;
      units[i] = unit;
    }
    if (pair) throw const FormatException();
    return String.fromCharCodes(units);
  }
}
