import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/backup/backup_cipher.dart';
import 'package:pvpnass/data/files/android_documents.dart';
import 'package:pvpnass/data/settings/routing_import.dart';
import 'package:pvpnass/data/settings/settings_transfer.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/ui/theme/motion_picture.dart';
import 'package:pvpnass/ui/theme/studio.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Map<Object?, Object?> args(MethodCall call) =>
      call.arguments as Map<Object?, Object?>;
  const channel = MethodChannel('pvpnass/documents');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('each document keeps its existing parser size limit', () {
    expect(LocalDocumentKind.picture.limit, StudioMedia.maxSource);
    expect(LocalDocumentKind.theme.limit, ThemePackage.maxBytes);
    expect(LocalDocumentKind.backup.limit, BackupCipher.maxBytes);
    expect(LocalDocumentKind.settings.limit, SettingsTransfer.maxBytes);
    expect(LocalDocumentKind.routing.limit, RoutingImport.maxInput);
    expect(LocalDocumentKind.selectors.limit, SelectorDraft.maxBytes);
    expect(LocalDocumentKind.qr.limit, 16 * 1024 * 1024);
    expect(LocalDocumentKind.config.limit, 5 * 1024 * 1024);
  });

  test(
    'known and unknown document sizes are read one chunk at a time',
    () async {
      for (final kind in LocalDocumentKind.values) {
        for (final size in [4, -1]) {
          final calls = <MethodCall>[];
          final data = [
            Uint8List.fromList([1, 2, 3]),
            Uint8List.fromList([4]),
            Uint8List(0),
          ];
          messenger.setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'open' => size,
              'read' => data.removeAt(0),
              _ => null,
            };
          });
          final bytes = await AndroidDocuments().pick(kind);
          expect(bytes, [1, 2, 3, 4]);
          expect(calls.first.method, 'open');
          expect(args(calls.first)['kind'], kind.name);
          expect(calls.last.method, 'cancel');
          expect(calls.map((e) => args(e)['id']).toSet(), hasLength(1));
          expect(
            calls.where((e) => e.method == 'read'),
            hasLength(size == -1 ? 3 : 2),
          );
        }
      }
    },
  );

  test('blocked chooser is single-use, cancelled late reply cannot reach the next dialog', () async {
    final old = Completer<int>();
    final cancellations = <int>[];
    var started = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'open') return ++started == 1 ? await old.future : 1;
      if (call.method == 'read') return Uint8List.fromList([7]);
      cancellations.add(args(call)['id']! as int);
      return null;
    });
    final picker = AndroidDocuments();
    final first = picker.pick(LocalDocumentKind.config);
    expect(await picker.pick(LocalDocumentKind.theme), isNull);
    expect(started, 1);
    picker.cancel();
    final second = picker.pick(LocalDocumentKind.qr);
    old.complete(9);
    expect(await first, isNull);
    expect(await second, [7]);
    expect(cancellations.toSet(), hasLength(2));
  });

  test(
    'cancellation while reading releases the selected document exactly once',
    () async {
      final reading = Completer<void>();
      final reply = Completer<Uint8List>();
      var released = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'open') return 7;
        if (call.method == 'read') {
          reading.complete();
          return await reply.future;
        }
        released++;
        return null;
      });
      final picker = AndroidDocuments();
      final future = picker.pick(LocalDocumentKind.backup);
      await reading.future;
      picker
        ..cancel()
        ..cancel();
      reply.complete(Uint8List(7));
      expect(await future, isNull);
      expect(released, 1);
    },
  );

  test(
    'rejected and truncated documents release the stream without extra reads',
    () async {
      for (final (size, incoming, issue, reads) in [
        (0, 0, isA<FormatException>(), 0),
        (-2, 0, isA<FormatException>(), 0),
        (8193, 0, isA<DocumentTooLarge>(), 0),
        (8192, 0, isA<FormatException>(), 1),
        (-1, 8193, isA<DocumentTooLarge>(), 1),
        (1, 2, isA<FormatException>(), 1),
      ]) {
        var attempts = 0;
        var released = 0;
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'open') return size;
          if (call.method == 'read') {
            attempts++;
            return Uint8List(incoming);
          }
          released++;
          return null;
        });
        await expectLater(
          AndroidDocuments().pick(LocalDocumentKind.settings),
          throwsA(issue),
        );
        expect(attempts, reads);
        expect(released, 1);
      }
    },
  );
}
