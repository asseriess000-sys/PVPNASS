import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/data/parsers/wireguard_config.dart';
import 'package:pvpnass/data/subscription/profile_document.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/data/subscription/stable_key.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';

/// Правила распознавания «особых» записей (план 2.3b). Настраиваемые:
/// у разных панелей свои привычки, а значения по умолчанию взяты
/// из реальной подписки владельца.
class EntryRules {
  const EntryRules({
    this.separatorMarkers = const ['⬇'], // ⬇ (с FE0F или без — ⬇️)
    this.autoSelectPatterns = const [
      'автовыбор', // i18n-ignore: шаблон поиска в имени узла, не текст интерфейса
      'auto select',
      'auto-select',
      'autoselect',
    ],
  });

  /// Если имя содержит любой из маркеров — это заголовок секции.
  final List<String> separatorMarkers;

  /// Если имя содержит шаблон (без учёта регистра) — бейдж «Автовыбор».
  final List<String> autoSelectPatterns;

  bool isSeparator(String name) => separatorMarkers.any(name.contains);

  bool isAutoSelect(String name) {
    final lower = name.toLowerCase();
    return autoSelectPatterns.any((p) => lower.contains(p.toLowerCase()));
  }
}

/// Разбор тела ответа подписки (план 2.3): автоопределение формата,
/// разделители, дедупликация, стабильные ключи.
abstract final class SubscriptionParser {
  static const _zeroUuid = '00000000-0000-0000-0000-000000000000';
  static const _invalid = SubscriptionFailure(
    SubscriptionFailureCode.unknownFormat,
  );
  static const _tooLarge = SubscriptionFailure(
    SubscriptionFailureCode.tooLarge,
  );
  static final _newline = RegExp(r'\r\n?|\n');

  /// Бросает [SubscriptionFailure] (emptyResponse / htmlPage / unknownFormat),
  /// если тело вообще не похоже на подписку. Отдельные плохие строки
  /// ошибкой не считаются — они попадают в [ParsedSubscription.failures].
  static ParsedSubscription parse(
    String body, {
    EntryRules rules = const EntryRules(),
    void Function(String)? onComment,
    void Function(Map<String, Object?>)? onEnvelope,
  }) {
    if (body.length > 10 * 1024 * 1024) throw _tooLarge;
    if (body.contains('\x00')) throw _invalid;
    final input = body.trim();
    if (WireguardConfig.looksLike(input)) return _wireguard(input, rules);
    final text = _payload(input, onComment);
    if (text.isEmpty) {
      throw const SubscriptionFailure(SubscriptionFailureCode.emptyResponse);
    }

    final json = _jsonFormat(text, rules, onComment, onEnvelope);
    if (json != null) return json;

    // Веб-страница панели часто содержит ссылки на приложения и поддержку.
    // Их нельзя принимать за список серверов.
    if (_isHtml(text)) {
      throw const SubscriptionFailure(SubscriptionFailureCode.htmlPage);
    }
    if (text.contains('://') || text.contains('{')) {
      return _links(text, SubscriptionFormat.plainLinks, rules, onComment);
    }

    final decoded = TextCodecs.base64Text(text);
    if (decoded != null) {
      if (decoded.contains('\x00')) throw _invalid;
      final innerText = decoded.trim();
      if (WireguardConfig.looksLike(innerText)) {
        return _wireguard(innerText, rules);
      }
      final inner = _payload(innerText, onComment);
      // В самом JSON тоже бывают URL, например адрес DoH.
      final innerJson = _jsonFormat(inner, rules, onComment, onEnvelope);
      if (innerJson != null) return innerJson;
      if (_isHtml(inner)) {
        throw const SubscriptionFailure(SubscriptionFailureCode.htmlPage);
      }
      if (inner.contains('://')) {
        return _links(inner, SubscriptionFormat.base64Links, rules, onComment);
      }
    }
    if (text.contains(_newline)) {
      final parsed = _links(
        text,
        SubscriptionFormat.base64Links,
        rules,
        onComment,
      );
      if (parsed.entries.isNotEmpty) return parsed;
    }
    throw _invalid;
  }

  // Отдельный формат до обработки комментариев и списка ссылок. Если
  // неизвестная строка содержит URL, нельзя импортировать его отдельно.
  static ParsedSubscription _wireguard(String text, EntryRules rules) {
    const invalid = SubscriptionFailure(
      SubscriptionFailureCode.wireguardConfig,
    );
    try {
      final builder = _Builder(rules);
      for (final link in WireguardConfig.links(text)) {
        final item = LinkParser.parse(link);
        if (item is! LinkParsed) throw invalid;
        builder.addNode(item.node);
      }
      return builder.build(SubscriptionFormat.wireguardConfig);
    } on FormatException {
      throw invalid;
    }
  }

  // Иногда служебные строки стоят перед всем JSON или перед Base64.
  // У обычного списка оставляем исходный текст для точных номеров ошибок.
  static String _payload(String text, void Function(String)? onComment) {
    if (!text.startsWith('#') && !text.startsWith('//')) return text;
    final line = RegExp(r'(?:#|//)[^\r\n]*(?:[\r\n]\s*|$)');
    var start = 0;
    while (start < text.length) {
      final match = line.matchAsPrefix(text, start);
      if (match == null) break;
      start = match.end;
    }
    final body = text.substring(start);
    if (!body.startsWith('{') &&
        !body.startsWith('[') &&
        body.contains('://')) {
      return text;
    }
    if (onComment != null) {
      var position = 1;
      for (final item in line.allMatches(text.substring(0, start))) {
        final value = item[0]!;
        _comment(value.trimRight(), position, onComment);
        position += _newline.allMatches(value).length;
      }
    }
    return body;
  }

  // Hiddify также допускает // в первых десяти строках. Переносим
  // только поля карточки, не внешние команды и адреса обновлений.
  static final _card = RegExp(
    r'^//\s*(profile-title|profile-update-interval|subscription-userinfo|'
    r'profile-web-page-url|support-url)\s*:',
    caseSensitive: false,
  );

  static void _comment(
    String line,
    int position,
    void Function(String)? onComment,
  ) {
    if (line.startsWith('#')) {
      onComment?.call(line);
    } else if (position <= 10 && _card.hasMatch(line)) {
      onComment?.call('#${line.substring(2)}');
    }
  }

  static bool _isHtml(String text) => text.startsWith('<');

  /// Признак узла-«пустышки»: так панели пишут разделители и сообщения.
  static bool isPlaceholder(LinkNode node) =>
      node.outbound.address == '0.0.0.0' ||
      node.outbound.settings.credential == _zeroUuid;

  static ParsedSubscription _links(
    String text,
    SubscriptionFormat format,
    EntryRules rules,
    void Function(String)? onComment,
  ) {
    final builder = _Builder(rules);
    var cursor = 0;
    var number = 0;
    final hasCr = text.contains('\r');
    while (cursor < text.length) {
      final start = cursor;
      final separator = hasCr
          ? text.indexOf(_newline, start)
          : text.indexOf('\n', start);
      final end = separator < 0 ? text.length : separator;
      cursor = end + 1;
      if (hasCr &&
          cursor < text.length &&
          text.codeUnitAt(end) == 13 &&
          text.codeUnitAt(cursor) == 10) {
        cursor++;
      }
      final line = text.substring(start, end).trim();
      final position = ++number;
      if (line.isEmpty || line.startsWith('#') || line.startsWith('//')) {
        _comment(line, position, onComment);
        continue;
      }
      if (_isHtml(line)) {
        throw const SubscriptionFailure(SubscriptionFailureCode.htmlPage);
      }
      // Не ищем ссылки внутри оборванного массива, HTML или строки JSON.
      // Переводы строк допустимы только между целыми записями.
      if (line.startsWith('{') || line.startsWith('[')) {
        final begin = text.indexOf(line[0], start);
        final stop = Json.containerEnd(text, begin);
        if (stop == null) throw _invalid;
        final sep = _newline.allMatches(text, stop).firstOrNull;
        if (text.substring(stop, sep?.start).trim().isNotEmpty) throw _invalid;
        cursor = sep?.end ?? text.length;
        final raw = text.substring(begin, stop);
        number += _newline.allMatches(raw).length;
        final value = Json.tryDecode(raw, uniqueKeys: true);
        for (final record in ProfileDocument.records(value)) {
          builder.addRecord(record, position);
        }
        continue;
      }
      // Применимо только к списку подписки. В ручном импорте команду
      // нельзя принять за обычную запись сервера или молча потерять.
      if (onComment != null && ProviderExtras.isRoutingLine(line)) {
        onComment(line);
        continue;
      }
      if (!line.contains('://') && line.length >= 12) {
        final inner = TextCodecs.base64Text(line)?.trim();
        if (inner != null &&
            !inner.contains(_newline) &&
            LinkParser.schemeOf(inner) != null) {
          builder.addRecord(inner, position);
          continue;
        }
      }
      builder.addRecord(line, position);
    }
    return builder.build(format);
  }

  static ParsedSubscription? _jsonFormat(
    String text,
    EntryRules rules,
    void Function(String)? onComment,
    void Function(Map<String, Object?>)? onEnvelope,
  ) {
    if (!text.startsWith('[') && !text.startsWith('{')) return null;
    final end = Json.containerEnd(text, 0);
    if (end == null) throw _invalid;
    if (end < text.length) {
      return _links(text, SubscriptionFormat.plainLinks, rules, onComment);
    }
    final decoded = Json.tryDecode(text, uniqueKeys: true);
    if (decoded == null) throw _invalid;
    final builder = _Builder(rules);
    if (decoded is Map && decoded.containsKey('outbounds')) {
      final node = ProfileDocument.profile(Json.map(decoded)!, raw: text);
      if (node == null) {
        throw const SubscriptionFailure(SubscriptionFailureCode.unknownFormat);
      }
      builder.addNode(node);
      return builder.build(SubscriptionFormat.xrayJsonObject);
    }
    if (decoded is Map && onEnvelope != null) {
      onEnvelope(Json.map(decoded)!);
    }
    for (final (index, record) in ProfileDocument.records(decoded).indexed) {
      builder.addRecord(record, index + 1);
    }
    if (decoded is Map && builder._items.isEmpty) {
      throw const SubscriptionFailure(SubscriptionFailureCode.unknownFormat);
    }
    return builder.build(SubscriptionFormat.xrayJsonArray);
  }
}

class _Builder {
  _Builder(this.rules);

  final EntryRules rules;
  final failures = <EntryFailure>[];

  /// Записи по порядку: готовые разделители и узлы, ключ которых
  /// определяется в [build] (нужно знать, есть ли у узла «тёзки»).
  final _items = <Object>[];
  // Для уникального узла достаточно запомнить одно имя. Множество имён
  // у каждого из тысяч серверов не требуется. null означает разночтение.
  final _firstNames = <String, String?>{};
  var _separatorIndex = 0;

  void addRecord(Object? value, int position) {
    if (_items.length + failures.length >= 50000) {
      throw SubscriptionParser._tooLarge;
    }
    if (value is String) {
      switch (LinkParser.parse(value)) {
        case LinkParsed(:final node):
          addLink(node);
        case LinkRejected(:final reason, :final scheme):
          failures.add(
            EntryFailure(position: position, reason: reason, scheme: scheme),
          );
      }
      return;
    }
    final config = Json.map(value);
    final node = config == null ? null : ProfileDocument.profile(config);
    if (node == null) {
      failures.add(
        EntryFailure(
          position: position,
          reason: EntryFailureReason.invalidJsonConfig,
        ),
      );
    } else {
      addNode(node);
    }
  }

  void addLink(LinkNode node) {
    if (rules.isSeparator(node.name)) {
      _separator(node.name, SeparatorKind.section);
    } else if (SubscriptionParser.isPlaceholder(node)) {
      _separator(node.name, SeparatorKind.notice);
    } else {
      addNode(node);
    }
  }

  void addNode(ServerNode node) {
    if (node is XrayJsonNode && rules.isSeparator(node.name)) {
      _separator(node.name, SeparatorKind.section);
    } else if (node is XrayJsonNode && node.summary.address == '0.0.0.0') {
      _separator(node.name, SeparatorKind.notice);
    } else {
      final key = StableKey.of(node);
      final name = node.name.trim();
      final first = _firstNames.putIfAbsent(key, () => name);
      if (first != null && first != name) _firstNames[key] = null;
      _items.add((node, key));
    }
  }

  void _separator(String name, SeparatorKind kind) {
    final title = name.trim();
    _items.add(
      SubscriptionEntry.separator(
        title: title,
        kind: kind,
        stableKey: StableKey.separator(_separatorIndex++, title),
      ),
    );
  }

  ParsedSubscription build(SubscriptionFormat format) {
    final entries = <SubscriptionEntry>[];
    final keys = <String>{};
    final profiles = <String, XrayJsonNode>{};
    var duplicates = 0;
    for (final item in _items) {
      switch (item) {
        case final SubscriptionSeparator s:
          entries.add(s);
        case (final ServerNode node, final String base):
          // Одно подключение под разными именами — разные записи (не дубли).
          var key = _firstNames[base] == null
              ? StableKey.withName(base, node.name)
              : base;
          // При общем выходе правила и резервные серверы могут различаться.
          // Для совместимости с 1.0.6 старый ключ сохраняет первая группа.
          if (node is XrayJsonNode) {
            final first = profiles.putIfAbsent(key, () => node);
            if (!identical(first, node)) {
              final other = StableKey.profileVariant(node);
              if (StableKey.profileVariant(first) != other) key = other;
            }
          }
          // Полный повтор (то же подключение и то же имя) — отбрасываем.
          if (!keys.add(key)) {
            duplicates++;
            continue;
          }
          entries.add(
            SubscriptionEntry.node(
              node: node,
              stableKey: key,
              isAutoSelect: rules.isAutoSelect(node.name),
            ),
          );
      }
    }
    return ParsedSubscription(
      format: format,
      entries: List.unmodifiable(entries),
      failures: List.unmodifiable(failures),
      duplicatesRemoved: duplicates,
    );
  }
}

/// Удобства для проверок в тестах и UI.
extension ParsedSubscriptionStats on ParsedSubscription {
  int countOf(ProxyProtocol protocol) => nodes
      .where(
        (e) =>
            e.node is LinkNode &&
            (e.node as LinkNode).outbound.protocol == protocol,
      )
      .length;
}
