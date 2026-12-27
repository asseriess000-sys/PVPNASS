import 'dart:convert';
import 'dart:isolate';

import 'package:drift/drift.dart' show Uint8List, Variable;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:pvpnass/data/backup/backup_cipher.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/import/node_package.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/parsers/subscription_url.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

part 'profile_transfer_privacy.dart';

/// Одноразовый снимок выбранной подписки. В файле нет таблиц, изменяющих
/// настройки или запускающих запросы. Импорт добавляет только локальные узлы.
final class ProfileTransfer {
  ProfileTransfer._(this._db, this._store, this._source, this._rows);

  final AppDatabase _db;
  final SecureStore _store;
  final SubscriptionRow _source;
  final List<String> _rows;

  int get count => _rows.length;
  int get profiles =>
      _rows.where((line) => line.trimLeft().startsWith('{')).length;

  static const _prefix = [80, 86, 78, 79, 68, 69, 83, 1]; // PVNODES, версия 1
  static const _format = 'pvpnass.nodes/1';
  static const int _limit = 5 * 1024 * 1024;

  static bool matches(Uint8List file) =>
      file.length >= _prefix.length &&
      listEquals(_prefix, Uint8List.sublistView(file, 0, _prefix.length));

  /// На экране до подтверждения нужны только два числа. Адрес и ключи
  /// запасных ссылок не читаются до выбора пароля и нажатия «Сохранить».
  static Future<ProfileTransfer> prepare(
    AppDatabase db,
    SecureStore store,
    SubscriptionRow source,
  ) async {
    try {
      return ProfileTransfer._(db, store, source, await _snapshot(db, source));
    } on BackupIssue {
      rethrow;
    } on Object {
      throw BackupIssue.storage;
    }
  }

  static Future<List<String>> _snapshot(
    AppDatabase db,
    SubscriptionRow source,
  ) => db.transaction(() async {
    if (await db.subscriptionsDao.byId(source.id) != source) {
      throw BackupIssue.changed;
    }
    // Берём профиль, который использует приложение. Если у ссылки
    // есть JSON провайдера, перенос одной ссылки потерял бы маршруты.
    const rows =
        "FROM server_nodes WHERE subscription_id = ? AND kind = 'server'";
    const actual = 'coalesce(provider_json, raw_source)';
    final args = [Variable.withInt(source.id)];
    final bounds = await db
        .customSelect(
          'SELECT count(*) AS count, coalesce(sum(length(cast($actual AS BLOB))), 0) AS bytes $rows',
          variables: args,
        )
        .getSingle();
    if (bounds.read<int>('count') == 0) throw BackupIssue.empty;
    if (bounds.read<int>('count') > NodePackage.limit ||
        bounds.read<int>('bytes') > _limit) {
      throw BackupIssue.tooLarge;
    }
    final data = await db
        .customSelect(
          'SELECT $actual AS content, provider_json IS NOT NULL AS attached $rows ORDER BY sort_order, id',
          variables: args,
        )
        .get();
    return data.map((record) {
      final text = record.read<String>('content');
      if (record.read<int>('attached') == 1 &&
          !text.trimLeft().startsWith('{')) {
        throw BackupIssue.invalid;
      }
      return text;
    }).toList();
  });

  Future<(String, String?)> _addresses() async {
    final key = _source.urlSecretKey;
    if (!key.startsWith(SecretKeys.subscriptionPrefix) ||
        !key.endsWith('.url')) {
      throw BackupIssue.missingSecret;
    }
    final main = await _store.read(key);
    if (main == null || main.isEmpty) throw BackupIssue.missingSecret;
    return (main, await _store.read(FallbackUrl.key(key)));
  }

  Future<void> _checkCurrent() async {
    if (!listEquals(_rows, await _snapshot(_db, _source))) {
      throw BackupIssue.changed;
    }
  }

  Future<Uint8List> encrypt(String password) async {
    try {
      if (!BackupCipher.validPassword(password)) throw BackupIssue.locked;
      await _checkCurrent();
      final addresses = await _addresses();
      final file = await _seal(_rows, addresses, password);
      // Медленное получение ключа может совпасть с обновлением. Никакой
      // передачи до повторной сверки состава и привязки к секретам.
      if (addresses != await _addresses()) throw BackupIssue.changed;
      await _checkCurrent();
      return file;
    } on BackupIssue {
      rethrow;
    } on Object {
      throw BackupIssue.storage;
    }
  }

  static Future<Uint8List> _seal(
    List<String> rows,
    (String, String?) addresses,
    String password,
  ) => Isolate.run(() async {
    final privacy = _TransferPrivacy(addresses);
    _parse(rows, privacy: privacy);
    final clear = utf8.encode(jsonEncode({'format': _format, 'nodes': rows}));
    try {
      if (BackupCipher.fileSize(clear.length) + _prefix.length > _limit) {
        throw BackupIssue.tooLarge;
      }
      final sealed = await BackupCipher.seal(clear, password);
      return Uint8List(_prefix.length + sealed.length)
        ..setAll(0, _prefix)
        ..setAll(_prefix.length, sealed);
    } finally {
      clear.fillRange(0, clear.length, 0);
    }
  });

  /// Нельзя использовать резервную копию как файл серверов, даже
  /// при подмене первых байтов. Внутренний формат тоже аутентифицирован.
  static Future<ImportNodes> open(Uint8List file, String password) =>
      Isolate.run(() async {
        if (!matches(file)) throw BackupIssue.invalid;
        if (file.length > _limit) throw BackupIssue.tooLarge;
        final clear = await BackupCipher.open(
          Uint8List.sublistView(file, _prefix.length),
          password,
        );
        try {
          final json = Json.map(
            Json.tryDecode(utf8.decode(clear), uniqueKeys: true),
          );
          final rows = Json.list(json?['nodes']);
          if (json == null ||
              json.length != 2 ||
              json['format'] != _format ||
              rows == null) {
            throw BackupIssue.invalid;
          }
          return _parse(rows.cast<String>());
        } on Object {
          throw BackupIssue.invalid;
        } finally {
          if (clear is Uint8List) clear.fillRange(0, clear.length, 0);
        }
      });

  static ImportNodes _parse(List<String> rows, {_TransferPrivacy? privacy}) {
    try {
      if (rows.isEmpty || rows.length > NodePackage.limit) {
        throw BackupIssue.invalid;
      }
      final nodes = NodePackage();
      for (final raw in rows) {
        final data = ImportService.analyze(raw);
        if (data is! ImportNodes ||
            data.parsed.entries.length != 1 ||
            data.parsed.duplicatesRemoved != 0) {
          throw BackupIssue.invalid;
        }
        final node = data.parsed.nodes.single.node;
        if (node.rawSource != raw.trim()) throw BackupIssue.invalid;
        privacy?.check(node);
        nodes.add(data);
      }
      return nodes.preview();
    } on Object {
      throw BackupIssue.invalid;
    }
  }
}
