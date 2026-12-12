import 'dart:io';

import 'package:image/image.dart' as img;

// Из app/ запустить dart tool/android_icons.dart после замены логотипа.
void main() {
  const res = 'android/app/src/main/res';
  final logo = img.decodePng(File('assets/images/logo.png').readAsBytesSync())!;

  void write(String path, int side, int inset, {bool adaptive = false}) {
    final canvas = img.Image(width: side, height: side, numChannels: 4);
    if (!adaptive) {
      img.fillRect(
        canvas,
        x1: 0,
        y1: 0,
        x2: side - 1,
        y2: side - 1,
        radius: (side * .22).round(),
        color: img.ColorRgba8(0, 0, 0, 255),
      );
    }
    img.compositeImage(
      canvas,
      img.copyResize(
        logo,
        width: side - 2 * inset,
        interpolation: img.Interpolation.average,
      ),
      dstX: inset,
      dstY: inset,
    );
    File('$res/$path.png').writeAsBytesSync(img.encodePng(canvas));
  }

  // Система сама накладывает маску. Щит остаётся в центральных 66 из 108 dp.
  write('drawable-xxxhdpi/foreground_logo', 432, 84, adaptive: true);
  for (final (density, side) in [
    ('mdpi', 48),
    ('hdpi', 72),
    ('xhdpi', 96),
    ('xxhdpi', 144),
    ('xxxhdpi', 192),
  ]) {
    write('mipmap-$density/ic_launcher', side, side ~/ 16);
  }
}
