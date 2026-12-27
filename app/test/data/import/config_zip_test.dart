import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/import/config_zip.dart';
import 'package:pvpnass/data/import/import_service.dart';

const _one = 'socks://demo.invalid:1080#first';
const _two = 'trojan://demo@test.invalid:443#second';
const _source = 'https://panel.invalid/sub/path';
const _profile =
    '{"remarks":"Exit","outbounds":[{"protocol":"trojan",'
    '"settings":{"address":"test.invalid","port":443,"password":"demo"}}]}';

// ZIP 2.0 без внешнего приложения и временных файлов. В тесте используем
// побитовый CRC, чтобы не зависеть от таблицы в рабочем коде.
Uint8List _zip(
  List<(String, String)> entries, {
  bool compressed = true,
  bool descriptor = false,
  int? size,
  int? flags,
  int? method,
  int mode = 0,
}) {
  final buffer = BytesBuilder();
  final index = BytesBuilder();
  for (final (name, value) in entries) {
    final path = utf8.encode(name);
    final raw = utf8.encode(value);
    final data = compressed ? ZLibEncoder(raw: true).convert(raw) : raw;
    var crc = 0xffffffff;
    for (final byte in raw) {
      crc ^= byte;
      for (var i = 0; i < 8; i++) {
        crc = (crc >> 1) ^ (crc.isOdd ? 0xedb88320 : 0);
      }
    }
    crc ^= 0xffffffff;
    final options = flags ?? (0x0800 | (descriptor ? 8 : 0));
    final encoding = method ?? (compressed ? 8 : 0);
    final local = ByteData(30)
      ..setUint32(0, 0x04034b50, Endian.little)
      ..setUint16(4, 20, Endian.little)
      ..setUint16(6, options, Endian.little)
      ..setUint16(8, encoding, Endian.little)
      ..setUint16(26, path.length, Endian.little);
    final info = ByteData(12)
      ..setUint32(0, crc, Endian.little)
      ..setUint32(4, data.length, Endian.little)
      ..setUint32(8, size ?? raw.length, Endian.little);
    final meta = ByteData(46)
      ..setUint32(0, 0x02014b50, Endian.little)
      ..setUint16(4, 0x0314, Endian.little)
      ..setUint16(6, 20, Endian.little)
      ..setUint16(8, options, Endian.little)
      ..setUint16(10, encoding, Endian.little)
      ..setUint16(28, path.length, Endian.little)
      ..setUint32(38, mode << 16, Endian.little)
      ..setUint32(42, buffer.length, Endian.little);
    final sizes = info.buffer.asUint8List();
    final header = local.buffer.asUint8List();
    if (!descriptor) header.setRange(14, 26, sizes);
    buffer
      ..add(header)
      ..add(path)
      ..add(data);
    if (descriptor) {
      buffer
        ..add([80, 75, 7, 8])
        ..add(sizes);
    }
    final central = meta.buffer.asUint8List()..setRange(16, 28, sizes);
    index
      ..add(central)
      ..add(path);
  }
  final end = ByteData(22)
    ..setUint32(0, 0x06054b50, Endian.little)
    ..setUint16(8, entries.length, Endian.little)
    ..setUint16(10, entries.length, Endian.little)
    ..setUint32(12, index.length, Endian.little)
    ..setUint32(16, buffer.length, Endian.little);
  return (buffer
        ..add(index.takeBytes())
        ..add(end.buffer.asUint8List()))
      .takeBytes();
}

void main() {
  test('stored and deflated files use the same local-only preview', () {
    for (final (compressed, descriptor) in [
      (false, false),
      (true, false),
      (true, true),
    ]) {
      final file = _zip(
        [
          ('Серверы.happ', '$_one\n$_two'),
          ('profile.json', _profile),
          ('repeat.list', _one),
        ],
        compressed: compressed,
        descriptor: descriptor,
      );
      expect(ConfigZip.matches(file), isTrue);
      final result = ConfigZip.preview(file) as ImportNodes;
      expect(result.parsed.nodes.map((e) => e.node.rawSource), [
        _one,
        _two,
        _profile,
      ]);
      expect(result.parsed.duplicatesRemoved, 1);
    }
  });

  test(
    'only HTTPS subscription links from the same kind of input are offered',
    () {
      final result = ConfigZip.preview(
        _zip([
          ('a.url', '[InternetShortcut]\r\nURL=$_source'),
          ('b.txt', '$_source\n$_source-2'),
        ]),
      ) as ImportSubscriptions;
      expect(result.links.map((item) => item.url), [_source, '$_source-2']);
      for (final bad in [
        [('a.txt', _source), ('b.conf', _one)],
        [('a.txt', 'http://panel.invalid/sub')],
        [('a.txt', _one), ('b.json', '[]')],
        [('a.txt', '$_one\nbroken://secret')],
        [('a.txt', '$_source\n$_two')],
        [('a.txt', '$_one\n$_source')],
        [('a.txt', '$_one\n\u0000')],
        [('a.txt', '{"commands":["remove"]}')],
      ]) {
        expect(() => ConfigZip.preview(_zip(bad)), throwsFormatException);
      }
    },
  );

  test('archives must be flat regular files with distinct safe names', () {
    for (final name in [
      r'..\file.txt',
      '../file.txt',
      'folder/file.txt',
      '/file.txt',
      'C:file.txt',
      '.txt',
      'server.txt ',
      'dir/',
      'a\u202eb.txt',
      'a.txt\u0000.json',
      'server.zip',
      'server.exe',
      'server.pvpnodes',
    ]) {
      expect(
        () => ConfigZip.preview(_zip([(name, _one)])),
        throwsFormatException,
      );
    }
    expect(
      () => ConfigZip.preview(_zip([('A.txt', _one), ('a.TXT', _two)])),
      throwsFormatException,
    );
    expect(
      () => ConfigZip.preview(_zip([('a.txt', _one)], mode: 0xa000)),
      throwsFormatException,
    );
  });

  test('inconsistent sizes, signatures, flags, CRC and bombs are rejected', () {
    const list = [('a.txt', _one)];
    final valid = _zip(list, compressed: false);
    final end = valid.length - 22;
    final central = end - 51;
    for (final offset in [
      0,
      6,
      8,
      14,
      18,
      22,
      30,
      36,
      central,
      central + 16,
      central + 42,
      end,
      end + 4,
      end + 12,
      end + 20,
    ]) {
      final damaged = Uint8List.fromList(valid);
      damaged[offset] ^= 1;
      expect(() => ConfigZip.preview(damaged), throwsFormatException);
    }
    final descriptor = _zip(list, descriptor: true);
    descriptor[descriptor.length - 22 - 51 - 1] ^= 1;
    for (final damaged in [
      descriptor,
      Uint8List(3),
      Uint8List(5 * 1024 * 1024 + 1),
      Uint8List.sublistView(valid, 0, valid.length - 1),
      _zip([], compressed: false),
      _zip(List.generate(65, (i) => ('$i.txt', _one))),
      _zip(list, flags: 1),
      _zip(list, method: 99),
      _zip(list, size: 10 * 1024 * 1024 + 1),
      _zip([('bomb.txt', 'a' * 262144)], size: 12),
      _zip([('bomb.txt', 'a' * 262144)]),
    ]) {
      expect(() => ConfigZip.preview(damaged), throwsFormatException);
    }
  });
}
