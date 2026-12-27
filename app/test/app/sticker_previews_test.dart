import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/themes/telegram_stickers.dart';
import 'package:pvpnass/features/home/sticker_previews.dart';
import 'package:pvpnass/ui/theme/motion_picture.dart';

Future<Uint8List> _sample(int width, int height) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawPaint(ui.Paint()..color = const ui.Color(0xff459dc2));
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  try {
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    return png!.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
  } finally {
    image.dispose();
    picture.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'thumbnail size is bounded before rasterization and never upscaled',
    () async {
      final small = await StudioMedia.thumbnail(await _sample(48, 36));
      final large = await StudioMedia.thumbnail(await _sample(512, 256));
      try {
        expect((small.width, small.height), (48, 36));
        expect((large.width, large.height), (128, 64));
      } finally {
        small.dispose();
        large.dispose();
      }
      await expectLater(
        StudioMedia.thumbnail(await _sample(1025, 1024)),
        throwsFormatException,
      );
    },
  );

  test(
    'pending, in-flight and duplicate clients complete immediately on close',
    () async {
      final response = Completer<Uint8List>();
      var started = 0;
      final source = PublicStickerGateway(
        fetch: (_, limit) async {
          started++;
          return await response.future;
        },
      );
      final pool = StickerPreviews(source);
      final replies = [
        for (var i = 0; i < 1000; i++) pool.request('thumb_$i', () => true),
        for (var i = 0; i < 100; i++) pool.request('thumb_0', () => true),
      ];
      expect(started, 3);
      pool.close();
      expect(await Future.wait(replies), everyElement(isNull));
      expect(await pool.request('late', () => true), isNull);
      expect(started, 3);
      source.close();
      response.complete(Uint8List(20));
      await Future<void>.delayed(Duration.zero);
      expect(started, 3);
    },
  );

  test('rapid scroll prunes hidden cells and skips work after an item leaves the grid', () async {
    final response = Completer<Uint8List>();
    final calls = <String>[];
    final source = PublicStickerGateway(
      fetch: (uri, limit) async {
        calls.add(uri.pathSegments[3]);
        return await response.future;
      },
    );
    final pool = StickerPreviews(source);
    final futures = <Future<ui.Image?>>[];
    var current = 0;
    for (var i = 0; i < 1000; i++) {
      current = i;
      final expected = i;
      futures.add(pool.request('item_$i', () => expected == current));
    }
    response.complete(await _sample(16, 16));
    final images = await Future.wait(futures);
    expect(images.whereType<ui.Image>(), hasLength(1));
    expect(calls, ['item_0', 'item_1', 'item_2', 'item_999']);
    images.last!.dispose();
    pool.close();
    source.close();
  });

  test(
    'LRU keeps only 48 entries and active thumbnails outlive the cache',
    () async {
      final global = PaintingBinding.instance.imageCache;
      final initial = (global.currentSize, global.currentSizeBytes);
      final sample = await _sample(64, 64);
      var downloads = 0;
      final source = PublicStickerGateway(
        fetch: (_, limit) async {
          downloads++;
          return sample;
        },
      );
      final pool = StickerPreviews(source);
      final first = await Future.wait([
        pool.request('item_0', () => true),
        pool.request('item_0', () => true),
      ]);
      expect(downloads, 1);
      expect(first.first!.isCloneOf(first.last!), isTrue);
      first.first!.dispose();
      for (var i = 1; i < 49; i++) {
        (await pool.request('item_$i', () => true))!.dispose();
      }
      (await pool.request('item_48', () => true))!.dispose();
      expect(downloads, 49);
      (await pool.request('item_0', () => true))!.dispose();
      expect(downloads, 50);
      pool.close();
      source.close();
      expect((global.currentSize, global.currentSizeBytes), initial);
      expect(await first.last!.toByteData(), isNotNull);
      first.last!.dispose();
    },
  );
}
