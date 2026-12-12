import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

String readQrImage(Uint8List bytes) {
  if (bytes.length > 16 * 1024 * 1024) throw const FormatException();
  final decoder = img.findDecoderForData(bytes);
  final info = decoder?.startDecode(bytes);
  if (info == null || info.width * info.height > 24000000) {
    throw const FormatException();
  }
  final frame = decoder!.decodeFrame(0);
  if (frame == null) throw const FormatException();
  final rgba = frame
      .convert(numChannels: 4)
      .getBytes(order: img.ChannelOrder.bgra);
  final source = RGBLuminanceSource(
    frame.width,
    frame.height,
    rgba.buffer.asInt32List(rgba.offsetInBytes, rgba.lengthInBytes ~/ 4),
  );
  // ZXing 0.2 передаёт UTF-8 как Int8List. Dart ожидает байты 0…255.
  final previous = CharacterSetECI.UTF8.encoding;
  try {
    CharacterSetECI.UTF8.encoding = const _QrUtf8();
    return QRCodeReader().decode(BinaryBitmap(HybridBinarizer(source))).text;
  } finally {
    CharacterSetECI.UTF8.encoding = previous;
  }
}

class _QrUtf8 extends Encoding {
  const _QrUtf8();
  @override
  String get name => 'utf-8';
  @override
  Converter<String, List<int>> get encoder => utf8.encoder;
  @override
  Converter<List<int>, String> get decoder => utf8.decoder;
  @override
  String decode(List<int> codeUnits) =>
      utf8.decode(Uint8List.fromList(codeUnits));
}

Uint8List drawQrImage(String text) {
  final matrix = Encoder.encode(
    text,
    ErrorCorrectionLevel.m,
    hints: EncodeHints()
      ..put(EncodeHintType.characterSet, CharacterSetECI.UTF8),
  ).matrix!;
  const scale = 5;
  final size = (matrix.width + 8) * scale;
  final image = img.Image(width: size, height: size);
  img.fill(image, color: img.ColorRgb8(255, 255, 255));
  final black = img.ColorRgb8(0, 0, 0);
  for (var y = 0; y < matrix.height; y++) {
    for (var x = 0; x < matrix.width; x++) {
      if (matrix.get(x, y) != 1) continue;
      final left = (x + 4) * scale;
      final top = (y + 4) * scale;
      img.fillRect(
        image,
        x1: left,
        y1: top,
        x2: left + scale - 1,
        y2: top + scale - 1,
        color: black,
      );
    }
  }
  return img.encodePng(image);
}
