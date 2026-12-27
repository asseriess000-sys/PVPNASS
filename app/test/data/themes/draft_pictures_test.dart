import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/themes/draft_pictures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DraftPictures images;
  setUp(() => images = DraftPictures());
  tearDown(() => images.dispose());

  test(
    'Cancel, replacement and duplicate assets never touch stored pictures',
    () async {
      final owner = Object();
      final second = Object();
      final old = await images.stage(Uint8List.fromList([1, 2, 3]));
      images.retain(owner, [
        {'wallpaper': old},
      ]);
      final same = await images.stage(Uint8List.fromList([1, 2, 3]));
      images.retain(second, [
        {'off': same},
      ]);
      expect(images.count, 1);
      final next = await images.stage(Uint8List.fromList([1, 2, 4]));
      images.retain(owner, [
        {'wallpaper': next},
      ]);
      expect(images.count, 2);
      images.release(second);
      expect(images.count, 1);
      expect(images[old], isNull);
      expect(images[next], orderedEquals([1, 2, 4]));
      images.release(owner);
      expect(images.count, 0);
    },
  );

  testWidgets(
    'A sticker awaiting a new editor expires if the route closes early',
    (t) async {
      final id = await images.stage(Uint8List(20));
      await t.pump(const Duration(seconds: 44));
      expect(images[id], isNotNull);
      await t.pump(const Duration(seconds: 2));
      expect(images[id], isNull);
    },
  );
  test(
    'Only the referenced states are persisted. A failed operation is retryable',
    () async {
      final a = await images.stage(Uint8List.fromList([13]));
      final b = await images.stage(Uint8List.fromList([15]));
      final c = await images.stage(Uint8List.fromList([16]));
      final styles = [
        {'off': a, 'on': b, 'busy': a},
        {'wallpaper': b},
      ];
      final all = [
        ...styles,
        {'off': c},
      ];
      final owner = Object();
      images.retain(owner, all);
      final stored = {a};
      final attempts = <String>[];
      final deleted = <String>[];
      Future<void> save(bool fail) => images.save(
        themes: styles,
        create: (hash, data) async {
          attempts.add(hash);
          expect(data, images[hash]);
          return stored.add(hash);
        },
        discard: (id) async {
          stored.remove(id);
          deleted.add(id);
        },
        persist: () async {
          if (fail) throw StateError('cancelled');
        },
      );
      await expectLater(save(true), throwsStateError);
      expect(stored, {a});
      expect(deleted, [b]);
      expect(images.count, 3);
      await save(false);
      expect(stored, {a, b});
      expect(deleted, [b]);
      expect(attempts, [a, b, a, b]);
      expect(images.count, 1);
      expect(images[c], isNotNull);
      images.release(owner);
      expect(images.count, 0);
    },
  );
}
