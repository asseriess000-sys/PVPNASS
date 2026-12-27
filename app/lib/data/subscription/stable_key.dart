import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

/// Стабильный ключ узла (§6.6): по нему при обновлении подписки понимаем,
/// что сервер «тот же», и сохраняем избранное, порядок и выбор.
///
/// Что входит: протокол, адрес, порт, учётка (UUID/пароль) и параметры,
/// без которых подключение другое (транспорт, SNI, ключ REALITY, путь…).
/// Что НЕ входит: имя (панель может переименовать сервер — избранное
/// не должно пропасть) и «косметика» вроде отпечатка браузера.
///
/// Ключ — SHA-256: в базе не хранится вторая копия UUID/пароля открытым
/// текстом, а длина всегда одинаковая.
abstract final class StableKey {
  static String of(ServerNode node) => switch (node) {
    final LinkNode n => _hash('n1', [
      n.outbound.protocol.xrayName,
      n.outbound.address.toLowerCase(),
      '${n.outbound.port}',
      n.outbound.settings.credential,
      n.outbound.stream.network.xrayName,
      n.outbound.stream.security.type.xrayName,
      n.outbound.stream.security.serverName ?? '',
      n.outbound.stream.security.publicKey ?? '',
      n.outbound.stream.security.shortId ?? '',
      n.outbound.stream.path ?? '',
      n.outbound.stream.host ?? '',
      n.outbound.stream.serviceName ?? '',
    ]),
    // Для полного JSON-конфига берём главный outbound целиком, но с
    // отсортированными ключами — порядок полей в JSON не должен влиять.
    final XrayJsonNode n => _hash('j1', [
      // Тег — имя внутри конфига, на подключение не влияет.
      Json.compact(_canonical(Map.of(n.mainOutbound)..remove('tag'))),
    ]),
  };

  /// Ключ для узлов, у которых ОДИНАКОВОЕ подключение, но разные имена.
  /// В реальной подписке владельца так оформлены 3 группы из 29 записей:
  /// один и тот же сервер в разных секциях под разными названиями.
  /// Это не дубликаты — пользователь должен видеть все; имя делает ключ
  /// уникальным и не зависящим от порядка записей.
  static String withName(String baseKey, String name) =>
      _hash('n1d', [baseKey, name.trim()]);

  static String profileVariant(XrayJsonNode node) =>
      _hash('j1d', [Json.compact(_canonical(node.config))]);

  /// Только для сопоставления при обновлении. Параметры журнала не
  /// меняют путь пакета. DNS, порядок правил, выходов и все неизвестные
  /// параметры по-прежнему участвуют в сравнении. В БД этот ключ не пишем.
  static String profileWithoutLog(
    XrayJsonNode node, {
    bool ignoreName = false,
  }) {
    final config = Map.of(node.config)..remove('log');
    if (ignoreName) config.remove('remarks');
    return _hash('j1l', [Json.compact(_canonical(config))]);
  }

  static String separator(int index, String title) =>
      _hash('s1', ['$index', title.trim()]);

  static String _hash(String version, List<String> parts) {
    final digest = sha256.convert(utf8.encode(parts.join('\u0000')));
    return '$version:${digest.toString().substring(0, 32)}';
  }

  static Object? _canonical(Object? v) => switch (v) {
    final Map<Object?, Object?> m => {
      for (final k in m.keys.map((k) => '$k').toList()..sort())
        k: _canonical(m[k]),
    },
    final List<Object?> l => l.map(_canonical).toList(),
    _ => v,
  };
}
