import 'dart:io';

import 'package:pvpnass/data/vpn/windows/windows_broker.dart';

/// Проверяем реальный обмен Dart ↔ Go в собранном комплекте. Здесь нет команд
/// управления сеансом, восстановления прокси или обращения к службе TUN.
Future<void> main(List<String> args) async {
  if (!Platform.isWindows || args.length != 2) {
    throw ArgumentError('Expected Windows helper path and pinned Xray hash');
  }
  final helper = File(args.first).absolute;
  final process = await Process.start(helper.path, ['user']);
  final broker = WindowsBroker.attach(process);
  try {
    final version = await broker.call('version');
    if (!WindowsBroker.compatible(version, args.last)) {
      throw StateError('Incompatible Windows helper or Xray pin');
    }
    if (await broker.call('status') != 'stopped') {
      throw StateError('Unexpected helper state');
    }
  } finally {
    await broker.close();
  }
  if (await process.exitCode != 0) throw StateError('Helper shutdown failed');
  stdout.writeln(
    'Windows helper OK (protocol ${WindowsBroker.protocol}, pinned core, stopped)',
  );
}
