import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pvpnass/app/app.dart';
import 'package:pvpnass/app/app_updates.dart';
import 'package:pvpnass/app/desktop_shell.dart';
import 'package:pvpnass/app/start_selection.dart';
import 'package:pvpnass/app/subscription_refresh.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/core/logging/app_logger.dart';
import 'package:pvpnass/core/logging/log_settings.dart';
import 'package:pvpnass/core/logging/rotating_file_output.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/appearance_storage.dart';
import 'package:pvpnass/data/settings/settings_repository.dart';
import 'package:pvpnass/data/updates/installer.dart';
import 'package:pvpnass/data/updates/recovery.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/windows/windows_broker.dart';
import 'package:pvpnass/data/vpn/windows/windows_path_monitor.dart';
import 'package:pvpnass/data/vpn/windows/windows_vpn_engine.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/session_timeline.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:window_manager/window_manager.dart';

/// До первого сообщения читаем сохранённое разрешение на запись журнала.
Future<void> bootstrap({
  bool manualStart = false,
  bool fromTile = false,
}) async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isAndroid) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in [
      ('PVPNASS', 'GPL.txt'),
      ('Xray-core', 'LICENSE-Xray-core.txt'),
      if (Platform.isAndroid) ('libXray', 'LICENSE-libXray.txt'),
      if (Platform.isAndroid) ...[
        ('github.com/gtank/ristretto255', 'LICENSE-ristretto255.txt'),
        ('filippo.io/edwards25519', 'LICENSE-edwards25519.txt'),
        ('golang.org/x/crypto', 'LICENSE-Go.txt'),
      ],
      if (Platform.isAndroid) ('FFmpegKit / FFmpeg', 'FFmpegKit-Android.txt'),
      if (Platform.isWindows) ('FFmpegKit / FFmpeg', 'FFmpegKit-Windows.txt'),
      if (Platform.isWindows) ('Wintun', 'LICENSE-Wintun.txt'),
      if (Platform.isWindows) ('go-winio', 'LICENSE-go-winio.txt'),
      ('Go and golang.org/x/sys', 'LICENSE-Go.txt'),
      ('Inter', 'OFL.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString('assets/licenses/$file'));
    }
  });
  if (Platform.isAndroid) await awaitSubscriptionWorker();
  final database = AppDatabase.open();
  final logger = await _createLogger(database);
  if (!manualStart) cleanUpdates().ignore();
  _installErrorHandlers(logger);

  DesktopShell? desktop;
  if (Platform.isWindows) {
    final window = await DesktopShell.runnerWindow();
    if (Platform.isWindows) _setUpWindow(window, logger);
    if (window != null) desktop = DesktopShell(window)..setup();
  }

  final preferences = await _loadPreferences(database, logger);
  var appearance = const <String, String>{};
  try {
    appearance = await AppearanceStorage.load(database);
  } on Object {
    logger.warning('Не удалось прочитать оформление', tag: 'db');
  }
  final pixelRatio = binding.platformDispatcher.views.first.devicePixelRatio;
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: AppTheme.loadingBackground(
          mode: preferences.theme,
          appearance: appearance,
          platform: binding.platformDispatcher.platformBrightness,
          now: DateTime.now(),
        ),
        child: Center(
          child: Image.asset(
            'assets/images/logo.png',
            cacheWidth: (96 * pixelRatio).ceil(),
            width: 96,
            height: 96,
          ),
        ),
      ),
    ),
  );
  final useOkHttp =
      Platform.isAndroid &&
      await database.settingsDao.get('subs.okHttp') == 'on';
  final android = Platform.isAndroid
      ? await AndroidVpnEngine.create(
          database,
          onTransition: TunnelRecorder(logger, android: true).record,
        )
      : null;
  final windows = Platform.isWindows
      ? WindowsVpnEngine(
          database,
          watchPaths: manualStart ? null : WindowsPathMonitor.watch,
          showRates: () {
            final window = desktop?.window;
            return window == null || (window.isVisible && !window.isMinimized);
          },
          onTransition: TunnelRecorder(logger, android: false).record,
        )
      : null;
  final VpnEngine? engine = android ?? windows;
  final launchEpoch = android?.stopEpoch;
  var recovery = android == null ? null : await ReleaseRecovery.read(database);
  if (engine != null && !manualStart && !fromTile) {
    try {
      if (windows != null) await WindowsBroker.recover();
      if (engine.current.phase == VpnPhase.disconnected) {
        // Если до замены APK сеанс был выключен, обычное автоподключение
        // не имеет права его включить. Восстанавливаем только прежний узел.
        final id = recovery == null
            ? await startSelection(database)
            : recovery.automatic
            ? recovery.node
            : null;
        if (id != null && engine.current.phase == VpnPhase.disconnected) {
          if (android == null) {
            engine.connect(id);
          } else {
            final report = recovery;
            if (report != null && !await report.stillSelected(database)) {
              recovery = report.withoutReconnect(changed: true);
            } else if (launchEpoch != null &&
                launchEpoch == android.stopEpoch) {
              unawaited(
                android.connectOnLaunch(
                  id,
                  launchEpoch,
                  stillSelected: report == null
                      ? null
                      : () => report.stillSelected(database),
                ),
              );
            }
          }
        }
      }
    } on Object {
      logger.warning('Не удалось восстановить сеанс', tag: 'VPN');
    }
  }

  if (android != null && launchEpoch != android.stopEpoch) {
    recovery = recovery?.withoutReconnect();
  }
  final info = await PackageInfo.fromPlatform();
  logger.info(
    'старт ${info.version}+${info.buildNumber} '
    'на ${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
    tag: 'app',
  );

  runApp(
    ProviderScope(
      overrides: [
        if (engine != null) vpnEngineProvider.overrideWithValue(engine),
        if (windows != null)
          localProxyProvider.overrideWithValue(() => windows.proxy),
        if (android != null)
          deviceInfoSourceProvider.overrideWithValue(
            AndroidDeviceInfoSource(android.device),
          ),
        desktopProvider.overrideWithValue(desktop),
        appLoggerProvider.overrideWithValue(logger),
        appDatabaseProvider.overrideWithValue(database),
        secureStoreProvider.overrideWithValue(PlatformSecureStore()),
        initialPreferencesProvider.overrideWithValue(preferences),
        initialAppearanceProvider.overrideWithValue(appearance),
        initialOkHttpProvider.overrideWithValue(useOkHttp),
        if (fromTile || recovery != null)
          runLaunchActionsProvider.overrideWithValue(false),
        if (recovery != null)
          releaseRecoveryProvider.overrideWithValue(recovery),
        appVersionProvider.overrideWithValue(info.version),
        appBuildProvider.overrideWithValue(info.buildNumber),
      ],
      child: Consumer(
        builder: (_, ref, child) {
          // График доступен сразу при открытии. Подписка на историю не
          // вызывает перестроение корневого виджета при смене скорости.
          ref.watch(sessionTimelineProvider);
          if (windows != null && !manualStart) {
            ref.watch(pathChangesProvider);
          }
          return child!;
        },
        child: PvpnassApp(autoRefresh: engine != null && !manualStart),
      ),
    ),
  );
}

Future<AppLogger> _createLogger(AppDatabase database) async {
  final support = await getApplicationSupportDirectory();
  final options = await LogSettings.load(database.settingsDao.get);
  final logger = AppLogger(
    level: options.level,
    outputs: [
      DebugConsoleOutput(),
      RotatingFileOutput(
        directory: Directory(p.join(support.path, 'logs')),
        retention: options.retention,
      ),
    ],
  );
  try {
    await logger.ready;
  } on FileSystemException {
    // Временно занятый файл журнала не должен препятствовать запуску.
  }
  return logger;
}

/// Глобальная обработка ошибок (план 1.4): любая непойманная ошибка попадает
/// в журнал (с маскировкой секретов), а не теряется молча.
void _installErrorHandlers(AppLogger logger) {
  // Ошибки фреймворка: построение виджетов, отрисовка, жесты.
  FlutterError.onError = (details) {
    logger.error(
      'ошибка Flutter: ${details.context}',
      tag: 'crash',
      error: details.exception,
      stackTrace: details.stack,
    );
    if (kDebugMode) FlutterError.presentError(details);
  };

  // Всё остальное: ошибки в async-коде, таймерах, платформенных вызовах.
  PlatformDispatcher.instance.onError = (error, stack) {
    logger.error(
      'непойманная ошибка',
      tag: 'crash',
      error: error,
      stackTrace: stack,
    );
    return true; // «обработано» — приложение продолжает работу.
  };

  // Вместо красного экрана с технической ошибкой пользователь в release
  // видит спокойную заглушку; подробности — в журнале.
  if (kReleaseMode) {
    ErrorWidget.builder = (details) => const _CrashPlaceholder();
  }
}

/// Размер и заголовок окна Windows. window_manager 0.7 управляет окном
/// напрямую через нативный API (вызовы синхронные, без await).
void _setUpWindow(Window? window, AppLogger logger) {
  if (window == null) {
    logger.warning(
      'окно не найдено — оставляем размеры по умолчанию',
      tag: 'app',
    );
    return;
  }
  window
    ..title =
        'PVPNASS' // i18n-ignore: имя бренда не переводится
    // Минимум — «телефонная» ширина: компактный макет (§6.4, §7.3).
    ..minimumSize = const Size(380, 640).toNative()
    ..setSize(const Size(1100, 720).toNative(), false)
    ..center();
}

Future<AppPreferences> _loadPreferences(
  AppDatabase database,
  AppLogger logger,
) async {
  try {
    return await SettingsRepository(database.settingsDao).load();
  } on Object catch (e, st) {
    // База не открылась — запускаемся с настройками по умолчанию,
    // а не падаем на старте.
    logger.error(
      'не удалось прочитать настройки',
      tag: 'db',
      error: e,
      stackTrace: st,
    );
    return const AppPreferences();
  }
}

class _CrashPlaceholder extends StatelessWidget {
  const _CrashPlaceholder();

  @override
  Widget build(BuildContext context) {
    // Локализация может быть недоступна (ошибка случилась очень рано) —
    // тогда показываем только иконку.
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final theme = l10n == null ? null : Theme.of(context);
    return ColoredBox(
      color: theme?.scaffoldBackgroundColor ?? PvColors.background,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: theme?.colorScheme.error ?? PvColors.warning,
              size: 40,
            ),
            if (l10n != null) ...[
              const SizedBox(height: PvSpace.sm),
              Text(
                l10n.errorUnexpectedTitle,
                style: theme?.textTheme.titleLarge,
              ),
              Text(
                l10n.errorUnexpectedBody,
                textAlign: TextAlign.center,
                style: theme?.textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
