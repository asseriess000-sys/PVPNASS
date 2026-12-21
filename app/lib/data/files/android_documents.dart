import 'dart:async';
import 'dart:typed_data' show BytesBuilder;

import 'package:flutter/services.dart';

class DocumentTooLarge implements Exception {
  const DocumentTooLarge();
}

/// Лимиты совпадают с ограничениями существующих обработчиков файлов.
enum LocalDocumentKind {
  picture(25 * 1024 * 1024),
  theme(28 * 1024 * 1024),
  backup(32 * 1024 * 1024),
  config(5 * 1024 * 1024),
  qr(16 * 1024 * 1024),
  selectors(1024 * 1024),
  routing(2 * 1024 * 1024),
  settings(8192);

  LocalDocumentKind(this.limit);
  final int limit;
}

/// Канал системного окна Android. Один документ за раз, отложенные ответы
/// отменённого сеанса не попадают к следующему получателю.
final class AndroidDocuments {
  static const _channel = MethodChannel('pvpnass/documents');
  static const int _chunk = 256 * 1024;
  static int _next = 0;
  int? _active;

  void cancel() {
    final id = _active;
    _active = null;
    if (id != null) unawaited(_release(id));
  }

  Future<void> _release(int id) async {
    try {
      await _channel.invokeMethod<void>('cancel', {'id': id});
    } on Object {
      // Пересозданное окно Android уже отозвало прежний запрос.
    }
  }

  Future<Uint8List?> pick(LocalDocumentKind kind) async {
    if (_active != null) return null;
    if (_next == 0x7fffffff) _next = 0;
    final id = _active = ++_next;
    final limit = kind.limit;
    try {
      final length = await _channel.invokeMethod<int>('open', {
        'id': id,
        'kind': kind.name,
      });
      if (length == null || _active != id) return null;
      if (length > limit) throw const DocumentTooLarge();
      if (length < -1 || length == 0) throw const FormatException();
      final bytes = length > 0 ? Uint8List(length) : null;
      final unknown = bytes == null ? BytesBuilder(copy: false) : null;
      var offset = 0;
      while (_active == id) {
        final part = await _channel.invokeMethod<Uint8List>('read', {'id': id});
        if (part == null || _active != id) return null;
        if (part.isEmpty) break;
        if (part.length > _chunk || offset + part.length > limit) {
          throw const DocumentTooLarge();
        }
        if (bytes != null) {
          if (offset + part.length > length) throw const FormatException();
          bytes.setRange(offset, offset + part.length, part);
        } else {
          unknown!.add(part);
        }
        offset += part.length;
        if (offset == length) break;
      }
      if (offset == 0 || length > 0 && offset != length) {
        throw const FormatException();
      }
      return bytes ?? unknown!.takeBytes();
    } on PlatformException catch (error) {
      if (_active != id) return null;
      if (error.code == 'tooLarge') throw const DocumentTooLarge();
      throw const FormatException();
    } finally {
      if (_active == id) {
        _active = null;
        await _release(id);
      }
    }
  }
}
