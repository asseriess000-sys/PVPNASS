import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pvpnass/data/parsers/text_codecs.dart';

/// Сжатие поддерживается только для читаемого текста карточки подписки.
/// Никогда не распаковываем так адреса, команды, правила или идентификаторы.
abstract final class HeaderText {
  static const _max = 8192;
  static final _gzip = RegExp(
    '^(?:base64:gzip:|gzip:(?:base64:)?)',
    caseSensitive: false,
  );

  static String? decode(String raw) {
    final text = raw.trim();
    final prefix = _gzip.matchAsPrefix(text);
    if (prefix == null) return TextCodecs.decodeHeaderValue(text);
    if (text.length > _max) return null;
    final bytes = TextCodecs.base64Bytes(text.substring(prefix.end));
    if (bytes == null ||
        bytes.length < 18 ||
        bytes[0] != 0x1f ||
        bytes[1] != 0x8b ||
        bytes[2] != 8) {
      return null;
    }
    // Размер в конце потока нужен для раннего отказа, но доверять ему
    // нельзя. Проверяем фактический объём по мере распаковки.
    final expected = ByteData.sublistView(
      Uint8List.fromList(bytes),
      bytes.length - 4,
    ).getUint32(0, Endian.little);
    if (expected < 1 || expected > _max) return null;
    final output = _LimitedOutput(expected);
    try {
      final sink = gzip.decoder.startChunkedConversion(output);
      for (var start = 0; start < bytes.length;) {
        final end = (start + 64).clamp(0, bytes.length);
        sink.addSlice(bytes, start, end, end == bytes.length);
        start = end;
      }
      if (output.data.length != expected) return null;
      final decoded = utf8.decode(output.data.takeBytes()).trim();
      if (decoded.isEmpty ||
          decoded.contains(RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]')) ||
          _gzip.hasMatch(decoded)) {
        return null;
      }
      return decoded;
    } on Object {
      // Повреждённые или слишком большие данные не должны ломать
      // загрузку всей подписки. Ошибку декодера наружу не передаём.
      return null;
    }
  }
}

final class _LimitedOutput extends ByteConversionSink {
  _LimitedOutput(this.limit);
  final int limit;
  final data = BytesBuilder();
  @override
  void add(List<int> chunk) {
    if (chunk.length > limit - data.length) throw const FormatException();
    data.add(chunk);
  }

  @override
  void close() {}
}
