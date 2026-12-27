import 'package:pvpnass/domain/subscription/unsupported_link.dart';

/// Почему не удалось получить или разобрать подписку (план 2.5, 2.10).
///
/// Это КОДЫ, а не тексты: доменная логика не знает про языки интерфейса.
/// Человеческий текст «что случилось и что делать» (RU/EN) подбирает
/// `describeSubscriptionFailure` в слое интерфейса по этому коду.
enum SubscriptionFailureCode {
  /// Ссылка не похожа на адрес подписки (нет http/https, нет хоста).
  invalidUrl,

  /// Нет интернета / сеть недоступна.
  noConnection,

  /// Нельзя выбрать однозначный маршрут или сменился сеанс VPN.
  routeChanged,

  /// Перенаправление переносит данные доступа на другой источник.
  unsafeRedirect,

  /// Обновление заменило бы выход, который сейчас обслуживает трафик.
  activeProfileChanged,

  /// Не удалось найти адрес сервера подписки (DNS).
  dnsFailure,

  /// Сервер не ответил вовремя.
  timeout,

  /// Ошибка защищённого соединения (сертификат, TLS) — часто признак
  /// подмены трафика провайдером.
  tlsError,

  /// 404 — подписки нет (удалена, опечатка в ссылке) или панель скрывает её.
  notFound,

  /// 401/403 — доступ запрещён (подписка отключена, бан).
  forbidden,

  /// 429 — слишком частые запросы.
  rateLimited,

  /// 5xx — ошибка на стороне панели.
  serverError,

  /// Прочие HTTP-коды.
  httpError,

  /// Ответ больше допустимого (защита от мусора).
  tooLarge,

  /// Панель вернула пустой ответ.
  emptyResponse,

  /// Вместо подписки пришла веб-страница (HTML).
  htmlPage,

  /// Ответ не похож ни на один известный формат подписки.
  unknownFormat,

  /// Панель пометила нечитаемое тело как зашифрованное.
  encryptedContent,

  /// В файле WireGuard есть ошибки или неподдерживаемые инструкции.
  wireguardConfig,

  /// Формат понятен, но серверов в нём нет.
  noServers,

  /// Обновление заменило бы ранее полученный JSON простой ссылкой.
  missingProfile,

  damagedRefresh,
  formatChange,

  /// Срок подписки истёк, серверов нет.
  expired,

  /// Панель требует HWID, а наш не получила/не приняла (заглушка
  /// «Приложение не поддерживается»).
  hwidNotSupported,

  /// Достигнут лимит устройств на панели.
  hwidLimitReached,

  /// Запрос отменён (например, пользователь закрыл экран).
  cancelled,
}

class SubscriptionFailure implements Exception {
  const SubscriptionFailure(
    this.code, {
    this.httpStatus,
    this.notices = const [],
    this.positions = const [],
    this.unsupported = const {},
  });

  final SubscriptionFailureCode code;

  /// HTTP-код ответа, если он был.
  final int? httpStatus;
  final List<int> positions;
  final Set<UnsupportedLink> unsupported;

  /// Информационные строки панели (заглушки `0.0.0.0` с текстом) — часто
  /// в них сама панель объясняет причину: «Подписка истекла» и т.п.
  final List<String> notices;

  // Ссылку подписки и текст ответа сюда НЕ кладём: исключение может
  // попасть в журнал, а в ссылке — токен.
  @override
  String toString() =>
      'SubscriptionFailure(${code.name}'
      '${httpStatus == null ? '' : ', http $httpStatus'})';
}
