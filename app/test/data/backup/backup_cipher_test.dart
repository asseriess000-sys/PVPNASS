import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/backup/backup_cipher.dart';

void main() {
  test(
    'Authenticated archive opens only with its original password and tag',
    () async {
      const password = 'Example 🗝 тест 2026';
      final data = utf8.encode('local-only profile title');
      final first = await BackupCipher.seal(data, password);
      final second = await BackupCipher.seal(data, password);
      expect(first, isNot(orderedEquals(second)));
      expect(latin1.decode(first), isNot(contains('local-only')));
      expect(await BackupCipher.open(first, password), orderedEquals(data));
      await expectLater(
        BackupCipher.open(first, '$password!'),
        throwsA(BackupIssue.locked),
      );
      for (final offset in [10, first.length - 1]) {
        final altered = Uint8List.fromList(first);
        altered[offset] ^= 1;
        await expectLater(
          BackupCipher.open(altered, password),
          throwsA(BackupIssue.locked),
        );
      }
      final future = Uint8List.fromList(first)..[7] = 2;
      expect(
        () => BackupCipher.checkHeader(future),
        throwsA(BackupIssue.unsupported),
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('Rejects malformed headers and blank or truncated passphrases', () {
    for (final size in [0, 7, 52, 124]) {
      expect(
        () => BackupCipher.checkHeader(Uint8List(size)),
        throwsA(BackupIssue.invalid),
      );
    }
    expect(BackupCipher.validPassword('12345678901  '), isFalse);
    expect(BackupCipher.validPassword('🗝' * 11), isFalse);
    expect(BackupCipher.validPassword('🔑' * 12), isTrue);
    expect(BackupCipher.validPassword('x' * 257), isFalse);
  });
}
