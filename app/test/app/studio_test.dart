import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/features/home/server_folders.dart';
import 'package:pvpnass/features/home/server_name.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/power_sticker.dart';
import 'package:pvpnass/ui/widgets/scene_painter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('local schedule includes the opening minute, even across midnight', () {
    final overnight = readSchedule('1350,390');
    expect(dayAt(DateTime(2026, 1, 1, 22, 29), overnight), isFalse);
    expect(dayAt(DateTime(2026, 1, 1, 22, 30), overnight), isTrue);
    expect(dayAt(DateTime(2026, 1, 2, 6, 29), overnight), isTrue);
    expect(dayAt(DateTime(2026, 1, 2, 6, 30), overnight), isFalse);
    for (final broken in [null, '', '100,100', '-1,50', '0,1440', '3,x']) {
      expect(readSchedule(broken), defaultSchedule);
    }
  });
  testWidgets('a compact label hides an empty final field only', (
    tester,
  ) async {
    const name = '🇸🇪 North | 1 |';
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: ServerName(name, separateFlag: true),
      ),
    );
    expect(find.text('North | 1'), findsOneWidget);
    expect(tester.widget<ServerName>(find.byType(ServerName)).name, name);
  });
  test(
    'theme exchange is isolated from network data and local file paths',
    () async {
      final bytes = await ThemePackage.encode({
        ...auraStyle,
        'vpn.routing': 'global',
        'url': 'private',
      });
      expect(await ThemePackage.decode(bytes), auraStyle);
      expect(utf8.decode(bytes), isNot(contains('private')));
      for (final extra in [
        {'transparency': '120'},
        {'wallpaper': 'invalid'},
        {'on': '../../../bad'},
        {'vpn.routing': 'global'},
      ]) {
        final bad = utf8.encode(
          jsonEncode({
            'format': 'pvpnass-theme-1',
            'style': {...auraStyle, ...extra},
            'images': <String, String>{},
          }),
        );
        await expectLater(ThemePackage.decode(bad), throwsFormatException);
      }
      final bad = utf8.encode(
        jsonEncode({
          'format': 'pvpnass-theme-1',
          'style': auraStyle,
          'images': {'busy': 'AA=='},
        }),
      );
      await expectLater(ThemePackage.decode(bad), throwsFormatException);
    },
  );
  test('local daylight starts at seven and ends at nineteen', () {
    for (final h in [0, 6, 7, 10, 18, 19, 23]) {
      expect(dayAt(DateTime(2026, 1, 1, h)), [7, 10, 18].contains(h));
    }
  });

  testWidgets(
    'all scenes and three-state stickers paint at mobile and desktop sizes',
    (tester) async {
      final l = await AppLocalizations.delegate.load(const Locale('ru'));
      final scenes = sceneCatalog(l);
      expect(scenes.length, 47);
      for (final e in scenes.entries) {
        for (final dark in [true, false]) {
          await tester.pumpWidget(
            Center(
              child: CustomPaint(
                size: dark ? const Size(320, 530) : const Size(700, 380),
                painter: ScenePainter(
                  e.key,
                  e.value,
                  AlwaysStoppedAnimation(dark ? .25 : .63),
                  dark,
                  Colors.purple,
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull, reason: e.key);
        }
      }
      for (final kind in stickerStyles) {
        for (final state in ['off', 'busy', 'on']) {
          await tester.pumpWidget(
            Center(child: PowerSticker(kind, state, size: 180)),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: kind);
        }
      }
    },
  );

  test(
    'studio limits imported image dimensions and rejects non-images',
    () async {
      final original = await File('assets/images/logo.png').readAsBytes();
      final bytes = await preparePicture(original, limit: 64);
      final header = ByteData.sublistView(bytes);
      expect(header.getUint32(16), lessThanOrEqualTo(64));
      expect(header.getUint32(20), lessThanOrEqualTo(64));
      await expectLater(
        preparePicture(Uint8List(20), limit: 64),
        throwsFormatException,
      );
      await expectLater(
        preparePicture(Uint8List(10 * 1024 * 1024 + 1), limit: 64),
        throwsFormatException,
      );
    },
  );

  test('palette and custom extremes keep readable foregrounds', () {
    double contrast(Color a, Color b) {
      final first = a.computeLuminance() + .05;
      final second = b.computeLuminance() + .05;
      return first >= second ? first / second : second / first;
    }

    for (final color in [...studioColors, Colors.white, Colors.black]) {
      final style = {'accent': colorCode(color), 'black': 'on'};
      expect(accentOf(style), color);
      final dark = AppTheme.dark(style);
      expect(dark.scaffoldBackgroundColor, Colors.black);
      for (final theme in [dark, AppTheme.light(style)]) {
        final c = theme.colorScheme;
        expect(contrast(c.primary, c.onPrimary), greaterThanOrEqualTo(4.5));
        expect(contrast(c.secondary, c.surface), greaterThanOrEqualTo(4.5));
      }
    }
    expect(studioValues('bad'), isEmpty);
    expect(studioValues('{"a":42,"b":"ok"}'), {'b': 'ok'});
  });

  test('folder order recovers missing tabs and keeps custom folders', () {
    expect(orderedTabs('3,0,3,-2,99', 9), [3, 0, 1, 2, 4, 5, 6, 7, 8]);
    expect(decodeFolders('{"A":[5,5,null,7]}'), {
      'A': {5, 7},
    });
    expect(decodeFolders('bad'), isEmpty);
  });
}
