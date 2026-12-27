import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/parsers/subscription_text.dart';
import 'package:pvpnass/data/parsers/subscription_url.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/panel_profiles.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/subscription/subscription_metadata.dart';
import 'package:pvpnass/domain/subscription/unsupported_link.dart';

/// Локальный HTTP-прокси нашего ядра Xray (когда VPN включён) — запасной
/// путь, если прямой запрос к панели не прошёл (её могут блокировать).
/// Почему HTTP, а не SOCKS: встроенный HTTP-клиент Dart умеет только HTTP-прокси.
class LocalHttpProxy {
  const LocalHttpProxy({
    required this.port,
    this.host = '127.0.0.1',
    this.user,
    this.password,
  });
  final String host;
  final int port;
  final String? user;
  final String? password;
}

/// Настройки загрузки. Значения по умолчанию — разумные для мобильной сети.
class SubscriptionClientOptions {
  const SubscriptionClientOptions({
    this.connectTimeout = const Duration(seconds: 10),
    this.receiveTimeout = const Duration(seconds: 20),
    this.maxBytes = 10 * 1024 * 1024,
    this.retryDelays = const [
      Duration(milliseconds: 600),
      Duration(milliseconds: 1800),
    ],
    this.maxRedirects = 5,
  });

  final Duration connectTimeout;
  final Duration receiveTimeout;

  /// Лимит ответа: подписка — это текст; 10 МБ хватит на десятки тысяч
  /// серверов, а больше — почти наверняка мусор или ошибка панели.
  final int maxBytes;

  /// Паузы между повторами (backoff): число повторов = длина списка.
  final List<Duration> retryDelays;
  final int maxRedirects;
}

typedef _DecodedBody = ({
  ParsedSubscription parsed,
  SubscriptionDirectives directives,
});

/// Только ответ на условный GET той же исходной подписки. Здесь нет
/// новых данных и заголовки 304 не заменяют настройки сохранённой панели.
final class SubscriptionNotModified implements Exception {
  const SubscriptionNotModified({required this.viaLocalProxy});
  final bool viaLocalProxy;
}

/// Успешно полученная и разобранная подписка.
class SubscriptionResponse {
  const SubscriptionResponse({
    required this.metadata,
    required this.parsed,
    required this.viaLocalProxy,
    this.providerProfiles = const {},
    this.additionalFormat,
    this.additionalFailure,
    this.contentType,
    this.extraCount = 0,
    this.primaryCount,
    this.redirected = false,
    this.filterDisabled = false,
    this.hideUrl = false,
    this.hideCheck = false,
    this.extras = ProviderExtras.empty,
    this.viaFallback = false,
    this.externalFallback = false,
    this.fallback,
    this.etag,
    SubscriptionMetadata? httpMetadata,
  }) : _httpMetadata = httpMetadata ?? metadata;

  final SubscriptionMetadata metadata;
  final SubscriptionMetadata _httpMetadata;
  final SubscriptionFormat? additionalFormat;
  final SubscriptionFailureCode? additionalFailure;
  final int extraCount;
  final int? primaryCount;
  final bool redirected;
  final bool filterDisabled;
  final bool hideUrl;
  final bool hideCheck;
  final ProviderExtras extras;
  final bool viaFallback;
  final bool externalFallback;

  /// Отдельно от metadata. Адрес нельзя передавать в подписи и журналы.
  final Uri? fallback;
  final String? etag;
  final String? contentType;

  final ParsedSubscription parsed;
  final Map<String, String> providerProfiles;

  /// Пришлось идти через локальный прокси (прямой путь не сработал).
  final bool viaLocalProxy;
}

/// Такой адаптер принимает publicFallback только в прямом режиме Android,
/// проверяет каждую полученную запись DNS до подключения и не следует
/// перенаправлениям. Остальные транспорты пропускают эту попытку.
abstract interface class PublicFallbackAdapter implements HttpClientAdapter;

/// Одно разрешение на операцию, включая повторы и второй формат панели.
/// Проверка при завершении учитывает и ответы без тела (например, 304).
abstract interface class SubscriptionRoute {
  HttpClientAdapter adapter(SubscriptionClientOptions options);
  bool get allowExternalFallback;
  Future<void> finish();
}

/// HTTP-клиент подписок (план 2.5, 2.10).
class SubscriptionClient {
  SubscriptionClient({
    required this.appVersion,
    required this.identity,
    this.osName = 'Windows',
    this.localProxy,
    this.directAdapter,
    this.acquireRoute,
    this.options = const SubscriptionClientOptions(),
    this.rules = const EntryRules(),
    Future<void> Function(Duration)? sleep,
  }) : _sleep = sleep ?? Future<void>.delayed;

  static final _entityTag = RegExp(r'^(?:W/)?"[\x21\x23-\x7e]{1,256}"$');
  static final _encrypted = RegExp(r'^[A-Za-z0-9+/]{22}==$');
  static bool validTag(String? value) =>
      value != null && _entityTag.hasMatch(value);

  final String appVersion;
  final String osName;

  /// Сведения об устройстве для заголовков `x-hwid`… (D17).
  final Future<DeviceIdentity> Function() identity;

  /// Даёт адрес локального прокси, если VPN сейчас включён (иначе null).
  final Future<LocalHttpProxy?> Function()? localProxy;
  // Отдельный клиент только для прямого GET. У повторной попытки через
  // Xray свои настройки локального порта и авторизации.
  final HttpClientAdapter? Function(SubscriptionClientOptions options)?
  directAdapter;
  final Future<SubscriptionRoute> Function(Uri source)? acquireRoute;
  final SubscriptionClientOptions options;
  final EntryRules rules;
  final Future<void> Function(Duration) _sleep;

  /// Тайм-аут действует на одну попытку соединения и ожидание данных.
  /// Не меняем общий клиент во время параллельной загрузки другой подписки.
  SubscriptionClient withTimeout(
    Duration? timeout, {
    bool addressCheck = false,
  }) {
    if (timeout == null && !addressCheck) return this;
    return SubscriptionClient(
      appVersion: appVersion,
      identity: identity,
      osName: osName,
      localProxy: addressCheck ? null : localProxy,
      directAdapter: directAdapter,
      acquireRoute: acquireRoute,
      options: SubscriptionClientOptions(
        connectTimeout: timeout ?? options.connectTimeout,
        receiveTimeout: timeout ?? options.receiveTimeout,
        maxBytes: options.maxBytes,
        // Проверяем только тот адрес, домен которого подтвердил владелец.
        // Дополнительный формат панели разрешён лишь на том же источнике.
        retryDelays: addressCheck ? const [] : options.retryDelays,
        maxRedirects: addressCheck ? 0 : options.maxRedirects,
      ),
      rules: rules,
      sleep: _sleep,
    );
  }

  /// `PVPNASS/0.1.0 (Windows)`. Проверено на правилах панели владельца:
  /// не начинается с имён Clash-клиентов и не содержит «sfi/sfm/sft/karing/
  /// singbox» — иначе Remnawave отдала бы чужой формат (§5.6).
  static String userAgentFor(String version, String os) =>
      'PVPNASS/$version ($os)';

  /// Не попадает ли User-Agent под «чужие» правила ответа Remnawave.
  static bool isUserAgentSafe(String ua) {
    final lower = ua.toLowerCase();
    const prefixes = [
      'flclash', 'rabbit', 'flowvy', 'murge', 'mihomo', 'prizrak-box', //
      'koala-clash', 'clash', 'stash',
    ];
    const contains = ['sfi', 'sfm', 'sft', 'karing', 'singbox'];
    return !prefixes.any(lower.startsWith) && !contains.any(lower.contains);
  }

  /// Скачать и разобрать подписку. Бросает [SubscriptionFailure].
  Future<SubscriptionResponse> fetch(
    String url, {
    bool sendHwid = true,
    String? userAgentOverride,
    CancelToken? cancelToken,
    String? fallbackUrl,
    ConfirmedFallback? crossOrigin,
    String? ifNoneMatch,
    Future<bool> Function()? mayFallback,
  }) async {
    final uri = SubscriptionUrl.parse(url.trim())?.removeFragment();
    final agent = userAgentOverride ?? userAgentFor(appVersion, osName);
    if (uri == null || !RegExp(r'^[ -~]{1,256}$').hasMatch(agent)) {
      throw const SubscriptionFailure(SubscriptionFailureCode.invalidUrl);
    }
    if (cancelToken?.isCancelled ?? false) {
      throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
    }
    final route = await acquireRoute?.call(uri);
    try {
      return await _fetch(
        uri,
        agent,
        url,
        route: route,
        sendHwid: sendHwid,
        cancelToken: cancelToken,
        fallbackUrl: fallbackUrl,
        crossOrigin: crossOrigin,
        ifNoneMatch: ifNoneMatch,
        mayFallback: mayFallback,
      );
    } finally {
      if (route != null) await route.finish();
    }
  }

  Future<SubscriptionResponse> _fetch(
    Uri uri,
    String agent,
    String url, {
    required SubscriptionRoute? route,
    required bool sendHwid,
    CancelToken? cancelToken,
    String? fallbackUrl,
    ConfirmedFallback? crossOrigin,
    String? ifNoneMatch,
    Future<bool> Function()? mayFallback,
  }) async {
    final headers = <String, String>{
      'User-Agent': agent,
      if (validTag(ifNoneMatch)) 'If-None-Match': ifNoneMatch!,
      // Не text/html: иначе Remnawave отдаёт веб-страницу подписки (§5.6).
      'Accept': '*/*',
      if (sendHwid) ...(await identity()).headers,
    };

    final backup = fallbackUrl != null
        ? FallbackUrl.resolve(uri.toString(), fallbackUrl)
        : crossOrigin == null
        ? FallbackUrl.fromFragment(url.trim())
        : osName == 'Android' && mayFallback != null
        ? crossOrigin.forPrimary(uri)
        : null;
    LocalHttpProxy? proxy;
    var secure = true;
    try {
      try {
        return await _subscription(
          uri,
          headers,
          null,
          cancelToken,
          backup,
          route,
        );
      } on SubscriptionFailure catch (direct) {
        // Запрещаем второй транспорт при ошибке закреплённого маршрута.
        if (route != null) rethrow;
        // Через туннель пробуем только при сетевых ошибках: на 404/HWID
        // панель ответит то же самое и через VPN.
        const network = {
          SubscriptionFailureCode.noConnection,
          SubscriptionFailureCode.dnsFailure,
          SubscriptionFailureCode.timeout,
          SubscriptionFailureCode.tlsError,
        };
        secure = direct.code != SubscriptionFailureCode.tlsError;
        if (network.contains(direct.code)) proxy = await localProxy?.call();
        if (proxy == null) rethrow;
        return await _subscription(
          uri,
          headers,
          proxy,
          cancelToken,
          backup,
          null,
        );
      }
    } on SubscriptionFailure catch (failure) {
      const temporary = {
        SubscriptionFailureCode.noConnection,
        SubscriptionFailureCode.dnsFailure,
        SubscriptionFailureCode.timeout,
        SubscriptionFailureCode.serverError,
      };
      if (!secure || backup == null || !temporary.contains(failure.code)) {
        rethrow;
      }
      final external = backup.origin != uri.origin;
      if (external &&
          (proxy != null || route?.allowExternalFallback == false)) {
        rethrow;
      }
      if (mayFallback != null && !await mayFallback()) {
        throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
      }
      // Одна попытка по полностью указанному адресу. Не переносим путь
      // или параметры основной ссылки и не достраиваем второй формат.
      final dio = _dio(proxy, route);
      try {
        if (external && dio.httpClientAdapter is! PublicFallbackAdapter) {
          rethrow;
        }
        return await _once(
          dio,
          backup,
          external
              ? const {'User-Agent': 'PVPNASS/1 (Android)', 'Accept': '*/*'}
              : headers,
          proxy,
          cancelToken,
          fallback: true,
          paired: uri,
        );
      } finally {
        dio.close(force: true);
      }
    }
  }

  Future<SubscriptionResponse> _subscription(
    Uri uri,
    Map<String, String> headers,
    LocalHttpProxy? proxy,
    CancelToken? cancelToken,
    Uri? backup,
    SubscriptionRoute? route,
  ) async {
    // Оба ответа одной панели обычно приходят по одному HTTPS-соединению.
    // Держим его только в пределах этой операции, без общего кэша HWID.
    final dio = _dio(proxy, route);
    try {
      return await _download(dio, uri, headers, proxy, cancelToken, backup);
    } finally {
      dio.close(force: true);
    }
  }

  Future<SubscriptionResponse> _download(
    Dio dio,
    Uri uri,
    Map<String, String> headers,
    LocalHttpProxy? proxy,
    CancelToken? cancelToken,
    Uri? backup,
  ) async {
    final base = await _withRetries(
      dio,
      uri,
      headers,
      proxy,
      cancelToken,
      backup,
    );
    final links = base.parsed.nodes;
    if (base.parsed.format == SubscriptionFormat.wireguardConfig ||
        links.any((e) => e.node is XrayJsonNode)) {
      return base;
    }
    // У сокращённой ссылки адрес обработчика неизвестен. Не достраиваем
    // новый путь на промежуточном сайте по заголовкам конечной панели.
    if (base.redirected) return base;
    SubscriptionFailureCode? failure;
    // Комментарий в статическом файле не должен запускать новый запрос.
    for (final candidate in PanelProfiles.candidates(uri, base._httpMetadata)) {
      try {
        final extra = await _once(
          dio,
          candidate,
          headers,
          proxy,
          cancelToken,
          supplement: true,
        );
        if (extra.parsed.nodes.any((e) => e.node is! XrayJsonNode)) {
          failure = SubscriptionFailureCode.unknownFormat;
          continue;
        }
        return _merge(base, extra, links);
      } on SubscriptionFailure catch (e) {
        if (e.code == SubscriptionFailureCode.cancelled ||
            e.code == SubscriptionFailureCode.routeChanged ||
            e.code == SubscriptionFailureCode.hwidLimitReached ||
            e.code == SubscriptionFailureCode.hwidNotSupported) {
          rethrow;
        }
        failure = e.code;
        if (!const {
          SubscriptionFailureCode.notFound,
          SubscriptionFailureCode.unknownFormat,
          SubscriptionFailureCode.noServers,
          SubscriptionFailureCode.emptyResponse,
          SubscriptionFailureCode.htmlPage,
          SubscriptionFailureCode.httpError,
        }.contains(e.code)) {
          break;
        }
      }
    }
    if (failure == null) return base;
    // Отказ дополнительного формата не ломает первичный импорт ссылок.
    // При обновлении репозиторий не даст ему заменить сохранённый JSON.
    return SubscriptionResponse(
      metadata: base.metadata,
      filterDisabled: base.filterDisabled,
      hideUrl: base.hideUrl,
      hideCheck: base.hideCheck,
      extras: base.extras,
      fallback: base.fallback,
      parsed: base.parsed,
      viaLocalProxy: base.viaLocalProxy,
      contentType: base.contentType,
      additionalFailure: failure,
    );
  }

  static SubscriptionResponse _merge(
    SubscriptionResponse base,
    SubscriptionResponse extra,
    List<NodeEntry> links,
  ) {
    // Имя различает профили на одном сервере. Не угадываем соответствие
    // по позиции: шаблоны панели могут менять порядок и набор узлов.
    (String, String, String, int, String, String, String?) identityOf(
      ServerNode n,
    ) {
      final s = n.summary;
      final network = s.network == 'tcp' ? 'raw' : s.network;
      return (
        n.name.trim(),
        s.protocol,
        s.address.toLowerCase(),
        s.port,
        network ?? 'raw',
        s.security ?? 'none',
        _credential(n),
      );
    }

    final byIdentity = <Object, List<NodeEntry>>{};
    for (final link in links) {
      (byIdentity[identityOf(link.node)] ??= []).add(link);
    }
    final configs = <Object, List<NodeEntry>>{};
    for (final profile in extra.parsed.nodes) {
      (configs[identityOf(profile.node)] ??= []).add(profile);
    }
    final profiles = <String, String>{};
    final entries = [...base.parsed.entries];
    for (final group in configs.entries) {
      final candidates = byIdentity[group.key];
      if (candidates?.length == 1 && group.value.length == 1) {
        profiles[candidates!.single.stableKey] =
            group.value.single.node.rawSource;
      } else {
        entries.addAll(group.value);
      }
    }
    return SubscriptionResponse(
      metadata: base.metadata,
      filterDisabled: base.filterDisabled,
      hideUrl: base.hideUrl,
      hideCheck: base.hideCheck,
      extras: base.extras,
      fallback: base.fallback,
      parsed: base.parsed.copyWith(
        entries: entries,
        failures: [...base.parsed.failures, ...extra.parsed.failures],
      ),
      primaryCount: links.length,
      contentType: base.contentType,
      extraCount: extra.parsed.nodes.length,
      additionalFormat: extra.parsed.format,
      providerProfiles: profiles,
      viaLocalProxy: base.viaLocalProxy,
    );
  }

  // На одном адресе и порту бывают разные учётные записи. Даже при совпадении
  // имени нельзя незаметно заменить ссылку профилем другой учётной записи.
  static String? _credential(ServerNode node) {
    if (node is LinkNode) return node.outbound.settings.credential;
    final out = (node as XrayJsonNode).mainOutbound;
    final settings = Json.map(out['settings']) ?? const {};
    final endpoint =
        Json.map(Json.list(settings['vnext'])?.firstOrNull) ??
        Json.map(Json.list(settings['servers'])?.firstOrNull) ??
        settings;
    final account =
        Json.map(Json.list(endpoint['users'])?.firstOrNull) ?? endpoint;
    return switch (node.summary.protocol) {
      'vless' || 'vmess' => Json.string(account['id']),
      'trojan' => Json.string(account['password']),
      'shadowsocks' => "${account['method']}:${account['password']}",
      'wireguard' => Json.string(settings['secretKey']),
      'hysteria' => Json.string(
        Json.map(Json.map(out['streamSettings'])?['hysteriaSettings'])?['auth'],
      ),
      'http' || 'socks' => "${account['user'] ?? ''}:${account['pass'] ?? ''}",
      _ => null,
    };
  }

  Future<SubscriptionResponse> _withRetries(
    Dio dio,
    Uri uri,
    Map<String, String> headers,
    LocalHttpProxy? proxy,
    CancelToken? cancelToken,
    Uri? backup,
  ) async {
    for (var attempt = 0; ; attempt++) {
      try {
        return await _once(
          dio,
          uri,
          headers,
          proxy,
          cancelToken,
          paired: backup,
        );
      } on SubscriptionFailure catch (f) {
        const retryable = {
          SubscriptionFailureCode.noConnection,
          SubscriptionFailureCode.dnsFailure,
          SubscriptionFailureCode.timeout,
          SubscriptionFailureCode.serverError,
        };
        if (!retryable.contains(f.code) ||
            attempt >= options.retryDelays.length) {
          rethrow;
        }
        final delay = _sleep(options.retryDelays[attempt]);
        if (cancelToken == null) {
          await delay;
        } else {
          await Future.any<void>([
            delay,
            cancelToken.whenCancel.then<void>((_) {}),
          ]);
          if (cancelToken.isCancelled) {
            throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
          }
        }
      }
    }
  }

  Future<SubscriptionResponse> _once(
    Dio dio,
    Uri uri,
    Map<String, String> headers,
    LocalHttpProxy? proxy,
    CancelToken? cancelToken, {
    bool supplement = false,
    bool fallback = false,
    Uri? paired,
  }) async {
    if (cancelToken?.isCancelled ?? false) {
      throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
    }
    // У Dio receiveTimeout начинается заново с каждым блоком. Ограничим
    // также всю попытку с перенаправлениями. Для повтора нужен новый
    // токен, поэтому не отменяем токен экрана или фоновой задачи.
    CancelToken? current;
    var timedOut = false;
    var received = false;
    if (cancelToken != null) {
      unawaited(cancelToken.whenCancel.then<void>((_) => current?.cancel()));
    }
    final deadline = Timer(options.connectTimeout + options.receiveTimeout, () {
      timedOut = true;
      current?.cancel();
    });
    try {
      var target = uri;
      var redirected = false;
      var sameOrigin = true;
      late Response<ResponseBody> response;
      for (var hop = 0; ; hop++) {
        if (timedOut) {
          throw const SubscriptionFailure(SubscriptionFailureCode.timeout);
        }
        if (cancelToken?.isCancelled ?? false) {
          throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
        }
        current = CancelToken();
        // HWID выдан конкретной панели. Не передаём его и данные ПК
        // стороннему сайту, на который она перенаправляет загрузку.
        response = await dio.getUri<ResponseBody>(
          target,
          options: Options(
            extra: {
              if (fallback && paired != null && target.origin != paired.origin)
                'publicFallback': true,
            },
            headers: {
              if (!sameOrigin) ...{
                'User-Agent': userAgentFor(appVersion, osName),
                'Accept': '*/*',
              } else
                for (final entry in headers.entries)
                  if (entry.key != 'If-None-Match' ||
                      !supplement && !fallback && !redirected)
                    entry.key: entry.value,
            },
          ),
          cancelToken: current,
        );
        if (!const {301, 302, 303, 307, 308}.contains(response.statusCode)) {
          break;
        }
        await response.data?.stream.listen(null).cancel();
        current.cancel();
        if (fallback) {
          throw const SubscriptionFailure(SubscriptionFailureCode.invalidUrl);
        }
        final locations = response.headers.map['location'];
        if (locations == null ||
            locations.length != 1 ||
            hop >= options.maxRedirects) {
          throw SubscriptionFailure(
            SubscriptionFailureCode.httpError,
            httpStatus: response.statusCode,
          );
        }
        final resolved = SubscriptionUrl.redirect(target, locations.single);
        if (resolved == null ||
            (supplement && resolved.origin != uri.origin) ||
            (target.scheme == 'https' && resolved.scheme != 'https')) {
          throw const SubscriptionFailure(SubscriptionFailureCode.invalidUrl);
        }
        if (SubscriptionUrl.exposesCredentials(uri, resolved) ||
            redirected &&
                SubscriptionUrl.exposesCredentials(target, resolved)) {
          throw const SubscriptionFailure(
            SubscriptionFailureCode.unsafeRedirect,
          );
        }
        redirected = true;
        sameOrigin = sameOrigin && resolved.origin == uri.origin;
        target = resolved;
      }
      final status = response.statusCode ?? 0;
      final responseHeaders = {
        for (final e in response.headers.map.entries)
          e.key.toLowerCase(): e.value.join(', '),
      };
      final metadata = SubscriptionHeaders.parse(responseHeaders);
      final tag = responseHeaders['etag'];
      final primary = !fallback && !redirected && !supplement;
      if (status != 200) {
        await response.data?.stream.listen(null).cancel();
        if (status == 304 &&
            primary &&
            headers.containsKey('If-None-Match') &&
            (tag == null || tag == headers['If-None-Match']) &&
            !metadata.hwid.limitReached &&
            !metadata.hwid.notSupported) {
          throw SubscriptionNotModified(viaLocalProxy: proxy != null);
        }
        throw _statusFailure(status, metadata);
      }
      final type = responseHeaders['content-type']?.split(';');
      if (const {
        'text/html',
        'application/xhtml+xml',
      }.contains(type?.first.trim().toLowerCase())) {
        await response.data?.stream.listen(null).cancel();
        throw const SubscriptionFailure(SubscriptionFailureCode.htmlPage);
      }
      final charset = type
          ?.skip(1)
          .map((s) => s.trim().toLowerCase())
          .where((s) => s.startsWith('charset='))
          .firstOrNull
          ?.substring(8)
          .replaceAll('"', '');
      final bytes = await _readLimited(response.data!);
      received = true;
      deadline.cancel();
      if (timedOut) {
        throw const SubscriptionFailure(SubscriptionFailureCode.timeout);
      }
      if (cancelToken?.isCancelled ?? false) {
        throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
      }
      final directives = SubscriptionDirectives(responseHeaders);
      final _DecodedBody body;
      try {
        body = bytes.length < 65536
            ? _decode(bytes, charset, metadata, rules, directives)
            : await _parseLarge(bytes, charset, metadata, rules, directives);
      } on SubscriptionFailure catch (failure) {
        // Явная пометка Happ даёт подсказку только для непонятного тела.
        // Не мешаем открытым ответам и ошибкам доступа или лимита устройств.
        if (failure.code == SubscriptionFailureCode.unknownFormat &&
            _encrypted.hasMatch(responseHeaders['encrypt-tag']?.trim() ?? '')) {
          throw const SubscriptionFailure(
            SubscriptionFailureCode.encryptedContent,
          );
        }
        rethrow;
      }
      if (cancelToken?.isCancelled ?? false) {
        throw const SubscriptionFailure(SubscriptionFailureCode.cancelled);
      }
      final alternate = primary
          ? FallbackUrl.resolve(uri.toString(), body.directives.address)
          : null;
      final privateUrls = [
        uri,
        target,
        ?paired,
        ?alternate,
        ?PanelProfiles.accountPage(uri),
        if (target != uri) ?PanelProfiles.accountPage(target),
      ];
      final external =
          fallback && paired != null && target.origin != paired.origin;
      return SubscriptionResponse(
        externalFallback: external,
        metadata: external
            ? const SubscriptionMetadata()
            : SubscriptionHeaders.forCard(
                body.directives.metadata(metadata),
                privateUrls,
              ),
        extras: primary
            ? body.directives.extras(
                privateUrls,
                android: osName == 'Android' && uri.scheme == 'https',
              )
            : ProviderExtras.empty,
        httpMetadata: metadata,
        etag: primary && validTag(tag) && body.parsed.failures.isEmpty
            ? tag
            : null,
        redirected: redirected,
        viaFallback: fallback,
        filterDisabled: body.directives.filterDisabled,
        hideUrl: body.directives.hideUrl,
        hideCheck: body.directives.hideCheck,
        fallback: alternate,
        contentType: switch (type?.first.toLowerCase()) {
          'application/json' => 'application/json',
          'text/plain' => 'text/plain',
          _ => null,
        },
        parsed: body.parsed,
        viaLocalProxy: proxy != null,
      );
    } on DioException catch (e) {
      if (timedOut) {
        throw const SubscriptionFailure(SubscriptionFailureCode.timeout);
      }
      throw mapError(e);
    } on SubscriptionFailure catch (failure) {
      if (timedOut && failure.code == SubscriptionFailureCode.cancelled) {
        throw const SubscriptionFailure(SubscriptionFailureCode.timeout);
      }
      rethrow;
    } on TimeoutException {
      throw const SubscriptionFailure(SubscriptionFailureCode.timeout);
    } finally {
      deadline.cancel();
      if (!received) current?.cancel();
      current = null;
    }
  }

  Dio _dio(LocalHttpProxy? proxy, SubscriptionRoute? route) {
    final direct =
        route?.adapter(options) ??
        (proxy == null ? directAdapter?.call(options) : null);
    return Dio(
        BaseOptions(
          connectTimeout: options.connectTimeout,
          receiveTimeout: options.receiveTimeout,
          responseType: ResponseType.stream,
          followRedirects: false,
          maxRedirects: options.maxRedirects,
          // Код ответа разбираем сами — чтобы прочитать заголовки HWID и у 404.
          validateStatus: (_) => true,
        ),
      )
      ..httpClientAdapter =
          direct ??
          IOHttpClientAdapter(
            createHttpClient: () {
              final client = HttpClient()
                ..connectionTimeout = options.connectTimeout
                // Системный прокси Windows НЕ используем: запрос идёт либо
                // напрямую, либо явно через наш локальный прокси.
                ..findProxy = (_) => proxy == null
                    ? 'DIRECT'
                    : 'PROXY ${proxy.host}:${proxy.port}';
              if (proxy?.user != null) {
                client.addProxyCredentials(
                  proxy!.host,
                  proxy.port,
                  '',
                  HttpClientBasicCredentials(proxy.user!, proxy.password ?? ''),
                );
              }
              return client;
            },
          );
  }

  Future<Uint8List> _readLimited(ResponseBody body) async {
    if ((body.contentLength) > options.maxBytes) {
      await body.stream.listen(null).cancel();
      throw const SubscriptionFailure(SubscriptionFailureCode.tooLarge);
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in body.stream.timeout(options.receiveTimeout)) {
      bytes.add(chunk);
      if (bytes.length > options.maxBytes) {
        // Выход из цикла отменяет загрузку остатка.
        throw const SubscriptionFailure(SubscriptionFailureCode.tooLarge);
      }
    }
    return bytes.takeBytes();
  }

  /// Успешный HTTP-ответ → серверы, с распознаванием заглушек HWID.
  // В изолят передаём только текст и правила. Не захватываем HTTP-клиент,
  // открытые сокеты или объект базы данных вместе с замыканием.
  static Future<_DecodedBody> _parseLarge(
    Uint8List bytes,
    String? charset,
    SubscriptionMetadata metadata,
    EntryRules rules,
    SubscriptionDirectives directives,
  ) => Isolate.run(() => _decode(bytes, charset, metadata, rules, directives));

  static _DecodedBody _decode(
    Uint8List bytes,
    String? charset,
    SubscriptionMetadata metadata,
    EntryRules rules,
    SubscriptionDirectives directives,
  ) {
    try {
      final parsed = _interpret(
        SubscriptionText.decode(bytes, charset: charset),
        metadata,
        rules,
        directives,
      );
      return (parsed: parsed, directives: directives);
    } on FormatException {
      throw const SubscriptionFailure(SubscriptionFailureCode.unknownFormat);
    }
  }

  static ParsedSubscription _interpret(
    String body,
    SubscriptionMetadata metadata,
    EntryRules rules,
    SubscriptionDirectives directives,
  ) {
    if (metadata.hwid.limitReached) {
      throw const SubscriptionFailure(SubscriptionFailureCode.hwidLimitReached);
    }
    final ParsedSubscription parsed;
    try {
      parsed = SubscriptionParser.parse(
        body,
        rules: rules,
        onComment: directives.comment,
        onEnvelope: directives.envelope,
      );
    } on SubscriptionFailure catch (f) {
      if (metadata.hwid.notSupported) {
        throw const SubscriptionFailure(
          SubscriptionFailureCode.hwidNotSupported,
        );
      }
      if (f.code == SubscriptionFailureCode.emptyResponse &&
          directives.metadata(metadata).traffic?.isExpiredAt(DateTime.now()) ==
              true) {
        throw const SubscriptionFailure(SubscriptionFailureCode.expired);
      }
      rethrow;
    }
    if (!metadata.hwid.notSupported && parsed.nodes.isNotEmpty) return parsed;

    final notices = parsed.separators.map((s) => s.title).toList();
    // Заглушка Remnawave: 200 OK, один узел 0.0.0.0 и x-hwid-not-supported.
    if (metadata.hwid.notSupported) {
      throw SubscriptionFailure(
        SubscriptionFailureCode.hwidNotSupported,
        notices: notices,
      );
    }
    if (directives.metadata(metadata).traffic?.isExpiredAt(DateTime.now()) ??
        false) {
      throw SubscriptionFailure(
        SubscriptionFailureCode.expired,
        notices: notices,
      );
    }
    throw SubscriptionFailure(
      SubscriptionFailureCode.noServers,
      notices: notices,
      unsupported: UnsupportedLink.fromFailures(parsed.failures),
    );
  }

  static SubscriptionFailure _statusFailure(
    int status,
    SubscriptionMetadata metadata,
  ) {
    // Remnawave без HWID при включённом лимите отвечает 404 —
    // заголовки x-hwid-* подсказывают настоящую причину.
    if (metadata.hwid.limitReached) {
      return SubscriptionFailure(
        SubscriptionFailureCode.hwidLimitReached,
        httpStatus: status,
      );
    }
    if (metadata.hwid.notSupported) {
      return SubscriptionFailure(
        SubscriptionFailureCode.hwidNotSupported,
        httpStatus: status,
      );
    }
    if (status >= 500 &&
        metadata.traffic?.isExpiredAt(DateTime.now()) == true) {
      return SubscriptionFailure(
        SubscriptionFailureCode.expired,
        httpStatus: status,
      );
    }
    final code = switch (status) {
      404 || 410 => SubscriptionFailureCode.notFound,
      401 || 403 => SubscriptionFailureCode.forbidden,
      429 => SubscriptionFailureCode.rateLimited,
      >= 500 && < 600 => SubscriptionFailureCode.serverError,
      _ => SubscriptionFailureCode.httpError,
    };
    return SubscriptionFailure(code, httpStatus: status);
  }

  /// Техническая ошибка сети → понятный код (публично — для тестов).
  static SubscriptionFailure mapError(Object error) {
    if (error is SubscriptionFailure) return error;
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.transformTimeout:
          return const SubscriptionFailure(SubscriptionFailureCode.timeout);
        case DioExceptionType.badCertificate:
          return const SubscriptionFailure(SubscriptionFailureCode.tlsError);
        case DioExceptionType.cancel:
          return const SubscriptionFailure(SubscriptionFailureCode.cancelled);
        case DioExceptionType.badResponse:
        case DioExceptionType.connectionError:
        case DioExceptionType.unknown:
          if (error.error case final Object inner) return mapError(inner);
          return const SubscriptionFailure(
            SubscriptionFailureCode.noConnection,
          );
      }
    }
    if (error is TlsException) {
      return const SubscriptionFailure(SubscriptionFailureCode.tlsError);
    }
    if (error is SocketException) {
      final message = error.message.toLowerCase();
      final code = error.osError?.errorCode;
      // Windows: 11001 WSAHOST_NOT_FOUND, 11004 WSANO_DATA; Linux/Android: «host lookup».
      if (message.contains('host lookup') || code == 11001 || code == 11004) {
        return const SubscriptionFailure(SubscriptionFailureCode.dnsFailure);
      }
      return const SubscriptionFailure(SubscriptionFailureCode.noConnection);
    }
    if (error is TimeoutException) {
      return const SubscriptionFailure(SubscriptionFailureCode.timeout);
    }
    if (error is HttpException) {
      return const SubscriptionFailure(SubscriptionFailureCode.noConnection);
    }
    return const SubscriptionFailure(SubscriptionFailureCode.noConnection);
  }
}
