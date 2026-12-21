part of 'local_backup.dart';

/// Единственные сведения, которые нужны интерфейсу до подтверждения.
final class BackupSummary {
  const BackupSummary._({
    required this.created,
    required this.subscriptions,
    required this.hiddenUrls,
    required this.servers,
    required this.profiles,
    required this.favorites,
    required this.folders,
    required this.routes,
    required this.settings,
    required this.pictures,
  });

  final DateTime created;
  final int subscriptions;
  final int hiddenUrls;
  final int servers;
  final int profiles;
  final int favorites;
  final int folders;
  final int routes;
  final int settings;
  final int pictures;
}

/// Никогда не сериализуем файл SQLite. Формат не содержит ключей устройства,
/// токенов обновления приложения, пингов, пути к файловой системе или журнала.
final class _Tables {
  const _Tables(
    this.subs,
    this.nodes,
    this.settings,
    this.routing,
    this.split, {
    required this.hiddenIds,
  });

  final List<SubscriptionRow> subs;
  // Переносим защиту адреса вместе с подпиской, без локальных ключей БД.
  final Set<int> hiddenIds;
  final List<ServerNodeRow> nodes;
  final Map<String, String> settings;
  final List<RoutingProfileRow> routing;
  final List<SplitTunnelRuleRow> split;

  static Future<_Tables> read(AppDatabase db) async {
    final values = await db.settingsDao.all();
    final subs = await db.subscriptionsDao.all();
    return _Tables(
      subs,
      await db.select(db.serverNodes).get(),
      {
        for (final item in values.entries)
          if (BackupSettings.contains(item.key)) item.key: item.value,
      },
      await db.select(db.routingProfiles).get(),
      await db.select(db.splitTunnelRules).get(),
      hiddenIds: {
        for (final sub in subs)
          if (values[SubscriptionHeaders.hideUrlKey(sub.id)] == 'on') sub.id,
      },
    );
  }

  /// Пока открыт вопрос о замене, фоновое обновление могло изменить список.
  bool sameAs(_Tables other) =>
      setEquals(hiddenIds, other.hiddenIds) &&
      listEquals(subs, other.subs) &&
      listEquals(nodes, other.nodes) &&
      mapEquals(settings, other.settings) &&
      listEquals(routing, other.routing) &&
      listEquals(split, other.split);
}

typedef _Json = Map<String, Object?>;

final class _Archive {
  _Archive(this.created, this.tables, this.urls);

  factory _Archive.parse(List<int> clear) {
    final source = utf8.decode(clear);
    final raw = jsonDecode(source) as _Json;
    // Формат приложения компактный. Повторяющиеся ключи не должны
    // незаметно переопределять уже просмотренные поля.
    if (raw.length != 7 || jsonEncode(raw) != source) throw BackupIssue.invalid;
    final created = DateTime.fromMillisecondsSinceEpoch(raw['created']! as int);
    final urls = <int, String>{};
    final subscriptions = <SubscriptionRow>[];
    final hiddenIds = <int>{};
    for (final item in _rows(raw['subscriptions'], 512)) {
      // В первых тестовых копиях v1 могла остаться серверная подсказка
      // из старого ответа. Получить её можно только заново от провайдера.
      final oldHint = item.remove('routingHint');
      if (oldHint != null && oldHint is! String) throw BackupIssue.invalid;
      // Старые файлы v1 и обычные подписки не содержат этого поля.
      final hidden = item.containsKey('hideUrl');
      if (hidden && item.remove('hideUrl') != true) throw BackupIssue.invalid;
      final row = SubscriptionRow.fromJson({...item, 'urlSecretKey': ''});
      final url = item['url']! as String;
      if (!mapEquals(item, _subscription(row, url))) throw BackupIssue.invalid;
      subscriptions.add(row);
      if (hidden) hiddenIds.add(row.id);
      urls[row.id] = url;
    }
    final nodes = <ServerNodeRow>[];
    for (final item in _rows(raw['servers'], 50000)) {
      final row = ServerNodeRow.fromJson(item);
      if (!mapEquals(item, _server(row))) throw BackupIssue.invalid;
      nodes.add(row);
    }
    final profiles = <RoutingProfileRow>[];
    for (final item in _rows(raw['routing'], 1024)) {
      final profile = RoutingProfileRow.fromJson(item);
      if (!mapEquals(item, profile.toJson())) throw BackupIssue.invalid;
      profiles.add(profile);
    }
    final split = <SplitTunnelRuleRow>[];
    for (final item in _rows(raw['split'], 8192)) {
      final rule = SplitTunnelRuleRow.fromJson(item);
      if (!mapEquals(item, rule.toJson())) throw BackupIssue.invalid;
      split.add(rule);
    }
    final content = _Archive(
      created,
      _Tables(
        subscriptions,
        nodes,
        Map<String, String>.from(raw['settings']! as _Json),
        profiles,
        split,
        hiddenIds: hiddenIds,
      ),
      urls,
    )..validate(exporting: false);
    final encoded = raw['pictures']! as _Json;
    if (encoded.length != content.refs.length) throw BackupIssue.invalid;
    for (final key in content.refs.keys) {
      content.addImage(key, base64Decode(encoded[key]! as String));
    }
    return content;
  }

  final DateTime created;
  final _Tables tables;
  final Map<int, String> urls;
  final refs = <String, bool>{};
  final images = <String, Uint8List>{};
  final targets = <int>{};
  late final Map<String, String> settings;
  late final BackupSummary summary;

  static Iterable<_Json> _rows(Object? raw, int limit) {
    if (raw is! List<Object?> || raw.length > limit) throw BackupIssue.invalid;
    return raw.cast<_Json>();
  }

  // При расширении схемы БД локальные признаки и секреты не должны
  // автоматически становиться полями переносимого формата.
  static const _subscriptionFields = {
    'id',
    'name',
    'nameIsCustom',
    'userAgentOverride',
    'updateIntervalHours',
    'lastUpdatedAt',
    'uploadBytes',
    'downloadBytes',
    'totalBytes',
    'expiresAt',
    'neverExpires',
    'refillAt',
    'supportUrl',
    'webPageUrl',
    'announce',
    'hwidEnabled',
    'sortOrder',
    'createdAt',
  };
  static const _serverFields = {
    'id',
    'subscriptionId',
    'stableKey',
    'kind',
    'name',
    'protocol',
    'address',
    'port',
    'network',
    'security',
    'rawSource',
    'providerJson',
    'tags',
    'sortOrder',
    'isFavorite',
  };

  static _Json _subscription(SubscriptionRow row, String url) => row.toJson()
    ..removeWhere((key, _) => !_subscriptionFields.contains(key))
    ..['url'] = url;

  static _Json _server(ServerNodeRow row) =>
      row.toJson()..removeWhere((key, _) => !_serverFields.contains(key));

  static final _controls = RegExp(r'[\x00-\x1f\x7f]');
  static final _stableKey = RegExp(r'^(?:n1d?|j1d?|s1):[0-9a-f]{32}$');

  void validate({required bool exporting}) {
    final subscriptions = <int, int>{};
    final servers = <int, int>{};
    final ids = <int>{};
    final unique = <(int?, String)>{};
    var favorites = 0;
    var profiles = 0;
    if (tables.subs.length > 512 ||
        tables.nodes.length > 50000 ||
        tables.routing.length > 1024 ||
        tables.split.length > 8192) {
      throw BackupIssue.tooLarge;
    }
    for (final sub in tables.subs) {
      final url = urls[sub.id]!;
      final uri = Uri.tryParse(url);
      final ua = sub.userAgentOverride;
      final hours = sub.updateIntervalHours;
      if (sub.id < 1 ||
          subscriptions.containsKey(sub.id) ||
          sub.name.length > 65536 ||
          sub.sortOrder < 0 ||
          uri == null ||
          !{'https', 'http'}.contains(uri.scheme) ||
          uri.host.isEmpty ||
          url != url.trim() ||
          _controls.hasMatch(url) ||
          url.length > 65536 ||
          uri.hasPort && (uri.port < 1 || uri.port > 65535) ||
          ua != null && (ua.length > 2048 || _controls.hasMatch(ua)) ||
          hours != null && (hours < 1 || hours > 168) ||
          [
            sub.downloadBytes,
            sub.uploadBytes,
            sub.totalBytes,
          ].nonNulls.any((n) => n < 0)) {
        throw BackupIssue.invalid;
      }
      for (final link in [sub.webPageUrl, sub.supportUrl].nonNulls) {
        if (!{
              'https',
              'http',
              'tg',
              'mailto',
            }.contains(Uri.tryParse(link)?.scheme) ||
            _controls.hasMatch(link)) {
          throw BackupIssue.invalid;
        }
      }
      subscriptions[sub.id] = sub.id;
    }

    for (final row in tables.nodes) {
      final sub = row.subscriptionId;
      if (row.id < 1 ||
          !ids.add(row.id) ||
          row.sortOrder < 0 ||
          sub != null && !subscriptions.containsKey(sub) ||
          !_stableKey.hasMatch(row.stableKey) ||
          !unique.add((sub, row.stableKey)) ||
          row.name.length > 65536 ||
          row.rawSource.length > 10 * 1024 * 1024 ||
          (row.providerJson?.length ?? 0) > 10 * 1024 * 1024) {
        throw BackupIssue.invalid;
      }
      final tags = jsonDecode(row.tags);
      if (tags is! List<Object?> || tags.any((item) => item is! String)) {
        throw BackupIssue.invalid;
      }
      if (row.kind != NodeRows.kindServer) {
        if (NodeRows.separatorKind(row) == null ||
            sub == null ||
            row.rawSource.isNotEmpty ||
            row.providerJson != null ||
            row.port != 0) {
          throw BackupIssue.invalid;
        }
        continue;
      }

      final primary = NodeRows.toNode(
        row.copyWith(providerJson: const Value(null)),
      );
      if (primary == null ||
          row.port < 0 ||
          row.port > 65535 ||
          row.address != primary.summary.address ||
          row.port != primary.summary.port ||
          row.protocol != primary.summary.protocol) {
        throw BackupIssue.invalid;
      }
      if (row.providerJson != null &&
          (primary is! LinkNode || NodeRows.toNode(row) is! XrayJsonNode)) {
        throw BackupIssue.invalid;
      }
      if (primary is LinkNode &&
          primary.isSupported &&
          row.address != 'demo.invalid') {
        targets.add(row.id);
      }
      servers[row.id] = row.id;
      if (row.providerJson != null || primary is XrayJsonNode) profiles++;
      if (row.isFavorite) favorites++;
    }
    if (servers.isEmpty && subscriptions.isEmpty) throw BackupIssue.empty;
    final routingIds = <int>{};
    for (final item in tables.routing) {
      if (item.id < 1 ||
          !routingIds.add(item.id) ||
          item.name.length > 256 ||
          !RoutingPreset.values.any((preset) => preset.name == item.preset) ||
          jsonDecode(item.rulesJson) is! List<Object?>) {
        throw BackupIssue.invalid;
      }
    }
    final splitIds = <int>{};
    final splitNames = <(String, String)>{};
    for (final rule in tables.split) {
      if (rule.id < 1 ||
          !splitIds.add(rule.id) ||
          !splitNames.add((rule.platform, rule.target)) ||
          !{'windows', 'android'}.contains(rule.platform) ||
          !{'include', 'exclude'}.contains(rule.mode) ||
          rule.target.trim().isEmpty ||
          rule.target.length > 4096 ||
          _controls.hasMatch(rule.target)) {
        throw BackupIssue.invalid;
      }
    }
    settings = BackupSettings.map(
      tables.settings,
      subscriptions: subscriptions,
      servers: servers,
      selectorTargets: targets,
      pictures: refs,
      exporting: exporting,
    );
    summary = BackupSummary._(
      created: created,
      subscriptions: subscriptions.length,
      hiddenUrls: tables.hiddenIds.length,
      servers: servers.length,
      profiles: profiles,
      favorites: favorites,
      folders:
          (jsonDecode(settings['ui.serverFolders'] ?? '{}') as _Json).length,
      routes:
          SiteSelector.decode(settings[SiteSelector.key]).length +
          SelectorProfiles.read(settings[SelectorProfiles.key]).length +
          tables.routing.length +
          tables.split.length,
      settings: settings.length,
      pictures: refs.length,
    );
  }

  void addImage(String key, Uint8List bytes) {
    if (bytes.length > 10 * 1024 * 1024 ||
        sha256.convert(bytes).toString() != key) {
      throw BackupIssue.invalid;
    }
    images[key] = bytes;
  }

  Uint8List encode() => utf8.encode(
    jsonEncode({
      'created': created.millisecondsSinceEpoch,
      'subscriptions': [
        for (final sub in tables.subs)
          {
            ..._subscription(sub, urls[sub.id]!),
            if (tables.hiddenIds.contains(sub.id)) 'hideUrl': true,
          },
      ],
      'servers': tables.nodes.map(_server).toList(),
      'settings': settings,
      'routing': [for (final p in tables.routing) p.toJson()],
      'split': [for (final s in tables.split) s.toJson()],
      'pictures': {
        for (final item in images.entries) item.key: base64Encode(item.value),
      },
    }),
  );
}
