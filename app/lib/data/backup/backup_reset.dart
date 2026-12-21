import 'package:drift/drift.dart' show InsertMode;
import 'package:flutter/foundation.dart';
import 'package:pvpnass/data/backup/backup_cipher.dart';
import 'package:pvpnass/data/backup/backup_phone.dart';
import 'package:pvpnass/data/backup/backup_settings.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/domain/config/site_selector.dart';

/// Сбрасываем предпочтения, но не удаляем пользовательские данные или
/// ключи, связанные с системными разрешениями, шторкой и установкой.
final class BackupReset {
  const BackupReset._(
    this._db,
    this._secrets,
    this._before,
    this._hasAuth,
    this._fallbackKeys,
    this._phone,
    this._state,
  );

  final AppDatabase _db;
  final SecureStore _secrets;
  final Map<String, String> _before;
  final bool _hasAuth;
  final Set<String> _fallbackKeys;
  final BackupPhone? _phone;
  final BackupPhoneState? _state;
  int get count =>
      _before.length +
      _fallbackKeys.length +
      (_hasAuth ? 1 : 0) +
      (_state?.automation == true ? 1 : 0) +
      ((_state?.icon ?? 0) != 0 ? 1 : 0);

  static const Set<String> _keep = {
    'ui.language',
    'ui.themes',
    'ui.themeFavorites',
    'ui.serverFolders',
    'vpn.selectedNodeId',
    'vpn.selectorProfiles',
    'vpn.selectorPolicies',
    SiteSelector.key,
    'vpn.directProcesses',
    'android.mode',
    'android.apps',
    'vpn.routing',
    'vpn.defaultDirect',
    'vpn.customRouting',
    'vpn.useProfileRules',
    'vpn.detectDomains',
    'vpn.resolveRoutes',
    'vpn.blockAds',
    'vpn.blockUdp',
    'vpn.routeOnly',
    'vpn.lan',
  };
  static const Set<String> _local = {
    'vpn.autoConnect',
    'vpn.startChoice',
    'vpn.port',
    'vpn.httpPort',
    'vpn.mode',
    'vpn.logLevel',
    'subs.startup',
    'subs.background',
    'subs.unmetered',
    'subs.okHttp',
    'subs.pingStart',
    'subs.pingRefresh',
    'subs.hwid',
    'subs.agent',
    'dns.local',
    'dns.localPort',
    'android.mtu',
    'android.metered',
    'android.wake',
    'android.screenStop',
    'android.memory',
    'android.tcp',
    'android.udp',
    AndroidProxy.modeKey,
    AndroidProxy.httpEnabled,
    AndroidProxy.socksEnabled,
    AndroidProxy.httpKey,
    AndroidProxy.socksKey,
    AndroidProxy.authKey,
  };

  // Переключатель собственных маршрутов принадлежит правилам подписки.
  // Его сброс мог бы заново включить ранее выключенный прямой выход.
  static String? _remaining(String key, String raw) {
    if (ProviderOptions.idFor(key) == null) return null;
    try {
      final rules = ProviderOptions.decodeChecked(raw)
        ..removeWhere(
          (field, _) =>
              field != 'vpn.customRouting' && field != ProviderOptions.profile,
        );
      return rules.isEmpty ? null : ProviderOptions.encode(rules);
    } on FormatException {
      // Как и при построении подключения, при повреждённой привязке
      // сохраняем паузу вместо включения общих прямых маршрутов.
      return ProviderOptions.encode({'vpn.customRouting': 'off'});
    }
  }

  static Future<Map<String, String>> _read(AppDatabase db) async => {
    for (final item in (await db.settingsDao.all()).entries)
      if (_local.contains(item.key) ||
          BackupSettings.contains(item.key) &&
              !_keep.contains(item.key) &&
              _remaining(item.key, item.value) != item.value)
        item.key: item.value,
  };

  // SecureStore.keys() читает и расшифровывает все значения, включая
  // предложения маршрутов. Проверяем только наличие резервных адресов
  // сохранённых подписок. Параллельный импорт до фиксации БД не трогаем.
  static Future<Set<String>> _fallbacks(
    AppDatabase db,
    SecureStore secrets,
  ) async {
    final key = db.subscriptions.urlSecretKey;
    final rows = await (db.selectOnly(
      db.subscriptions,
    )..addColumns([key])).get();
    final found = <String>{};
    for (final row in rows) {
      final urlKey = row.read(key);
      if (urlKey == null ||
          !urlKey.startsWith(SecretKeys.subscriptionPrefix) ||
          !urlKey.endsWith('.url')) {
        continue;
      }
      final fallback = FallbackUrl.key(urlKey);
      if (await secrets.contains(fallback)) found.add(fallback);
    }
    return found;
  }

  static Future<BackupReset> preview(
    AppDatabase db,
    SecureStore secrets, {
    BackupPhone? phone,
  }) async => BackupReset._(
    db,
    secrets,
    await _read(db),
    await secrets.contains(AndroidProxy.secret),
    await _fallbacks(db, secrets),
    phone,
    await phone?.read(),
  );

  /// После фиксации параметров ручной пароль уже не используется. Его
  /// удаление из хранилища ОС не должно опережать успешную запись базы.
  Future<bool> apply({
    required bool Function() idle,
    required Future<void> Function() invalidateProfile,
  }) async {
    if (!idle()) throw BackupIssue.active;
    await _db.transaction(() async {
      if (!mapEquals(await _read(_db), _before) ||
          await _secrets.contains(AndroidProxy.secret) != _hasAuth ||
          !setEquals(await _fallbacks(_db, _secrets), _fallbackKeys) ||
          await _phone?.read() != _state) {
        throw BackupIssue.changed;
      }
      if (!idle()) throw BackupIssue.active;
      await _db.batch((batch) {
        for (final item in _before.entries) {
          final kept = _remaining(item.key, item.value);
          if (kept == null) {
            batch.deleteWhere(_db.appSettings, (s) => s.key.equals(item.key));
          } else {
            batch.insert(
              _db.appSettings,
              AppSettingRow(key: item.key, value: kept),
              mode: InsertMode.insertOrReplace,
            );
          }
        }
      });
      // Замеры с другими адресами, тайм-аутами и методами несопоставимы.
      await _db.serverNodesDao.clearDelays();
      await invalidateProfile();
      if (!idle()) throw BackupIssue.active;
    });
    final synced =
        await _phone?.afterCommit(resetIcon: (_state?.icon ?? 0) != 0) ?? true;
    var cleaned = true;
    for (final key in [if (_hasAuth) AndroidProxy.secret, ..._fallbackKeys]) {
      if (key != AndroidProxy.secret && !key.startsWith(FallbackUrl.prefix)) {
        continue;
      }
      try {
        await _secrets.delete(key);
        if (await _secrets.contains(key)) cleaned = false;
      } on Object {
        cleaned = false;
      }
    }
    return cleaned && synced;
  }
}
