import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

part 'subscription_entry.freezed.dart';

/// Вид записи-«не сервера».
enum SeparatorKind {
  /// Заголовок секции: владелец панели делит список записями с `⬇️`
  /// (например «⬇️⬇️ ОБХОД "БС" НИЖЕ ⬇️⬇️»).
  section,

  /// Информационная строка: фиктивный узел `0.0.0.0` без `⬇️`
  /// (так панели пишут «Осталось 10 ГБ», «Подписка истекла» и т.п.).
  notice,
}

/// Одна запись списка подписки — сервер или разделитель (план 2.3b).
@freezed
sealed class SubscriptionEntry with _$SubscriptionEntry {
  /// Настоящий сервер.
  const factory SubscriptionEntry.node({
    required ServerNode node,

    /// Стабильный ключ (адрес+порт+учётка+параметры, без имени):
    /// по нему при обновлении понимаем, что это «тот же» сервер.
    required String stableKey,

    /// Узел-«Автовыбор» (балансировщик на стороне панели) — бейдж в UI.
    @Default(false) bool isAutoSelect,
  }) = NodeEntry;

  /// Заголовок группы или информационная строка — не сервер:
  /// без пинга, без выбора, не участвует в автовыборе.
  const factory SubscriptionEntry.separator({
    required String title,
    required SeparatorKind kind,
    required String stableKey,
  }) = SubscriptionSeparator;
}

/// Формат тела ответа подписки (§5.6).
enum SubscriptionFormat {
  /// Список ссылок, закодированный base64 (Remnawave XRAY_BASE64, Marzban…).
  base64Links,

  /// Ссылки обычным текстом по строкам.
  plainLinks,

  /// JSON-массив полных конфигов Xray (Remnawave XRAY_JSON).
  xrayJsonArray,

  /// Один полный конфиг Xray.
  xrayJsonObject,

  /// Один профиль WireGuard из .conf, преобразованный в обычную ссылку.
  wireguardConfig,
}

/// Почему строка подписки не стала ни сервером, ни разделителем.
enum EntryFailureReason {
  /// Схема, которую мы не знаем (`tuic://`, `ssr://`…).
  unsupportedScheme,

  /// Схема знакомая, но ссылка повреждена (нет адреса, порта, ключа…).
  malformed,

  /// Элемент JSON-массива — не конфиг Xray или в нём нет сервера.
  invalidJsonConfig,
}

/// Строка, которую не удалось разобрать. Текст строки НЕ храним:
/// в нём могут быть секреты, а нужен он только для диагностики.
@freezed
abstract class EntryFailure with _$EntryFailure {
  const factory EntryFailure({
    /// Номер строки (с 1) или индекс элемента JSON-массива (с 1).
    required int position,
    required EntryFailureReason reason,

    /// Схема ссылки, если её удалось понять (`tuic`), — без секретов.
    String? scheme,
  }) = _EntryFailure;
}

/// Результат разбора тела подписки.
@freezed
abstract class ParsedSubscription with _$ParsedSubscription {
  const factory ParsedSubscription({
    required SubscriptionFormat format,
    required List<SubscriptionEntry> entries,
    @Default(<EntryFailure>[]) List<EntryFailure> failures,

    /// Сколько полных дубликатов (тот же стабильный ключ) отброшено.
    @Default(0) int duplicatesRemoved,
  }) = _ParsedSubscription;

  const ParsedSubscription._();

  List<NodeEntry> get nodes => entries.whereType<NodeEntry>().toList();

  List<SubscriptionSeparator> get separators =>
      entries.whereType<SubscriptionSeparator>().toList();
}
