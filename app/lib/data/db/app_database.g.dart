// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SubscriptionsTable extends Subscriptions
    with TableInfo<$SubscriptionsTable, SubscriptionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SubscriptionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameIsCustomMeta = const VerificationMeta(
    'nameIsCustom',
  );
  @override
  late final GeneratedColumn<bool> nameIsCustom = GeneratedColumn<bool>(
    'name_is_custom',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("name_is_custom" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _urlSecretKeyMeta = const VerificationMeta(
    'urlSecretKey',
  );
  @override
  late final GeneratedColumn<String> urlSecretKey = GeneratedColumn<String>(
    'url_secret_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _userAgentOverrideMeta = const VerificationMeta(
    'userAgentOverride',
  );
  @override
  late final GeneratedColumn<String> userAgentOverride =
      GeneratedColumn<String>(
        'user_agent_override',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _updateIntervalHoursMeta =
      const VerificationMeta('updateIntervalHours');
  @override
  late final GeneratedColumn<int> updateIntervalHours = GeneratedColumn<int>(
    'update_interval_hours',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastUpdatedAtMeta = const VerificationMeta(
    'lastUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastUpdatedAt =
      GeneratedColumn<DateTime>(
        'last_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastAttemptAtMeta = const VerificationMeta(
    'lastAttemptAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastAttemptAt =
      GeneratedColumn<DateTime>(
        'last_attempt_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uploadBytesMeta = const VerificationMeta(
    'uploadBytes',
  );
  @override
  late final GeneratedColumn<int> uploadBytes = GeneratedColumn<int>(
    'upload_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _downloadBytesMeta = const VerificationMeta(
    'downloadBytes',
  );
  @override
  late final GeneratedColumn<int> downloadBytes = GeneratedColumn<int>(
    'download_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalBytesMeta = const VerificationMeta(
    'totalBytes',
  );
  @override
  late final GeneratedColumn<int> totalBytes = GeneratedColumn<int>(
    'total_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expiresAtMeta = const VerificationMeta(
    'expiresAt',
  );
  @override
  late final GeneratedColumn<DateTime> expiresAt = GeneratedColumn<DateTime>(
    'expires_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _neverExpiresMeta = const VerificationMeta(
    'neverExpires',
  );
  @override
  late final GeneratedColumn<bool> neverExpires = GeneratedColumn<bool>(
    'never_expires',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("never_expires" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _refillAtMeta = const VerificationMeta(
    'refillAt',
  );
  @override
  late final GeneratedColumn<DateTime> refillAt = GeneratedColumn<DateTime>(
    'refill_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _supportUrlMeta = const VerificationMeta(
    'supportUrl',
  );
  @override
  late final GeneratedColumn<String> supportUrl = GeneratedColumn<String>(
    'support_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _webPageUrlMeta = const VerificationMeta(
    'webPageUrl',
  );
  @override
  late final GeneratedColumn<String> webPageUrl = GeneratedColumn<String>(
    'web_page_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _announceMeta = const VerificationMeta(
    'announce',
  );
  @override
  late final GeneratedColumn<String> announce = GeneratedColumn<String>(
    'announce',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _routingHintMeta = const VerificationMeta(
    'routingHint',
  );
  @override
  late final GeneratedColumn<String> routingHint = GeneratedColumn<String>(
    'routing_hint',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hwidEnabledMeta = const VerificationMeta(
    'hwidEnabled',
  );
  @override
  late final GeneratedColumn<bool> hwidEnabled = GeneratedColumn<bool>(
    'hwid_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hwid_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    nameIsCustom,
    urlSecretKey,
    userAgentOverride,
    updateIntervalHours,
    lastUpdatedAt,
    lastAttemptAt,
    lastError,
    uploadBytes,
    downloadBytes,
    totalBytes,
    expiresAt,
    neverExpires,
    refillAt,
    supportUrl,
    webPageUrl,
    announce,
    routingHint,
    hwidEnabled,
    sortOrder,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'subscriptions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SubscriptionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('name_is_custom')) {
      context.handle(
        _nameIsCustomMeta,
        nameIsCustom.isAcceptableOrUnknown(
          data['name_is_custom']!,
          _nameIsCustomMeta,
        ),
      );
    }
    if (data.containsKey('url_secret_key')) {
      context.handle(
        _urlSecretKeyMeta,
        urlSecretKey.isAcceptableOrUnknown(
          data['url_secret_key']!,
          _urlSecretKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_urlSecretKeyMeta);
    }
    if (data.containsKey('user_agent_override')) {
      context.handle(
        _userAgentOverrideMeta,
        userAgentOverride.isAcceptableOrUnknown(
          data['user_agent_override']!,
          _userAgentOverrideMeta,
        ),
      );
    }
    if (data.containsKey('update_interval_hours')) {
      context.handle(
        _updateIntervalHoursMeta,
        updateIntervalHours.isAcceptableOrUnknown(
          data['update_interval_hours']!,
          _updateIntervalHoursMeta,
        ),
      );
    }
    if (data.containsKey('last_updated_at')) {
      context.handle(
        _lastUpdatedAtMeta,
        lastUpdatedAt.isAcceptableOrUnknown(
          data['last_updated_at']!,
          _lastUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('last_attempt_at')) {
      context.handle(
        _lastAttemptAtMeta,
        lastAttemptAt.isAcceptableOrUnknown(
          data['last_attempt_at']!,
          _lastAttemptAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('upload_bytes')) {
      context.handle(
        _uploadBytesMeta,
        uploadBytes.isAcceptableOrUnknown(
          data['upload_bytes']!,
          _uploadBytesMeta,
        ),
      );
    }
    if (data.containsKey('download_bytes')) {
      context.handle(
        _downloadBytesMeta,
        downloadBytes.isAcceptableOrUnknown(
          data['download_bytes']!,
          _downloadBytesMeta,
        ),
      );
    }
    if (data.containsKey('total_bytes')) {
      context.handle(
        _totalBytesMeta,
        totalBytes.isAcceptableOrUnknown(data['total_bytes']!, _totalBytesMeta),
      );
    }
    if (data.containsKey('expires_at')) {
      context.handle(
        _expiresAtMeta,
        expiresAt.isAcceptableOrUnknown(data['expires_at']!, _expiresAtMeta),
      );
    }
    if (data.containsKey('never_expires')) {
      context.handle(
        _neverExpiresMeta,
        neverExpires.isAcceptableOrUnknown(
          data['never_expires']!,
          _neverExpiresMeta,
        ),
      );
    }
    if (data.containsKey('refill_at')) {
      context.handle(
        _refillAtMeta,
        refillAt.isAcceptableOrUnknown(data['refill_at']!, _refillAtMeta),
      );
    }
    if (data.containsKey('support_url')) {
      context.handle(
        _supportUrlMeta,
        supportUrl.isAcceptableOrUnknown(data['support_url']!, _supportUrlMeta),
      );
    }
    if (data.containsKey('web_page_url')) {
      context.handle(
        _webPageUrlMeta,
        webPageUrl.isAcceptableOrUnknown(
          data['web_page_url']!,
          _webPageUrlMeta,
        ),
      );
    }
    if (data.containsKey('announce')) {
      context.handle(
        _announceMeta,
        announce.isAcceptableOrUnknown(data['announce']!, _announceMeta),
      );
    }
    if (data.containsKey('routing_hint')) {
      context.handle(
        _routingHintMeta,
        routingHint.isAcceptableOrUnknown(
          data['routing_hint']!,
          _routingHintMeta,
        ),
      );
    }
    if (data.containsKey('hwid_enabled')) {
      context.handle(
        _hwidEnabledMeta,
        hwidEnabled.isAcceptableOrUnknown(
          data['hwid_enabled']!,
          _hwidEnabledMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SubscriptionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SubscriptionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      nameIsCustom: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}name_is_custom'],
      )!,
      urlSecretKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url_secret_key'],
      )!,
      userAgentOverride: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_agent_override'],
      ),
      updateIntervalHours: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}update_interval_hours'],
      ),
      lastUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_updated_at'],
      ),
      lastAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_attempt_at'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      uploadBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}upload_bytes'],
      ),
      downloadBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}download_bytes'],
      ),
      totalBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_bytes'],
      ),
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expires_at'],
      ),
      neverExpires: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}never_expires'],
      )!,
      refillAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}refill_at'],
      ),
      supportUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}support_url'],
      ),
      webPageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}web_page_url'],
      ),
      announce: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}announce'],
      ),
      routingHint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}routing_hint'],
      ),
      hwidEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hwid_enabled'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SubscriptionsTable createAlias(String alias) {
    return $SubscriptionsTable(attachedDatabase, alias);
  }
}

class SubscriptionRow extends DataClass implements Insertable<SubscriptionRow> {
  final int id;
  final String name;

  /// Имя задал пользователь — не перезаписывать названием от панели (схема 2).
  final bool nameIsCustom;

  /// Ключ секрета в SecureStore, где лежит сам URL (в нём токен).
  final String urlSecretKey;
  final String? userAgentOverride;
  final int? updateIntervalHours;
  final DateTime? lastUpdatedAt;

  /// Последняя попытка обновления (успешная или нет) — чтобы при ошибке
  /// не «долбить» панель каждую минуту (схема 2).
  final DateTime? lastAttemptAt;

  /// Код последней ошибки (`SubscriptionFailureCode.name`), а не текст:
  /// текст подбирается на языке интерфейса при показе.
  final String? lastError;
  final int? uploadBytes;
  final int? downloadBytes;
  final int? totalBytes;

  /// Срок действия; null — неизвестно, а «бессрочно» (expire=0) хранится как null + флаг ниже.
  final DateTime? expiresAt;
  final bool neverExpires;

  /// subscription-refill-date: когда обнулится трафик (схема 2).
  final DateTime? refillAt;
  final String? supportUrl;
  final String? webPageUrl;
  final String? announce;
  final String? routingHint;

  /// Отправлять ли x-hwid (D17: по умолчанию да).
  final bool hwidEnabled;
  final int sortOrder;
  final DateTime createdAt;
  const SubscriptionRow({
    required this.id,
    required this.name,
    required this.nameIsCustom,
    required this.urlSecretKey,
    this.userAgentOverride,
    this.updateIntervalHours,
    this.lastUpdatedAt,
    this.lastAttemptAt,
    this.lastError,
    this.uploadBytes,
    this.downloadBytes,
    this.totalBytes,
    this.expiresAt,
    required this.neverExpires,
    this.refillAt,
    this.supportUrl,
    this.webPageUrl,
    this.announce,
    this.routingHint,
    required this.hwidEnabled,
    required this.sortOrder,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['name_is_custom'] = Variable<bool>(nameIsCustom);
    map['url_secret_key'] = Variable<String>(urlSecretKey);
    if (!nullToAbsent || userAgentOverride != null) {
      map['user_agent_override'] = Variable<String>(userAgentOverride);
    }
    if (!nullToAbsent || updateIntervalHours != null) {
      map['update_interval_hours'] = Variable<int>(updateIntervalHours);
    }
    if (!nullToAbsent || lastUpdatedAt != null) {
      map['last_updated_at'] = Variable<DateTime>(lastUpdatedAt);
    }
    if (!nullToAbsent || lastAttemptAt != null) {
      map['last_attempt_at'] = Variable<DateTime>(lastAttemptAt);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    if (!nullToAbsent || uploadBytes != null) {
      map['upload_bytes'] = Variable<int>(uploadBytes);
    }
    if (!nullToAbsent || downloadBytes != null) {
      map['download_bytes'] = Variable<int>(downloadBytes);
    }
    if (!nullToAbsent || totalBytes != null) {
      map['total_bytes'] = Variable<int>(totalBytes);
    }
    if (!nullToAbsent || expiresAt != null) {
      map['expires_at'] = Variable<DateTime>(expiresAt);
    }
    map['never_expires'] = Variable<bool>(neverExpires);
    if (!nullToAbsent || refillAt != null) {
      map['refill_at'] = Variable<DateTime>(refillAt);
    }
    if (!nullToAbsent || supportUrl != null) {
      map['support_url'] = Variable<String>(supportUrl);
    }
    if (!nullToAbsent || webPageUrl != null) {
      map['web_page_url'] = Variable<String>(webPageUrl);
    }
    if (!nullToAbsent || announce != null) {
      map['announce'] = Variable<String>(announce);
    }
    if (!nullToAbsent || routingHint != null) {
      map['routing_hint'] = Variable<String>(routingHint);
    }
    map['hwid_enabled'] = Variable<bool>(hwidEnabled);
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SubscriptionsCompanion toCompanion(bool nullToAbsent) {
    return SubscriptionsCompanion(
      id: Value(id),
      name: Value(name),
      nameIsCustom: Value(nameIsCustom),
      urlSecretKey: Value(urlSecretKey),
      userAgentOverride: userAgentOverride == null && nullToAbsent
          ? const Value.absent()
          : Value(userAgentOverride),
      updateIntervalHours: updateIntervalHours == null && nullToAbsent
          ? const Value.absent()
          : Value(updateIntervalHours),
      lastUpdatedAt: lastUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastUpdatedAt),
      lastAttemptAt: lastAttemptAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAttemptAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      uploadBytes: uploadBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(uploadBytes),
      downloadBytes: downloadBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(downloadBytes),
      totalBytes: totalBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(totalBytes),
      expiresAt: expiresAt == null && nullToAbsent
          ? const Value.absent()
          : Value(expiresAt),
      neverExpires: Value(neverExpires),
      refillAt: refillAt == null && nullToAbsent
          ? const Value.absent()
          : Value(refillAt),
      supportUrl: supportUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(supportUrl),
      webPageUrl: webPageUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(webPageUrl),
      announce: announce == null && nullToAbsent
          ? const Value.absent()
          : Value(announce),
      routingHint: routingHint == null && nullToAbsent
          ? const Value.absent()
          : Value(routingHint),
      hwidEnabled: Value(hwidEnabled),
      sortOrder: Value(sortOrder),
      createdAt: Value(createdAt),
    );
  }

  factory SubscriptionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SubscriptionRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      nameIsCustom: serializer.fromJson<bool>(json['nameIsCustom']),
      urlSecretKey: serializer.fromJson<String>(json['urlSecretKey']),
      userAgentOverride: serializer.fromJson<String?>(
        json['userAgentOverride'],
      ),
      updateIntervalHours: serializer.fromJson<int?>(
        json['updateIntervalHours'],
      ),
      lastUpdatedAt: serializer.fromJson<DateTime?>(json['lastUpdatedAt']),
      lastAttemptAt: serializer.fromJson<DateTime?>(json['lastAttemptAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      uploadBytes: serializer.fromJson<int?>(json['uploadBytes']),
      downloadBytes: serializer.fromJson<int?>(json['downloadBytes']),
      totalBytes: serializer.fromJson<int?>(json['totalBytes']),
      expiresAt: serializer.fromJson<DateTime?>(json['expiresAt']),
      neverExpires: serializer.fromJson<bool>(json['neverExpires']),
      refillAt: serializer.fromJson<DateTime?>(json['refillAt']),
      supportUrl: serializer.fromJson<String?>(json['supportUrl']),
      webPageUrl: serializer.fromJson<String?>(json['webPageUrl']),
      announce: serializer.fromJson<String?>(json['announce']),
      routingHint: serializer.fromJson<String?>(json['routingHint']),
      hwidEnabled: serializer.fromJson<bool>(json['hwidEnabled']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'nameIsCustom': serializer.toJson<bool>(nameIsCustom),
      'urlSecretKey': serializer.toJson<String>(urlSecretKey),
      'userAgentOverride': serializer.toJson<String?>(userAgentOverride),
      'updateIntervalHours': serializer.toJson<int?>(updateIntervalHours),
      'lastUpdatedAt': serializer.toJson<DateTime?>(lastUpdatedAt),
      'lastAttemptAt': serializer.toJson<DateTime?>(lastAttemptAt),
      'lastError': serializer.toJson<String?>(lastError),
      'uploadBytes': serializer.toJson<int?>(uploadBytes),
      'downloadBytes': serializer.toJson<int?>(downloadBytes),
      'totalBytes': serializer.toJson<int?>(totalBytes),
      'expiresAt': serializer.toJson<DateTime?>(expiresAt),
      'neverExpires': serializer.toJson<bool>(neverExpires),
      'refillAt': serializer.toJson<DateTime?>(refillAt),
      'supportUrl': serializer.toJson<String?>(supportUrl),
      'webPageUrl': serializer.toJson<String?>(webPageUrl),
      'announce': serializer.toJson<String?>(announce),
      'routingHint': serializer.toJson<String?>(routingHint),
      'hwidEnabled': serializer.toJson<bool>(hwidEnabled),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SubscriptionRow copyWith({
    int? id,
    String? name,
    bool? nameIsCustom,
    String? urlSecretKey,
    Value<String?> userAgentOverride = const Value.absent(),
    Value<int?> updateIntervalHours = const Value.absent(),
    Value<DateTime?> lastUpdatedAt = const Value.absent(),
    Value<DateTime?> lastAttemptAt = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
    Value<int?> uploadBytes = const Value.absent(),
    Value<int?> downloadBytes = const Value.absent(),
    Value<int?> totalBytes = const Value.absent(),
    Value<DateTime?> expiresAt = const Value.absent(),
    bool? neverExpires,
    Value<DateTime?> refillAt = const Value.absent(),
    Value<String?> supportUrl = const Value.absent(),
    Value<String?> webPageUrl = const Value.absent(),
    Value<String?> announce = const Value.absent(),
    Value<String?> routingHint = const Value.absent(),
    bool? hwidEnabled,
    int? sortOrder,
    DateTime? createdAt,
  }) => SubscriptionRow(
    id: id ?? this.id,
    name: name ?? this.name,
    nameIsCustom: nameIsCustom ?? this.nameIsCustom,
    urlSecretKey: urlSecretKey ?? this.urlSecretKey,
    userAgentOverride: userAgentOverride.present
        ? userAgentOverride.value
        : this.userAgentOverride,
    updateIntervalHours: updateIntervalHours.present
        ? updateIntervalHours.value
        : this.updateIntervalHours,
    lastUpdatedAt: lastUpdatedAt.present
        ? lastUpdatedAt.value
        : this.lastUpdatedAt,
    lastAttemptAt: lastAttemptAt.present
        ? lastAttemptAt.value
        : this.lastAttemptAt,
    lastError: lastError.present ? lastError.value : this.lastError,
    uploadBytes: uploadBytes.present ? uploadBytes.value : this.uploadBytes,
    downloadBytes: downloadBytes.present
        ? downloadBytes.value
        : this.downloadBytes,
    totalBytes: totalBytes.present ? totalBytes.value : this.totalBytes,
    expiresAt: expiresAt.present ? expiresAt.value : this.expiresAt,
    neverExpires: neverExpires ?? this.neverExpires,
    refillAt: refillAt.present ? refillAt.value : this.refillAt,
    supportUrl: supportUrl.present ? supportUrl.value : this.supportUrl,
    webPageUrl: webPageUrl.present ? webPageUrl.value : this.webPageUrl,
    announce: announce.present ? announce.value : this.announce,
    routingHint: routingHint.present ? routingHint.value : this.routingHint,
    hwidEnabled: hwidEnabled ?? this.hwidEnabled,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt ?? this.createdAt,
  );
  SubscriptionRow copyWithCompanion(SubscriptionsCompanion data) {
    return SubscriptionRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      nameIsCustom: data.nameIsCustom.present
          ? data.nameIsCustom.value
          : this.nameIsCustom,
      urlSecretKey: data.urlSecretKey.present
          ? data.urlSecretKey.value
          : this.urlSecretKey,
      userAgentOverride: data.userAgentOverride.present
          ? data.userAgentOverride.value
          : this.userAgentOverride,
      updateIntervalHours: data.updateIntervalHours.present
          ? data.updateIntervalHours.value
          : this.updateIntervalHours,
      lastUpdatedAt: data.lastUpdatedAt.present
          ? data.lastUpdatedAt.value
          : this.lastUpdatedAt,
      lastAttemptAt: data.lastAttemptAt.present
          ? data.lastAttemptAt.value
          : this.lastAttemptAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      uploadBytes: data.uploadBytes.present
          ? data.uploadBytes.value
          : this.uploadBytes,
      downloadBytes: data.downloadBytes.present
          ? data.downloadBytes.value
          : this.downloadBytes,
      totalBytes: data.totalBytes.present
          ? data.totalBytes.value
          : this.totalBytes,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      neverExpires: data.neverExpires.present
          ? data.neverExpires.value
          : this.neverExpires,
      refillAt: data.refillAt.present ? data.refillAt.value : this.refillAt,
      supportUrl: data.supportUrl.present
          ? data.supportUrl.value
          : this.supportUrl,
      webPageUrl: data.webPageUrl.present
          ? data.webPageUrl.value
          : this.webPageUrl,
      announce: data.announce.present ? data.announce.value : this.announce,
      routingHint: data.routingHint.present
          ? data.routingHint.value
          : this.routingHint,
      hwidEnabled: data.hwidEnabled.present
          ? data.hwidEnabled.value
          : this.hwidEnabled,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SubscriptionRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('nameIsCustom: $nameIsCustom, ')
          ..write('urlSecretKey: $urlSecretKey, ')
          ..write('userAgentOverride: $userAgentOverride, ')
          ..write('updateIntervalHours: $updateIntervalHours, ')
          ..write('lastUpdatedAt: $lastUpdatedAt, ')
          ..write('lastAttemptAt: $lastAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('uploadBytes: $uploadBytes, ')
          ..write('downloadBytes: $downloadBytes, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('neverExpires: $neverExpires, ')
          ..write('refillAt: $refillAt, ')
          ..write('supportUrl: $supportUrl, ')
          ..write('webPageUrl: $webPageUrl, ')
          ..write('announce: $announce, ')
          ..write('routingHint: $routingHint, ')
          ..write('hwidEnabled: $hwidEnabled, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    nameIsCustom,
    urlSecretKey,
    userAgentOverride,
    updateIntervalHours,
    lastUpdatedAt,
    lastAttemptAt,
    lastError,
    uploadBytes,
    downloadBytes,
    totalBytes,
    expiresAt,
    neverExpires,
    refillAt,
    supportUrl,
    webPageUrl,
    announce,
    routingHint,
    hwidEnabled,
    sortOrder,
    createdAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SubscriptionRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.nameIsCustom == this.nameIsCustom &&
          other.urlSecretKey == this.urlSecretKey &&
          other.userAgentOverride == this.userAgentOverride &&
          other.updateIntervalHours == this.updateIntervalHours &&
          other.lastUpdatedAt == this.lastUpdatedAt &&
          other.lastAttemptAt == this.lastAttemptAt &&
          other.lastError == this.lastError &&
          other.uploadBytes == this.uploadBytes &&
          other.downloadBytes == this.downloadBytes &&
          other.totalBytes == this.totalBytes &&
          other.expiresAt == this.expiresAt &&
          other.neverExpires == this.neverExpires &&
          other.refillAt == this.refillAt &&
          other.supportUrl == this.supportUrl &&
          other.webPageUrl == this.webPageUrl &&
          other.announce == this.announce &&
          other.routingHint == this.routingHint &&
          other.hwidEnabled == this.hwidEnabled &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt);
}

class SubscriptionsCompanion extends UpdateCompanion<SubscriptionRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<bool> nameIsCustom;
  final Value<String> urlSecretKey;
  final Value<String?> userAgentOverride;
  final Value<int?> updateIntervalHours;
  final Value<DateTime?> lastUpdatedAt;
  final Value<DateTime?> lastAttemptAt;
  final Value<String?> lastError;
  final Value<int?> uploadBytes;
  final Value<int?> downloadBytes;
  final Value<int?> totalBytes;
  final Value<DateTime?> expiresAt;
  final Value<bool> neverExpires;
  final Value<DateTime?> refillAt;
  final Value<String?> supportUrl;
  final Value<String?> webPageUrl;
  final Value<String?> announce;
  final Value<String?> routingHint;
  final Value<bool> hwidEnabled;
  final Value<int> sortOrder;
  final Value<DateTime> createdAt;
  const SubscriptionsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.nameIsCustom = const Value.absent(),
    this.urlSecretKey = const Value.absent(),
    this.userAgentOverride = const Value.absent(),
    this.updateIntervalHours = const Value.absent(),
    this.lastUpdatedAt = const Value.absent(),
    this.lastAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.uploadBytes = const Value.absent(),
    this.downloadBytes = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.neverExpires = const Value.absent(),
    this.refillAt = const Value.absent(),
    this.supportUrl = const Value.absent(),
    this.webPageUrl = const Value.absent(),
    this.announce = const Value.absent(),
    this.routingHint = const Value.absent(),
    this.hwidEnabled = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SubscriptionsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.nameIsCustom = const Value.absent(),
    required String urlSecretKey,
    this.userAgentOverride = const Value.absent(),
    this.updateIntervalHours = const Value.absent(),
    this.lastUpdatedAt = const Value.absent(),
    this.lastAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.uploadBytes = const Value.absent(),
    this.downloadBytes = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.neverExpires = const Value.absent(),
    this.refillAt = const Value.absent(),
    this.supportUrl = const Value.absent(),
    this.webPageUrl = const Value.absent(),
    this.announce = const Value.absent(),
    this.routingHint = const Value.absent(),
    this.hwidEnabled = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name),
       urlSecretKey = Value(urlSecretKey);
  static Insertable<SubscriptionRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<bool>? nameIsCustom,
    Expression<String>? urlSecretKey,
    Expression<String>? userAgentOverride,
    Expression<int>? updateIntervalHours,
    Expression<DateTime>? lastUpdatedAt,
    Expression<DateTime>? lastAttemptAt,
    Expression<String>? lastError,
    Expression<int>? uploadBytes,
    Expression<int>? downloadBytes,
    Expression<int>? totalBytes,
    Expression<DateTime>? expiresAt,
    Expression<bool>? neverExpires,
    Expression<DateTime>? refillAt,
    Expression<String>? supportUrl,
    Expression<String>? webPageUrl,
    Expression<String>? announce,
    Expression<String>? routingHint,
    Expression<bool>? hwidEnabled,
    Expression<int>? sortOrder,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (nameIsCustom != null) 'name_is_custom': nameIsCustom,
      if (urlSecretKey != null) 'url_secret_key': urlSecretKey,
      if (userAgentOverride != null) 'user_agent_override': userAgentOverride,
      if (updateIntervalHours != null)
        'update_interval_hours': updateIntervalHours,
      if (lastUpdatedAt != null) 'last_updated_at': lastUpdatedAt,
      if (lastAttemptAt != null) 'last_attempt_at': lastAttemptAt,
      if (lastError != null) 'last_error': lastError,
      if (uploadBytes != null) 'upload_bytes': uploadBytes,
      if (downloadBytes != null) 'download_bytes': downloadBytes,
      if (totalBytes != null) 'total_bytes': totalBytes,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (neverExpires != null) 'never_expires': neverExpires,
      if (refillAt != null) 'refill_at': refillAt,
      if (supportUrl != null) 'support_url': supportUrl,
      if (webPageUrl != null) 'web_page_url': webPageUrl,
      if (announce != null) 'announce': announce,
      if (routingHint != null) 'routing_hint': routingHint,
      if (hwidEnabled != null) 'hwid_enabled': hwidEnabled,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SubscriptionsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<bool>? nameIsCustom,
    Value<String>? urlSecretKey,
    Value<String?>? userAgentOverride,
    Value<int?>? updateIntervalHours,
    Value<DateTime?>? lastUpdatedAt,
    Value<DateTime?>? lastAttemptAt,
    Value<String?>? lastError,
    Value<int?>? uploadBytes,
    Value<int?>? downloadBytes,
    Value<int?>? totalBytes,
    Value<DateTime?>? expiresAt,
    Value<bool>? neverExpires,
    Value<DateTime?>? refillAt,
    Value<String?>? supportUrl,
    Value<String?>? webPageUrl,
    Value<String?>? announce,
    Value<String?>? routingHint,
    Value<bool>? hwidEnabled,
    Value<int>? sortOrder,
    Value<DateTime>? createdAt,
  }) {
    return SubscriptionsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      nameIsCustom: nameIsCustom ?? this.nameIsCustom,
      urlSecretKey: urlSecretKey ?? this.urlSecretKey,
      userAgentOverride: userAgentOverride ?? this.userAgentOverride,
      updateIntervalHours: updateIntervalHours ?? this.updateIntervalHours,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
      lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
      lastError: lastError ?? this.lastError,
      uploadBytes: uploadBytes ?? this.uploadBytes,
      downloadBytes: downloadBytes ?? this.downloadBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      expiresAt: expiresAt ?? this.expiresAt,
      neverExpires: neverExpires ?? this.neverExpires,
      refillAt: refillAt ?? this.refillAt,
      supportUrl: supportUrl ?? this.supportUrl,
      webPageUrl: webPageUrl ?? this.webPageUrl,
      announce: announce ?? this.announce,
      routingHint: routingHint ?? this.routingHint,
      hwidEnabled: hwidEnabled ?? this.hwidEnabled,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (nameIsCustom.present) {
      map['name_is_custom'] = Variable<bool>(nameIsCustom.value);
    }
    if (urlSecretKey.present) {
      map['url_secret_key'] = Variable<String>(urlSecretKey.value);
    }
    if (userAgentOverride.present) {
      map['user_agent_override'] = Variable<String>(userAgentOverride.value);
    }
    if (updateIntervalHours.present) {
      map['update_interval_hours'] = Variable<int>(updateIntervalHours.value);
    }
    if (lastUpdatedAt.present) {
      map['last_updated_at'] = Variable<DateTime>(lastUpdatedAt.value);
    }
    if (lastAttemptAt.present) {
      map['last_attempt_at'] = Variable<DateTime>(lastAttemptAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (uploadBytes.present) {
      map['upload_bytes'] = Variable<int>(uploadBytes.value);
    }
    if (downloadBytes.present) {
      map['download_bytes'] = Variable<int>(downloadBytes.value);
    }
    if (totalBytes.present) {
      map['total_bytes'] = Variable<int>(totalBytes.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<DateTime>(expiresAt.value);
    }
    if (neverExpires.present) {
      map['never_expires'] = Variable<bool>(neverExpires.value);
    }
    if (refillAt.present) {
      map['refill_at'] = Variable<DateTime>(refillAt.value);
    }
    if (supportUrl.present) {
      map['support_url'] = Variable<String>(supportUrl.value);
    }
    if (webPageUrl.present) {
      map['web_page_url'] = Variable<String>(webPageUrl.value);
    }
    if (announce.present) {
      map['announce'] = Variable<String>(announce.value);
    }
    if (routingHint.present) {
      map['routing_hint'] = Variable<String>(routingHint.value);
    }
    if (hwidEnabled.present) {
      map['hwid_enabled'] = Variable<bool>(hwidEnabled.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubscriptionsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('nameIsCustom: $nameIsCustom, ')
          ..write('urlSecretKey: $urlSecretKey, ')
          ..write('userAgentOverride: $userAgentOverride, ')
          ..write('updateIntervalHours: $updateIntervalHours, ')
          ..write('lastUpdatedAt: $lastUpdatedAt, ')
          ..write('lastAttemptAt: $lastAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('uploadBytes: $uploadBytes, ')
          ..write('downloadBytes: $downloadBytes, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('neverExpires: $neverExpires, ')
          ..write('refillAt: $refillAt, ')
          ..write('supportUrl: $supportUrl, ')
          ..write('webPageUrl: $webPageUrl, ')
          ..write('announce: $announce, ')
          ..write('routingHint: $routingHint, ')
          ..write('hwidEnabled: $hwidEnabled, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ServerNodesTable extends ServerNodes
    with TableInfo<$ServerNodesTable, ServerNodeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ServerNodesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _subscriptionIdMeta = const VerificationMeta(
    'subscriptionId',
  );
  @override
  late final GeneratedColumn<int> subscriptionId = GeneratedColumn<int>(
    'subscription_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES subscriptions (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _stableKeyMeta = const VerificationMeta(
    'stableKey',
  );
  @override
  late final GeneratedColumn<String> stableKey = GeneratedColumn<String>(
    'stable_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('server'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _protocolMeta = const VerificationMeta(
    'protocol',
  );
  @override
  late final GeneratedColumn<String> protocol = GeneratedColumn<String>(
    'protocol',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _portMeta = const VerificationMeta('port');
  @override
  late final GeneratedColumn<int> port = GeneratedColumn<int>(
    'port',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _networkMeta = const VerificationMeta(
    'network',
  );
  @override
  late final GeneratedColumn<String> network = GeneratedColumn<String>(
    'network',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _securityMeta = const VerificationMeta(
    'security',
  );
  @override
  late final GeneratedColumn<String> security = GeneratedColumn<String>(
    'security',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rawSourceMeta = const VerificationMeta(
    'rawSource',
  );
  @override
  late final GeneratedColumn<String> rawSource = GeneratedColumn<String>(
    'raw_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerJsonMeta = const VerificationMeta(
    'providerJson',
  );
  @override
  late final GeneratedColumn<String> providerJson = GeneratedColumn<String>(
    'provider_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagsMeta = const VerificationMeta('tags');
  @override
  late final GeneratedColumn<String> tags = GeneratedColumn<String>(
    'tags',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isFavoriteMeta = const VerificationMeta(
    'isFavorite',
  );
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
    'is_favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastDelayMsMeta = const VerificationMeta(
    'lastDelayMs',
  );
  @override
  late final GeneratedColumn<int> lastDelayMs = GeneratedColumn<int>(
    'last_delay_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastDelayAtMeta = const VerificationMeta(
    'lastDelayAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastDelayAt = GeneratedColumn<DateTime>(
    'last_delay_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    subscriptionId,
    stableKey,
    kind,
    name,
    protocol,
    address,
    port,
    network,
    security,
    rawSource,
    providerJson,
    tags,
    sortOrder,
    isFavorite,
    lastDelayMs,
    lastDelayAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'server_nodes';
  @override
  VerificationContext validateIntegrity(
    Insertable<ServerNodeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('subscription_id')) {
      context.handle(
        _subscriptionIdMeta,
        subscriptionId.isAcceptableOrUnknown(
          data['subscription_id']!,
          _subscriptionIdMeta,
        ),
      );
    }
    if (data.containsKey('stable_key')) {
      context.handle(
        _stableKeyMeta,
        stableKey.isAcceptableOrUnknown(data['stable_key']!, _stableKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_stableKeyMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('protocol')) {
      context.handle(
        _protocolMeta,
        protocol.isAcceptableOrUnknown(data['protocol']!, _protocolMeta),
      );
    } else if (isInserting) {
      context.missing(_protocolMeta);
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    } else if (isInserting) {
      context.missing(_addressMeta);
    }
    if (data.containsKey('port')) {
      context.handle(
        _portMeta,
        port.isAcceptableOrUnknown(data['port']!, _portMeta),
      );
    } else if (isInserting) {
      context.missing(_portMeta);
    }
    if (data.containsKey('network')) {
      context.handle(
        _networkMeta,
        network.isAcceptableOrUnknown(data['network']!, _networkMeta),
      );
    }
    if (data.containsKey('security')) {
      context.handle(
        _securityMeta,
        security.isAcceptableOrUnknown(data['security']!, _securityMeta),
      );
    }
    if (data.containsKey('raw_source')) {
      context.handle(
        _rawSourceMeta,
        rawSource.isAcceptableOrUnknown(data['raw_source']!, _rawSourceMeta),
      );
    } else if (isInserting) {
      context.missing(_rawSourceMeta);
    }
    if (data.containsKey('provider_json')) {
      context.handle(
        _providerJsonMeta,
        providerJson.isAcceptableOrUnknown(
          data['provider_json']!,
          _providerJsonMeta,
        ),
      );
    }
    if (data.containsKey('tags')) {
      context.handle(
        _tagsMeta,
        tags.isAcceptableOrUnknown(data['tags']!, _tagsMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
        _isFavoriteMeta,
        isFavorite.isAcceptableOrUnknown(data['is_favorite']!, _isFavoriteMeta),
      );
    }
    if (data.containsKey('last_delay_ms')) {
      context.handle(
        _lastDelayMsMeta,
        lastDelayMs.isAcceptableOrUnknown(
          data['last_delay_ms']!,
          _lastDelayMsMeta,
        ),
      );
    }
    if (data.containsKey('last_delay_at')) {
      context.handle(
        _lastDelayAtMeta,
        lastDelayAt.isAcceptableOrUnknown(
          data['last_delay_at']!,
          _lastDelayAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {subscriptionId, stableKey},
  ];
  @override
  ServerNodeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ServerNodeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      subscriptionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subscription_id'],
      ),
      stableKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stable_key'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      protocol: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}protocol'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
      port: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}port'],
      )!,
      network: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}network'],
      ),
      security: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}security'],
      ),
      rawSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_source'],
      )!,
      providerJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_json'],
      ),
      tags: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      isFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_favorite'],
      )!,
      lastDelayMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_delay_ms'],
      ),
      lastDelayAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_delay_at'],
      ),
    );
  }

  @override
  $ServerNodesTable createAlias(String alias) {
    return $ServerNodesTable(attachedDatabase, alias);
  }
}

class ServerNodeRow extends DataClass implements Insertable<ServerNodeRow> {
  final int id;

  /// Удалили подписку — удалились и её серверы (cascade).
  final int? subscriptionId;

  /// Стабильный ключ узла (адрес+порт+учётка+параметры): по нему при обновлении
  /// подписки понимаем, что это «тот же» сервер, и сохраняем избранное и порядок.
  final String stableKey;

  /// `server` — сервер; `section` / `notice` — разделитель-заголовок группы
  /// или информационная строка панели (план 2.3b, схема 2).
  final String kind;
  final String name;
  final String protocol;
  final String address;
  final int port;
  final String? network;
  final String? security;

  /// Исходник узла: ссылка или JSON. Содержит учётные данные — в журнал не пишем.
  final String rawSource;

  /// Полный профиль панели, если подписка дала для ссылки второй формат.
  final String? providerJson;

  /// Теги как JSON-массив строк.
  final String tags;
  final int sortOrder;
  final bool isFavorite;
  final int? lastDelayMs;
  final DateTime? lastDelayAt;
  const ServerNodeRow({
    required this.id,
    this.subscriptionId,
    required this.stableKey,
    required this.kind,
    required this.name,
    required this.protocol,
    required this.address,
    required this.port,
    this.network,
    this.security,
    required this.rawSource,
    this.providerJson,
    required this.tags,
    required this.sortOrder,
    required this.isFavorite,
    this.lastDelayMs,
    this.lastDelayAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || subscriptionId != null) {
      map['subscription_id'] = Variable<int>(subscriptionId);
    }
    map['stable_key'] = Variable<String>(stableKey);
    map['kind'] = Variable<String>(kind);
    map['name'] = Variable<String>(name);
    map['protocol'] = Variable<String>(protocol);
    map['address'] = Variable<String>(address);
    map['port'] = Variable<int>(port);
    if (!nullToAbsent || network != null) {
      map['network'] = Variable<String>(network);
    }
    if (!nullToAbsent || security != null) {
      map['security'] = Variable<String>(security);
    }
    map['raw_source'] = Variable<String>(rawSource);
    if (!nullToAbsent || providerJson != null) {
      map['provider_json'] = Variable<String>(providerJson);
    }
    map['tags'] = Variable<String>(tags);
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_favorite'] = Variable<bool>(isFavorite);
    if (!nullToAbsent || lastDelayMs != null) {
      map['last_delay_ms'] = Variable<int>(lastDelayMs);
    }
    if (!nullToAbsent || lastDelayAt != null) {
      map['last_delay_at'] = Variable<DateTime>(lastDelayAt);
    }
    return map;
  }

  ServerNodesCompanion toCompanion(bool nullToAbsent) {
    return ServerNodesCompanion(
      id: Value(id),
      subscriptionId: subscriptionId == null && nullToAbsent
          ? const Value.absent()
          : Value(subscriptionId),
      stableKey: Value(stableKey),
      kind: Value(kind),
      name: Value(name),
      protocol: Value(protocol),
      address: Value(address),
      port: Value(port),
      network: network == null && nullToAbsent
          ? const Value.absent()
          : Value(network),
      security: security == null && nullToAbsent
          ? const Value.absent()
          : Value(security),
      rawSource: Value(rawSource),
      providerJson: providerJson == null && nullToAbsent
          ? const Value.absent()
          : Value(providerJson),
      tags: Value(tags),
      sortOrder: Value(sortOrder),
      isFavorite: Value(isFavorite),
      lastDelayMs: lastDelayMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastDelayMs),
      lastDelayAt: lastDelayAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastDelayAt),
    );
  }

  factory ServerNodeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ServerNodeRow(
      id: serializer.fromJson<int>(json['id']),
      subscriptionId: serializer.fromJson<int?>(json['subscriptionId']),
      stableKey: serializer.fromJson<String>(json['stableKey']),
      kind: serializer.fromJson<String>(json['kind']),
      name: serializer.fromJson<String>(json['name']),
      protocol: serializer.fromJson<String>(json['protocol']),
      address: serializer.fromJson<String>(json['address']),
      port: serializer.fromJson<int>(json['port']),
      network: serializer.fromJson<String?>(json['network']),
      security: serializer.fromJson<String?>(json['security']),
      rawSource: serializer.fromJson<String>(json['rawSource']),
      providerJson: serializer.fromJson<String?>(json['providerJson']),
      tags: serializer.fromJson<String>(json['tags']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
      lastDelayMs: serializer.fromJson<int?>(json['lastDelayMs']),
      lastDelayAt: serializer.fromJson<DateTime?>(json['lastDelayAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'subscriptionId': serializer.toJson<int?>(subscriptionId),
      'stableKey': serializer.toJson<String>(stableKey),
      'kind': serializer.toJson<String>(kind),
      'name': serializer.toJson<String>(name),
      'protocol': serializer.toJson<String>(protocol),
      'address': serializer.toJson<String>(address),
      'port': serializer.toJson<int>(port),
      'network': serializer.toJson<String?>(network),
      'security': serializer.toJson<String?>(security),
      'rawSource': serializer.toJson<String>(rawSource),
      'providerJson': serializer.toJson<String?>(providerJson),
      'tags': serializer.toJson<String>(tags),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isFavorite': serializer.toJson<bool>(isFavorite),
      'lastDelayMs': serializer.toJson<int?>(lastDelayMs),
      'lastDelayAt': serializer.toJson<DateTime?>(lastDelayAt),
    };
  }

  ServerNodeRow copyWith({
    int? id,
    Value<int?> subscriptionId = const Value.absent(),
    String? stableKey,
    String? kind,
    String? name,
    String? protocol,
    String? address,
    int? port,
    Value<String?> network = const Value.absent(),
    Value<String?> security = const Value.absent(),
    String? rawSource,
    Value<String?> providerJson = const Value.absent(),
    String? tags,
    int? sortOrder,
    bool? isFavorite,
    Value<int?> lastDelayMs = const Value.absent(),
    Value<DateTime?> lastDelayAt = const Value.absent(),
  }) => ServerNodeRow(
    id: id ?? this.id,
    subscriptionId: subscriptionId.present
        ? subscriptionId.value
        : this.subscriptionId,
    stableKey: stableKey ?? this.stableKey,
    kind: kind ?? this.kind,
    name: name ?? this.name,
    protocol: protocol ?? this.protocol,
    address: address ?? this.address,
    port: port ?? this.port,
    network: network.present ? network.value : this.network,
    security: security.present ? security.value : this.security,
    rawSource: rawSource ?? this.rawSource,
    providerJson: providerJson.present ? providerJson.value : this.providerJson,
    tags: tags ?? this.tags,
    sortOrder: sortOrder ?? this.sortOrder,
    isFavorite: isFavorite ?? this.isFavorite,
    lastDelayMs: lastDelayMs.present ? lastDelayMs.value : this.lastDelayMs,
    lastDelayAt: lastDelayAt.present ? lastDelayAt.value : this.lastDelayAt,
  );
  ServerNodeRow copyWithCompanion(ServerNodesCompanion data) {
    return ServerNodeRow(
      id: data.id.present ? data.id.value : this.id,
      subscriptionId: data.subscriptionId.present
          ? data.subscriptionId.value
          : this.subscriptionId,
      stableKey: data.stableKey.present ? data.stableKey.value : this.stableKey,
      kind: data.kind.present ? data.kind.value : this.kind,
      name: data.name.present ? data.name.value : this.name,
      protocol: data.protocol.present ? data.protocol.value : this.protocol,
      address: data.address.present ? data.address.value : this.address,
      port: data.port.present ? data.port.value : this.port,
      network: data.network.present ? data.network.value : this.network,
      security: data.security.present ? data.security.value : this.security,
      rawSource: data.rawSource.present ? data.rawSource.value : this.rawSource,
      providerJson: data.providerJson.present
          ? data.providerJson.value
          : this.providerJson,
      tags: data.tags.present ? data.tags.value : this.tags,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isFavorite: data.isFavorite.present
          ? data.isFavorite.value
          : this.isFavorite,
      lastDelayMs: data.lastDelayMs.present
          ? data.lastDelayMs.value
          : this.lastDelayMs,
      lastDelayAt: data.lastDelayAt.present
          ? data.lastDelayAt.value
          : this.lastDelayAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ServerNodeRow(')
          ..write('id: $id, ')
          ..write('subscriptionId: $subscriptionId, ')
          ..write('stableKey: $stableKey, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('protocol: $protocol, ')
          ..write('address: $address, ')
          ..write('port: $port, ')
          ..write('network: $network, ')
          ..write('security: $security, ')
          ..write('rawSource: $rawSource, ')
          ..write('providerJson: $providerJson, ')
          ..write('tags: $tags, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('lastDelayMs: $lastDelayMs, ')
          ..write('lastDelayAt: $lastDelayAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    subscriptionId,
    stableKey,
    kind,
    name,
    protocol,
    address,
    port,
    network,
    security,
    rawSource,
    providerJson,
    tags,
    sortOrder,
    isFavorite,
    lastDelayMs,
    lastDelayAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ServerNodeRow &&
          other.id == this.id &&
          other.subscriptionId == this.subscriptionId &&
          other.stableKey == this.stableKey &&
          other.kind == this.kind &&
          other.name == this.name &&
          other.protocol == this.protocol &&
          other.address == this.address &&
          other.port == this.port &&
          other.network == this.network &&
          other.security == this.security &&
          other.rawSource == this.rawSource &&
          other.providerJson == this.providerJson &&
          other.tags == this.tags &&
          other.sortOrder == this.sortOrder &&
          other.isFavorite == this.isFavorite &&
          other.lastDelayMs == this.lastDelayMs &&
          other.lastDelayAt == this.lastDelayAt);
}

class ServerNodesCompanion extends UpdateCompanion<ServerNodeRow> {
  final Value<int> id;
  final Value<int?> subscriptionId;
  final Value<String> stableKey;
  final Value<String> kind;
  final Value<String> name;
  final Value<String> protocol;
  final Value<String> address;
  final Value<int> port;
  final Value<String?> network;
  final Value<String?> security;
  final Value<String> rawSource;
  final Value<String?> providerJson;
  final Value<String> tags;
  final Value<int> sortOrder;
  final Value<bool> isFavorite;
  final Value<int?> lastDelayMs;
  final Value<DateTime?> lastDelayAt;
  const ServerNodesCompanion({
    this.id = const Value.absent(),
    this.subscriptionId = const Value.absent(),
    this.stableKey = const Value.absent(),
    this.kind = const Value.absent(),
    this.name = const Value.absent(),
    this.protocol = const Value.absent(),
    this.address = const Value.absent(),
    this.port = const Value.absent(),
    this.network = const Value.absent(),
    this.security = const Value.absent(),
    this.rawSource = const Value.absent(),
    this.providerJson = const Value.absent(),
    this.tags = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.lastDelayMs = const Value.absent(),
    this.lastDelayAt = const Value.absent(),
  });
  ServerNodesCompanion.insert({
    this.id = const Value.absent(),
    this.subscriptionId = const Value.absent(),
    required String stableKey,
    this.kind = const Value.absent(),
    required String name,
    required String protocol,
    required String address,
    required int port,
    this.network = const Value.absent(),
    this.security = const Value.absent(),
    required String rawSource,
    this.providerJson = const Value.absent(),
    this.tags = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.lastDelayMs = const Value.absent(),
    this.lastDelayAt = const Value.absent(),
  }) : stableKey = Value(stableKey),
       name = Value(name),
       protocol = Value(protocol),
       address = Value(address),
       port = Value(port),
       rawSource = Value(rawSource);
  static Insertable<ServerNodeRow> custom({
    Expression<int>? id,
    Expression<int>? subscriptionId,
    Expression<String>? stableKey,
    Expression<String>? kind,
    Expression<String>? name,
    Expression<String>? protocol,
    Expression<String>? address,
    Expression<int>? port,
    Expression<String>? network,
    Expression<String>? security,
    Expression<String>? rawSource,
    Expression<String>? providerJson,
    Expression<String>? tags,
    Expression<int>? sortOrder,
    Expression<bool>? isFavorite,
    Expression<int>? lastDelayMs,
    Expression<DateTime>? lastDelayAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (subscriptionId != null) 'subscription_id': subscriptionId,
      if (stableKey != null) 'stable_key': stableKey,
      if (kind != null) 'kind': kind,
      if (name != null) 'name': name,
      if (protocol != null) 'protocol': protocol,
      if (address != null) 'address': address,
      if (port != null) 'port': port,
      if (network != null) 'network': network,
      if (security != null) 'security': security,
      if (rawSource != null) 'raw_source': rawSource,
      if (providerJson != null) 'provider_json': providerJson,
      if (tags != null) 'tags': tags,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (lastDelayMs != null) 'last_delay_ms': lastDelayMs,
      if (lastDelayAt != null) 'last_delay_at': lastDelayAt,
    });
  }

  ServerNodesCompanion copyWith({
    Value<int>? id,
    Value<int?>? subscriptionId,
    Value<String>? stableKey,
    Value<String>? kind,
    Value<String>? name,
    Value<String>? protocol,
    Value<String>? address,
    Value<int>? port,
    Value<String?>? network,
    Value<String?>? security,
    Value<String>? rawSource,
    Value<String?>? providerJson,
    Value<String>? tags,
    Value<int>? sortOrder,
    Value<bool>? isFavorite,
    Value<int?>? lastDelayMs,
    Value<DateTime?>? lastDelayAt,
  }) {
    return ServerNodesCompanion(
      id: id ?? this.id,
      subscriptionId: subscriptionId ?? this.subscriptionId,
      stableKey: stableKey ?? this.stableKey,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      protocol: protocol ?? this.protocol,
      address: address ?? this.address,
      port: port ?? this.port,
      network: network ?? this.network,
      security: security ?? this.security,
      rawSource: rawSource ?? this.rawSource,
      providerJson: providerJson ?? this.providerJson,
      tags: tags ?? this.tags,
      sortOrder: sortOrder ?? this.sortOrder,
      isFavorite: isFavorite ?? this.isFavorite,
      lastDelayMs: lastDelayMs ?? this.lastDelayMs,
      lastDelayAt: lastDelayAt ?? this.lastDelayAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (subscriptionId.present) {
      map['subscription_id'] = Variable<int>(subscriptionId.value);
    }
    if (stableKey.present) {
      map['stable_key'] = Variable<String>(stableKey.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (protocol.present) {
      map['protocol'] = Variable<String>(protocol.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (port.present) {
      map['port'] = Variable<int>(port.value);
    }
    if (network.present) {
      map['network'] = Variable<String>(network.value);
    }
    if (security.present) {
      map['security'] = Variable<String>(security.value);
    }
    if (rawSource.present) {
      map['raw_source'] = Variable<String>(rawSource.value);
    }
    if (providerJson.present) {
      map['provider_json'] = Variable<String>(providerJson.value);
    }
    if (tags.present) {
      map['tags'] = Variable<String>(tags.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    if (lastDelayMs.present) {
      map['last_delay_ms'] = Variable<int>(lastDelayMs.value);
    }
    if (lastDelayAt.present) {
      map['last_delay_at'] = Variable<DateTime>(lastDelayAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ServerNodesCompanion(')
          ..write('id: $id, ')
          ..write('subscriptionId: $subscriptionId, ')
          ..write('stableKey: $stableKey, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('protocol: $protocol, ')
          ..write('address: $address, ')
          ..write('port: $port, ')
          ..write('network: $network, ')
          ..write('security: $security, ')
          ..write('rawSource: $rawSource, ')
          ..write('providerJson: $providerJson, ')
          ..write('tags: $tags, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('lastDelayMs: $lastDelayMs, ')
          ..write('lastDelayAt: $lastDelayAt')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSettingRow extends DataClass implements Insertable<AppSettingRow> {
  final String key;
  final String value;
  const AppSettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory AppSettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  AppSettingRow copyWith({String? key, String? value}) =>
      AppSettingRow(key: key ?? this.key, value: value ?? this.value);
  AppSettingRow copyWithCompanion(AppSettingsCompanion data) {
    return AppSettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class AppSettingsCompanion extends UpdateCompanion<AppSettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<AppSettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RoutingProfilesTable extends RoutingProfiles
    with TableInfo<$RoutingProfilesTable, RoutingProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RoutingProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _presetMeta = const VerificationMeta('preset');
  @override
  late final GeneratedColumn<String> preset = GeneratedColumn<String>(
    'preset',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rulesJsonMeta = const VerificationMeta(
    'rulesJson',
  );
  @override
  late final GeneratedColumn<String> rulesJson = GeneratedColumn<String>(
    'rules_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, preset, rulesJson, isActive];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'routing_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<RoutingProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('preset')) {
      context.handle(
        _presetMeta,
        preset.isAcceptableOrUnknown(data['preset']!, _presetMeta),
      );
    } else if (isInserting) {
      context.missing(_presetMeta);
    }
    if (data.containsKey('rules_json')) {
      context.handle(
        _rulesJsonMeta,
        rulesJson.isAcceptableOrUnknown(data['rules_json']!, _rulesJsonMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RoutingProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RoutingProfileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      preset: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preset'],
      )!,
      rulesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rules_json'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $RoutingProfilesTable createAlias(String alias) {
    return $RoutingProfilesTable(attachedDatabase, alias);
  }
}

class RoutingProfileRow extends DataClass
    implements Insertable<RoutingProfileRow> {
  final int id;
  final String name;
  final String preset;
  final String rulesJson;
  final bool isActive;
  const RoutingProfileRow({
    required this.id,
    required this.name,
    required this.preset,
    required this.rulesJson,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['preset'] = Variable<String>(preset);
    map['rules_json'] = Variable<String>(rulesJson);
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  RoutingProfilesCompanion toCompanion(bool nullToAbsent) {
    return RoutingProfilesCompanion(
      id: Value(id),
      name: Value(name),
      preset: Value(preset),
      rulesJson: Value(rulesJson),
      isActive: Value(isActive),
    );
  }

  factory RoutingProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RoutingProfileRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      preset: serializer.fromJson<String>(json['preset']),
      rulesJson: serializer.fromJson<String>(json['rulesJson']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'preset': serializer.toJson<String>(preset),
      'rulesJson': serializer.toJson<String>(rulesJson),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  RoutingProfileRow copyWith({
    int? id,
    String? name,
    String? preset,
    String? rulesJson,
    bool? isActive,
  }) => RoutingProfileRow(
    id: id ?? this.id,
    name: name ?? this.name,
    preset: preset ?? this.preset,
    rulesJson: rulesJson ?? this.rulesJson,
    isActive: isActive ?? this.isActive,
  );
  RoutingProfileRow copyWithCompanion(RoutingProfilesCompanion data) {
    return RoutingProfileRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      preset: data.preset.present ? data.preset.value : this.preset,
      rulesJson: data.rulesJson.present ? data.rulesJson.value : this.rulesJson,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RoutingProfileRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('preset: $preset, ')
          ..write('rulesJson: $rulesJson, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, preset, rulesJson, isActive);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RoutingProfileRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.preset == this.preset &&
          other.rulesJson == this.rulesJson &&
          other.isActive == this.isActive);
}

class RoutingProfilesCompanion extends UpdateCompanion<RoutingProfileRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> preset;
  final Value<String> rulesJson;
  final Value<bool> isActive;
  const RoutingProfilesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.preset = const Value.absent(),
    this.rulesJson = const Value.absent(),
    this.isActive = const Value.absent(),
  });
  RoutingProfilesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String preset,
    this.rulesJson = const Value.absent(),
    this.isActive = const Value.absent(),
  }) : name = Value(name),
       preset = Value(preset);
  static Insertable<RoutingProfileRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? preset,
    Expression<String>? rulesJson,
    Expression<bool>? isActive,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (preset != null) 'preset': preset,
      if (rulesJson != null) 'rules_json': rulesJson,
      if (isActive != null) 'is_active': isActive,
    });
  }

  RoutingProfilesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? preset,
    Value<String>? rulesJson,
    Value<bool>? isActive,
  }) {
    return RoutingProfilesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      preset: preset ?? this.preset,
      rulesJson: rulesJson ?? this.rulesJson,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (preset.present) {
      map['preset'] = Variable<String>(preset.value);
    }
    if (rulesJson.present) {
      map['rules_json'] = Variable<String>(rulesJson.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoutingProfilesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('preset: $preset, ')
          ..write('rulesJson: $rulesJson, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }
}

class $SplitTunnelRulesTable extends SplitTunnelRules
    with TableInfo<$SplitTunnelRulesTable, SplitTunnelRuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SplitTunnelRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _platformMeta = const VerificationMeta(
    'platform',
  );
  @override
  late final GeneratedColumn<String> platform = GeneratedColumn<String>(
    'platform',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetMeta = const VerificationMeta('target');
  @override
  late final GeneratedColumn<String> target = GeneratedColumn<String>(
    'target',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [id, platform, mode, target, enabled];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'split_tunnel_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<SplitTunnelRuleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('platform')) {
      context.handle(
        _platformMeta,
        platform.isAcceptableOrUnknown(data['platform']!, _platformMeta),
      );
    } else if (isInserting) {
      context.missing(_platformMeta);
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('target')) {
      context.handle(
        _targetMeta,
        target.isAcceptableOrUnknown(data['target']!, _targetMeta),
      );
    } else if (isInserting) {
      context.missing(_targetMeta);
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {platform, target},
  ];
  @override
  SplitTunnelRuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SplitTunnelRuleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      platform: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}platform'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      target: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
    );
  }

  @override
  $SplitTunnelRulesTable createAlias(String alias) {
    return $SplitTunnelRulesTable(attachedDatabase, alias);
  }
}

class SplitTunnelRuleRow extends DataClass
    implements Insertable<SplitTunnelRuleRow> {
  final int id;

  /// 'android' | 'windows'
  final String platform;

  /// 'include' — только эти через VPN; 'exclude' — все, кроме этих.
  final String mode;

  /// Имя пакета Android или путь/имя процесса Windows.
  final String target;
  final bool enabled;
  const SplitTunnelRuleRow({
    required this.id,
    required this.platform,
    required this.mode,
    required this.target,
    required this.enabled,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['platform'] = Variable<String>(platform);
    map['mode'] = Variable<String>(mode);
    map['target'] = Variable<String>(target);
    map['enabled'] = Variable<bool>(enabled);
    return map;
  }

  SplitTunnelRulesCompanion toCompanion(bool nullToAbsent) {
    return SplitTunnelRulesCompanion(
      id: Value(id),
      platform: Value(platform),
      mode: Value(mode),
      target: Value(target),
      enabled: Value(enabled),
    );
  }

  factory SplitTunnelRuleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SplitTunnelRuleRow(
      id: serializer.fromJson<int>(json['id']),
      platform: serializer.fromJson<String>(json['platform']),
      mode: serializer.fromJson<String>(json['mode']),
      target: serializer.fromJson<String>(json['target']),
      enabled: serializer.fromJson<bool>(json['enabled']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'platform': serializer.toJson<String>(platform),
      'mode': serializer.toJson<String>(mode),
      'target': serializer.toJson<String>(target),
      'enabled': serializer.toJson<bool>(enabled),
    };
  }

  SplitTunnelRuleRow copyWith({
    int? id,
    String? platform,
    String? mode,
    String? target,
    bool? enabled,
  }) => SplitTunnelRuleRow(
    id: id ?? this.id,
    platform: platform ?? this.platform,
    mode: mode ?? this.mode,
    target: target ?? this.target,
    enabled: enabled ?? this.enabled,
  );
  SplitTunnelRuleRow copyWithCompanion(SplitTunnelRulesCompanion data) {
    return SplitTunnelRuleRow(
      id: data.id.present ? data.id.value : this.id,
      platform: data.platform.present ? data.platform.value : this.platform,
      mode: data.mode.present ? data.mode.value : this.mode,
      target: data.target.present ? data.target.value : this.target,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SplitTunnelRuleRow(')
          ..write('id: $id, ')
          ..write('platform: $platform, ')
          ..write('mode: $mode, ')
          ..write('target: $target, ')
          ..write('enabled: $enabled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, platform, mode, target, enabled);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SplitTunnelRuleRow &&
          other.id == this.id &&
          other.platform == this.platform &&
          other.mode == this.mode &&
          other.target == this.target &&
          other.enabled == this.enabled);
}

class SplitTunnelRulesCompanion extends UpdateCompanion<SplitTunnelRuleRow> {
  final Value<int> id;
  final Value<String> platform;
  final Value<String> mode;
  final Value<String> target;
  final Value<bool> enabled;
  const SplitTunnelRulesCompanion({
    this.id = const Value.absent(),
    this.platform = const Value.absent(),
    this.mode = const Value.absent(),
    this.target = const Value.absent(),
    this.enabled = const Value.absent(),
  });
  SplitTunnelRulesCompanion.insert({
    this.id = const Value.absent(),
    required String platform,
    required String mode,
    required String target,
    this.enabled = const Value.absent(),
  }) : platform = Value(platform),
       mode = Value(mode),
       target = Value(target);
  static Insertable<SplitTunnelRuleRow> custom({
    Expression<int>? id,
    Expression<String>? platform,
    Expression<String>? mode,
    Expression<String>? target,
    Expression<bool>? enabled,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (platform != null) 'platform': platform,
      if (mode != null) 'mode': mode,
      if (target != null) 'target': target,
      if (enabled != null) 'enabled': enabled,
    });
  }

  SplitTunnelRulesCompanion copyWith({
    Value<int>? id,
    Value<String>? platform,
    Value<String>? mode,
    Value<String>? target,
    Value<bool>? enabled,
  }) {
    return SplitTunnelRulesCompanion(
      id: id ?? this.id,
      platform: platform ?? this.platform,
      mode: mode ?? this.mode,
      target: target ?? this.target,
      enabled: enabled ?? this.enabled,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (platform.present) {
      map['platform'] = Variable<String>(platform.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (target.present) {
      map['target'] = Variable<String>(target.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SplitTunnelRulesCompanion(')
          ..write('id: $id, ')
          ..write('platform: $platform, ')
          ..write('mode: $mode, ')
          ..write('target: $target, ')
          ..write('enabled: $enabled')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SubscriptionsTable subscriptions = $SubscriptionsTable(this);
  late final $ServerNodesTable serverNodes = $ServerNodesTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $RoutingProfilesTable routingProfiles = $RoutingProfilesTable(
    this,
  );
  late final $SplitTunnelRulesTable splitTunnelRules = $SplitTunnelRulesTable(
    this,
  );
  late final SubscriptionsDao subscriptionsDao = SubscriptionsDao(
    this as AppDatabase,
  );
  late final ServerNodesDao serverNodesDao = ServerNodesDao(
    this as AppDatabase,
  );
  late final SettingsDao settingsDao = SettingsDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    subscriptions,
    serverNodes,
    appSettings,
    routingProfiles,
    splitTunnelRules,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'subscriptions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('server_nodes', kind: UpdateKind.delete)],
    ),
  ]);
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$SubscriptionsTableCreateCompanionBuilder =
    SubscriptionsCompanion Function({
      Value<int> id,
      required String name,
      Value<bool> nameIsCustom,
      required String urlSecretKey,
      Value<String?> userAgentOverride,
      Value<int?> updateIntervalHours,
      Value<DateTime?> lastUpdatedAt,
      Value<DateTime?> lastAttemptAt,
      Value<String?> lastError,
      Value<int?> uploadBytes,
      Value<int?> downloadBytes,
      Value<int?> totalBytes,
      Value<DateTime?> expiresAt,
      Value<bool> neverExpires,
      Value<DateTime?> refillAt,
      Value<String?> supportUrl,
      Value<String?> webPageUrl,
      Value<String?> announce,
      Value<String?> routingHint,
      Value<bool> hwidEnabled,
      Value<int> sortOrder,
      Value<DateTime> createdAt,
    });
typedef $$SubscriptionsTableUpdateCompanionBuilder =
    SubscriptionsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<bool> nameIsCustom,
      Value<String> urlSecretKey,
      Value<String?> userAgentOverride,
      Value<int?> updateIntervalHours,
      Value<DateTime?> lastUpdatedAt,
      Value<DateTime?> lastAttemptAt,
      Value<String?> lastError,
      Value<int?> uploadBytes,
      Value<int?> downloadBytes,
      Value<int?> totalBytes,
      Value<DateTime?> expiresAt,
      Value<bool> neverExpires,
      Value<DateTime?> refillAt,
      Value<String?> supportUrl,
      Value<String?> webPageUrl,
      Value<String?> announce,
      Value<String?> routingHint,
      Value<bool> hwidEnabled,
      Value<int> sortOrder,
      Value<DateTime> createdAt,
    });

final class $$SubscriptionsTableReferences
    extends
        BaseReferences<_$AppDatabase, $SubscriptionsTable, SubscriptionRow> {
  $$SubscriptionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$ServerNodesTable, List<ServerNodeRow>>
  _serverNodesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.serverNodes,
    aliasName: 'subscriptions__id__server_nodes__subscription_id',
  );

  $$ServerNodesTableProcessedTableManager get serverNodesRefs {
    final manager = $$ServerNodesTableTableManager(
      $_db,
      $_db.serverNodes,
    ).filter((f) => f.subscriptionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_serverNodesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SubscriptionsTableFilterComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get nameIsCustom => $composableBuilder(
    column: $table.nameIsCustom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get urlSecretKey => $composableBuilder(
    column: $table.urlSecretKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userAgentOverride => $composableBuilder(
    column: $table.userAgentOverride,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updateIntervalHours => $composableBuilder(
    column: $table.updateIntervalHours,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastUpdatedAt => $composableBuilder(
    column: $table.lastUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastAttemptAt => $composableBuilder(
    column: $table.lastAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get uploadBytes => $composableBuilder(
    column: $table.uploadBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get downloadBytes => $composableBuilder(
    column: $table.downloadBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get neverExpires => $composableBuilder(
    column: $table.neverExpires,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get refillAt => $composableBuilder(
    column: $table.refillAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get supportUrl => $composableBuilder(
    column: $table.supportUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get webPageUrl => $composableBuilder(
    column: $table.webPageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get announce => $composableBuilder(
    column: $table.announce,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get routingHint => $composableBuilder(
    column: $table.routingHint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hwidEnabled => $composableBuilder(
    column: $table.hwidEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> serverNodesRefs(
    Expression<bool> Function($$ServerNodesTableFilterComposer f) f,
  ) {
    final $$ServerNodesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.serverNodes,
      getReferencedColumn: (t) => t.subscriptionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServerNodesTableFilterComposer(
            $db: $db,
            $table: $db.serverNodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SubscriptionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get nameIsCustom => $composableBuilder(
    column: $table.nameIsCustom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get urlSecretKey => $composableBuilder(
    column: $table.urlSecretKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userAgentOverride => $composableBuilder(
    column: $table.userAgentOverride,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updateIntervalHours => $composableBuilder(
    column: $table.updateIntervalHours,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastUpdatedAt => $composableBuilder(
    column: $table.lastUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastAttemptAt => $composableBuilder(
    column: $table.lastAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get uploadBytes => $composableBuilder(
    column: $table.uploadBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get downloadBytes => $composableBuilder(
    column: $table.downloadBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get neverExpires => $composableBuilder(
    column: $table.neverExpires,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get refillAt => $composableBuilder(
    column: $table.refillAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get supportUrl => $composableBuilder(
    column: $table.supportUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get webPageUrl => $composableBuilder(
    column: $table.webPageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get announce => $composableBuilder(
    column: $table.announce,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get routingHint => $composableBuilder(
    column: $table.routingHint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hwidEnabled => $composableBuilder(
    column: $table.hwidEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SubscriptionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get nameIsCustom => $composableBuilder(
    column: $table.nameIsCustom,
    builder: (column) => column,
  );

  GeneratedColumn<String> get urlSecretKey => $composableBuilder(
    column: $table.urlSecretKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userAgentOverride => $composableBuilder(
    column: $table.userAgentOverride,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updateIntervalHours => $composableBuilder(
    column: $table.updateIntervalHours,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastUpdatedAt => $composableBuilder(
    column: $table.lastUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastAttemptAt => $composableBuilder(
    column: $table.lastAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<int> get uploadBytes => $composableBuilder(
    column: $table.uploadBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get downloadBytes => $composableBuilder(
    column: $table.downloadBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<bool> get neverExpires => $composableBuilder(
    column: $table.neverExpires,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get refillAt =>
      $composableBuilder(column: $table.refillAt, builder: (column) => column);

  GeneratedColumn<String> get supportUrl => $composableBuilder(
    column: $table.supportUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get webPageUrl => $composableBuilder(
    column: $table.webPageUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get announce =>
      $composableBuilder(column: $table.announce, builder: (column) => column);

  GeneratedColumn<String> get routingHint => $composableBuilder(
    column: $table.routingHint,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hwidEnabled => $composableBuilder(
    column: $table.hwidEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> serverNodesRefs<T extends Object>(
    Expression<T> Function($$ServerNodesTableAnnotationComposer a) f,
  ) {
    final $$ServerNodesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.serverNodes,
      getReferencedColumn: (t) => t.subscriptionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServerNodesTableAnnotationComposer(
            $db: $db,
            $table: $db.serverNodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SubscriptionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SubscriptionsTable,
          SubscriptionRow,
          $$SubscriptionsTableFilterComposer,
          $$SubscriptionsTableOrderingComposer,
          $$SubscriptionsTableAnnotationComposer,
          $$SubscriptionsTableCreateCompanionBuilder,
          $$SubscriptionsTableUpdateCompanionBuilder,
          (SubscriptionRow, $$SubscriptionsTableReferences),
          SubscriptionRow,
          PrefetchHooks Function({bool serverNodesRefs})
        > {
  $$SubscriptionsTableTableManager(_$AppDatabase db, $SubscriptionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SubscriptionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SubscriptionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SubscriptionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> nameIsCustom = const Value.absent(),
                Value<String> urlSecretKey = const Value.absent(),
                Value<String?> userAgentOverride = const Value.absent(),
                Value<int?> updateIntervalHours = const Value.absent(),
                Value<DateTime?> lastUpdatedAt = const Value.absent(),
                Value<DateTime?> lastAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int?> uploadBytes = const Value.absent(),
                Value<int?> downloadBytes = const Value.absent(),
                Value<int?> totalBytes = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<bool> neverExpires = const Value.absent(),
                Value<DateTime?> refillAt = const Value.absent(),
                Value<String?> supportUrl = const Value.absent(),
                Value<String?> webPageUrl = const Value.absent(),
                Value<String?> announce = const Value.absent(),
                Value<String?> routingHint = const Value.absent(),
                Value<bool> hwidEnabled = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SubscriptionsCompanion(
                id: id,
                name: name,
                nameIsCustom: nameIsCustom,
                urlSecretKey: urlSecretKey,
                userAgentOverride: userAgentOverride,
                updateIntervalHours: updateIntervalHours,
                lastUpdatedAt: lastUpdatedAt,
                lastAttemptAt: lastAttemptAt,
                lastError: lastError,
                uploadBytes: uploadBytes,
                downloadBytes: downloadBytes,
                totalBytes: totalBytes,
                expiresAt: expiresAt,
                neverExpires: neverExpires,
                refillAt: refillAt,
                supportUrl: supportUrl,
                webPageUrl: webPageUrl,
                announce: announce,
                routingHint: routingHint,
                hwidEnabled: hwidEnabled,
                sortOrder: sortOrder,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<bool> nameIsCustom = const Value.absent(),
                required String urlSecretKey,
                Value<String?> userAgentOverride = const Value.absent(),
                Value<int?> updateIntervalHours = const Value.absent(),
                Value<DateTime?> lastUpdatedAt = const Value.absent(),
                Value<DateTime?> lastAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int?> uploadBytes = const Value.absent(),
                Value<int?> downloadBytes = const Value.absent(),
                Value<int?> totalBytes = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<bool> neverExpires = const Value.absent(),
                Value<DateTime?> refillAt = const Value.absent(),
                Value<String?> supportUrl = const Value.absent(),
                Value<String?> webPageUrl = const Value.absent(),
                Value<String?> announce = const Value.absent(),
                Value<String?> routingHint = const Value.absent(),
                Value<bool> hwidEnabled = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SubscriptionsCompanion.insert(
                id: id,
                name: name,
                nameIsCustom: nameIsCustom,
                urlSecretKey: urlSecretKey,
                userAgentOverride: userAgentOverride,
                updateIntervalHours: updateIntervalHours,
                lastUpdatedAt: lastUpdatedAt,
                lastAttemptAt: lastAttemptAt,
                lastError: lastError,
                uploadBytes: uploadBytes,
                downloadBytes: downloadBytes,
                totalBytes: totalBytes,
                expiresAt: expiresAt,
                neverExpires: neverExpires,
                refillAt: refillAt,
                supportUrl: supportUrl,
                webPageUrl: webPageUrl,
                announce: announce,
                routingHint: routingHint,
                hwidEnabled: hwidEnabled,
                sortOrder: sortOrder,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SubscriptionsTable, SubscriptionRow>(table),
                  $$SubscriptionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({serverNodesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (serverNodesRefs) db.serverNodes],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (serverNodesRefs)
                    await $_getPrefetchedDataByColumns<
                      SubscriptionRow,
                      $SubscriptionsTable,
                      ServerNodeRow,
                      $ServerNodesTable
                    >(
                      currentTable: table,
                      referencedTable: $$SubscriptionsTableReferences
                          ._serverNodesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$SubscriptionsTableReferences(
                            db,
                            table,
                            p0,
                          ).serverNodesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'subscription_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SubscriptionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SubscriptionsTable,
      SubscriptionRow,
      $$SubscriptionsTableFilterComposer,
      $$SubscriptionsTableOrderingComposer,
      $$SubscriptionsTableAnnotationComposer,
      $$SubscriptionsTableCreateCompanionBuilder,
      $$SubscriptionsTableUpdateCompanionBuilder,
      (SubscriptionRow, $$SubscriptionsTableReferences),
      SubscriptionRow,
      PrefetchHooks Function({bool serverNodesRefs})
    >;
typedef $$ServerNodesTableCreateCompanionBuilder =
    ServerNodesCompanion Function({
      Value<int> id,
      Value<int?> subscriptionId,
      required String stableKey,
      Value<String> kind,
      required String name,
      required String protocol,
      required String address,
      required int port,
      Value<String?> network,
      Value<String?> security,
      required String rawSource,
      Value<String?> providerJson,
      Value<String> tags,
      Value<int> sortOrder,
      Value<bool> isFavorite,
      Value<int?> lastDelayMs,
      Value<DateTime?> lastDelayAt,
    });
typedef $$ServerNodesTableUpdateCompanionBuilder =
    ServerNodesCompanion Function({
      Value<int> id,
      Value<int?> subscriptionId,
      Value<String> stableKey,
      Value<String> kind,
      Value<String> name,
      Value<String> protocol,
      Value<String> address,
      Value<int> port,
      Value<String?> network,
      Value<String?> security,
      Value<String> rawSource,
      Value<String?> providerJson,
      Value<String> tags,
      Value<int> sortOrder,
      Value<bool> isFavorite,
      Value<int?> lastDelayMs,
      Value<DateTime?> lastDelayAt,
    });

final class $$ServerNodesTableReferences
    extends BaseReferences<_$AppDatabase, $ServerNodesTable, ServerNodeRow> {
  $$ServerNodesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SubscriptionsTable _subscriptionIdTable(_$AppDatabase db) => db
      .subscriptions
      .createAlias('server_nodes__subscription_id__subscriptions__id');

  $$SubscriptionsTableProcessedTableManager? get subscriptionId {
    final $_column = $_itemColumn<int>('subscription_id');
    if ($_column == null) return null;
    final manager = $$SubscriptionsTableTableManager(
      $_db,
      $_db.subscriptions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_subscriptionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ServerNodesTableFilterComposer
    extends Composer<_$AppDatabase, $ServerNodesTable> {
  $$ServerNodesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stableKey => $composableBuilder(
    column: $table.stableKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get protocol => $composableBuilder(
    column: $table.protocol,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get network => $composableBuilder(
    column: $table.network,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get security => $composableBuilder(
    column: $table.security,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawSource => $composableBuilder(
    column: $table.rawSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get providerJson => $composableBuilder(
    column: $table.providerJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastDelayMs => $composableBuilder(
    column: $table.lastDelayMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastDelayAt => $composableBuilder(
    column: $table.lastDelayAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SubscriptionsTableFilterComposer get subscriptionId {
    final $$SubscriptionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.subscriptionId,
      referencedTable: $db.subscriptions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubscriptionsTableFilterComposer(
            $db: $db,
            $table: $db.subscriptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ServerNodesTableOrderingComposer
    extends Composer<_$AppDatabase, $ServerNodesTable> {
  $$ServerNodesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stableKey => $composableBuilder(
    column: $table.stableKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get protocol => $composableBuilder(
    column: $table.protocol,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get network => $composableBuilder(
    column: $table.network,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get security => $composableBuilder(
    column: $table.security,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawSource => $composableBuilder(
    column: $table.rawSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get providerJson => $composableBuilder(
    column: $table.providerJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastDelayMs => $composableBuilder(
    column: $table.lastDelayMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastDelayAt => $composableBuilder(
    column: $table.lastDelayAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SubscriptionsTableOrderingComposer get subscriptionId {
    final $$SubscriptionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.subscriptionId,
      referencedTable: $db.subscriptions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubscriptionsTableOrderingComposer(
            $db: $db,
            $table: $db.subscriptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ServerNodesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ServerNodesTable> {
  $$ServerNodesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get stableKey =>
      $composableBuilder(column: $table.stableKey, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get protocol =>
      $composableBuilder(column: $table.protocol, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<int> get port =>
      $composableBuilder(column: $table.port, builder: (column) => column);

  GeneratedColumn<String> get network =>
      $composableBuilder(column: $table.network, builder: (column) => column);

  GeneratedColumn<String> get security =>
      $composableBuilder(column: $table.security, builder: (column) => column);

  GeneratedColumn<String> get rawSource =>
      $composableBuilder(column: $table.rawSource, builder: (column) => column);

  GeneratedColumn<String> get providerJson => $composableBuilder(
    column: $table.providerJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastDelayMs => $composableBuilder(
    column: $table.lastDelayMs,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastDelayAt => $composableBuilder(
    column: $table.lastDelayAt,
    builder: (column) => column,
  );

  $$SubscriptionsTableAnnotationComposer get subscriptionId {
    final $$SubscriptionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.subscriptionId,
      referencedTable: $db.subscriptions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubscriptionsTableAnnotationComposer(
            $db: $db,
            $table: $db.subscriptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ServerNodesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ServerNodesTable,
          ServerNodeRow,
          $$ServerNodesTableFilterComposer,
          $$ServerNodesTableOrderingComposer,
          $$ServerNodesTableAnnotationComposer,
          $$ServerNodesTableCreateCompanionBuilder,
          $$ServerNodesTableUpdateCompanionBuilder,
          (ServerNodeRow, $$ServerNodesTableReferences),
          ServerNodeRow,
          PrefetchHooks Function({bool subscriptionId})
        > {
  $$ServerNodesTableTableManager(_$AppDatabase db, $ServerNodesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ServerNodesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ServerNodesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ServerNodesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> subscriptionId = const Value.absent(),
                Value<String> stableKey = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> protocol = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<int> port = const Value.absent(),
                Value<String?> network = const Value.absent(),
                Value<String?> security = const Value.absent(),
                Value<String> rawSource = const Value.absent(),
                Value<String?> providerJson = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<int?> lastDelayMs = const Value.absent(),
                Value<DateTime?> lastDelayAt = const Value.absent(),
              }) => ServerNodesCompanion(
                id: id,
                subscriptionId: subscriptionId,
                stableKey: stableKey,
                kind: kind,
                name: name,
                protocol: protocol,
                address: address,
                port: port,
                network: network,
                security: security,
                rawSource: rawSource,
                providerJson: providerJson,
                tags: tags,
                sortOrder: sortOrder,
                isFavorite: isFavorite,
                lastDelayMs: lastDelayMs,
                lastDelayAt: lastDelayAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> subscriptionId = const Value.absent(),
                required String stableKey,
                Value<String> kind = const Value.absent(),
                required String name,
                required String protocol,
                required String address,
                required int port,
                Value<String?> network = const Value.absent(),
                Value<String?> security = const Value.absent(),
                required String rawSource,
                Value<String?> providerJson = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<int?> lastDelayMs = const Value.absent(),
                Value<DateTime?> lastDelayAt = const Value.absent(),
              }) => ServerNodesCompanion.insert(
                id: id,
                subscriptionId: subscriptionId,
                stableKey: stableKey,
                kind: kind,
                name: name,
                protocol: protocol,
                address: address,
                port: port,
                network: network,
                security: security,
                rawSource: rawSource,
                providerJson: providerJson,
                tags: tags,
                sortOrder: sortOrder,
                isFavorite: isFavorite,
                lastDelayMs: lastDelayMs,
                lastDelayAt: lastDelayAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ServerNodesTable, ServerNodeRow>(table),
                  $$ServerNodesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({subscriptionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (subscriptionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.subscriptionId,
                        referencedTable: $$ServerNodesTableReferences
                            ._subscriptionIdTable(db),
                        referencedColumn: $$ServerNodesTableReferences
                            ._subscriptionIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ServerNodesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ServerNodesTable,
      ServerNodeRow,
      $$ServerNodesTableFilterComposer,
      $$ServerNodesTableOrderingComposer,
      $$ServerNodesTableAnnotationComposer,
      $$ServerNodesTableCreateCompanionBuilder,
      $$ServerNodesTableUpdateCompanionBuilder,
      (ServerNodeRow, $$ServerNodesTableReferences),
      ServerNodeRow,
      PrefetchHooks Function({bool subscriptionId})
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSettingRow,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSettingRow,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSettingRow>,
          ),
          AppSettingRow,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => AppSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, AppSettingRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AppSettingsTable,
                    AppSettingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSettingRow,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSettingRow,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSettingRow>,
      ),
      AppSettingRow,
      PrefetchHooks Function()
    >;
typedef $$RoutingProfilesTableCreateCompanionBuilder =
    RoutingProfilesCompanion Function({
      Value<int> id,
      required String name,
      required String preset,
      Value<String> rulesJson,
      Value<bool> isActive,
    });
typedef $$RoutingProfilesTableUpdateCompanionBuilder =
    RoutingProfilesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> preset,
      Value<String> rulesJson,
      Value<bool> isActive,
    });

class $$RoutingProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $RoutingProfilesTable> {
  $$RoutingProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get preset => $composableBuilder(
    column: $table.preset,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rulesJson => $composableBuilder(
    column: $table.rulesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RoutingProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $RoutingProfilesTable> {
  $$RoutingProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get preset => $composableBuilder(
    column: $table.preset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rulesJson => $composableBuilder(
    column: $table.rulesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RoutingProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RoutingProfilesTable> {
  $$RoutingProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get preset =>
      $composableBuilder(column: $table.preset, builder: (column) => column);

  GeneratedColumn<String> get rulesJson =>
      $composableBuilder(column: $table.rulesJson, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);
}

class $$RoutingProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RoutingProfilesTable,
          RoutingProfileRow,
          $$RoutingProfilesTableFilterComposer,
          $$RoutingProfilesTableOrderingComposer,
          $$RoutingProfilesTableAnnotationComposer,
          $$RoutingProfilesTableCreateCompanionBuilder,
          $$RoutingProfilesTableUpdateCompanionBuilder,
          (
            RoutingProfileRow,
            BaseReferences<
              _$AppDatabase,
              $RoutingProfilesTable,
              RoutingProfileRow
            >,
          ),
          RoutingProfileRow,
          PrefetchHooks Function()
        > {
  $$RoutingProfilesTableTableManager(
    _$AppDatabase db,
    $RoutingProfilesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RoutingProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RoutingProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RoutingProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> preset = const Value.absent(),
                Value<String> rulesJson = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
              }) => RoutingProfilesCompanion(
                id: id,
                name: name,
                preset: preset,
                rulesJson: rulesJson,
                isActive: isActive,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String preset,
                Value<String> rulesJson = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
              }) => RoutingProfilesCompanion.insert(
                id: id,
                name: name,
                preset: preset,
                rulesJson: rulesJson,
                isActive: isActive,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RoutingProfilesTable, RoutingProfileRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $RoutingProfilesTable,
                    RoutingProfileRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RoutingProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RoutingProfilesTable,
      RoutingProfileRow,
      $$RoutingProfilesTableFilterComposer,
      $$RoutingProfilesTableOrderingComposer,
      $$RoutingProfilesTableAnnotationComposer,
      $$RoutingProfilesTableCreateCompanionBuilder,
      $$RoutingProfilesTableUpdateCompanionBuilder,
      (
        RoutingProfileRow,
        BaseReferences<_$AppDatabase, $RoutingProfilesTable, RoutingProfileRow>,
      ),
      RoutingProfileRow,
      PrefetchHooks Function()
    >;
typedef $$SplitTunnelRulesTableCreateCompanionBuilder =
    SplitTunnelRulesCompanion Function({
      Value<int> id,
      required String platform,
      required String mode,
      required String target,
      Value<bool> enabled,
    });
typedef $$SplitTunnelRulesTableUpdateCompanionBuilder =
    SplitTunnelRulesCompanion Function({
      Value<int> id,
      Value<String> platform,
      Value<String> mode,
      Value<String> target,
      Value<bool> enabled,
    });

class $$SplitTunnelRulesTableFilterComposer
    extends Composer<_$AppDatabase, $SplitTunnelRulesTable> {
  $$SplitTunnelRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get platform => $composableBuilder(
    column: $table.platform,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SplitTunnelRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $SplitTunnelRulesTable> {
  $$SplitTunnelRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get platform => $composableBuilder(
    column: $table.platform,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SplitTunnelRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SplitTunnelRulesTable> {
  $$SplitTunnelRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get platform =>
      $composableBuilder(column: $table.platform, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);
}

class $$SplitTunnelRulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SplitTunnelRulesTable,
          SplitTunnelRuleRow,
          $$SplitTunnelRulesTableFilterComposer,
          $$SplitTunnelRulesTableOrderingComposer,
          $$SplitTunnelRulesTableAnnotationComposer,
          $$SplitTunnelRulesTableCreateCompanionBuilder,
          $$SplitTunnelRulesTableUpdateCompanionBuilder,
          (
            SplitTunnelRuleRow,
            BaseReferences<
              _$AppDatabase,
              $SplitTunnelRulesTable,
              SplitTunnelRuleRow
            >,
          ),
          SplitTunnelRuleRow,
          PrefetchHooks Function()
        > {
  $$SplitTunnelRulesTableTableManager(
    _$AppDatabase db,
    $SplitTunnelRulesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SplitTunnelRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SplitTunnelRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SplitTunnelRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> platform = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<String> target = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
              }) => SplitTunnelRulesCompanion(
                id: id,
                platform: platform,
                mode: mode,
                target: target,
                enabled: enabled,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String platform,
                required String mode,
                required String target,
                Value<bool> enabled = const Value.absent(),
              }) => SplitTunnelRulesCompanion.insert(
                id: id,
                platform: platform,
                mode: mode,
                target: target,
                enabled: enabled,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SplitTunnelRulesTable, SplitTunnelRuleRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $SplitTunnelRulesTable,
                    SplitTunnelRuleRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SplitTunnelRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SplitTunnelRulesTable,
      SplitTunnelRuleRow,
      $$SplitTunnelRulesTableFilterComposer,
      $$SplitTunnelRulesTableOrderingComposer,
      $$SplitTunnelRulesTableAnnotationComposer,
      $$SplitTunnelRulesTableCreateCompanionBuilder,
      $$SplitTunnelRulesTableUpdateCompanionBuilder,
      (
        SplitTunnelRuleRow,
        BaseReferences<
          _$AppDatabase,
          $SplitTunnelRulesTable,
          SplitTunnelRuleRow
        >,
      ),
      SplitTunnelRuleRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SubscriptionsTableTableManager get subscriptions =>
      $$SubscriptionsTableTableManager(_db, _db.subscriptions);
  $$ServerNodesTableTableManager get serverNodes =>
      $$ServerNodesTableTableManager(_db, _db.serverNodes);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$RoutingProfilesTableTableManager get routingProfiles =>
      $$RoutingProfilesTableTableManager(_db, _db.routingProfiles);
  $$SplitTunnelRulesTableTableManager get splitTunnelRules =>
      $$SplitTunnelRulesTableTableManager(_db, _db.splitTunnelRules);
}
