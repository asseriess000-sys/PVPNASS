import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pvpnass/data/parsers/subscription_url.dart';
import 'package:pvpnass/data/settings/public_ip.dart';
import 'package:pvpnass/data/settings/routing_source.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';

enum TelevisionStatus {
  entry,
  opening,
  ready,
  sending,
  accepted,
  invalid,
  expired,
  used,
  limited,
  changed,
  cancelled,
  failed,
  unknown,
  sourceChanged,
  invalidLink,
}

/// Одна попытка в одном приватном окне. Не сохраняем код, адрес или ответ
/// сервера. Даже повторное нажатие до первого await не начнёт второй запрос.
final class TelevisionTransfer extends ChangeNotifier {
  TelevisionTransfer(this._current);

  static const _channel = MethodChannel('pvpnass/tv');
  static const _requestTimeout = Duration(seconds: 18);
  static const _lifetime = Duration(minutes: 2);
  static final _code = RegExp(r'^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}$');
  static final _nestedEscape = RegExp(r'%(?:25)+(?=[\da-fA-F]{2})');

  final Future<bool> Function() _current;
  final String _id = _newId();
  TelevisionStatus _status = TelevisionStatus.entry;
  TelevisionStatus get status => _status;
  Timer? _timer;
  bool _contacted = false;
  bool _posted = false;
  bool _closed = false;

  static String _newId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  static bool validCode(String text) =>
      text.length == 8 && _code.hasMatch(text);

  /// Убираем любой фрагмент, включая резервный адрес. Основную часть
  /// оставляем байт в байт, поскольку подпись ссылки может зависеть от неё.
  static String? primary(String? raw) {
    if (raw == null) return null;
    final hash = raw.indexOf('#');
    final value = hash < 0 ? raw : raw.substring(0, hash);
    if (!value.startsWith('https://') ||
        value.length > 8192 ||
        utf8.encode(value).length > 8192) {
      return null;
    }
    final uri = SubscriptionUrl.parse(value);
    if (uri == null ||
        uri.host.endsWith('.localdomain') ||
        RegExp(r'^https://[^/?]+:0[0-9]+(?:[/?]|$)').hasMatch(value) ||
        // Раскрытие вложенного экранирования — только для проверки.
        FallbackUrl.hasDirective(uri.query.replaceAll(_nestedEscape, '%')) ||
        PublicIp.literal(uri.host) == null &&
            !RoutingSource.allowsSite(uri.replace(port: 443))) {
      return null;
    }
    return value;
  }

  void _update(TelevisionStatus next) {
    _status = next;
    notifyListeners();
  }

  Future<void> open(String code) async {
    if (_closed || _status != TelevisionStatus.entry || !validCode(code)) {
      return;
    }
    _timer = Timer(_lifetime, () => _abort(TelevisionStatus.expired));
    _update(TelevisionStatus.opening);
    await _run(code: code);
  }

  /// Эту функцию вызывают только по отдельному подтверждению после ready.
  /// Само открытие сеанса даже не получает функцию чтения секрета.
  Future<void> sendConfirmed(Future<String?> Function() read) async {
    if (_closed || _status != TelevisionStatus.ready) return;
    _update(TelevisionStatus.sending);
    await _run(read: read);
  }

  Future<void> _run({String? code, Future<String?> Function()? read}) async {
    try {
      final result = await _request(code, read).timeout(_requestTimeout);
      if (_closed) return;
      if (result == TelevisionStatus.ready) {
        _update(result);
      } else {
        _finish(result);
      }
    } on Object {
      // Не выводим исключение из канала или хранилища. После отправки
      // клиент уже не знает, успело ли реле принять пакет.
      _abort(TelevisionStatus.failed);
    }
  }

  Future<TelevisionStatus> _request(
    String? code,
    Future<String?> Function()? read,
  ) async {
    if (_closed || !await _current() || _closed) {
      return TelevisionStatus.sourceChanged;
    }
    final String? reply;
    if (read == null) {
      _contacted = true;
      reply = await _channel.invokeMethod<String>('open', {
        'id': _id,
        'code': code!,
      });
      if (!_closed && reply == 'ready' && !await _current()) {
        return TelevisionStatus.sourceChanged;
      }
    } else {
      final raw = await read();
      if (_closed || !await _current() || _closed) {
        return TelevisionStatus.sourceChanged;
      }
      final link = primary(raw);
      if (link == null) return TelevisionStatus.invalidLink;
      _posted = true;
      reply = await _channel.invokeMethod<String>('send', {
        'id': _id,
        'link': link,
      });
    }
    return switch (reply) {
      'ready' when read == null => TelevisionStatus.ready,
      'accepted' when read != null => TelevisionStatus.accepted,
      'invalid' => TelevisionStatus.invalid,
      'expired' => TelevisionStatus.expired,
      'used' => TelevisionStatus.used,
      'limited' => TelevisionStatus.limited,
      'changed' => TelevisionStatus.changed,
      'cancelled' => TelevisionStatus.cancelled,
      'failed' => TelevisionStatus.failed,
      _ => _posted ? TelevisionStatus.unknown : TelevisionStatus.failed,
    };
  }

  void sourceChanged() => _abort(TelevisionStatus.sourceChanged);
  void cancel() => _abort(TelevisionStatus.cancelled);

  void _abort(TelevisionStatus reason) =>
      _finish(_posted ? TelevisionStatus.unknown : reason);

  void _finish(TelevisionStatus result) {
    if (_closed) return;
    _closed = true;
    _timer?.cancel();
    if (_contacted && result != TelevisionStatus.accepted) {
      unawaited(_cancelNative());
    }
    _update(result);
  }

  Future<void> _cancelNative() async {
    try {
      await _channel
          .invokeMethod<String>('cancel', {'id': _id})
          .timeout(_requestTimeout);
    } on Object {
      // Android также закрывает сеанс при уходе с экрана и по таймауту.
    }
  }

  @override
  void dispose() {
    cancel();
    super.dispose();
  }
}
