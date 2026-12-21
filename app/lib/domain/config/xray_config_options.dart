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
    this.listen = '127.0.0.1',
  });

  final int socksPort;
  final int? httpPort;
  final LocalAuth? auth;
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

/// Все настройки сборки конфига.
@immutable
class XrayConfigOptions {
  const XrayConfigOptions({
    required this.inbound,
    this.routing = RoutingPreset.bypassLan,
    this.blockAds = false,
    this.resolveRoutes = RouteResolution.auto,
    this.detectDomains = true,
    this.dns = const DnsOptions(),
    this.statsApiPort,
    this.logLevel = XrayLogLevel.warning,
    this.mux = false,
    this.useSubscriptionRules = true,
    this.directProcesses = const [],
    this.fragment = false,
    this.selectors = const [],
  });

  final InboundMode inbound;
  final RoutingPreset routing;

  /// Блокировать рекламу по списку `geosite:category-ads-all`.
  final bool blockAds;
  final RouteResolution resolveRoutes;

  /// Чтение имени для локальных правил. Полный профиль сохраняет свой режим.
  final bool detectDomains;
  final DnsOptions dns;

  /// Порт API статистики (скорость ↓↑ в UI); null — статистика выключена.
  final int? statsApiPort;
  final XrayLogLevel logLevel;

  /// Объединять TCP-потоки только у совместимой основной ссылки.
  final bool mux;

  /// Для узлов-полных-конфигов (XRAY_JSON): брать их правила маршрутизации
  /// и DNS (по умолчанию да, §6.5). Иначе — только сервер + наши пресеты.
  final bool useSubscriptionRules;
  final List<String> directProcesses;

  /// Разделить первое приветствие TLS только у совместимой основной ссылки.
  final bool fragment;
  final List<ResolvedSelector> selectors;
}
