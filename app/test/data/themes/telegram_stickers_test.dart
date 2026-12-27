import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/themes/telegram_stickers.dart';

Uint8List metadata({String name = 'FlowerPack', Object? items}) => utf8.encode(
  jsonEncode({
    'name': name,
    'title': 'Spring',
    'stickers':
        items ??
        [
          {
            'fileId': 'first_X5',
            'thumbnailFileId': 'tiny',
            'download': 'https://elsewhere.invalid/file',
            'isAnimated': true,
          },
          {'fileId': 'second-Y2', 'isVideo': true},
          {'fileId': 'third'},
          {'fileId': '../other'},
          {'fileId': 'first_X5'},
          {
            'fileId': 'fourth',
            'fileSize': PublicStickerGateway.stickerLimit + 1,
          },
        ],
  }),
);

void main() {
  test('only short names or exact public pack links are accepted', () {
    for (final value in [
      'Flower_01',
      'https://t.me/addstickers/Flower_01',
      ' t.me/addemoji/Flower_01/ ',
      'tg://addstickers?set=Flower_01',
      'tg://addemoji?set=Flower_01',
      'https://telegram.me/addstickers/Flower_01',
    ]) {
      expect(StickerSetName.parse(value), 'Flower_01');
    }
    for (final value in [
      '',
      'https://fake.t.me/addstickers/a',
      'https://t.me/ABC',
      'http://t.me/addstickers/a',
      'https://t.me/addstickers/a?token=x',
      'https://t.me/addstickers/a#x',
      'https://t.me@abc/addstickers/a',
      't.me/addstickers/%2e%2e',
      'tg://addstickers?set=a&data=1',
      'https://t.me/addstickers/a/b',
      'a' * 65,
      'https://t.me/addstickers/a\nanother',
      'Open t.me/addemoji/pack',
      '🙂',
    ]) {
      expect(StickerSetName.parse(value), isNull, reason: value);
    }
  });

  test('extract IDs only and never trust URLs from the response', () async {
    final calls = <(Uri, int)>[];
    final access = PublicStickerGateway(
      fetch: (uri, limit) async {
        calls.add((uri, limit));
        return calls.length == 1 ? metadata() : Uint8List.fromList([1]);
      },
    );
    final result = await access.load('flowerpack');
    expect(result.title, 'Spring');
    expect(result.items.map((e) => e.kind), [
      StickerKind.vector,
      StickerKind.video,
      StickerKind.image,
    ]);
    expect(calls, hasLength(1));
    await access.file(result.items.first.thumbnail!, thumbnail: true);
    await access.file(result.items.first.id);
    expect(calls.map((e) => e.$1.toString()), [
      'https://stickerapi.sbs/api/telegram/stickers/flowerpack',
      'https://stickerapi.sbs/api/telegram/file/tiny/download',
      'https://stickerapi.sbs/api/telegram/file/first_X5/download',
    ]);
    expect(calls.map((e) => e.$2), [
      PublicStickerGateway.metadataLimit,
      PublicStickerGateway.previewLimit,
      PublicStickerGateway.stickerLimit,
    ]);
    for (final id in ['x?x', 'a/b', 'a' * 257, 'http:', '../file']) {
      await expectLater(access.file(id), throwsA(StickerError.invalid));
    }
    await expectLater(
      access.load('https://t.me/addstickers/a'),
      throwsA(StickerError.invalid),
    );
    expect(calls, hasLength(3));
    access.close();
    await expectLater(
      access.load('FlowerPack'),
      throwsA(StickerError.cancelled),
    );
  });

  test('reject substituted, empty, malformed and oversized metadata', () {
    expect(
      () => TelegramSet.decode('Flowers', metadata()),
      throwsA(StickerError.invalid),
    );
    expect(
      () => TelegramSet.decode('FlowerPack', metadata(items: [])),
      throwsA(StickerError.missing),
    );
    expect(
      () => TelegramSet.decode('FlowerPack', Uint8List.fromList([0xff])),
      throwsA(StickerError.invalid),
    );
    expect(
      () => TelegramSet.decode(
        'FlowerPack',
        metadata(items: List.filled(1001, null)),
      ),
      throwsA(StickerError.tooLarge),
    );
    expect(
      () => TelegramSet.decode(
        'FlowerPack',
        Uint8List(PublicStickerGateway.metadataLimit + 1),
      ),
      throwsA(StickerError.tooLarge),
    );
  });

  test('stream limit is enforced even with no content length', () async {
    await expectLater(
      PublicStickerGateway.readBounded(
        Stream.fromIterable([
          [1],
          [2, 3],
          [4, 5],
        ]),
        4,
      ),
      throwsA(StickerError.tooLarge),
    );
    expect(
      await PublicStickerGateway.readBounded(
        Stream.fromIterable([
          [1],
          [2, 3],
          [4],
        ]),
        4,
      ),
      [1, 2, 3, 4],
    );
    final access = PublicStickerGateway(
      fetch: (_, limit) async => Uint8List(limit + 1),
    );
    await expectLater(
      access.file('X', thumbnail: true),
      throwsA(StickerError.tooLarge),
    );
    await expectLater(access.file('Y'), throwsA(StickerError.tooLarge));
    access.close();
  });
}
