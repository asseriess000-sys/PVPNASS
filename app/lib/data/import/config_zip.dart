import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/import/node_package.dart';
import 'package:pvpnass/data/parsers/subscription_text.dart';

/// Android. Один выбранный пользователем ZIP 2.0 с файлами верхнего
/// уровня. Имена используются только для проверки. Извлечения на диск нет.
abstract final class ConfigZip {
  static bool matches(Uint8List file) =>
      file.length >= 4 &&
      ByteData.sublistView(file).getUint32(0, Endian.little) == 0x04034b50;

  static ImportResult preview(Uint8List file) {
    try {
      final links = <String, SubscriptionLink>{};
      final nodes = NodePackage();
      for (final bytes in _Zip(file).files()) {
        final text = SubscriptionText.decode(bytes);
        switch (ImportService.analyze(text)) {
          case ImportSubscriptions(links: final found):
            if (!nodes.isEmpty) throw const FormatException();
            for (final link in found) {
              if (Uri.parse(link.url).scheme != 'https') {
                throw const FormatException();
              }
              links[link.url] = link;
              if (links.length > 16) throw const FormatException();
            }
          case final ImportNodes data:
            if (links.isNotEmpty) throw const FormatException();
            nodes.add(data);
          case ImportFailure():
            throw const FormatException();
        }
      }
      // Запросы разрешает только обычный экран подтверждения с доменами.
      return links.isEmpty
          ? nodes.preview()
          : ImportSubscriptions(links.values.toList());
    } on Object {
      // Ошибки кодировки, zlib и парсера могут содержать часть исходника.
      throw const FormatException();
    }
  }
}

/// Ограниченное подмножество PKWARE APPNOTE §4.3. Сверяем локальную
/// запись с оглавлением и требуем непрерывное расположение файлов.
/// ZIP64, шифрование, многотомные файлы и вложенные архивы не принимаем.
final class _Zip {
  _Zip(this._file) : _bytes = ByteData.sublistView(_file);

  final Uint8List _file;
  final ByteData _bytes;
  static const int _mib = 1024 * 1024;
  static final _unsafe = RegExp(
    r'[/\\:\x00-\x1f\x7f\u202a-\u202e\u2066-\u2069]',
  );
  static const _types = {'txt', 'list', 'json', 'conf', 'url', 'happ'};

  int _word(int offset) => _bytes.getUint16(offset, Endian.little);
  int _long(int offset) => _bytes.getUint32(offset, Endian.little);

  String _name(int start, int count) {
    if (count < 5 || count > 255) throw const FormatException();
    final name = utf8.decoder.convert(_file, start, start + count);
    final dot = name.lastIndexOf('.');
    if (name != name.trim() ||
        name.startsWith('.') ||
        dot < 1 ||
        !_types.contains(name.substring(dot + 1).toLowerCase()) ||
        _unsafe.hasMatch(name)) {
      throw const FormatException();
    }
    return name;
  }

  Iterable<Uint8List> files() sync* {
    final end = _file.length - 22;
    if (_file.length > 5 * _mib ||
        end < 0 ||
        _long(end) != 0x06054b50 ||
        _long(end + 4) != 0 ||
        _word(end + 20) != 0) {
      throw const FormatException();
    }
    final count = _word(end + 10);
    final directory = _long(end + 16);
    if (count < 1 ||
        count > 64 ||
        _word(end + 8) != count ||
        directory + _long(end + 12) != end) {
      throw const FormatException();
    }
    final seen = <String>{};
    var local = 0;
    var index = directory;
    var total = 0;
    for (var i = 0; i < count; i++) {
      if (_long(index) != 0x02014b50 ||
          _long(index + 42) != local ||
          _long(local) != 0x04034b50 ||
          _word(index + 34) != 0 ||
          _word(index + 6) > 20 ||
          _word(index + 6) != _word(local + 4)) {
        throw const FormatException();
      }
      final flags = _word(index + 8);
      final encoding = _word(index + 10);
      final attrs = _long(index + 38);
      final mode = attrs >> 28;
      if (flags & ~0x080e != 0 ||
          encoding != 0 && encoding != 8 ||
          _word(local + 6) != flags ||
          _word(local + 8) != encoding ||
          attrs & 0x18 != 0 ||
          mode != 0 && mode != 8) {
        throw const FormatException();
      }
      final crc = _long(index + 16);
      final packed = _long(index + 20);
      final size = _long(index + 24);
      total += size;
      if (size == 0 ||
          packed == 0 ||
          size > 5 * _mib ||
          total > 10 * _mib ||
          size > packed * 200 ||
          encoding == 0 && size != packed) {
        throw const FormatException();
      }
      final length = _word(index + 28);
      final name = _name(index + 46, length);
      if (!seen.add(name.toLowerCase()) ||
          _word(local + 26) != length ||
          _name(local + 30, length) != name) {
        throw const FormatException();
      }
      final start = local + 30 + length + _word(local + 28);
      index += 46 + length + _word(index + 30) + _word(index + 32);
      final stop = start + packed;
      final streamed = flags & 8 != 0;
      var metadata = local + 14;
      if (streamed) {
        if (_long(metadata) != 0 ||
            _long(metadata + 4) != 0 ||
            _long(metadata + 8) != 0) {
          throw const FormatException();
        }
        metadata = _long(stop) == 0x08074b50 ? stop + 4 : stop;
      }
      local = streamed ? metadata + 12 : stop;
      if (index > end ||
          local > directory ||
          _long(metadata) != crc ||
          _long(metadata + 4) != packed ||
          _long(metadata + 8) != size) {
        throw const FormatException();
      }

      // Поле размера контролирует отправитель. Считаем фактические
      // байты по мере распаковки, чтобы не выделить память под всю бомбу.
      final data = Uint8List.sublistView(_file, start, stop);
      final output = _CheckedBytes(size);
      if (encoding == 0) {
        output.add(data);
      } else {
        ZLibDecoder(raw: true).startChunkedConversion(output)
          ..add(data)
          ..close();
      }
      yield output.finish(crc);
    }
    if (index != end || local != directory) throw const FormatException();
  }
}

final class _CheckedBytes implements Sink<List<int>> {
  _CheckedBytes(int size) : _data = Uint8List(size);
  final Uint8List _data;
  int _offset = 0;
  static final _table = Uint32List.fromList(
    List.generate(256, (byte) {
      var value = byte;
      for (var i = 0; i < 8; i++) {
        value = (value >> 1) ^ (value.isOdd ? 0xedb88320 : 0);
      }
      return value;
    }),
  );

  @override
  void add(List<int> data) {
    final end = _offset + data.length;
    if (end > _data.length) throw const FormatException();
    _data.setRange(_offset, end, data);
    _offset = end;
  }

  @override
  void close() {}

  Uint8List finish(int expected) {
    if (_offset != _data.length) throw const FormatException();
    var crc = 0xffffffff;
    for (final byte in _data) {
      crc = _table[(crc ^ byte) & 255] ^ (crc >> 8);
    }
    if ((crc ^ 0xffffffff) != expected) throw const FormatException();
    return _data;
  }
}
