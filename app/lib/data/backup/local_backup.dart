import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show listEquals, mapEquals, setEquals;
import 'package:pvpnass/data/backup/backup_cipher.dart';
import 'package:pvpnass/data/backup/backup_phone.dart';
import 'package:pvpnass/data/backup/backup_settings.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/android_dns.dart';
import 'package:pvpnass/data/settings/provider_defaults.dart';
import 'package:pvpnass/data/settings/routing_bindings.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

part 'backup_content.dart';

/// Путь никогда не читаем из архива. Клиент хранит только локальные
/// картинки оформления, к которым обращается по SHA-256.
abstract interface class BackupPictures {
  Future<Uint8List> read(String digest);
  Future<Uint8List> clean(Uint8List data, {required bool wallpaper});
  Future<bool> store(String digest, Uint8List data);
  Future<void> discard(String digest);
}

final class BackupExport {
  BackupExport._(this.summary, this._clear);
  final BackupSummary summary;
  final Uint8List _clear;
  bool _closed = false;
  int get bytes => BackupCipher.fileSize(_clear.length);

  Future<Uint8List> encrypt(String password) async {
    if (_closed) throw BackupIssue.invalid;
    try {
      return await _encrypt(_clear, password);
    } finally {
      dispose();
    }
  }

  void dispose() {
    _closed = true;
    _clear.fillRange(0, _clear.length, 0);
  }
}

final class BackupRestore {
  BackupRestore._(this._archive, this._before, this._db, this.bytes);

  final _Archive _archive;
  final _Tables _before;
  final AppDatabase _db;
  final int bytes;
  bool _used = false;

  BackupSummary get summary => _archive.summary;
  int get currentSubscriptions => _before.subs.length;
  int get currentServers =>
      _before.nodes.where((n) => n.kind == NodeRows.kindServer).length;
}

Future<Uint8List> _encrypt(Uint8List data, String password) =>
    Isolate.run(() => BackupCipher.seal(data, password));

Future<_Archive> _decrypt(Uint8List bytes, String password) =>
    Isolate.run(() async {
      final plain = await BackupCipher.open(bytes, password);
      try {
        return _Archive.parse(plain);
      } on BackupIssue {
        rethrow;
      } on Object {
        throw BackupIssue.invalid;
      } finally {
        if (plain is Uint8List) plain.fillRange(0, plain.length, 0);
      }
    });

Future<_Archive> _prepare(_Tables tables, Map<int, String> urls) =>
    Isolate.run(() {
      try {
        return _Archive(DateTime.now(), tables, urls)
          ..validate(exporting: true);
      } on BackupIssue {
        rethrow;
      } on Object {
        throw BackupIssue.invalid;
      }
    });

Future<BackupExport> _encode(_Archive data) => Isolate.run(() {
  final bytes = data.encode();
  if (BackupCipher.fileSize(bytes.length) > BackupCipher.maxBytes) {
    throw BackupIssue.tooLarge;
  }
  return BackupExport._(data.summary, bytes);
});

/// Снимок делается одной транзакцией. Даже если во время ввода пароля
/// обновилась подписка, зашифруется показанный пользователю набор данных.
final class LocalBackup {
  const LocalBackup({
    required this._db,
    required this._secrets,
    required this._pictures,
  });

  final AppDatabase _db;
  final SecureStore _secrets;
  final BackupPictures _pictures;

  Future<BackupExport> capture() async {
    try {
      final (tables, urls) = await _db.transaction(() async {
        final size = await _db
            .customSelect(
              'SELECT coalesce(sum(length(raw_source) + '
              'coalesce(length(provider_json), 0)), 0) AS size FROM server_nodes',
            )
            .getSingle();
        if (size.read<int>('size') > BackupCipher.maxBytes) {
          throw BackupIssue.tooLarge;
        }
        final tables = await _Tables.read(_db);
        final urls = <int, String>{};
        for (final sub in tables.subs) {
          if (!_subscriptionKey(sub.urlSecretKey)) {
            throw BackupIssue.missingSecret;
          }
          final url = await _secrets.read(sub.urlSecretKey);
          if (url == null || url.isEmpty) throw BackupIssue.missingSecret;
          urls[sub.id] = FallbackUrl.primary(url);
        }
        return (tables, urls);
      });
      final data = await _prepare(tables, urls);
      var pictureBytes = 0;
      for (final key in data.refs.keys) {
        final bytes = await _pictures.read(key);
        pictureBytes += bytes.length;
        if (pictureBytes > BackupCipher.maxBytes * 3 ~/ 4) {
          throw BackupIssue.tooLarge;
        }
        data.addImage(key, bytes);
      }
      return await _encode(data);
    } on BackupIssue {
      rethrow;
    } on Object {
      throw BackupIssue.storage;
    }
  }

  /// Расшифровка и вся проверка структуры предшествуют подтверждению.
  /// Проверенный объект не содержит пути к файлу, перечитать его нельзя.
  Future<BackupRestore> preview(Uint8List file, String password) async {
    try {
      final archive = await _decrypt(file, password);
      for (final item in archive.refs.entries) {
        final clean = await _pictures.clean(
          archive.images[item.key]!,
          wallpaper: item.value,
        );
        if (clean.isEmpty || clean.length > 10 * 1024 * 1024) {
          throw BackupIssue.invalid;
        }
        archive.images[item.key] = clean;
      }
      final before = await _db.transaction(() => _Tables.read(_db));
      return BackupRestore._(archive, before, _db, file.length);
    } on BackupIssue {
      rethrow;
    } on Object {
      throw BackupIssue.invalid;
    }
  }

  static bool _subscriptionKey(String key) =>
      key.startsWith(SecretKeys.subscriptionPrefix) && key.endsWith('.url');

  Future<String> _freshKey() async {
    final random = Random.secure();
    final id = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final key = SecretKeys.subscriptionUrl(id);
    if (await _secrets.contains(key) ||
        await _secrets.contains(FallbackUrl.key(key)) ||
        await _secrets.contains(ProviderExtras.key(key))) {
      throw BackupIssue.storage;
    }
    return key;
  }

  Future<bool> _cleanup(
    Iterable<String> keys,
    Iterable<String> images, {
    bool related = false,
  }) async {
    var complete = true;
    for (final key in keys) {
      if (!_subscriptionKey(key)) continue;
      if (related) {
        for (final extra in [FallbackUrl.key(key), ProviderExtras.key(key)]) {
          try {
            await _secrets.delete(extra);
          } on Object {
            complete = false;
          }
        }
      }
      try {
        await _secrets.delete(key);
      } on Object {
        complete = false;
      }
    }
    for (final hash in images) {
      try {
        await _pictures.discard(hash);
      } on Object {
        complete = false;
      }
    }
    return complete;
  }

  /// Хранилище ОС не участвует в SQLite-транзакции. Для новых URL
  /// выделяем отдельные ключи, читаем их обратно и только тогда переключаем
  /// записи базы. До фиксации старые секреты остаются доступны старой базе.
  /// Возвращаем false, если после успешной замены не завершилась очистка.
  Future<bool> restore(
    BackupRestore approved, {
    required bool Function() idle,
    required Future<void> Function() invalidateProfile,
    BackupPhone? phone,
  }) async {
    if (!identical(approved._db, _db) || approved._used) {
      throw BackupIssue.changed;
    }
    if (!idle()) throw BackupIssue.active;
    approved._used = true;
    final archive = approved._archive;
    final keys = <int, String>{};
    final imageIds = <String, String>{};
    final created = <String>{};
    try {
      for (final entry in archive.urls.entries) {
        final key = await _freshKey();
        keys[entry.key] = key;
        final primary = FallbackUrl.primary(entry.value);
        if (primary.isEmpty) throw BackupIssue.invalid;
        await _secrets.write(key, primary);
        if (await _secrets.read(key) != primary) throw BackupIssue.storage;
      }
      for (final entry in archive.images.entries) {
        final hash = sha256.convert(entry.value).toString();
        if (await _pictures.store(hash, entry.value)) created.add(hash);
        imageIds[entry.key] = hash;
      }
      await _db.transaction(() async {
        if (!idle()) throw BackupIssue.active;
        final local = await _Tables.read(_db);
        if (!approved._before.sameAs(local)) throw BackupIssue.changed;
        await _replace(archive, local, keys, imageIds);
        if (!idle()) throw BackupIssue.active;
        // Старую конфигурацию нельзя оставить в виджете Android.
        await invalidateProfile();
        if (!idle()) throw BackupIssue.active;
      });
    } on Object catch (error) {
      await _cleanup(keys.values, created);
      if (error is BackupIssue) rethrow;
      throw BackupIssue.storage;
    }
    // Внешние команды старой установки больше не должны запускать новый
    // профиль. Отзываем доступ сразу после фиксации, даже если окно закрыто.
    final revoked = await phone?.afterCommit(resetIcon: false) ?? true;
    final cleaned = await _cleanup(
      approved._before.subs.map((s) => s.urlSecretKey),
      const [],
      related: true,
    );
    return cleaned && revoked;
  }

  Future<void> _replace(
    _Archive archive,
    _Tables local,
    Map<int, String> keys,
    Map<String, String> imageIds,
  ) async {
    final incoming = archive.tables;
    final subs = <int, int>{};
    final nodes = <int, int>{};
    // Не переиспользуем id удалённых записей. Запоздалый результат
    // фонового обновления или измерения не относится к новым серверам.
    final sequence = await _db
        .customSelect(
          "SELECT seq FROM sqlite_sequence WHERE name = 'server_nodes'",
        )
        .getSingleOrNull();
    var next = sequence?.read<int>('seq') ?? 0;
    for (final row in incoming.nodes) {
      nodes[row.id] = ++next;
    }
    await _db.delete(_db.serverNodes).go();
    await _db.delete(_db.subscriptions).go();
    await _db.delete(_db.routingProfiles).go();
    await _db.delete(_db.splitTunnelRules).go();
    // Разрешение на запросы с закрытым окном относится к прежнему списку.
    // Сброс в той же транзакции блокирует и задание, уже поставленное в ОС.
    await _db.settingsDao.remove('subs.background');
    await _db.settingsDao.remove(AndroidDnsSettings.imported);
    await RoutingBindings.detach(_db);
    await (_db.delete(_db.appSettings)..where(
          (v) =>
              v.key.like('subs.jsonChecked.%') |
              v.key.like('${SubscriptionHeaders.filterPrefix}%') |
              v.key.like('provider.hideUrl.%') |
              v.key.like('provider.hideCheck.%') |
              v.key.like('provider.sort.%') |
              v.key.like('${ProviderDefaults.prefix}%') |
              v.key.like('provider.expiryNotice.%') |
              v.key.like('${ProviderInbox.prefix}%') |
              v.key.like('subs.routingDetached.%'),
        ))
        .go();
    for (final s in incoming.subs) {
      final id = await _db.subscriptionsDao.insert(
        s
            .toCompanion(false)
            .copyWith(
              id: const Value.absent(),
              urlSecretKey: Value(keys[s.id]!),
            ),
      );
      subs[s.id] = id;
    }
    final settings = BackupSettings.map(
      archive.settings,
      subscriptions: subs,
      servers: nodes,
      selectorTargets: archive.targets,
      pictures: {},
      imageIds: imageIds,
    );
    await _db.batch((batch) {
      for (final row in incoming.nodes) {
        batch.insert(
          _db.serverNodes,
          row.copyWith(
            id: nodes[row.id],
            subscriptionId: Value(subs[row.subscriptionId]),
          ),
        );
      }
      batch
        ..insertAll(_db.routingProfiles, incoming.routing)
        ..insertAll(_db.splitTunnelRules, incoming.split);
      for (final key in local.settings.keys) {
        batch.deleteWhere(_db.appSettings, (v) => v.key.equals(key));
      }
      for (final oldId in incoming.hiddenIds) {
        batch.insert(
          _db.appSettings,
          AppSettingRow(
            key: SubscriptionHeaders.hideUrlKey(subs[oldId]!),
            value: 'on',
          ),
        );
      }
      for (final item in settings.entries) {
        batch.insert(
          _db.appSettings,
          AppSettingRow(key: item.key, value: item.value),
        );
      }
    });
  }
}
