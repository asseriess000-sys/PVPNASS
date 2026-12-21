import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:pvpnass/domain/config/site_selector.dart';

// Настройки, из которых генератор собирает конфиг Xray (план 2.7, §6.5).
// Платформо-независимые: какие порты свободны и есть ли права на TUN, решает
// слой платформы (Этап 5 — Windows, Этап 4 — Android) и передаёт сюда.

/// Пресет маршрутизации: что пускать мимо VPN.
enum RoutingPreset {
  /// Всё через VPN (кроме самого DNS-сервера для обхода).
  global,

  /// Локальная сеть и частные адреса — напрямую (принтеры, роутер, NAS).
  bypassLan,

  /// Локальная сеть + российские сайты и IP — напрямую (§4 Must).
  bypassLanRu,
}

/// Уточнение для частных адресов, независимо от правила для остальных стран.
enum LanPolicy {
  auto,
  proxy,
  direct;

  static LanPolicy read(String? value) =>
      values.where((v) => v.name == value).firstOrNull ?? auto;
}

/// Вторая семья адресов остаётся запасной, если первая недоступна.
enum ServerIpOrder {
  auto('UseIP'),
  ipv4('UseIPv4v6'),
  ipv6('UseIPv6v4');

  ServerIpOrder(this.strategy);
  final String strategy;
  static ServerIpOrder read(String? value) =>
      values.where((v) => v.name == value).firstOrNull ?? auto;
}

/// Какие IP-адреса спрашивать у DNS (`queryStrategy`).
enum DnsQueryStrategy {
  useIp('UseIP'),
  useIpv4('UseIPv4'),
  useIpv6('UseIPv6');

  DnsQueryStrategy(this.xrayName);
  final String xrayName;
  static DnsQueryStrategy fromSetting(String? value) =>
      values.where((s) => s.name == value).firstOrNull ?? useIp;
}

/// DNS (§6.5): «удалённый» — через VPN (защита от утечек), «прямой» —
/// для сайтов, которые идут мимо VPN, и для адреса самого сервера.
@immutable
class DnsOptions {
  const DnsOptions({
    this.remote = const [
      'https://1.1.1.1/dns-query', // Cloudflare
      'https://8.8.8.8/dns-query', // Google
    ],
    this.direct = '77.88.8.8',
    this.systemForEndpoints = false,
    this.useProfile = true,
    this.resolveServer = false,
    this.queryStrategy = DnsQueryStrategy.useIp,
  });

  /// DoH/DoT/UDP-серверы для всех остальных (в т.ч. зарубежных) сайтов —
  /// запросы к ним идут ЧЕРЕЗ VPN. По умолчанию Cloudflare и Google
  /// (решение владельца 2026-11-20): ядро спрашивает по порядку и, если
  /// первый не ответил, переходит ко второму.
  final List<String> remote;

  /// Сервер для прямых запросов. По умолчанию — Яндекс DNS (UDP, утверждено
  /// владельцем 2026-11-20): нужен только для доменов, идущих мимо VPN
  /// (пресет «обход РФ»), и для адреса сервера в режиме TUN.
  final String direct;

  /// Только адреса узлов на Android. Сам VpnService исключён из TUN,
  /// поэтому системный DNS не зацикливается через ещё не поднятый VPN.
  final bool systemForEndpoints;
  final bool useProfile;
  final bool resolveServer;
  final DnsQueryStrategy queryStrategy;
}

/// Логин/пароль локального прокси: чтобы другие программы на ПК не могли
/// пользоваться нашим туннелем (§6.5).
@immutable
class LocalAuth {
  const LocalAuth(this.user, this.password);

  /// Случайные логин и пароль на один запуск ядра.
  factory LocalAuth.random([Random? random]) {
    final r = random ?? Random.secure();
    String token(int bytes) => List.generate(
      bytes,
      (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return LocalAuth('pvpnass-${token(4)}', token(16));
  }

  final String user;
  final String password;
}

/// Как трафик попадает в ядро.
sealed class InboundMode {
  const InboundMode();
}

/// Локальные SOCKS5 (+ HTTP) порты на 127.0.0.1. Используется для режима
/// «системный прокси» Windows, «только порты» и для теста задержки.
///
/// ⚠ Для системного прокси Windows [auth] должен быть null: механизм
/// WinINet не умеет передавать пароль прокси (браузер спросил бы его у
/// пользователя). Защита в этом режиме — только `listen: 127.0.0.1`.
class LocalProxyInbound extends InboundMode {
  const LocalProxyInbound({
    required this.socksPort,
    this.httpPort,
    this.auth,
    this.httpAuth,
    this.listen = '127.0.0.1',
  });

  /// Ноль отключает вход SOCKS, если включён отдельный HTTP.
  final int socksPort;
  final int? httpPort;
  final LocalAuth? auth;
  final LocalAuth? httpAuth;
  LocalAuth? get httpAccount => httpAuth ?? auth;
  final String listen;
}

/// Виртуальный адаптер TUN (Windows — через хелпер с правами, Этап 5).
/// Ядро само ставит маршруты, привязывает исходящие к физическому адаптеру
/// (защита от петли) и блокирует утечки DNS через WFP (ADR 0001).
class TunInbound extends InboundMode {
  const TunInbound({
    this.name = 'pvpnass-tun',
    this.mtu = 1500,
    this.ipv6 = true,
  });

  final String name;
  final int mtu;

  /// Заворачивать и IPv6 (иначе IPv6-трафик пошёл бы мимо VPN — утечка).
  final bool ipv6;
}

/// Уровень журнала ядра.
enum XrayLogLevel { none, error, warning, info, debug }

enum RouteResolution {
  auto,
  asIs,
  ifNoMatch,
  onDemand;

  static RouteResolution read(String? name) =>
      values.where((v) => v.name == name).firstOrNull ?? auto;

  String xrayName(RoutingPreset preset) => switch (this) {
    auto => preset == RoutingPreset.global ? 'AsIs' : 'IPIfNonMatch',
    asIs => 'AsIs',
    ifNoMatch => 'IPIfNonMatch',
    onDemand => 'IPOnDemand',
  };
}

/// Дополнительные параметры только для обычной совместимой ссылки.
/// Пределы Mux сверены с app/proxyman/outbound/handler.go Xray 26.11.9.
@immutable
class LinkTuning {
  const LinkTuning._({
    this.tcp = 128,
    this.udp = -1,
    this.quic = 'skip',
    this.length = '100-200',
    this.delay = 0,
    this.explicitLength = false,
    this.explicitDelay = false,
  });
  factory LinkTuning.read(Map<String, String> values) {
    String get(String key, String fallback) {
      final v = values[key];
      return v != null && valid(key, v) ? v : fallback;
    }

    final block = values['vpn.blockUdp'] == 'on';
    final udp = block
        ? -1
        : switch (values[udpModeKey]) {
            'shared' => 0,
            'separate' => int.parse(get(udpKey, '16')),
            _ => -1,
          };
    final quic = get(quicKey, 'skip');
    final delay = get(delayKey, '0');
    return LinkTuning._(
      tcp: int.parse(get(tcpKey, '128')),
      udp: udp,
      quic: block || udp == -1 && quic == 'allow' ? 'skip' : quic,
      length: get(lengthKey, '100-200'),
      delay: int.tryParse(delay) ?? delay,
      explicitLength: valid(lengthKey, values[lengthKey] ?? ''),
      explicitDelay: valid(delayKey, values[delayKey] ?? ''),
    );
  }

  static const defaults = LinkTuning._();
  static const tcpKey = 'vpn.muxTcp';
  static const udpModeKey = 'vpn.muxUdpMode';
  static const udpKey = 'vpn.muxUdp';
  static const quicKey = 'vpn.muxQuic';
  static const lengthKey = 'vpn.fragmentLength';
  static const delayKey = 'vpn.fragmentDelay';
  static const Set<String> keys = {
    tcpKey,
    udpModeKey,
    udpKey,
    quicKey,
    lengthKey,
    delayKey,
  };
  final int tcp;
  final int udp;
  final String quic;
  final String length;
  final Object delay;
  final bool explicitLength;
  final bool explicitDelay;

  static bool valid(String key, String value) {
    bool number(String part, int min, int max) {
      final n = int.tryParse(part);
      return n != null && n.toString() == part && n >= min && n <= max;
    }

    bool range(int min, int max) {
      final pair = value.split('-');
      return pair.length <= 2 &&
          pair.every((v) => number(v, min, max)) &&
          int.parse(pair.first) <= int.parse(pair.last);
    }

    return switch (key) {
      tcpKey => number(value, 128, 1024),
      udpModeKey => const {'skip', 'shared', 'separate'}.contains(value),
      udpKey => number(value, 1, 1024),
      quicKey => const {'allow', 'reject', 'skip'}.contains(value),
      lengthKey => range(1, 16384),
      delayKey => range(0, 1000),
      _ => false,
    };
  }
}

/// Все настройки сборки конфига.
@immutable
class XrayConfigOptions {
  const XrayConfigOptions({
    required this.inbound,
    this.routing = RoutingPreset.bypassLan,
    this.blockAds = false,
    this.blockUdp = false,
    this.lan = LanPolicy.auto,
    this.routeOnly = true,
    this.ipOrder = ServerIpOrder.auto,
    this.defaultDirect = false,
    this.resolveRoutes = RouteResolution.auto,
    this.detectDomains = true,
    this.dns = const DnsOptions(),
    this.statsApiPort,
    this.logLevel = XrayLogLevel.warning,
    this.idleTimeout,
    this.mux = false,
    this.linkTuning = LinkTuning.defaults,
    this.useSubscriptionRules = true,
    this.directProcesses = const [],
    this.fragment = false,
    this.selectors = const [],
  });

  final InboundMode inbound;
  final RoutingPreset routing;

  /// Блокировать рекламу по списку `geosite:category-ads-all`.
  final bool blockAds;
  final bool blockUdp;
  final LanPolicy lan;
  final bool routeOnly;
  final ServerIpOrder ipOrder;
  bool get resolveServer =>
      inbound is TunInbound ||
      dns.resolveServer ||
      ipOrder != ServerIpOrder.auto;
  final bool defaultDirect;
  final RouteResolution resolveRoutes;

  /// Чтение имени для локальных правил. Полный профиль сохраняет свой режим.
  final bool detectDomains;
  final DnsOptions dns;

  /// Порт API статистики (скорость ↓↑ в UI); null — статистика выключена.
  final int? statsApiPort;
  final XrayLogLevel logLevel;
  final int? idleTimeout;

  static int? readIdle(String? value) {
    final seconds = int.tryParse(value ?? '');
    return seconds != null && seconds >= 30 && seconds <= 3600 ? seconds : null;
  }

  /// Объединять TCP-потоки только у совместимой основной ссылки.
  final bool mux;
  final LinkTuning linkTuning;

  /// Для узлов-полных-конфигов (XRAY_JSON): брать их правила маршрутизации
  /// и DNS (по умолчанию да, §6.5). Иначе — только сервер + наши пресеты.
  final bool useSubscriptionRules;
  final List<String> directProcesses;

  /// Разделить первое приветствие TLS только у совместимой основной ссылки.
  final bool fragment;
  final List<ResolvedSelector> selectors;
}
