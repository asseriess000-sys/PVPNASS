import 'dart:convert';

import 'package:crypto/crypto.dart';

/// ОС может повторно отдать ту же ссылку при восстановлении окна.
/// Не храним её в списке недавних импортов, даже в оперативной памяти.
final class ImportLinkGate {
  ImportLinkGate({Duration Function()? elapsed})
    : _elapsed = elapsed ?? _timer();

  static Duration Function() _timer() {
    final timer = Stopwatch()..start();
    return () => timer.elapsed;
  }

  final Duration Function() _elapsed;
  final _pending = <Digest>{};
  final _recent = <Digest, Duration>{};

  /// Вызывающий освобождает место после закрытия диалога, в том числе
  /// при отказе пользователя или ошибке подготовки интерфейса.
  void Function()? reserve(String input) {
    if (_pending.length >= 8) return null;
    final key = sha256.convert(utf8.encode(input));
    final now = _elapsed();
    _recent.removeWhere((_, expiry) => expiry <= now);
    if (_recent.containsKey(key) || !_pending.add(key)) return null;
    var finished = false;
    return () {
      if (finished) return;
      finished = true;
      _pending.remove(key);
      if (_recent.length >= 32) _recent.remove(_recent.keys.first);
      _recent[key] = _elapsed() + const Duration(seconds: 2);
    };
  }
}
