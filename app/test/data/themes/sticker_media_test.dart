import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/themes/sticker_media.dart';
import 'package:pvpnass/ui/theme/motion_picture.dart';
import 'package:pvpnass/ui/theme/studio.dart';

Uint8List vector([Map<String, Object?> edits = const {}]) {
  return Uint8List.fromList(
    gzip.encode(
      utf8.encode(
        jsonEncode({
          'tgs': 1,
          'v': '5.5.2',
          'w': 128,
          'h': 128,
          'fr': 30,
          'ip': 0,
          'op': 60,
          'nm': 'private name',
          'meta': {'author': 'private author'},
          'assets': <Object?>[],
          'layers': [
            {
              'ty': 4,
              'nm': 'layer name',
              'ind': 1,
              'ip': 0,
              'op': 60,
              'st': 0,
              'sr': 1,
              'ks': {
                'r': {'a': 0, 'k': 0},
                'o': {'a': 0, 'k': 100},
                'p': {
                  'a': 0,
                  'k': [64, 64, 0],
                },
                'a': {
                  'a': 0,
                  'k': [0, 0, 0],
                },
                's': {
                  'a': 0,
                  'k': [100, 100, 100],
                },
              },
              'shapes': [
                {
                  'ty': 'el',
                  'p': {
                    'a': 0,
                    'k': [0, 0],
                  },
                  's': {
                    'a': 0,
                    'k': [64, 64],
                  },
                },
                {
                  'ty': 'fl',
                  'c': {
                    'a': 0,
                    'k': [0.4, 0.2, 0.9, 1],
                  },
                  'o': {'a': 0, 'k': 100},
                  'r': 1,
                },
              ],
            },
          ],
          ...edits,
        }),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'telegram vector survives local conversion without original metadata',
    () async {
      final bytes = await VectorSticker.clean(vector());
      final json = utf8.decode(await VectorSticker.unpack(bytes));
      expect(json, isNot(contains('private')));
      expect(json, isNot(contains('layer name')));
      expect((await StudioMedia.loadVector(bytes)).duration.inSeconds, 2);
      final clean = await preparePicture(bytes, limit: 384);
      expect(
        await VectorSticker.unpack(clean),
        await VectorSticker.unpack(bytes),
      );
    },
  );
  test('foreign assets, recursion, expressions and decompression limits fail closed', () async {
    for (final value in <Map<String, Object?>>[
      {'w': 2000},
      {'fr': 120},
      {'h': 0},
      {'op': 180},
      {'layers': <Object?>[]},
      {
        'assets': [
          {'id': 'one', 'p': 'x.png', 'u': 'https://example.invalid/'},
        ],
      },
      {
        'layers': [
          {'ty': 2, 'refId': 'image'},
        ],
      },
      {
        'layers': [
          {'ty': 4, 'x': 'doSomething()'},
        ],
      },
      {
        'layers': [
          {'ty': 4, 'ind': 1, 'parent': 2},
          {'ty': 4, 'ind': 2, 'parent': 1},
        ],
      },
      {
        'layers': [
          {'ty': 0, 'refId': 'one'},
        ],
        'assets': [
          {
            'id': 'one',
            'layers': [
              {'ty': 0, 'refId': 'one'},
            ],
          },
        ],
      },
      {
        'layers': List.filled(241, {'ty': 3}),
      },
      {
        'layers': [
          {
            'ty': 4,
            'shapes': [
              {'ty': 'rp'},
            ],
          },
        ],
      },
      {'data': 'a' * 2400000},
    ]) {
      await expectLater(
        VectorSticker.clean(vector(value)),
        throwsFormatException,
        reason: value.keys.first,
      );
    }
    await expectLater(
      VectorSticker.clean(Uint8List(20)),
      throwsFormatException,
    );
  });

  test('only the explicit picker may transcode user-selected video', () async {
    for (final (bytes, format) in [
      (Uint8List.fromList([0x1a, 0x45, 0xdf, 0xa3, 0]), 'matroska'),
      (utf8.encode('GIF89a_______'), 'gif'),
      (utf8.encode('0000ftyp____'), 'mov'),
    ]) {
      expect(LoopPicture.videoFormat(bytes), format);
      await expectLater(
        preparePicture(bytes, limit: 384),
        throwsFormatException,
      );
      final args = StudioMedia.videoArguments(
        format,
        'in with spaces',
        'out',
        wallpaper: false,
      );
      expect(args[args.indexOf('-i') + 1], 'in with spaces');
      expect(args[args.indexOf('-protocol_whitelist') + 1], 'file');
      expect(args[args.indexOf('-format_whitelist') + 1], format);
      expect(
        args,
        containsAll(['-an', '-sn', '-dn', '-map_metadata', 'libwebp_anim']),
      );
      expect(args.last, 'out');
    }
    expect(
      () => StudioMedia.videoArguments('concat', 'in', 'out', wallpaper: true),
      throwsFormatException,
    );
  });
  test(
    'a malformed animation container cannot be stored as a picture',
    () async {
      final bytes = Uint8List(30)
        ..setAll(0, ascii.encode('RIFF'))
        ..setAll(8, ascii.encode('WEBPVP8X'));
      bytes[4] = 22;
      bytes[16] = 10;
      bytes[20] = 2;
      expect(LoopPicture.matches(bytes), isTrue);
      expect(
        () => LoopPicture.clean(bytes, wallpaper: false),
        throwsFormatException,
      );
      bytes[24] = 255;
      bytes[25] = 255;
      await expectLater(
        preparePicture(bytes, limit: 384),
        throwsFormatException,
      );
    },
  );
}
