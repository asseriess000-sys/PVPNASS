import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:pvpnass/data/backup/backup_cipher.dart';
import 'package:pvpnass/data/backup/local_backup.dart';
import 'package:pvpnass/data/files/android_documents.dart';
import 'package:pvpnass/ui/theme/studio.dart';

final backupFilesProvider = Provider<BackupFiles>((ref) => const BackupFiles());

class BackupFiles {
  const BackupFiles();

  Future<bool> save(Uint8List encrypted) async {
    BackupCipher.checkHeader(encrypted);
    final date = DateTime.now().toIso8601String().substring(0, 10);
    final saved = await FilePicker.saveFile(
      fileName: 'PVPNASS-$date.pvpnass',
      bytes: encrypted,
      lockParentWindow: true,
    );
    return saved != null;
  }

  Future<Uint8List?> pick() async {
    if (Platform.isAndroid) {
      try {
        final bytes = await AndroidDocuments().pick(LocalDocumentKind.backup);
        if (bytes != null) BackupCipher.checkHeader(bytes);
        return bytes;
      } on DocumentTooLarge {
        throw BackupIssue.tooLarge;
      } on FormatException {
        throw BackupIssue.invalid;
      }
    }
    final choice = await FilePicker.pickFiles(lockParentWindow: true);
    if (choice == null) return null;
    final selected = choice.files.single;
    if (selected.size > BackupCipher.maxBytes) throw BackupIssue.tooLarge;
    final file = selected.path;
    if (file == null) throw BackupIssue.storage;
    return await readStream(File(file).openRead());
  }

  static Future<Uint8List> readStream(Stream<List<int>> stream) async {
    final buffer = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      if (buffer.length + chunk.length > BackupCipher.maxBytes) {
        throw BackupIssue.tooLarge;
      }
      buffer.add(chunk);
    }
    final data = buffer.takeBytes();
    BackupCipher.checkHeader(data);
    return data;
  }
}

/// Как и в редакторе тем, не доверяем пути, расширению или метаданным
/// из чужого файла. Сохраняем очищенные PNG, WebP или векторные стикеры.
final class ThemeBackupPictures implements BackupPictures {
  const ThemeBackupPictures();

  Future<File> _file(String digest) async {
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(digest)) throw BackupIssue.invalid;
    final root = await getApplicationSupportDirectory();
    return File(path.join(root.path, 'themes', '$digest.png'));
  }

  @override
  Future<Uint8List> read(String digest) async {
    final file = await _file(digest);
    if (await file.length() > 10 * 1024 * 1024) throw BackupIssue.tooLarge;
    return await file.readAsBytes();
  }

  @override
  Future<Uint8List> clean(Uint8List data, {required bool wallpaper}) =>
      preparePicture(data, limit: wallpaper ? 1920 : 384);

  @override
  Future<bool> store(String digest, Uint8List data) async {
    final target = await _file(digest);
    if (target.existsSync()) {
      if (sha256.convert(await read(digest)).toString() != digest) {
        throw BackupIssue.storage;
      }
      return false;
    }
    await target.parent.create(recursive: true);
    await target.create(exclusive: true);
    try {
      await target.writeAsBytes(data, flush: true);
      return true;
    } on Object {
      await target.delete();
      rethrow;
    }
  }

  @override
  Future<void> discard(String digest) async {
    final file = await _file(digest);
    if (file.existsSync()) await file.delete();
  }
}
