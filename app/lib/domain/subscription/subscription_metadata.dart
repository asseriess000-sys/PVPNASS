import 'package:freezed_annotation/freezed_annotation.dart';

part 'subscription_metadata.freezed.dart';

/// Трафик и срок из заголовка `subscription-userinfo`
/// (`upload=…; download=…; total=…; expire=…`).
@freezed
abstract class TrafficInfo with _$TrafficInfo {
  const factory TrafficInfo({
    @Default(0) int uploadBytes,
    @Default(0) int downloadBytes,

    /// Лимит в байтах; `0` или отсутствие — безлимит (так у Remnawave).
    @Default(0) int totalBytes,

    /// Дата окончания; null при [neverExpires] или если срок неизвестен.
    DateTime? expiresAt,

    /// `expire=0` (или пусто) — подписка бессрочная.
    @Default(true) bool neverExpires,
  }) = _TrafficInfo;

  const TrafficInfo._();

  bool get isUnlimited => totalBytes <= 0;

  int get usedBytes => uploadBytes + downloadBytes;

  /// Остаток трафика; null — безлимит. Перерасход не уходит в минус.
  int? get remainingBytes =>
      isUnlimited ? null : (totalBytes - usedBytes).clamp(0, totalBytes);

  bool isExpiredAt(DateTime now) =>
      !neverExpires && expiresAt != null && !now.isBefore(expiresAt!);
}

/// Что панель сообщила про HWID (заголовки `x-hwid-*`, Remnawave ≥ 2.7.5).
@freezed
abstract class HwidStatus with _$HwidStatus {
  const factory HwidStatus({
    /// `x-hwid-active: true` — на панели включён учёт устройств.
    @Default(false) bool active,

    /// `x-hwid-not-supported: true` — панель не получила (или не приняла) наш x-hwid.
    @Default(false) bool notSupported,

    /// `x-hwid-max-devices-reached: true` — исчерпан лимит устройств.
    @Default(false) bool maxDevicesReached,

    /// `x-hwid-limit: true` — то же, для совместимости с v2RayTun.
    @Default(false) bool limit,
  }) = _HwidStatus;

  const HwidStatus._();

  bool get limitReached => maxDevicesReached || (limit && !notSupported);
}

/// Сведения о подписке из заголовков ответа (план 2.4).
@freezed
abstract class SubscriptionMetadata with _$SubscriptionMetadata {
  const factory SubscriptionMetadata({
    /// `profile-title` (может прийти как `base64:…`).
    String? title,

    /// Имя файла из `content-disposition` — запасное имя подписки.
    String? fileName,

    /// `profile-update-interval`, часы.
    int? updateIntervalHours,
    TrafficInfo? traffic,

    /// `subscription-refill-date` — когда обнулится трафик.
    DateTime? refillAt,

    /// `support-url` — кнопка «Поддержка».
    String? supportUrl,

    /// `profile-web-page-url` — кнопка «Открыть страницу».
    String? webPageUrl,

    /// `announce` — баннер объявления (может быть многострочным).
    String? announce,

    /// `routing` — правила маршрутизации в стиле Happ (пока храним как есть).
    String? routing,
    @Default(HwidStatus()) HwidStatus hwid,
  }) = _SubscriptionMetadata;

  const SubscriptionMetadata._();

  /// Имя подписки по умолчанию: заголовок панели или имя файла.
  String? get displayTitle {
    if (title != null || fileName == null) return title;
    final name = fileName!
        .replaceFirst(RegExp(r'\.(?:txt|ya?ml)$', caseSensitive: false), '')
        .trim();
    return name.isEmpty ? null : name;
  }
}
