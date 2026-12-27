import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/themes/draft_pictures.dart';
import 'package:pvpnass/data/themes/theme_archive.dart';
import 'package:pvpnass/domain/settings/studio_fields.dart';
import 'package:pvpnass/ui/theme/studio.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DraftPictures staged;
  setUp(() => staged = DraftPictures());
  tearDown(() => staged.dispose());

  test(
    'One large asset covers six states across two modes, without ids',
    () async {
      final asset = Uint8List(512 * 1024)..[4] = 192;
      final id = await staged.stage(asset);
      final theme = {
        'scheme': 'night',
        ...auraStyle,
        'off': id,
        'on': id,
        'busy': id,
        'vpn.mode': 'proxy',
      };
      final data = await ThemePackage.encode(
        theme,
        other: {...theme, 'scheme': 'day', 'accent': '123Abc'},
        media: staged,
      );
      final file = await ThemeArchive.decode(data);
      expect(file.images, hasLength(1));
      expect(file.images.first[4], 192);
      expect(file.pages.map((v) => v.style['scheme']), ['night', 'day']);
      expect(file.pages.last.style['accent'], '123Abc');
      for (final page in file.pages) {
        expect(page.slots, {'off': 0, 'busy': 0, 'on': 0});
      }
      expect(data.length, lessThan(asset.length * 1.4));
      expect(utf8.decode(data), isNot(contains(id)));
      expect(utf8.decode(data), isNot(contains('vpn.mode')));
      await expectLater(
        ThemePackage.decode(data, media: staged),
        throwsFormatException,
      );
    },
  );

  test('Old files with repeated inline pictures are read once', () async {
    final file = await ThemeArchive.decode(
      utf8.encode(
        jsonEncode({
          'format': 'pvpnass-theme-1',
          'style': auraStyle,
          'images': {'on': 'AQI=', 'off': 'AQI=', 'busy': 'AwQ='},
        }),
      ),
    );
    expect(file.images, hasLength(2));
    expect(file.pages.single.slots, {'on': 0, 'off': 0, 'busy': 1});
  });

  test('Unknown fields or local references cannot be used as styles', () async {
    for (final invalid in [
      {'power': 'unknown'},
      {'layout': 'sidebar'},
      {'status': '2'},
      {'quickItems': 'ping,ping'},
      {'background': 'photo'},
      {'background': 'external'},
      {'accent': 'private'},
      {'scheme': 'black'},
      {'transparency': '101'},
      {'buttonArtSize': '01'},
      {'traffic': 'yes'},
      {'logo': '../../file'},
      {'on': 'local'},
    ]) {
      final data = utf8.encode(
        jsonEncode({
          'format': 'pvpnass-theme-1',
          'style': {...auraStyle, ...invalid},
          'images': <String, String>{},
        }),
      );
      await expectLater(
        ThemeArchive.decode(data),
        throwsFormatException,
        reason: invalid.toString(),
      );
    }
    for (final s in StudioFields.backgrounds) {
      expect(StudioFields.valid('background', s), isTrue);
    }
    expect(StudioFields.powerStyles.length, 26);
  });

  test(
    'Pairs cannot include duplicate roles, dangling slots or new commands',
    () async {
      final single = {
        'style': {'scheme': 'day'},
        'slots': {'busy': 0},
      };
      final good = {
        'format': 'pvpnass-theme-2',
        'views': [single],
        'images': ['AQI='],
      };
      for (final change in [
        {
          'views': [single, single],
        },
        {
          'views': [single, single, single],
        },
        {
          'views': [null],
        },
        {
          'views': [
            {
              ...single,
              'slots': {'on': -1},
            },
          ],
        },
        {
          'views': [
            {
              ...single,
              'slots': {'on': 1},
            },
          ],
        },
        {
          'views': [
            {
              ...single,
              'slots': {'on': '0'},
            },
          ],
        },
        {
          'views': [
            {
              ...single,
              'slots': {'url': 0},
            },
          ],
        },
        {
          'views': [
            {
              ...single,
              'slots': {'wallpaper': 0},
            },
          ],
        },
        {
          'views': [
            {...single, 'vpn': 'connect'},
          ],
        },
        {
          'images': [0],
        },
        {
          'images': ['AQI=', 'AwQ='],
        },
        {
          'images': [''],
        },
        {'ignored': 'secret'},
      ]) {
        await expectLater(
          ThemeArchive.decode(utf8.encode(jsonEncode({...good, ...change}))),
          throwsFormatException,
          reason: change.toString(),
        );
      }
      await expectLater(
        ThemeArchive.decode(utf8.encode('[' * 512 + ']' * 512)),
        throwsFormatException,
      );
      expect(staged.count, 0);
    },
  );

  test(
    'Two themes keep their own schemes, no side effects on preview',
    () async {
      final data = await ThemePackage.encode(
        {...auraStyle, 'scheme': 'day'},
        other: {...auraStyle, 'scheme': 'night', 'power': 'cat'},
        media: staged,
      );
      final both = await ThemePackage.read(data, media: staged);
      expect(both.length, 2);
      expect(both.first['power'], 'aura');
      expect(both.last['power'], 'cat');
      expect(staged.count, 0);
    },
  );
}
