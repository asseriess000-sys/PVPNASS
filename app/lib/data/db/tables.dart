import 'package:drift/drift.dart';

// Таблицы базы данных (план §6.6). Drift по этим описаниям сам генерирует
// SQL и типизированные классы строк (app_database.g.dart).
//
// Где что хранится:
//  - секреты (ссылка подписки с токеном) — НЕ здесь, а в SecureStore;
//    в таблице лежит только ключ, по которому секрет достаётся оттуда;
//  - всё остальное — здесь, в локальной SQLite-базе приложения.

/// Подписка: откуда скачивать список серверов и что про неё сообщила панель.
@DataClassName('SubscriptionRow')
class Subscriptions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  /// Имя задал пользователь — не перезаписывать названием от панели (схема 2).
  BoolColumn get nameIsCustom => boolean().withDefault(const Constant(false))();

  /// Ключ секрета в SecureStore, где лежит сам URL (в нём токен).
  TextColumn get urlSecretKey => text().unique()();

  TextColumn get userAgentOverride => text().nullable()();
  IntColumn get updateIntervalHours => integer().nullable()();
  DateTimeColumn get lastUpdatedAt => dateTime().nullable()();

  /// Последняя попытка обновления (успешная или нет) — чтобы при ошибке
  /// не «долбить» панель каждую минуту (схема 2).
  DateTimeColumn get lastAttemptAt => dateTime().nullable()();

  /// Код последней ошибки (`SubscriptionFailureCode.name`), а не текст:
  /// текст подбирается на языке интерфейса при показе.
  TextColumn get lastError => text().nullable()();

  // subscription-userinfo: трафик в байтах; total = 0 — безлимит.
  IntColumn get uploadBytes => integer().nullable()();
  IntColumn get downloadBytes => integer().nullable()();
  IntColumn get totalBytes => integer().nullable()();

  /// Срок действия; null — неизвестно, а «бессрочно» (expire=0) хранится как null + флаг ниже.
  DateTimeColumn get expiresAt => dateTime().nullable()();
  BoolColumn get neverExpires => boolean().withDefault(const Constant(false))();

  /// subscription-refill-date: когда обнулится трафик (схема 2).
  DateTimeColumn get refillAt => dateTime().nullable()();

  TextColumn get supportUrl => text().nullable()();
  TextColumn get webPageUrl => text().nullable()();
  TextColumn get announce => text().nullable()();
  TextColumn get routingHint => text().nullable()();

  /// Отправлять ли x-hwid (D17: по умолчанию да).
  BoolColumn get hwidEnabled => boolean().withDefault(const Constant(true))();

  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Сервер (узел). Может принадлежать подписке или быть добавлен вручную.
@DataClassName('ServerNodeRow')
class ServerNodes extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Удалили подписку — удалились и её серверы (cascade).
  IntColumn get subscriptionId => integer().nullable().references(
    Subscriptions,
    #id,
    onDelete: KeyAction.cascade,
  )();

  /// Стабильный ключ узла (адрес+порт+учётка+параметры): по нему при обновлении
  /// подписки понимаем, что это «тот же» сервер, и сохраняем избранное и порядок.
  TextColumn get stableKey => text()();

  /// `server` — сервер; `section` / `notice` — разделитель-заголовок группы
  /// или информационная строка панели (план 2.3b, схема 2).
  TextColumn get kind => text().withDefault(const Constant('server'))();

  TextColumn get name => text()();
  TextColumn get protocol => text()();
  TextColumn get address => text()();
  IntColumn get port => integer()();
  TextColumn get network => text().nullable()();
  TextColumn get security => text().nullable()();

  /// Исходник узла: ссылка или JSON. Содержит учётные данные — в журнал не пишем.
  TextColumn get rawSource => text()();

  /// Полный профиль панели, если подписка дала для ссылки второй формат.
  TextColumn get providerJson => text().nullable()();

  /// Теги как JSON-массив строк.
  TextColumn get tags => text().withDefault(const Constant('[]'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  IntColumn get lastDelayMs => integer().nullable()();
  DateTimeColumn get lastDelayAt => dateTime().nullable()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {subscriptionId, stableKey},
  ];
}

/// Настройки приложения в виде «ключ → значение» (строкой).
/// Почему не отдельные колонки: настройки часто добавляются, а новая строка
/// в такой таблице не требует миграции схемы.
@DataClassName('AppSettingRow')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Профиль маршрутизации: пресет («всё через VPN», «обход РФ»…) или свои правила.
@DataClassName('RoutingProfileRow')
class RoutingProfiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get preset => text()();
  TextColumn get rulesJson => text().withDefault(const Constant('[]'))();
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
}

/// Правило раздельного туннелирования: какое приложение (Android — пакет,
/// Windows — процесс) пускать или не пускать через VPN.
@DataClassName('SplitTunnelRuleRow')
class SplitTunnelRules extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// 'android' | 'windows'
  TextColumn get platform => text()();

  /// 'include' — только эти через VPN; 'exclude' — все, кроме этих.
  TextColumn get mode => text()();

  /// Имя пакета Android или путь/имя процесса Windows.
  TextColumn get target => text()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {platform, target},
  ];
}
