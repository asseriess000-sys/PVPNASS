import 'package:pvpnass/app/bootstrap.dart';

// Точка входа. Вся подготовка (журнал, ошибки, окно, база) — в bootstrap().
Future<void> main(List<String> arguments) => bootstrap(
  manualStart: arguments.contains('--no-autoconnect'),
  fromTile: arguments.contains('--from-tile'),
);
