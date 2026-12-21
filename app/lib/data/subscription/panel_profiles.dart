import 'package:pvpnass/domain/subscription/subscription_metadata.dart';

/// Дополнительный формат выбирается по возможностям ответа, без базы доменов.
/// Чужие адреса из заголовков здесь никогда не используются.
abstract interface class PanelProfiles {
  String get suffix;
  bool matches(SubscriptionMetadata info, Uri uri);

  static Iterable<Uri> candidates(Uri uri, SubscriptionMetadata info) sync* {
    final path = [...uri.pathSegments];
    while (path.isNotEmpty && path.last.isEmpty) {
      path.removeLast();
    }
    if (path.isEmpty ||
        const {
          'json',
          'v2ray-json',
          'v2ray',
          'clash',
          'sing-box',
        }.contains(path.last.toLowerCase())) {
      return;
    }
    for (final adapter in const <PanelProfiles>[_XrayJson(), _V2rayJson()]) {
      if (adapter.matches(info, uri)) {
        yield uri
            .replace(pathSegments: [...path, adapter.suffix])
            .removeFragment();
      }
    }
  }
}

class _XrayJson implements PanelProfiles {
  const _XrayJson();
  @override
  String get suffix => 'json';
  @override
  bool matches(SubscriptionMetadata info, Uri uri) =>
      info.hwid.active ||
      info.refillAt != null ||
      info.routing != null ||
      info.traffic != null ||
      info.updateIntervalHours != null ||
      info.title != null ||
      info.webPageUrl != null ||
      info.supportUrl != null ||
      // Заголовки необязательны. Для ссылки без указанного формата
      // проверяем дополнительный документ даже у неизвестной панели.
      !RegExp(
        r'\.(?:txt|json|ya?ml|conf|csv)$',
        caseSensitive: false,
      ).hasMatch(uri.path);
}

// Marzban объявляет исходную ссылку как страницу подписки. Если /json
// недоступен, можно запросить документированный вариант /v2ray-json.
class _V2rayJson implements PanelProfiles {
  const _V2rayJson();
  @override
  String get suffix => 'v2ray-json';
  @override
  bool matches(SubscriptionMetadata info, Uri uri) =>
      info.webPageUrl != null &&
      Uri.tryParse(info.webPageUrl!) == uri.removeFragment() &&
      info.traffic != null &&
      !info.hwid.active &&
      info.refillAt == null;
}
