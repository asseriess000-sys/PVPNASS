import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/parsers/header_text.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';

String _zip(String text) => base64.encode(gzip.encode(utf8.encode(text)));

void main() {
  test('gzip profile text is bounded and decoded once before filtering', () {
    for (final prefix in ['gzip:', 'GZIP:Base64:', 'base64:gzip:']) {
      final headers = {
        'profile-title': '$prefix${_zip('Example\nA short description')}',
        'announce': '$prefix${_zip('Maintenance\nhttps://private.invalid')}',
        'expiry-banner-text': '$prefix${_zip('Скоро истекает')}',
        'support-url': '$prefix${_zip('https://support.invalid')}',
        'hide-url': '$prefix${_zip('true')}',
      };
      final m = SubscriptionHeaders.parse(headers);
      final directives = SubscriptionDirectives(headers);
      final extras = directives.extras(const []);
      expect(m.displayTitle, 'Example');
      expect(m.announce, 'Maintenance');
      expect(m.supportUrl, isNull);
      expect(directives.hideUrl, isFalse);
      expect(extras.description, 'A short description');
      expect(extras.expiryNotice, 'Скоро истекает');
    }
    final directives = SubscriptionDirectives({})
      ..comment('#profile-title: gzip:${_zip('Тест')}');
    expect(
      directives.metadata(SubscriptionHeaders.parse({})).displayTitle,
      'Тест',
    );
  });

  test('malformed, oversized and nested gzip metadata is ignored', () {
    final badCrc = gzip.encode(utf8.encode('Example'));
    badCrc[badCrc.length - 8] ^= 0x80;
    final wrongSize = Uint8List.fromList(
      gzip.encode(utf8.encode('a' * 320000)),
    );
    ByteData.sublistView(wrongSize)
        .setUint32(wrongSize.length - 4, 2, Endian.little);
    final compressed = gzip.encode(utf8.encode('Example'));
    for (final value in [
      '!',
      base64.encode(utf8.encode('plaintext')),
      base64.encode(gzip.encode([0xff, 0xff])),
      base64.encode(badCrc),
      base64.encode(wrongSize),
      base64.encode(compressed.sublist(0, compressed.length - 1)),
      base64.encode([...compressed, ...compressed]),
      _zip('a' * 8193),
      _zip('contains\u0000control'),
      _zip('gzip:${_zip('nested')}'),
      'a' * 8192,
    ]) {
      expect(HeaderText.decode('gzip:$value'), isNull);
      final parsed = SubscriptionHeaders.parse({
        'profile-title': 'base64:gzip:$value',
        'subscription-name': 'Safe',
      });
      expect(parsed.displayTitle, 'Safe');
    }
    expect(HeaderText.decode('gzip:${_zip('a' * 8192)}')?.length, 8192);
  });

  test('filename suffix is hidden only for fallback display, never for a real title', () {
    for (final ext in ['.txt', '.YML', '.yaml']) {
      final headers = {
        'content-disposition': 'attachment; filename="Office$ext"',
      };
      final metadata = SubscriptionHeaders.parse(headers);
      expect(metadata.fileName, 'Office$ext');
      expect(metadata.displayTitle, 'Office');
      expect(
        SubscriptionHeaders.parse({...headers, 'profile-title': 'Office$ext'})
            .displayTitle,
        'Office$ext',
      );
    }
    expect(
      SubscriptionHeaders.parse({
        'content-disposition': 'attachment; filename="Archive.json"',
      }).displayTitle,
      'Archive.json',
    );
    expect(
      SubscriptionHeaders.parse({
        'content-disposition': 'attachment; filename=".txt"',
      }).displayTitle,
      isNull,
    );
    expect(
      SubscriptionHeaders.parse({
        'content-disposition':
            "attachment; filename*=UTF-8''%D0%A2%D0%B5%D1%81%D1%82.txt",
      }).displayTitle,
      'Тест',
    );
  });
}
