import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pvpnass/core/logging/app_logger.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/settings_repository.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/updates/releases.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';

// DI (внедрение зависимостей) через Riverpod.
//
// Идея простая: код не создаёт базу/журнал/хранилище сам, а «просит» их у
// провайдера. При старте приложения (bootstrap) мы подставляем настоящие
// объекты, а в тестах — поддельные (база в памяти, хранилище в памяти).
// Поэтому базовые провайдеры ниже по умолчанию бросают ошибку: если забыли
// подставить значение — узнаем сразу, а не получим тихую ошибку позже.

Never _notProvided(String name) =>
    throw StateError('$name не подставлен: см. bootstrap() / ProviderScope');

final appLoggerProvider = Provider<AppLogger>(
  (ref) => _notProvided('appLoggerProvider'),
);

final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => _notProvided('appDatabaseProvider'),
);

final secureStoreProvider = Provider<SecureStore>(
  (ref) => _notProvided('secureStoreProvider'),
);

/// Версия приложения (`0.1.0`) — для User-Agent запросов подписки.
/// Подставляется в bootstrap из package_info.
final appBuildProvider = Provider<String>((ref) => '');
final appVersionProvider = Provider<String>((ref) => '0.0.0');
final displayVersionProvider = Provider<String>((ref) {
  final version = ref.watch(appVersionProvider);
  final build = ref.watch(appBuildProvider);
  return build.isEmpty ? version : installedRelease(version, build);
});

// --- Этап 2: подписки, HWID ---

/// Откуда брать сведения об устройстве для HWID (D17).
final deviceInfoSourceProvider = Provider<DeviceInfoSource>(
  (ref) => Platform.isWindows
      ? const WindowsDeviceInfoSource()
      : const GenericDeviceInfoSource(),
);

final hwidServiceProvider = Provider<HwidService>(
  (ref) => HwidService(
    ref.watch(deviceInfoSourceProvider),
    ref.watch(secureStoreProvider),
  ),
);

final localProxyProvider = Provider<LocalHttpProxy? Function()>(
  (ref) =>
      () => null,
);

final subscriptionClientProvider = Provider<SubscriptionClient>((ref) {
  final hwid = ref.watch(hwidServiceProvider);
  final localProxy = ref.watch(localProxyProvider);
  return SubscriptionClient(
    appVersion: ref.watch(appVersionProvider),
    osName: ref.watch(deviceInfoSourceProvider).osName,
    identity: hwid.identity,
    localProxy: () async => localProxy(),
  );
});

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>(
  (ref) => SubscriptionRepository(
    db: ref.watch(appDatabaseProvider),
    secrets: ref.watch(secureStoreProvider),
    client: ref.watch(subscriptionClientProvider),
  ),
);

/// Настройки, прочитанные из базы ДО показа первого кадра —
/// чтобы окно сразу открылось в нужной теме и на нужном языке, без «мигания».
final initialPreferencesProvider = Provider<AppPreferences>(
  (ref) => const AppPreferences(),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(appDatabaseProvider).settingsDao),
);

final appPreferencesProvider =
    NotifierProvider<AppPreferencesController, AppPreferences>(
      AppPreferencesController.new,
    );

/// Текущие настройки внешнего вида + действия над ними.
/// Сначала меняем состояние (UI реагирует мгновенно), потом сохраняем в базу.
class AppPreferencesController extends Notifier<AppPreferences> {
  @override
  AppPreferences build() => ref.watch(initialPreferencesProvider);

  Future<void> setLanguage(LanguagePreference value) async {
    if (state.language == value) return;
    state = state.copyWith(language: value);
    await _persist(
      () => ref.read(settingsRepositoryProvider).saveLanguage(value),
    );
  }

  Future<void> setTheme(ThemePreference value) async {
    if (state.theme == value) return;
    state = state.copyWith(theme: value);
    await _persist(() => ref.read(settingsRepositoryProvider).saveTheme(value));
  }

  Future<void> _persist(Future<void> Function() save) async {
    try {
      await save();
    } on Object catch (e, st) {
      // Не смогли сохранить — не критично: настройка действует до перезапуска.
      ref
          .read(appLoggerProvider)
          .warning(
            'не удалось сохранить настройку',
            tag: 'settings',
            error: e,
            stackTrace: st,
          );
    }
  }
}
