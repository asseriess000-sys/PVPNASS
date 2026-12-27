import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:pvpnass/data/themes/sticker_media.dart';
import 'package:pvpnass/ui/theme/motion_picture.dart';
import 'package:pvpnass/ui/theme/studio.dart';

import 'sticker_media_test.dart' show vector;

typedef _Json = Map<String, Object?>;
const _colors = [0, 1, 0, 0, 1, 0, 0, 1];
_Json _fixed(Object value) => {'a': 0, 'k': value};
_Json _line(Object points, _Json stops) => {
  'ty': 'gf',
  'g': {'k': stops, 'p': points},
  't': 1,
  'o': _fixed(100),
  's': _fixed([-32, 0]),
  'e': _fixed([32, 0]),
  'r': 1,
};
_Json _layer(List<_Json> shapes) => {
  'ind': 1,
  'ty': 4,
  'ip': 0,
  'op': 60,
  'st': 0,
  'sr': 1,
  'ks': {
    'r': _fixed(0),
    'o': _fixed(100),
    'p': _fixed([64, 64, 0]),
    'a': _fixed([0, 0, 0]),
    's': _fixed([100, 100, 100]),
  },
  'shapes': shapes,
};
_Json _disc() => {
  'ty': 'el',
  'p': _fixed([0, 0]),
  's': _fixed([64, 64]),
};
_Json _animate(Object start, Object end) => {
  'a': 1,
  'k': [
    {
      't': 0,
      's': start,
      'e': end,
      'i': {
        'x': [.7],
        'y': [1],
      },
      'o': {
        'x': [.3],
        'y': [0],
      },
    },
    {'t': 60, 's': end},
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('a hidden picker drops and restores one shared composition', (
    t,
  ) async {
    final item = (await t.runAsync(() => ButtonArtwork.prepare(vector())))!;
    final first = item.vector;
    expect(first, isNotNull);
    item.releasePreview();
    expect(item.vector, isNull);
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            for (var i = 0; i < 3; i++)
              SizedBox.square(dimension: 60, child: item.view(animate: false)),
          ],
        ),
      ),
    );
    for (var i = 0; i < 80 && find.byType(Lottie).evaluate().isEmpty; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await t.pump(const Duration(milliseconds: 20));
    }
    final models = t
        .widgetList<Lottie>(find.byType(Lottie))
        .map((w) => w.composition);
    expect(models, hasLength(3));
    expect(models.toSet(), hasLength(1));
    expect(models.first, isNot(same(first)));
    await t.pumpWidget(const SizedBox.shrink());
    item.releasePreview();
  });
  testWidgets('a two-stop gradient draws both original colors in the sticker', (
    tester,
  ) async {
    final original = vector({
      'layers': [
        _layer([_disc(), _line(2, _fixed(_colors))]),
      ],
    });
    final clean = await tester.runAsync(() => VectorSticker.clean(original));
    final composition = await tester.runAsync(
      () => StudioMedia.loadVector(clean!),
    );
    expect(composition?.images, isEmpty);
    const key = ValueKey('gradient');
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: SizedBox.square(
              dimension: 128,
              child: Lottie(composition: composition, animate: false),
            ),
          ),
        ),
      ),
    );
    final rgba = await tester.runAsync(() async {
      final render = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(key),
      );
      final image = await render.toImage();
      try {
        return (await image.toByteData())!.buffer.asUint8List();
      } finally {
        image.dispose();
      }
    });
    const left = (64 * 128 + 42) * 4;
    const right = (64 * 128 + 86) * 4;
    expect(rgba![left], greaterThan(150));
    expect(rgba[left + 2], lessThan(90));
    expect(rgba[right], lessThan(90));
    expect(rgba[right + 2], greaterThan(150));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test(
    'animated color and opacity stops survive repeated validation',
    () async {
      for (final stops in [
        _fixed([..._colors, 0, 1, 1, .5]),
        _animate(_colors, [0, 0, 1, 0, 1, 1, 0, 1]),
      ]) {
        final encoded = vector({
          'layers': [
            _layer([_disc(), _line(2, stops)]),
          ],
        });
        final cleaned = await VectorSticker.clean(encoded);
        final again = await VectorSticker.clean(cleaned);
        expect(
          await VectorSticker.unpack(again),
          await VectorSticker.unpack(cleaned),
        );
        expect((await StudioMedia.loadVector(again)).duration.inSeconds, 2);
      }
    },
  );

  test(
    'a 512px TGS keeps a curved path and animated gradient at 60 fps',
    () async {
      final path = {
        'ty': 'sh',
        'ks': _fixed({
          'c': true,
          'v': [
            [-20, 20],
            [0, -20],
            [20, 20],
          ],
          'i': [
            [0, 0],
            [-4, 0],
            [0, -4],
          ],
          'o': [
            [0, -4],
            [4, 0],
            [0, 0],
          ],
        }),
      };
      final palette = _animate(_colors, [0, 0, 1, 0, 1, .6, .3, 0]);
      final source = vector({
        'w': 512,
        'h': 512,
        'fr': 60,
        'op': 180,
        'layers': [
          {
            ..._layer([path, _line(2, palette)]),
            'op': 180,
          },
        ],
      });
      final clean = await VectorSticker.clean(source);
      final composition = await StudioMedia.loadVector(clean);
      expect(composition.duration.inSeconds, 3);
      expect(composition.frameRate, 60);
      expect(composition.bounds.width, 512);
      expect(composition.images, isEmpty);
      final single = vector({
        'layers': [
          _layer([
            _disc(),
            _line(1, _fixed([0, .3, .7, .1])),
          ]),
        ],
      });
      expect((await StudioMedia.loadVector(single)).layers, isNotEmpty);
    },
  );

  test(
    'small files cannot request oversized gradients, repetition or stars',
    () async {
      for (final invalid in <_Json>[
        _line(10000000, _fixed(_colors)),
        _line(-1, _fixed(_colors)),
        _line(129, _fixed(_colors)),
        _line(2, _fixed([0, 1, 0, 0])),
        _line(1, _fixed([0, 1, 0, 0, 0, 1])),
        _line(2, _fixed([..._colors, 1])),
        _line(2, _fixed([..._colors, ...List.filled(258, 0)])),
        _line(2, _fixed([1, 1, 0, 0, 0, 0, 0, 1])),
        _line(2, _animate(_colors, [0])),
        {
          'ty': 'gs',
          'g': {'p': 10000000, 'k': _fixed(_colors)},
        },
        {'ty': 'sr', 'pt': _fixed(10000000)},
        {
          'ty': 'sr',
          'pt': _animate([6], [129]),
        },
        {
          'ty': 'sr',
          'pt': _animate([0], [8]),
        },
        {
          'ty': 'sr',
          'pt': {
            'k': [
              {
                't': 0,
                's': [3],
                'i': {
                  'x': [0],
                  'y': [5],
                },
              },
            ],
          },
        },
        {
          'ty': 'gr',
          'it': [
            {'ty': 'rp', 'c': _fixed(5)},
          ],
        },
      ]) {
        final source = vector({
          'layers': [
            _layer([invalid]),
          ],
        });
        expect(source.length, lessThan(1024));
        await expectLater(VectorSticker.clean(source), throwsFormatException);
        // Тот же барьер при чтении файла, сохранённого старой версией.
        await expectLater(
          StudioMedia.loadVector(source),
          throwsFormatException,
        );
      }
    },
  );

  test('ambiguous parent indices and cyclic or oversize expanded groups fail closed', () async {
    for (final invalid in [
      [
        {'ty': 3, 'ind': -1},
      ],
      [
        {'ty': 3, 'ind': 1, 'parent': 1},
      ],
      [
        {'ty': 3, 'parent': 1},
      ],
      [
        {'ty': 3, 'ind': 1, 'parent': 8},
      ],
      [
        {'ty': 3, 'ind': 1},
        {'ty': 4, 'ind': 1},
      ],
      [
        {'ty': 3, 'ind': 1, 'parent': 2},
        {'ty': 3, 'ind': 2, 'parent': 1},
      ],
    ]) {
      await expectLater(
        VectorSticker.clean(vector({'layers': invalid})),
        throwsFormatException,
      );
    }
    _Json group(int count, List<_Json> shapes) => {
      'layers': [
        for (var i = 1; i <= count; i++) {'ty': 0, 'ind': i, 'refId': 'one'},
      ],
      'assets': [
        {
          'id': 'one',
          'layers': [_layer(shapes)],
        },
      ],
    };
    final small = vector(group(3, [_disc(), _line(2, _fixed(_colors))]));
    expect(await VectorSticker.clean(small), isNotEmpty);
    final heavy = vector(group(100, List.generate(100, (_) => _disc())));
    expect(heavy.length, lessThan(VectorSticker.maxFile));
    await expectLater(VectorSticker.clean(heavy), throwsFormatException);
    final repeated = vector(
      group(100, [
        {'ty': 'sh', 'k': List.filled(5000, 1)},
      ]),
    );
    await expectLater(VectorSticker.clean(repeated), throwsFormatException);
  });

  test('compressed nesting, external data and excessive interpolation curves are rejected', () async {
    final nested = Uint8List.fromList(
      gzip.encode(utf8.encode('${'[' * 5000}0${']' * 5000}')),
    );
    await expectLater(VectorSticker.clean(nested), throwsFormatException);
    for (final invalid in <_Json>[
      {
        'assets': [
          {'id': 'unused', 'u': 'file:/tmp/', 'layers': <Object?>[]},
        ],
      },
      {
        'assets': [
          {'id': 'unused', 'p': 'embedded.png', 'layers': <Object?>[]},
        ],
      },
      {'external': 'DATA:image/png;base64,abc'},
      {'overflow': -9223372036854775808},
      {
        'curves': [
          for (var i = 0; i < 30; i++)
            {
              'i': [.5, 80 + i],
              'o': [.5, -80],
            },
        ],
      },
      {
        'curves': [
          for (var i = 0; i < 30; i++)
            {
              't': i,
              'i': {'x': .5, 'y': 80 + i},
              'o': {'x': .5, 'y': -80},
            },
        ],
      },
    ]) {
      await expectLater(
        VectorSticker.clean(vector(invalid)),
        throwsFormatException,
      );
    }
  });
}
