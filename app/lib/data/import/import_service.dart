import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/data/parsers/link_uri.dart';
import 'package:pvpnass/data/parsers/subscription_url.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/subscription/unsupported_link.dart';

/// Ссылка подписки, найденная во входных данных.
@immutable
class SubscriptionLink {
  const SubscriptionLink(this.url, {this.name});
  final String url;

  /// Имя из deep link (`&name=…` или `#…`), если было.
  final String? name;

  @override
  bool operator ==(Object other) =>
      other is SubscriptionLink && other.url == url && other.name == name;

  @override
  int get hashCode => Object.hash(url, name);

  // Без URL: в нём токен, а toString может попасть в журнал.
  @override
  String toString() => 'SubscriptionLink(${Uri.tryParse(url)?.host})';
}

/// Почему импорт не удался.
enum ImportFailureCode {
  /// Пустой ввод.
  empty,

  /// Ссылки знакомого вида, но протокол мы не поддерживаем (tuic, ssr…).
  unsupportedLink,

  /// Запечатанная ссылка другого клиента (Happ или INCY).
  encryptedLink,

  /// Похоже на ссылку приложения, но адреса подписки в ней нет.
  invalidDeepLink,

  /// Формат понятен, но серверов нет (только разделители/сообщения).
  noServers,

  /// Не похоже ни на подписку, ни на ссылку сервера, ни на конфиг.
  unknownFormat,

  wireguardConfig,
}

/// Результат разбора произвольного ввода (план 2.9).
sealed class ImportResult {
  const ImportResult();
}

/// Нашлась одна или несколько ссылок подписок → их нужно скачать
/// (`SubscriptionRepository.add`).
final class ImportSubscriptions extends ImportResult {
  const ImportSubscriptions(this.links);
  final List<SubscriptionLink> links;
}

/// Нашлись серверы прямо во вводе (ссылки, base64, JSON) → предпросмотр
/// «найдено N серверов» и добавление вручную.
final class ImportNodes extends ImportResult {
  const ImportNodes(this.parsed);
  final ParsedSubscription parsed;
}

final class ImportFailure extends ImportResult {
  const ImportFailure(
    this.code, {
    this.notices = const [],
    this.unsupported = const {},
  });
  final ImportFailureCode code;
  final Set<UnsupportedLink> unsupported;

  /// Сообщения из «пустышек» (если серверов нет, а текст есть).
  final List<String> notices;
}

/// Универсальный импорт: буфер обмена, QR-код, файл, deep link, ручной ввод.
/// Чистая функция без сети: скачивание подписки — забота репозитория.
abstract final class ImportService {
  /// Схемы deep link своих и чужих клиентов (§5.7, D15). Чужие принимаем,
  /// чтобы кнопки «Открыть в Happ/v2RayTun…» на страницах подписок
  /// работали и с нашим приложением.
  static const deepLinkSchemes = {
    'pvpnass',
    'happ',
    'v2rayn',
    'v2raytun',
    'v2rayng',
    'clash',
    'clashx',
    'clash-meta',
    'sing-box',
    'hiddify',
    'incy',
    'streisand',
    'shadowrocket',
  };

  // У первого экрана узкий контракт. Для произвольного QR не запускаем
  // разбор списка из сотен серверов и не отправляем запрос до подтверждения.
  static ImportResult singleSubscription(String input) {
    const invalid = ImportFailure(ImportFailureCode.invalidDeepLink);
    if (input.length > 65536) return invalid;
    final text = input.trim();
    if (text.isEmpty || text.contains(RegExp(r'[\r\n]'))) return invalid;
    if (_isHttpUrl(text)) return ImportSubscriptions([SubscriptionLink(text)]);
    if (!deepLinkSchemes.contains(LinkParser.schemeOf(text))) return invalid;
    final result = _deepLink(text, const EntryRules(), subscriptionOnly: true);
    return result is ImportSubscriptions || result is ImportFailure
        ? result
        : invalid;
  }

  static ImportResult analyze(
    String input, {
    EntryRules rules = const EntryRules(),
  }) {
    if (input.length > 10 * 1024 * 1024) {
      return const ImportFailure(ImportFailureCode.unknownFormat);
    }
    final text = input.trim();
    if (text.isEmpty) return const ImportFailure(ImportFailureCode.empty);
    if (text.contains('\x00')) {
      return const ImportFailure(ImportFailureCode.unknownFormat);
    }

    // У ярлыка .url читаем только явный адрес, без запуска обработчика
    // Windows. Импорт требует того же предпросмотра, что и обычный текст.
    if (text.startsWith(
      RegExp(r'^\[InternetShortcut\]', caseSensitive: false),
    )) {
      final lines = LineSplitter.split(text).take(3).toList();
      if (lines.length == 2 &&
          lines.first.toLowerCase() == '[internetshortcut]' &&
          lines.last.startsWith(RegExp('^URL=', caseSensitive: false))) {
        final url = lines.last.substring(4);
        if (_isHttpUrl(url)) {
          return ImportSubscriptions([SubscriptionLink(url)]);
        }
      }
      return const ImportFailure(ImportFailureCode.unknownFormat);
    }

    if (_isHttpUrl(text)) return ImportSubscriptions([SubscriptionLink(text)]);
    final scheme = LinkParser.schemeOf(text);
    final multiple = text.contains(RegExp(r'[\r\n]'));
    if (!multiple && deepLinkSchemes.contains(scheme)) {
      if (text.length > 1024 * 1024) {
        return const ImportFailure(ImportFailureCode.invalidDeepLink);
      }
      return _deepLink(text, rules);
    }

    // У больших файлов JSON и Base64 не создаём вторую копию всех строк.
    // Смешанный список не даёт разрешения скачивать вложенные URL.
    if (multiple && (scheme == 'http' || scheme == 'https')) {
      final sources = <String>{};
      for (final raw in LineSplitter.split(text)) {
        final line = raw.trim();
        if (line.isEmpty) continue;
        if (!_isHttpUrl(line)) {
          sources.clear();
          break;
        }
        sources.add(line);
      }
      if (sources.isNotEmpty) {
        return ImportSubscriptions(sources.map(SubscriptionLink.new).toList());
      }
    }

    try {
      final parsed = SubscriptionParser.parse(text, rules: rules);
      if (parsed.nodes.isNotEmpty) return ImportNodes(parsed);
      if (parsed.failures.any(
        (f) => f.reason == EntryFailureReason.unsupportedScheme,
      )) {
        return ImportFailure(
          ImportFailureCode.unsupportedLink,
          unsupported: UnsupportedLink.fromFailures(parsed.failures),
        );
      }
      if (parsed.separators.isNotEmpty) {
        return ImportFailure(
          ImportFailureCode.noServers,
          notices: parsed.separators.map((s) => s.title).toList(),
        );
      }
      return const ImportFailure(ImportFailureCode.unknownFormat);
    } on SubscriptionFailure catch (failure) {
      return ImportFailure(
        failure.code == SubscriptionFailureCode.wireguardConfig
            ? ImportFailureCode.wireguardConfig
            : ImportFailureCode.unknownFormat,
      );
    }
  }

  static bool _isHttpUrl(String line) => SubscriptionUrl.parse(line) != null;

  /// `pvpnass://add?url=<…>&name=<…>`, `happ://add/<url>`,
  /// `v2raytun://import/<url>`, `sing-box://import-remote-profile?url=<…>#имя`,
  /// `clash://install-config?url=<…>&name=<…>` и т.п.
  static ImportResult _deepLink(
    String link,
    EntryRules rules, {
    bool subscriptionOnly = false,
  }) {
    final scheme = LinkParser.schemeOf(link)!;
    final rest = link.substring(link.indexOf('://') + 3);
    if (scheme == 'happ' && rest.toLowerCase().startsWith('crypt') ||
        scheme == 'incy' && rest.toLowerCase().startsWith('crypt1/')) {
      return const ImportFailure(ImportFailureCode.encryptedLink);
    }

    final hash = rest.indexOf('#');
    final rawFragment = hash >= 0 ? rest.substring(hash + 1) : '';
    final withFallback = FallbackUrl.hasDirective(rawFragment);
    final fragment = hash >= 0
        ? TextCodecs.percentDecode(
            withFallback ? rawFragment.split('?').first : rawFragment,
          ).trim()
        : null;
    final pathPart = hash >= 0 ? rest.substring(0, hash) : rest;
    final q = pathPart.indexOf('?');
    final slash = pathPart.indexOf('/');
    final action = pathPart.split(RegExp('[/?]')).first.toLowerCase();
    if (!const {
      'add',
      'import',
      'install-config',
      'import-remote-profile',
      'add-subscription',
    }.contains(action)) {
      return const ImportFailure(ImportFailureCode.invalidDeepLink);
    }
    // У add/https://… параметры после ? принадлежат вложенной подписке.
    // Ее собственный url= или name= не должен менять адрес импорта.
    final inPath =
        slash >= 0 && (q < 0 || slash < q) && (q < 0 || slash + 1 < q);
    final query = QueryParams.parse(
      q >= 0 && !inPath ? pathPart.substring(q + 1) : '',
    );
    final String? name;
    try {
      name =
          query.get('name', ['remark', 'remarks']) ??
          (fragment == null || fragment.isEmpty ? null : fragment);
    } on FormatException {
      return const ImportFailure(ImportFailureCode.invalidDeepLink);
    }

    // 1) Явный параметр url=… (он уже раскодирован из %XX).
    final targets = [
      for (final key in const ['url', 'link', 'config', 'sub', 'subscription'])
        ...query.takeAll(key),
    ];
    if (targets.length > 1) {
      return const ImportFailure(ImportFailureCode.invalidDeepLink);
    }
    var payload = targets.firstOrNull;
    // 2) Иначе — всё, что после «действия»: add/<url>, import/<url>…
    if (payload == null) {
      if (inPath) {
        final candidate = pathPart.substring(slash + 1);
        // Ссылку внутри иногда кодируют целиком: https%3A%2F%2F…
        payload = candidate.contains('://')
            ? candidate
            : TextCodecs.percentDecode(candidate);
      }
    }
    if (payload == null || payload.trim().isEmpty) {
      return const ImportFailure(ImportFailureCode.invalidDeepLink);
    }
    payload = payload.trim();

    if (_isHttpUrl(payload)) {
      // Вложенный URL получит свой фрагмент ровно один раз. В подпись
      // на экране импорта не попадают параметры резервного адреса.
      final url = withFallback && !payload.contains('#')
          ? '$payload#$rawFragment'
          : payload;
      return ImportSubscriptions([
        SubscriptionLink(url, name: FallbackUrl.label(name)),
      ]);
    }
    // Внутри может быть ссылка сервера или base64 — разбираем как обычный ввод
    // (но не deep link повторно: защита от бесконечной вложенности).
    if (subscriptionOnly ||
        deepLinkSchemes.contains(LinkParser.schemeOf(payload))) {
      return const ImportFailure(ImportFailureCode.invalidDeepLink);
    }
    // У сервера в пути собственное имя. Не декодируем его дважды и не
    // добавляем к имени секреты из директивы резервной подписки.
    if (inPath &&
        LinkParser.isNodeLink(payload) &&
        !payload.contains('#') &&
        fragment != null &&
        FallbackUrl.label(fragment) != null) {
      final label = withFallback ? rawFragment.split('?').first : rawFragment;
      if (label.isNotEmpty) payload = '$payload#$label';
    }
    final inner = analyze(payload, rules: rules);
    return inner is ImportFailure &&
            inner.code == ImportFailureCode.unknownFormat
        ? const ImportFailure(ImportFailureCode.invalidDeepLink)
        : inner;
  }
}
