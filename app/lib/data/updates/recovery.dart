import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/connection_label.dart';

/// Сверяем локальные данные до и после обновления. В журнал установки
/// уходит один отпечаток, без ссылок, имён и содержимого профилей.
/// Время проверки GitHub, пинг и счётчики не влияют на результат.
Future<String> releaseFingerprint(AppDatabase db) =>
    _snapshot(db, legacy: false);

// В первой версии журнала хранился только SHA-256. Сохраняем точный
// порядок полей для чтения этого формата, новые записи всегда маркируем.
Future<String> _snapshot(AppDatabase db, {required bool legacy}) =>
    db.transaction(() async {
      Stream<List<int>> rows() async* {
        if (!legacy) yield utf8.encode('PVPNASS-release-check-v2\n');
        final settings = await db.settingsDao.all();
        for (final key in settings.keys.toList()..sort()) {
          if (key == 'updates.beta' ||
              !legacy && key == 'updates.auto' ||
              const [
                'vpn.',
                'dns.',
                'ui.',
                'subs.provider.',
                'android.',
              ].any(key.startsWith)) {
            yield utf8.encode(jsonEncode(['option', key, settings[key]]));
          }
        }
        final subscriptions = await (db.select(
          db.subscriptions,
        )..orderBy([(s) => OrderingTerm.asc(s.id)])).get();
        for (final row in subscriptions) {
          yield utf8.encode(
            jsonEncode([
              'source',
              row.id,
              row.urlSecretKey,
              row.name,
              row.routingHint,
              if (!legacy) ...[
                row.nameIsCustom,
                row.userAgentOverride,
                row.updateIntervalHours,
                row.hwidEnabled,
                row.sortOrder,
              ],
            ]),
          );
        }
        // Полный JSON бывает большим. Не материализуем разом все профили.
        var cursor = 0;
        while (true) {
          final nodes =
              await (db.select(db.serverNodes)
                    ..where((s) => s.id.isBiggerThanValue(cursor))
                    ..orderBy([(s) => OrderingTerm.asc(s.id)])
                    ..limit(32))
                  .get();
          for (final row in nodes) {
            cursor = row.id;
            yield utf8.encode(
              jsonEncode([
                'node',
                row.id,
                row.subscriptionId,
                row.name,
                row.kind,
                row.stableKey,
                row.isFavorite,
                row.rawSource,
                row.providerJson,
                if (!legacy) ...[
                  row.protocol,
                  row.address,
                  row.port,
                  row.network,
                  row.security,
                  row.tags,
                  row.sortOrder,
                ],
              ]),
            );
          }
          if (nodes.length < 32) break;
        }
        final routes = await (db.select(
          db.routingProfiles,
        )..orderBy([(s) => OrderingTerm.asc(s.id)])).get();
        for (final route in routes) {
          yield utf8.encode(jsonEncode(['route', route.toJson()]));
        }
        final rules = await (db.select(
          db.splitTunnelRules,
        )..orderBy([(s) => OrderingTerm.asc(s.id)])).get();
        for (final rule in rules) {
          yield utf8.encode(jsonEncode(['app', rule.toJson()]));
        }
      }

      final digest = await sha256.bind(rows()).single;
      return legacy ? digest.toString() : 'v2:$digest';
    });

class ReleaseRecovery {
  ReleaseRecovery._({
    this.installed = false,
    this.intact = false,
    this.automatic = false,
    this.waiting = false,
    this.node,
    this.label,
    this.version,
    this.stopEpoch,
    this._sessionSeq,
    this._fingerprint,
  });

  final bool installed;
  final bool intact;
  final bool automatic;
  final bool waiting;
  final int? node;
  final ConnectionLabel? label;
  final String? version;
  final int? stopEpoch;
  final int? _sessionSeq;
  final String? _fingerprint;
  var _shown = false;

  bool claimNotice() {
    if (waiting || _shown) return false;
    _shown = true;
    return true;
  }

  ReleaseRecovery withoutReconnect({bool changed = false}) => ReleaseRecovery._(
    installed: installed,
    version: version,
    waiting: waiting,
    intact: intact && !changed,
  );

  Future<bool> stillSelected(AppDatabase db) async =>
      node != null &&
      _fingerprint == await releaseFingerprint(db) &&
      (stopEpoch == null || await _sameLostSession());

  Future<bool> _sameLostSession() async {
    try {
      final state = await const MethodChannel('pvpnass/vpn')
          .invokeMapMethod<String, Object?>('state')
          .timeout(const Duration(seconds: 2));
      return state != null &&
          state['phase'] == 'disconnected' &&
          state['error'] == null &&
          state['stopEpoch'] == stopEpoch &&
          state['sessionSeq'] == _sessionSeq;
    } on Object {
      return false;
    }
  }

  /// Отмена через системный установщик Android. Доступно только предложение
  /// подключиться к прежнему профилю. Оно не переживает перезапуск окна.
  static Future<ReleaseRecovery?> cancelledInstaller(
    AppDatabase db,
    Object? details,
  ) async {
    if (details is! Map<Object?, Object?> || details['active'] != true) {
      return null;
    }
    final epoch = details['stopEpoch'];
    final sequence = details['sessionSeq'];
    if (epoch is! int || epoch < 0 || sequence is! int || sequence < 1) {
      return null;
    }
    try {
      final previous = await verify(db, {
        'active': true,
        'node': details['node'],
        if (details.containsKey('profile')) 'profile': details['profile'],
        'beta': details['beta'],
        'fingerprint': details['fingerprint'],
      });
      if (!previous.intact || previous.node == null) return null;
      final offer = ReleaseRecovery._(
        node: previous.node,
        label: previous.label,
        intact: true,
        fingerprint: previous._fingerprint,
        stopEpoch: epoch,
        sessionSeq: sequence,
      );
      return await offer._sameLostSession() ? offer : null;
    } on Object {
      return null;
    }
  }

  static Future<ReleaseRecovery> verify(
    AppDatabase db,
    Map<String, Object?> receipt,
  ) => db.transaction(() async {
    if (receipt['waiting'] == true) {
      return ReleaseRecovery._(waiting: true);
    }
    final settings = await db.settingsDao.all();
    final selected = int.tryParse(
      settings[SubscriptionRepository.selectedNodeKey] ?? '',
    );
    final previous = receipt['node'];
    final installed = receipt['installed'] == true;
    final old = receipt['fingerprint'];
    final legacy = old is String && RegExp(r'^[0-9a-f]{64}$').hasMatch(old);
    final fingerprint = await _snapshot(db, legacy: legacy);
    final intact =
        fingerprint == old &&
        (settings['updates.beta'] == 'on') == receipt['beta'];
    final row =
        receipt['active'] == true &&
            intact &&
            previous is int &&
            selected == previous
        ? await db.serverNodesDao.byId(previous)
        : null;
    final model = row == null ? null : NodeRows.toNode(row);
    // Во время подключения можно сохранить настройки для следующего
    // запуска. Даже неизменённая с установки база тогда описывает другой
    // режим маршрутов, чем сессия, которую пользователь разрешил вернуть.
    final label = row == null || model == null
        ? null
        : ConnectionLabel.from(row, settings, parsed: model);
    final eligible =
        row != null &&
        row.address != 'demo.invalid' &&
        model != null &&
        model.isSupported &&
        label != null &&
        (!receipt.containsKey('profile') ||
            receipt['profile'] == (label.source == ConnectionSource.profile));
    final restore =
        eligible &&
        installed &&
        receipt['eligible'] == true &&
        ProviderOptions.effective(
              settings,
              row.subscriptionId,
            )['vpn.autoConnect'] ==
            'on';
    return ReleaseRecovery._(
      version: receipt['version'] as String?,
      installed: installed,
      intact: intact,
      node: eligible ? row.id : null,
      label: eligible ? label : null,
      automatic: restore,
      fingerprint: legacy && eligible
          ? await releaseFingerprint(db)
          : fingerprint,
    );
  });

  static Future<ReleaseRecovery?> read(AppDatabase db) async {
    const channel = MethodChannel('pvpnass/vpn');
    try {
      final data = await channel.invokeMapMethod<String, Object?>(
        'releaseReport',
      );
      if (data == null) return null;
      final report = await verify(db, data);
      if (report.waiting) return report;
      // Только один запуск получает право восстановить сессию. Старое
      // событие никогда не повторяет ни установку, ни подключение.
      final handled = await channel.invokeMethod<bool>('releaseHandled', {
        'operation': data['operation'],
      });
      if (handled != true) return ReleaseRecovery._();
      // Пока Android закреплял журнал за этим окном, другое окно могло
      // сменить сервер, канал обновлений или запретить автоподключение.
      if (report.automatic && !await report.stillSelected(db)) {
        return report.withoutReconnect(changed: true);
      }
      return report;
    } on Object {
      // Не запускаем случайный сервер, если не можем прочитать журнал.
      return ReleaseRecovery._();
    }
  }
}
