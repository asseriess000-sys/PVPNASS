import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/fake_vpn_engine.dart';
import 'package:pvpnass/data/vpn/windows/windows_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

// Декодируем предпочтения один раз для всех строк одной подписки.
// ignore: specify_nonobvious_property_types
final subscriptionChoicesProvider = Provider.autoDispose
    .family<Map<String, String>, int>((ref, id) {
      final raw = ref.watch(optionProvider(ProviderOptions.key(id))).value;
      return ProviderOptions.decode(raw);
    });

String? homeOption(WidgetRef ref, String key, int? id) {
  if (id != null) {
    final own = ref.watch(
      subscriptionChoicesProvider(id).select((map) => map[key]),
    );
    if (own != null) return own;
  }
  return ref.watch(optionProvider(key)).value;
}

final vpnEngineProvider = Provider<VpnEngine>((ref) {
  final engine = FakeVpnEngine();
  ref.onDispose(engine.dispose);
  return engine;
});

final pathChangesProvider = StreamProvider<int>((ref) {
  final engine = ref.watch(vpnEngineProvider);
  return switch (engine) {
    AndroidVpnEngine() => engine.pathChanges,
    WindowsVpnEngine() => engine.pathChanges,
    _ => const Stream.empty(),
  };
});

final sessionProvider = StreamProvider<VpnSession>((ref) {
  final engine = ref.watch(vpnEngineProvider);
  return engine.changes;
});

String sessionElapsed(int seconds) => [
  seconds ~/ 3600,
  seconds ~/ 60 % 60,
  seconds % 60,
].map((v) => v.toString().padLeft(2, '0')).join(':');

final subscriptionsProvider = StreamProvider<List<SubscriptionRow>>(
  (ref) => ref.watch(appDatabaseProvider).subscriptionsDao.watchAll(),
);

final serverListProvider = StreamProvider<List<ServerNodeRow>>(
  (ref) => ref.watch(appDatabaseProvider).serverNodesDao.watchAll(),
);

final selectedServerProvider = StreamProvider<int?>(
  (ref) => ref
      .watch(appDatabaseProvider)
      .settingsDao
      .watch(SubscriptionRepository.selectedNodeKey)
      .map((value) => int.tryParse(value ?? '')),
);
