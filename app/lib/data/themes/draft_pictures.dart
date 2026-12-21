import 'dart:async';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

String _digest(Uint8List bytes) => sha256.convert(bytes).toString();

/// Очищенные, но ещё не сохранённые изображения. Редактор передаёт сюда
/// только то, на что ссылаются две его темы. Оригиналы сюда не попадают.
class DraftPictures {
  final _pending = <String, Uint8List>{};
  final _claims = <Object, Set<String>>{};
  final _handoff = <String, Timer>{};
  bool _closed = false;

  Uint8List? operator [](String digest) => _pending[digest];
  @visibleForTesting
  int get count => _pending.length;

  Future<String> stage(Uint8List clean) async {
    final id = clean.length > 256 * 1024
        ? await compute(_digest, clean)
        : _digest(clean);
    if (_closed) throw StateError('Closed editor');
    _pending.putIfAbsent(id, () => clean);
    // На холодном запуске Android может открыть выбор раньше самой студии.
    // Если редактор так и не принял выбор, память освободится автоматически.
    _handoff.remove(id)?.cancel();
    _handoff[id] = Timer(const Duration(seconds: 45), () {
      _handoff.remove(id);
      _releaseIfUnused(id);
    });
    return id;
  }

  static Set<String> _ids(Iterable<Map<String, String>> themes) => {
    for (final theme in themes)
      for (final key in const ['wallpaper', 'off', 'busy', 'on']) ?theme[key],
  };

  void retain(Object owner, Iterable<Map<String, String>> themes) {
    final next = _ids(themes);
    final old = _claims[owner];
    _claims[owner] = next;
    for (final id in next) {
      _handoff.remove(id)?.cancel();
    }
    if (old != null) {
      old.difference(next).forEach(_releaseIfUnused);
    }
  }

  void release(Object owner) {
    final old = _claims.remove(owner);
    if (old != null) {
      old.forEach(_releaseIfUnused);
    }
  }

  void _releaseIfUnused(String id) {
    if (_handoff.containsKey(id) ||
        _claims.values.any((ids) => ids.contains(id))) {
      return;
    }
    _forget(id);
  }

  void _forget(String id) {
    _handoff.remove(id)?.cancel();
    final bytes = _pending.remove(id);
    if (bytes != null) unawaited(MemoryImage(bytes).evict());
  }

  /// До изменения настроек записываем только выбранные ресурсы.
  /// При ошибке удаляем исключительно созданные нами файлы этой операции.
  Future<void> save({
    required Iterable<Map<String, String>> themes,
    required Future<bool> Function(String, Uint8List) create,
    required Future<void> Function(String) discard,
    required Future<void> Function() persist,
  }) async {
    final work = {for (final id in _ids(themes)) id: ?_pending[id]};
    final created = <String>[];
    try {
      for (final entry in work.entries) {
        if (await create(entry.key, entry.value)) created.add(entry.key);
      }
      await persist();
    } on Object {
      for (final id in created.reversed) {
        try {
          await discard(id);
        } on Object {
          // Ошибка очистки не должна скрывать причину сбоя сохранения.
        }
      }
      rethrow;
    }
    work.keys.forEach(_forget);
  }

  void dispose() {
    _closed = true;
    _pending.keys.toList().forEach(_forget);
    _claims.clear();
  }
}
