import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

typedef SpawnProcess = Future<Process> Function(
  String executable,
  List<String> arguments, {
  String? workingDirectory,
  Map<String, String>? environment,
});

/// Запускает ядро текущего пользователя. TUN принадлежит отдельной службе.
class XrayProcess {
  XrayProcess()
    : this.forTesting(
        core: Directory(p.join(p.dirname(Platform.resolvedExecutable), 'core')),
        exeHash: const String.fromEnvironment('PVPNASS_XRAY_SHA256'),
        dllHash: const String.fromEnvironment('PVPNASS_WINTUN_SHA256'),
      );

  @visibleForTesting
  XrayProcess.forTesting({
    required Directory core,
    required this._exeHash,
    required this._dllHash,
    this._spawn = Process.start,
  }) : _core = core.absolute;

  final Directory _core;
  final String _exeHash;
  final String _dllHash;
  final SpawnProcess _spawn;

  Future<void> _verify(File file, String expected) async {
    if (expected.length != 64 ||
        (await sha256.bind(file.openRead()).first).toString() != expected) {
      throw StateError('Core integrity check failed: ${p.basename(file.path)}');
    }
  }

  Future<Process> launch(String config) async {
    final exe = File(p.join(_core.path, 'xray.exe'));
    await _verify(exe, _exeHash);
    await _verify(File(p.join(_core.path, 'wintun.dll')), _dllHash);
    final child = await _spawn(
      exe.path,
      ['run', '-format', 'json', '-config', 'stdin:'],
      workingDirectory: _core.path,
      environment: {'XRAY_LOCATION_ASSET': _core.path},
    );
    // Диагностика чужого профиля может содержать произвольные секреты.
    // Читаем обе трубы, чтобы ядро не зависло на заполненном буфере. В журнал
    // передаются только собственные события жизненного цикла и код выхода.
    child.stdout.listen((_) {}, onError: (Object _) {});
    child.stderr.listen((_) {}, onError: (Object _) {});
    try {
      // Конфиг с паролями существует только в памяти, включая случай падения UI.
      child.stdin.add(utf8.encode(config));
      await child.stdin.close().timeout(const Duration(seconds: 10));
      return child;
    } on Object {
      child.kill();
      await child.exitCode;
      rethrow;
    }
  }
}
