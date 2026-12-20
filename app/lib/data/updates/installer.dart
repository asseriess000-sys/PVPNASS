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
          const {'.exe', '.apk'}.contains(p.extension(file.path))) {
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

enum InstallStatus { started, busy, cancelled, failed }

/// На некоторых устройствах системный установщик требует явного подтверждения.
/// При отказе автоматической установки используем тот же проверенный файл.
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

Future<InstallStatus> installRelease(
  ReleaseAsset asset,
  ReleaseDownload download, {
  required bool Function() cancelled,
  required bool Function() idle,
  required void Function() installing,
  required void Function() closeWindow,
  required Future<bool> Function() confirmSystem,
}) async {
  if (!idle()) return InstallStatus.busy;
  if (!validPackage(asset, platformAsset ?? '')) throw const FormatException();
  final folder = await (await _cache()).createTemp('stage-');
  final file = File(p.join(folder.path, asset.file));
  return await withStagedInstaller(file, () async {
    if (cancelled()) return InstallStatus.cancelled;
    // Future.timeout сам по себе не останавливает запись в файл.
    // Дожидаемся закрытия потока перед удалением временного каталога.
    final deadline = Timer(const Duration(minutes: 5), download.close);
    try {
      await download.fetch(asset, file);
    } finally {
      deadline.cancel();
    }
    if (cancelled()) return InstallStatus.cancelled;
    if (!idle()) return InstallStatus.busy;
    installing();
    if (Platform.isAndroid) {
      return await installAndroidUpdate(
        launch: ({required system}) => const MethodChannel('pvpnass/vpn')
            .invokeMethod<bool>('installUpdate', {
              'path': file.path,
              'system': system,
            }),
        confirmSystem: confirmSystem,
        cancelled: cancelled,
        idle: idle,
        verify: () async {
          await verifyRelease(file.openRead(), asset.digest);
        },
      );
    }
    if (!Platform.isWindows) return InstallStatus.failed;
    final args = windowsUpdateArgs(
      _installedDirectory(),
      p.dirname(Platform.resolvedExecutable),
    );
    await Process.start(
      file.path,
      args,
      workingDirectory: folder.path,
      mode: ProcessStartMode.detached,
    );
    closeWindow();
    return InstallStatus.started;
  }, keepOnStart: Platform.isWindows);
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
    keep = keepOnStart && status == InstallStatus.started;
    return status;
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
