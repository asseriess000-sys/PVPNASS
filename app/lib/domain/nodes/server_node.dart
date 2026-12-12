import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';

part 'server_node.freezed.dart';

/// Проблема узла, найденная при разборе. Узел всё равно показываем
/// (план §11: «показать, но пометить, не падать»), а UI объясняет, что не так.
enum NodeIssue {
  /// HTTP/2 или QUIC — удалены из Xray 26.11.9, подключиться нельзя.
  removedTransport(blocking: true),

  /// Старый XTLS (`security=xtls`) — удалён из ядра.
  legacyXtls(blocking: true),

  /// Плагин Shadowsocks (obfs-local, v2ray-plugin…) — Xray их не умеет.
  shadowsocksPlugin(blocking: true),

  /// VLESS/Trojan без TLS/REALITY к публичному адресу: Xray 26.11.9 такой
  /// конфиг не загружает (UUID/пароль ушёл бы открытым текстом). Разрешено
  /// только для частных адресов (локальная сеть, localhost).
  plaintextProhibited(blocking: true),

  /// Ссылка просит не проверять сертификат, а в ядре эта опция удалена.
  /// Узел работает, только если у сервера настоящий сертификат.
  insecureIgnored(blocking: false),

  /// VMess с alterId > 0 (устаревший MD5-режим): Xray его не поддерживает,
  /// подключение, скорее всего, не заработает.
  vmessLegacyAlterId(blocking: false);

  NodeIssue({required this.blocking});

  /// true — подключиться точно нельзя; false — предупреждение.
  final bool blocking;
}

/// Краткие сведения об узле: для списка, базы данных и стабильного ключа.
@freezed
abstract class NodeSummary with _$NodeSummary {
  const factory NodeSummary({
    /// Имя протокола как в Xray (`vless`, `hysteria`…).
    required String protocol,
    required String address,
    required int port,
    String? network,
    String? security,
  }) = _NodeSummary;
}

/// Сервер, к которому можно подключиться.
@freezed
sealed class ServerNode with _$ServerNode {
  const ServerNode._();

  /// Узел из ссылки (`vless://…`, `hysteria2://…` и т.д.).
  const factory ServerNode.link({
    required String name,
    required ProxyOutbound outbound,

    /// Исходная ссылка — чтобы ничего не потерять. Содержит секреты!
    required String rawSource,

    /// Неизвестные параметры ссылки: сохраняем и возвращаем при «поделиться».
    @Default(<String, String>{}) Map<String, String> extra,
    @Default(<NodeIssue>[]) List<NodeIssue> issues,
  }) = LinkNode;

  /// Узел — готовый полный конфиг Xray (формат Remnawave XRAY_JSON и др.).
  const factory ServerNode.xrayJson({
    required String name,

    /// Конфиг целиком: outbounds, routing, dns… (inbounds заменим своими).
    required Map<String, Object?> config,

    /// Главный исходящий узел конфига (тег `proxy` или первый «настоящий»).
    required Map<String, Object?> mainOutbound,
    required NodeSummary outboundSummary,
    required String rawSource,
  }) = XrayJsonNode;

  NodeSummary get summary => switch (this) {
    LinkNode(:final outbound) => NodeSummary(
      protocol: outbound.protocol.xrayName,
      address: outbound.address,
      port: outbound.port,
      network: outbound.stream.network.xrayName,
      security: outbound.stream.security.type.xrayName,
    ),
    XrayJsonNode(:final outboundSummary) => outboundSummary,
  };

  /// Можно ли вообще подключиться к этому узлу.
  bool get isSupported => switch (this) {
    LinkNode(:final issues) => !issues.any((i) => i.blocking),
    XrayJsonNode() => true,
  };
}
