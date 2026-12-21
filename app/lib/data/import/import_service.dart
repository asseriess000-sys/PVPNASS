import 'package:flutter/foundation.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/data/parsers/link_uri.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';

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

  /// Зашифрованная ссылка другого клиента (Happ `crypt`) — расшифровать
  /// её может только сам этот клиент.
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
  const ImportFailure(this.code, {this.notices = const []});
  final ImportFailureCode code;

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
    'incy', // ⚠ формат не подтверждён документацией — разбираем «как обычно»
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
    final text = input.replaceFirst('﻿', '').trim();
    if (text.isEmpty) return const ImportFailure(ImportFailureCode.empty);

    if (_isHttpUrl(text)) return ImportSubscriptions([SubscriptionLink(text)]);
    final scheme = LinkParser.schemeOf(text);
    final lines = text
        .split(RegExp(r'\r\n?|\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (lines.length == 1 && deepLinkSchemes.contains(scheme)) {
      return _deepLink(text, rules);
    }

    // Только ссылки http(s) — это адреса подписок.
    if (lines.length > 1 && lines.every(_isHttpUrl)) {
      return ImportSubscriptions([
        for (final l in lines.toSet()) SubscriptionLink(l),
      ]);
    }

    try {
      final parsed = SubscriptionParser.parse(text, rules: rules);
      if (parsed.nodes.isNotEmpty) return ImportNodes(parsed);
      if (parsed.failures.any(
        (f) => f.reason == EntryFailureReason.unsupportedScheme,
      )) {
        return const ImportFailure(ImportFailureCode.unsupportedLink);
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

  static bool _isHttpUrl(String line) {
    if (line.length < 8 ||
        line.substring(0, 4).toLowerCase() != 'http' ||
        line.contains(RegExp(r'[\x00-\x20\\\x7f]'))) {
      return false;
    }
    final u = Uri.tryParse(line);
    return u != null &&
        (u.scheme == 'http' || u.scheme == 'https') &&
        u.host.isNotEmpty &&
        u.port >= 1 &&
        u.port <= 65535;
  }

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
    if (scheme == 'happ' && rest.toLowerCase().startsWith('crypt')) {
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
    // У add/https://… параметры после ? принадлежат вложенной подписке.
    // Ее собственный url= или name= не должен менять адрес импорта.
    final inPath =
        slash >= 0 && (q < 0 || slash < q) && (q < 0 || slash + 1 < q);
    final query = QueryParams.parse(
      q >= 0 && !inPath ? pathPart.substring(q + 1) : '',
    );
    final name =
        query.get('name', ['remark', 'remarks']) ??
        (fragment == null || fragment.isEmpty ? null : fragment);

    // 1) Явный параметр url=… (он уже раскодирован из %XX).
    var payload = query.get('url', ['link', 'config', 'sub', 'subscription']);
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
    final inner = analyze(payload, rules: rules);
    return inner is ImportFailure &&
            inner.code == ImportFailureCode.unknownFormat
        ? const ImportFailure(ImportFailureCode.invalidDeepLink)
        : inner;
  }
}
