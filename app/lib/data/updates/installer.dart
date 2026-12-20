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

Future<InstallStatus> installRelease(
  ReleaseAsset asset,
  ReleaseDownload download, {
  required bool Function() cancelled,
  required bool Function() idle,
  required void Function() installing,
  required void Function() closeWindow,
}) async {
  if (!idle()) return InstallStatus.busy;
  if (!validPackage(asset, platformAsset ?? '')) throw const FormatException();
  final folder = await (await _cache()).createTemp('stage-');
  final file = File(p.join(folder.path, asset.file));
  var keep = false;
  try {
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
      final ok = await const MethodChannel('pvpnass/vpn')
          .invokeMethod<bool>('installUpdate', {'path': file.path});
      return ok == true ? InstallStatus.started : InstallStatus.failed;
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
    keep = true;
    closeWindow();
    return InstallStatus.started;
  } finally {
    if (!keep) {
      try {
        if (file.existsSync()) await file.delete();
        await folder.delete();
      } on FileSystemException {
        // Если файл всё ещё занят, вернёмся к нему при следующем запуске.
      }
    }
  }
}
