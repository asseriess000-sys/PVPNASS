import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';

/// Живёт вместе с приложением, включая время, когда окно скрыто в трее.
final Provider<void> subscriptionRefreshProvider = Provider.autoDispose<void>((
  ref,
) {
  final repo = ref.watch(subscriptionRepositoryProvider);
  final settings = ref.watch(appDatabaseProvider).settingsDao;
  final engine = ref.watch(vpnEngineProvider);
  final logger = ref.watch(appLoggerProvider);
  var busy = false;
  // При удалении активного узла из списка интерфейс завершает сеанс.
  // Фоновую синхронизацию откладываем, пока сеанс не завершит пользователь.
  bool idle() =>
      ref.mounted &&
      (engine.current.phase == VpnPhase.disconnected ||
          engine.current.phase == VpnPhase.error);
  Future<void> check() async {
    if (busy || !idle()) return;
    busy = true;
    try {
      final value = await settings.get('subs.interval');
      if (value == 'off' || !idle()) return;
      final hours = int.tryParse(value ?? '');
      await repo.refreshDue(
        userInterval: hours == null ? null : Duration(hours: hours),
        canRefresh: idle,
        recoverProfiles: true,
      );
    } on Object {
      logger.warning('Не удалось обновить подписки', tag: 'subscriptions');
    } finally {
      busy = false;
    }
  }

  unawaited(check());
  final timer = Timer.periodic(
    const Duration(minutes: 5),
    (_) => unawaited(check()),
  );
  ref.onDispose(timer.cancel);
});
