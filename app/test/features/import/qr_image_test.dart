import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/features/import/qr_image.dart';

void main() {
  test('QR round trip preserves Unicode and reserved link characters', () {
    const fixture = 'socks://demo.invalid:1080#Тест%20🇳🇱';
    expect(readQrImage(drawQrImage(fixture)), fixture);
  });
  test(
    'invalid image is rejected',
    () => expect(() => readQrImage(Uint8List(32)), throwsFormatException),
  );
}
