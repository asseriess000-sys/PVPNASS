import 'package:pvpnass/app/bootstrap.dart';
import 'package:pvpnass/app/subscription_refresh.dart';

// Точка входа. Вся подготовка (журнал, ошибки, окно, база) — в bootstrap().
Future<void> main(List<String> arguments) => bootstrap(
  manualStart: arguments.contains('--no-autoconnect'),
  fromTile: fromExternalAction(arguments),
);

/// При запуске через ссылку Windows передаёт её в командной строке.
/// Даже неизвестная команда не должна сама включать сохранённое подключение.
bool fromExternalAction(List<String> arguments) => arguments.any(
  (s) =>
      s == '--from-tile' || s.trimLeft().toLowerCase().startsWith('pvpnass:'),
);

/// Android запускает обновление подписок без окна и подключения к VPN.
@pragma('vm:entry-point')
Future<void> runSubscriptionWorker() => subscriptionWorker();
