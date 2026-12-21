import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:pvpnass/domain/nodes/websocket_headers.dart';

part 'proxy_outbound.freezed.dart';

// Нормализованное («приведённое к одному виду») описание сервера.
//
// Зачем: ссылки разных панелей пишут одно и то же по-разному
// (`type=tcp` и `type=raw`, `sni=` и `peer=`, vmess в base64-JSON и в URI…).
// Парсеры переводят всё это в ОДНУ модель ниже, а генератор конфига Xray
// и «поделиться» (энкодеры) работают уже только с ней.
//
// Модели неизменяемые (freezed): сравнение по значению (==) и copyWith
// генерируются автоматически — это удобно и в тестах, и при сравнении
// старого и нового списка серверов при обновлении подписки.

/// Протокол исходящего подключения (outbound) Xray.
enum ProxyProtocol {
  vless('vless'),
  vmess('vmess'),
  trojan('trojan'),
  shadowsocks('shadowsocks'),

  /// В Xray 26.11.9 протокол называется `hysteria` + `version: 2`.
  hysteria2('hysteria'),
  wireguard('wireguard'),
  socks('socks'),
  http('http');

  ProxyProtocol(this.xrayName);

  /// Имя протокола в конфиге Xray (поле `protocol`).
  final String xrayName;
}

/// Транспорт (`streamSettings.network`) — «конверт», в котором летят данные.
enum TransportType {
  /// Бывший TCP. В ссылках встречается и как `tcp`, и как `raw`.
  raw('raw', 'tcp'),
  ws('ws', 'ws'),
  grpc('grpc', 'grpc'),
  httpUpgrade('httpupgrade', 'httpupgrade'),

  /// Бывший SplitHTTP.
  xhttp('xhttp', 'xhttp'),
  kcp('kcp', 'kcp'),

  /// Собственный транспорт Hysteria2 (QUIC). В ссылках не пишется.
  hysteria('hysteria', 'hysteria'),

  /// HTTP/2 — **удалён** из Xray 26.11.9 (ядро отказывается загружать конфиг).
  http2('h2', 'h2'),

  /// QUIC — **удалён** из Xray 26.11.9.
  quic('quic', 'quic');

  TransportType(this.xrayName, this.linkName);

  /// Имя в конфиге Xray.
  final String xrayName;

  /// Имя в ссылке (`type=`), которое понимает большинство клиентов.
  final String linkName;

  /// Транспорт есть в закреплённой версии ядра.
  bool get isSupported => this != http2 && this != quic;
}

/// Слой шифрования/маскировки (`streamSettings.security`).
enum SecurityType {
  none('none'),
  tls('tls'),
  reality('reality');

  SecurityType(this.xrayName);
  final String xrayName;
}

/// Параметры TLS / REALITY. Поля одной «плоской» модели, потому что
/// в ссылках `sni`, `fp`, `alpn` общие для обоих режимов.
@freezed
abstract class SecurityOptions with _$SecurityOptions {
  const factory SecurityOptions({
    @Default(SecurityType.none) SecurityType type,

    /// SNI — имя сайта, которое видно в начале TLS-соединения.
    String? serverName,

    /// Отпечаток браузера uTLS (`chrome`, `firefox`…): под кого «маскируемся».
    String? fingerprint,
    @Default(<String>[]) List<String> alpn,

    /// Ссылка просит «не проверять сертификат». В Xray 26.11.9 поле
    /// `allowInsecure` УДАЛЕНО (ядро падает с ошибкой), поэтому в конфиг его
    /// не пишем, а храним только чтобы показать предупреждение и не потерять
    /// при «поделиться».
    @Default(false) bool allowInsecure,

    /// Замена allowInsecure: SHA-256 сертификата сервера (в ссылках `pcs`).
    String? pinnedPeerCertSha256,

    /// Проверять сертификат по этому имени вместо SNI (в ссылках `vcn`).
    String? verifyPeerCertByName,

    /// ECH — шифрование имени сайта (в ссылках `ech`).
    String? echConfigList,

    // --- только REALITY ---
    /// Публичный ключ сервера (`pbk`).
    String? publicKey,

    /// Короткий ID (`sid`).
    String? shortId,

    /// Путь «паука» (`spx`).
    String? spiderX,

    /// Пост-квантовая проверка ML-DSA-65 (`pqv`).
    String? mldsa65Verify,
  }) = _SecurityOptions;
}

/// Параметры транспорта. Тоже плоская модель: у каждого транспорта своё
/// подмножество полей, генератор конфига берёт только нужные.
@freezed
abstract class StreamSettings with _$StreamSettings {
  const factory StreamSettings({
    @Default(TransportType.raw) TransportType network,
    @Default(SecurityOptions()) SecurityOptions security,

    /// Host-заголовок (ws/httpupgrade/xhttp, RAW+http-маскировка).
    String? host,

    /// Путь (ws/httpupgrade/xhttp, RAW+http). Для ws может содержать `?ed=2560`.
    String? path,

    /// gRPC: имя сервиса.
    String? serviceName,

    /// gRPC: `:authority`.
    String? authority,

    /// gRPC: `gun`/`multi`; XHTTP: `auto`/`packet-up`/`stream-up`/`stream-one`.
    String? mode,

    /// RAW: `none`/`http`; mKCP: `none`/`srtp`/`utp`/`wechat-video`/`dtls`/`wireguard`/`dns`.
    String? headerType,

    /// mKCP: пароль обфускации.
    String? seed,

    /// WebSocket: период «пинга» в секундах (Remnawave отдаёт `heartbeatPeriod`).
    int? heartbeatPeriod,

    /// Дополнительные заголовки начального запроса WebSocket.
    WebSocketHeaders? wsHeaders,

    /// XHTTP: дополнительные настройки (параметр `extra` — JSON).
    Map<String, Object?>? xhttpExtra,

    /// `streamSettings.finalmask` как есть (параметр `fm` — JSON).
    Map<String, Object?>? finalmask,
  }) = _StreamSettings;
}

/// Учётные данные и настройки конкретного протокола.
@freezed
sealed class ProtocolSettings with _$ProtocolSettings {
  const ProtocolSettings._();

  const factory ProtocolSettings.vless({
    required String id,
    @Default('none') String encryption,
    String? flow,
  }) = VlessSettings;

  const factory ProtocolSettings.vmess({
    required String id,

    /// Шифр: `auto`, `aes-128-gcm`, `chacha20-poly1305`, `none`, `zero`.
    @Default('auto') String security,

    /// Устаревший alterId. Xray поддерживает только 0 (VMessAEAD);
    /// храним, чтобы не потерять при «поделиться».
    @Default(0) int alterId,
  }) = VmessSettings;

  const factory ProtocolSettings.trojan({required String password}) =
      TrojanSettings;

  const factory ProtocolSettings.shadowsocks({
    required String method,
    required String password,

    /// Плагин (obfs-local, v2ray-plugin…). Xray плагины не поддерживает.
    String? plugin,
    String? pluginOptions,
  }) = ShadowsocksSettings;

  const factory ProtocolSettings.hysteria2({
    required String auth,

    /// Обфускация из ссылки (`obfs=salamander&obfs-password=`).
    String? obfs,
    String? obfsPassword,

    /// Прыжки по портам (`443,20000-30000` в адресе или `mport=`).
    String? hopPorts,
    int? hopInterval,
    int? upMbps,
    int? downMbps,
  }) = Hysteria2Settings;

  const factory ProtocolSettings.wireguard({
    required String secretKey,
    required String publicKey,
    String? preSharedKey,
    @Default(<String>[]) List<String> addresses,
    @Default(<String>[]) List<String> allowedIPs,
    @Default(<String>[]) List<String> dns,
    @Default(<int>[]) List<int> reserved,
    int? mtu,
    int? keepAlive,
  }) = WireguardSettings;

  const factory ProtocolSettings.socks({String? user, String? pass}) =
      SocksSettings;

  const factory ProtocolSettings.http({String? user, String? pass}) =
      HttpSettings;

  ProxyProtocol get protocol => switch (this) {
    VlessSettings() => ProxyProtocol.vless,
    VmessSettings() => ProxyProtocol.vmess,
    TrojanSettings() => ProxyProtocol.trojan,
    ShadowsocksSettings() => ProxyProtocol.shadowsocks,
    Hysteria2Settings() => ProxyProtocol.hysteria2,
    WireguardSettings() => ProxyProtocol.wireguard,
    SocksSettings() => ProxyProtocol.socks,
    HttpSettings() => ProxyProtocol.http,
  };

  /// Главный секрет узла (UUID/пароль/ключ) — входит в стабильный ключ.
  String get credential => switch (this) {
    VlessSettings(:final id) || VmessSettings(:final id) => id,
    TrojanSettings(:final password) => password,
    ShadowsocksSettings(:final method, :final password) => '$method:$password',
    Hysteria2Settings(:final auth) => auth,
    WireguardSettings(:final secretKey) => secretKey,
    SocksSettings(:final user, :final pass) ||
    HttpSettings(:final user, :final pass) => '${user ?? ''}:${pass ?? ''}',
  };
}

/// Полное описание исходящего подключения к серверу.
@freezed
abstract class ProxyOutbound with _$ProxyOutbound {
  const factory ProxyOutbound({
    /// Домен или IP. IPv6 хранится БЕЗ квадратных скобок.
    required String address,
    required int port,
    required ProtocolSettings settings,
    @Default(StreamSettings()) StreamSettings stream,
  }) = _ProxyOutbound;

  const ProxyOutbound._();

  ProxyProtocol get protocol => settings.protocol;
}
