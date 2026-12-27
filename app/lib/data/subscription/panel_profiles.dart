import 'package:pvpnass/domain/subscription/subscription_metadata.dart';

/// Дополнительный формат выбирается по возможностям ответа, без базы доменов.
/// Чужие адреса из заголовков здесь никогда не используются.
abstract interface class PanelProfiles {
  String get suffix;
  bool matches(SubscriptionMetadata info, Uri uri);

  /// Страница аккаунта у Hiddify содержит часть секретного пути.
  /// Вычисляем её только по исходной ссылке для фильтра карточки.
  static Uri? accountPage(Uri source) => _HiddifyXray.parent(source);

  static Iterable<Uri> candidates(Uri uri, SubscriptionMetadata info) sync* {
    // Сохраняем закодированные байты пути. pathSegments предварительно
    // раскодировал бы каждый компонент, включая %2F и не-UTF-8 октеты.
    var end = uri.path.length;
    while (end > 0 && uri.path.codeUnitAt(end - 1) == 47) {
      end--;
    }
    final path = uri.path.substring(0, end);
    final name = path.substring(path.lastIndexOf('/') + 1);
    if (name.isEmpty ||
        const {
          'json',
          'xray',
          'v2ray-json',
          'v2ray',
          'clash',
          'sing-box',
        }.contains(name.toLowerCase())) {
      return;
    }
    final hiddify = _HiddifyXray.candidate(uri, info);
    if (hiddify != null) {
      yield hiddify;
      return;
    }
    for (final adapter in const <PanelProfiles>[_XrayJson(), _V2rayJson()]) {
      if (adapter.matches(info, uri)) {
        yield uri.replace(path: '$path/${adapter.suffix}').removeFragment();
      }
    }
  }
}

// У Hiddify Panel форматы находятся рядом в одном каталоге пользователя.
// Совпадение имени «sub» само по себе ничего не разрешает. Подтверждение
// берём только из HTTP-метаданных, URL для запроса строим локально.
abstract final class _HiddifyXray {
  static final _format = RegExp(r'/(?:auto|sub|sub64|xray)/?$');

  static Uri? parent(Uri source) {
    final suffix = _format.firstMatch(source.path);
    if (suffix == null || suffix.start <= 1) return null;
    final path = source.path.substring(0, suffix.start + 1);
    if (path.contains('//')) return null;
    return source.replace(path: path).removeFragment();
  }

  static Uri? candidate(Uri source, SubscriptionMetadata info) {
    if (source.scheme != 'https' ||
        source.hasQuery ||
        info.title == null ||
        info.traffic == null ||
        info.updateIntervalHours == null ||
        info.webPageUrl == null) {
      return null;
    }
    final root = parent(source);
    if (root == null || Uri.tryParse(info.webPageUrl!) != root) return null;
    return root.resolve('xray');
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
