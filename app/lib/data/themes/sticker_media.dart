import 'dart:io';
import 'dart:typed_data';

import 'package:pvpnass/data/themes/vector_validator.dart';

/// В теме храним очищенный вектор без внешних изображений, шрифтов и скриптов.
/// Не доверяем расширению файла, в том числе внутри резервной копии.
abstract final class VectorSticker {
  static const int maxFile = 192 * 1024;
  static const int _maxJson = 2 * 1024 * 1024;

  static bool matches(Uint8List data) =>
      data.length > 10 && data[0] == 0x1f && data[1] == 0x8b && data[2] == 8;

  static Future<Uint8List> unpack(Uint8List data) async {
    if (!matches(data) || data.length > maxFile) throw const FormatException();
    final bytes = BytesBuilder(copy: false);
    Stream<List<int>> chunks() async* {
      for (var start = 0; start < data.length; start += 1024) {
        yield Uint8List.sublistView(
          data,
          start,
          (start + 1024).clamp(0, data.length),
        );
      }
    }

    await for (final part in gzip.decoder.bind(chunks())) {
      if (bytes.length + part.length > _maxJson) throw const FormatException();
      bytes.add(part);
    }
    return bytes.takeBytes();
  }

  static Future<Uint8List> validatedJson(Uint8List data) async {
    try {
      final result = VectorValidator.validate(await unpack(data));
      if (result.length > _maxJson) throw const FormatException();
      return result;
    } on Object {
      throw const FormatException();
    }
  }

  static Future<({Uint8List json, Uint8List encoded})> prepare(
    Uint8List data,
  ) async {
    final json = await validatedJson(data);
    final encoded = Uint8List.fromList(gzip.encode(json));
    if (encoded.length > maxFile) throw const FormatException();
    return (json: json, encoded: encoded);
  }

  static Future<Uint8List> clean(Uint8List data) async =>
      (await prepare(data)).encoded;
}

/// Ограниченный зацикленный WebP. Читаем заголовки всех кадров до передачи
/// декодеру. Профили, авторство, координаты и произвольные блоки не переносим.
abstract final class LoopPicture {
  static const int maxFile = 8 * 1024 * 1024;
  static const maxSticker = 384;
  static const maxWallpaper = 960;
  static bool _tag(Uint8List b, int start, String text) {
    if (b.length < start + text.length) return false;
    for (var i = 0; i < text.length; i++) {
      if (b[start + i] != text.codeUnitAt(i)) return false;
    }
    return true;
  }

  static bool webp(Uint8List b) => _tag(b, 0, 'RIFF') && _tag(b, 8, 'WEBP');
  static bool matches(Uint8List b) =>
      webp(b) && b.length >= 30 && _tag(b, 12, 'VP8X') && b[20] & 2 != 0;
  static String? videoFormat(Uint8List b) {
    if (_tag(b, 0, 'GIF89a') || _tag(b, 0, 'GIF87a')) return 'gif';
    if (_tag(b, 4, 'ftyp')) return 'mov';
    if (b.length > 4 &&
        b[0] == 0x1a &&
        b[1] == 0x45 &&
        b[2] == 0xdf &&
        b[3] == 0xa3) {
      return 'matroska';
    }
    return null;
  }

  static Uint8List clean(Uint8List bytes, {required bool wallpaper}) {
    if (!matches(bytes) || bytes.length > maxFile) {
      throw const FormatException();
    }
    final data = ByteData.sublistView(bytes);
    int read(int p) => data.getUint32(p, Endian.little);
    int read24(int p) => bytes[p] + (bytes[p + 1] << 8) + (bytes[p + 2] << 16);
    if (read(4) + 8 != bytes.length || read(16) != 10) {
      throw const FormatException();
    }
    final w = read24(24) + 1;
    final h = read24(27) + 1;
    final limit = wallpaper ? maxWallpaper : maxSticker;
    if (w > limit || h > limit) throw const FormatException();
    final result = BytesBuilder(copy: false);
    final header = Uint8List.fromList(bytes.sublist(0, 30));
    header[20] &= 0x12;
    header.fillRange(21, 24, 0);
    result.add(header);
    var animated = false;
    var count = 0;
    var lengthMs = 0;
    var pos = 30;
    while (pos < bytes.length) {
      if (pos + 8 > bytes.length) throw const FormatException();
      final length = read(pos + 4);
      final end = pos + 8 + length;
      final next = end + (length & 1);
      if (next > bytes.length) throw const FormatException();
      if (_tag(bytes, pos, 'ANIM')) {
        if (animated || length != 6) throw const FormatException();
        animated = true;
        result
          ..add(Uint8List.sublistView(bytes, pos, end - 2))
          ..add([0, 0]);
      } else if (_tag(bytes, pos, 'ANMF')) {
        if (!animated || length < 24 || ++count > 120) {
          throw const FormatException();
        }
        final fw = read24(pos + 14) + 1;
        final fh = read24(pos + 17) + 1;
        if (fw + 2 * read24(pos + 8) > w || fh + 2 * read24(pos + 11) > h) {
          throw const FormatException();
        }
        var body = pos + 24;
        var hasImage = false;
        var hasAlpha = false;
        while (body < end) {
          if (body + 8 > end || hasImage) throw const FormatException();
          final n = read(body + 4);
          if (n == 0 || body + 8 + n > end) throw const FormatException();
          if (_tag(bytes, body, 'ALPH') && !hasAlpha) {
            hasAlpha = true;
          } else if (_tag(bytes, body, 'VP8 ') && n >= 10) {
            if (data.getUint16(body + 14, Endian.little) & 0x3fff != fw ||
                data.getUint16(body + 16, Endian.little) & 0x3fff != fh) {
              throw const FormatException();
            }
            hasImage = true;
          } else if (_tag(bytes, body, 'VP8L') && n >= 5 && !hasAlpha) {
            final wh = read(body + 9);
            if ((wh & 0x3fff) + 1 != fw || ((wh >> 14) & 0x3fff) + 1 != fh) {
              throw const FormatException();
            }
            hasImage = true;
          } else {
            throw const FormatException();
          }
          body += 8 + n + (n & 1);
        }
        if (!hasImage || body != end) throw const FormatException();
        final ms = read24(pos + 20).clamp(wallpaper ? 50 : 40, 1500);
        lengthMs += ms;
        if (lengthMs > 8000) throw const FormatException();
        final frame = Uint8List.fromList(bytes.sublist(pos, pos + 24));
        frame[20] = ms & 255;
        frame[21] = ms >> 8;
        frame[22] = 0;
        result
          ..add(frame)
          ..add(Uint8List.sublistView(bytes, pos + 24, next));
      } else if (!_tag(bytes, pos, 'EXIF') &&
          !_tag(bytes, pos, 'XMP ') &&
          !_tag(bytes, pos, 'ICCP')) {
        throw const FormatException();
      }
      pos = next;
    }
    if (count == 0) throw const FormatException();
    final out = result.takeBytes();
    ByteData.sublistView(out).setUint32(4, out.length - 8, Endian.little);
    return out;
  }
}
