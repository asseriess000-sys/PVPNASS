import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:pvpnass/data/files/android_documents.dart';

/// Окно редактора на Windows читает оригинал через FilePicker.
/// В Android интерфейс получает только проверенные порции байтов.
final class AndroidThemePicker {
  final _android = AndroidDocuments();
  Object? _active;

  Future<Uint8List?> picture() => _pick(LocalDocumentKind.picture);
  Future<Uint8List?> theme() => _pick(LocalDocumentKind.theme);

  void cancel() {
    _active = null;
    _android.cancel();
  }

  Future<Uint8List?> _pick(LocalDocumentKind kind) async {
    if (Platform.isAndroid) return await _android.pick(kind);
    if (_active != null) return null;
    final id = _active = Object();
    try {
      final selection = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: kind == LocalDocumentKind.theme
            ? const ['json']
            : const ['png', 'jpg', 'jpeg', 'webp', 'gif', 'webm', 'mp4', 'tgs'],
      );
      final path = selection?.files.single.path;
      if (path == null || _active != id) return null;
      final file = File(path);
      final length = await file.length();
      if (length > kind.limit) throw const DocumentTooLarge();
      if (length <= 0) throw const FormatException();
      final bytes = Uint8List(length);
      var offset = 0;
      await for (final part in file.openRead(0, length)) {
        if (_active != id) return null;
        bytes.setRange(offset, offset + part.length, part);
        offset += part.length;
      }
      if (offset != length) throw const FormatException();
      return _active == id ? bytes : null;
    } finally {
      if (_active == id) _active = null;
    }
  }
}
