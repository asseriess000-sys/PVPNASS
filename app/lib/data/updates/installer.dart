import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pvpnass/data/updates/download.dart';
import 'package:pvpnass/data/updates/releases.dart';
import 'package:win32_registry/win32_registry.dart';

Future<Directory> _cache() async {
  final root = Platform.isAndroid
      ? await getTemporaryDirectory()
      : await getApplicationCacheDirectory();
  return await Directory(p.join(root.path, 'pvpnass-updates'))
      .create(recursive: true);
}

Future<void> cleanUpdates() async {
  final dir = await _cache();
  await for (final entry in dir.list(followLinks: false)) {
    if (entry is! Directory || !p.basename(entry.path).startsWith('stage-')) {
      continue;
    }
    // Установщик может ещё работать при перезапуске клиента.
    if (DateTime.now().difference(entry.statSync().modified).inMinutes < 10) {
      continue;
    }
    await for (final file in entry.list(followLinks: false)) {
      if (file is File &&
          p.basename(file.path).startsWith('PVPNASS-') &&
          const {'.exe', '.apk', '.deb'}.contains(p.extension(file.path))) {
        await file.delete();
      }
    }
    await entry.delete();
  }
}

List<String> windowsUpdateArgs(String? installed, String current) {
  final windows = p.Context(style: p.Style.windows);
  if (installed == null ||
      !windows.isAbsolute(current) ||
      !windows.equals(installed, current)) {
    // При запуске из ZIP оставляем выбор места установки владельцу.
    return const [];
  }
  return ['/SP-', '/SILENT', '/NORESTART', '/PVPNASSUPDATE=1', '/DIR=$current'];
}

String? _installedDirectory() {
  RegistryKey? key;
  try {
    key = Registry.openPath(
      RegistryHive.currentUser,
      path: r'Software\Microsoft\Windows\CurrentVersion\Uninstall\online.pvpnass.client_is1',
    );
    return key.getStringValue('InstallLocation');
  } on Object {
    return null;
  } finally {
    key?.close();
  }
}

enum InstallStatus {
  started,
  busy,
  cancelled,
  failed,
  later,
  changed,
  uncertain,
}

typedef InstallPrompt = ({bool active, bool access, bool lockdown, bool proxy});

typedef CheckRelease = Future<bool> Function({bool refresh});

typedef LinuxUpdateControl = ({
  bool Function() canStop,
  Future<bool> Function() stop,
  Future<void> Function() resume,
});

const _channel = MethodChannel('pvpnass/vpn');

/// На некоторых устройствах системный установщик требует явного подтверждения.
/// Если сессия установщика не открывается, используем тот же файл.
Future<InstallStatus> installAndroidUpdate({
  required Future<bool?> Function({required bool system}) launch,
  required Future<bool> Function() confirmSystem,
  required bool Function() cancelled,
  required bool Function() idle,
  required Future<void> Function() verify,
}) async {
  InstallStatus status(bool? ok) => switch (ok) {
    null => InstallStatus.cancelled,
    true => InstallStatus.started,
    false => InstallStatus.failed,
  };
  try {
    return status(await launch(system: false));
  } on PlatformException catch (e) {
    if (e.code != 'system_installer') rethrow;
    if (cancelled() || !await confirmSystem() || cancelled()) {
      return InstallStatus.cancelled;
    }
    if (!idle()) return InstallStatus.busy;
    await verify();
    if (cancelled()) return InstallStatus.cancelled;
    if (!idle()) return InstallStatus.busy;
    return status(await launch(system: true));
  }
}

/// Вызывается после проверки SHA-256 по записанному файлу. Не управляет
/// VPN и не принимает команды установки от уведомлений или провайдера.
Future<InstallStatus> handoffAndroidRelease(
  ReleaseAsset asset,
  File file, {
  required String platform,
  required bool Function() cancelled,
  required CheckRelease selected,
  required Future<bool> Function(InstallPrompt) confirm,
  required Future<bool> Function() confirmSystem,
  required Future<String> Function() fingerprint,
  required void Function() installing,
}) async {
  if (!platform.startsWith('android-') || !validPackage(asset, platform)) {
    throw const FormatException('package');
  }
  final args = {
    'path': file.path,
    'url': asset.url.toString(),
    'digest': asset.digest,
    'version': asset.version.name,
    'size': asset.size ?? await file.length(),
    'abi': platform.substring('android-'.length, platform.length - 4),
    'beta': asset.previewEnabled,
  };
  if (cancelled()) return InstallStatus.cancelled;
  if (!await selected(refresh: false)) return InstallStatus.changed;
  final preflight = await _channel.invokeMapMethod<String, Object?>(
    'releasePrepare',
    args,
  );
  if (preflight == null ||
      preflight['build'] is! int ||
      preflight['session'] is! String ||
      preflight['active'] is! bool ||
      preflight['access'] is! bool) {
    throw const FormatException('preflight');
  }
  if (cancelled()) return InstallStatus.cancelled;
  if (!await selected(refresh: true)) return InstallStatus.changed;
  if (cancelled()) return InstallStatus.cancelled;
  final consent = await confirm((
    active: preflight['active'] == true,
    proxy: preflight['proxy'] == true,
    lockdown: preflight['lockdown'] == true,
    access: preflight['access'] == true,
  ));
  if (!consent) return InstallStatus.later;
  if (cancelled()) return InstallStatus.cancelled;
  final state = await fingerprint();
  if (cancelled()) return InstallStatus.cancelled;
  if (!await selected(refresh: false)) return InstallStatus.changed;
  if (cancelled()) return InstallStatus.cancelled;
  installing();
  return await installAndroidUpdate(
    launch: ({required system}) async {
      if (!await selected(refresh: false) || cancelled()) return null;
      return await _channel.invokeMethod<bool>('installUpdate', {
        ...args,
        'system': system,
        'confirmed': true,
        'session': preflight['session'],
        'build': preflight['build'],
        'fingerprint': state,
      });
    },
    confirmSystem: confirmSystem,
    cancelled: cancelled,
    // Готовность проверяет сама служба по снимку показанной сессии.
    idle: () => !cancelled(),
    verify: () async {
      await verifyRelease(file.openRead(), asset.digest);
    },
  );
}

/// Для DEB все обращения к GitHub выполняются до предложения остановить TUN.
/// Если системному приложению пакет не передан, разрешаем прежнему сеансу
/// восстановиться. Получение файла через gio не доказывает его установку.
Future<InstallStatus> handoffLinuxRelease({
  required CheckRelease selected,
  required Future<bool> Function(InstallPrompt) confirm,
  required Future<void> Function() verify,
  required bool Function() cancelled,
  required bool Function() idle,
  required void Function() installing,
  required LinuxUpdateControl? control,
  required Future<bool> Function() launch,
}) async {
  if (!await selected(refresh: true)) return InstallStatus.changed;
  if (cancelled()) return InstallStatus.cancelled;
  final active = !idle();
  if (active && control?.canStop() != true) return InstallStatus.busy;
  final consent = await confirm((
    active: active,
    access: false,
    lockdown: false,
    proxy: false,
  ));
  if (!consent) return InstallStatus.later;
  if (cancelled()) return InstallStatus.cancelled;
  await verify();
  if (!await selected(refresh: false)) return InstallStatus.changed;
  if (cancelled()) return InstallStatus.cancelled;
  if (active ? control?.canStop() != true : !idle()) return InstallStatus.busy;
  installing();
  if (active && !await control!.stop()) return InstallStatus.busy;
  var resume = active;
  try {
    if (cancelled()) return InstallStatus.cancelled;
    if (!idle()) return InstallStatus.busy;
    if (!await launch()) return InstallStatus.failed;
    resume = false;
    return InstallStatus.started;
  } on TimeoutException {
    // Системный обработчик может уже читать файл. Пока неясно,
    // состоялась ли передача, не запускаем помощник повторно.
    resume = false;
    return InstallStatus.uncertain;
  } finally {
    if (resume && idle()) await control!.resume();
  }
}

const _gio = '/usr/bin/gio';

Future<bool> _openDeb(File file) async {
  // Только системная ассоциация DEB. Нет shell, sudo или запуска
  // команды, переданной в файле либо описании выпуска.
  final command = await Process.start(_gio, ['open', file.path]);
  command.stdin.close().ignore();
  command.stdout.drain<void>().ignore();
  command.stderr.drain<void>().ignore();
  try {
    final code = await command.exitCode.timeout(const Duration(seconds: 30));
    return code == 0;
  } on TimeoutException {
    command.kill(ProcessSignal.sigkill);
    await command.exitCode.timeout(const Duration(seconds: 3));
    rethrow;
  }
}

Future<InstallStatus> installRelease(
  ReleaseAsset asset,
  ReleaseDownload download, {
  required bool Function() cancelled,
  required bool Function() idle,
  required void Function() installing,
  required void Function() closeWindow,
  required Future<bool> Function() confirmSystem,
  required Future<bool> Function(InstallPrompt) confirm,
  required Future<String> Function() fingerprint,
  required CheckRelease selected,
  LinuxUpdateControl? linux,
}) async {
  final platform = platformAsset ?? '';
  if (!validPackage(asset, platform)) throw const FormatException();
  if (Platform.isWindows && !idle()) return InstallStatus.busy;
  if (!await selected(refresh: false)) return InstallStatus.changed;
  if (Platform.isAndroid && asset.size != null) {
    await _channel.invokeMethod<bool>('releaseSpace', {'size': asset.size});
  }
  final folder = await (await _cache()).createTemp('stage-');
  final file = File(p.join(folder.path, asset.file));
  return await withStagedInstaller(file, () async {
    if (cancelled()) return InstallStatus.cancelled;
    // Повтор всегда создаёт новый файл. Отложенная или прерванная
    // загрузка не смешивается со следующей версией пакета.
    final deadline = Timer(const Duration(minutes: 5), download.close);
    try {
      await download.fetch(asset, file);
    } finally {
      deadline.cancel();
      download.close();
    }
    if (cancelled()) return InstallStatus.cancelled;
    if (Platform.isAndroid) {
      return await handoffAndroidRelease(
        asset,
        file,
        platform: platform,
        selected: selected,
        cancelled: cancelled,
        confirmSystem: confirmSystem,
        confirm: confirm,
        fingerprint: fingerprint,
        installing: installing,
      );
    }
    if (Platform.isLinux) {
      if (!File(_gio).existsSync()) return InstallStatus.failed;
      return await handoffLinuxRelease(
        selected: selected,
        cancelled: cancelled,
        confirm: confirm,
        idle: idle,
        installing: installing,
        control: linux,
        verify: () async {
          await verifyRelease(file.openRead(), asset.digest);
        },
        launch: () => _openDeb(file),
      );
    }
    if (!Platform.isWindows) return InstallStatus.failed;
    if (!idle()) return InstallStatus.busy;
    if (!await selected(refresh: true)) return InstallStatus.changed;
    if (cancelled()) return InstallStatus.cancelled;
    final args = windowsUpdateArgs(
      _installedDirectory(),
      p.dirname(Platform.resolvedExecutable),
    );
    await verifyRelease(file.openRead(), asset.digest);
    if (cancelled()) return InstallStatus.cancelled;
    if (!idle()) return InstallStatus.busy;
    installing();
    await Process.start(
      file.path,
      args,
      workingDirectory: folder.path,
      mode: ProcessStartMode.detached,
    );
    closeWindow();
    return InstallStatus.started;
  }, keepOnStart: Platform.isWindows || Platform.isLinux);
}

/// Android читает файл асинхронно, в том числе после системного запроса.
/// Запущенному установщику Windows файл нужен и после закрытия приложения.
Future<InstallStatus> withStagedInstaller(
  File file,
  Future<InstallStatus> Function() install, {
  bool keepOnStart = false,
}) async {
  var keep = false;
  try {
    final status = await install();
    keep =
        keepOnStart &&
        (status == InstallStatus.started || status == InstallStatus.uncertain);
    return status;
  } on PlatformException catch (error) {
    // Уничтожение Activity или истечение ожидания не доказывают, что
    // установщик Android успел дочитать APK через FileProvider.
    keep = error.code == 'interrupted' || error.code == 'timeout';
    rethrow;
  } finally {
    if (!keep) {
      try {
        if (file.existsSync()) await file.delete();
        await file.parent.delete();
      } on FileSystemException {
        // Если файл всё ещё занят, вернёмся к нему при следующем запуске.
      }
    }
  }
}
