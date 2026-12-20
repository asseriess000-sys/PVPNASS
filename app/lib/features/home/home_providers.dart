import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/fake_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

final vpnEngineProvider = Provider<VpnEngine>((ref) {
  final engine = FakeVpnEngine();
  ref.onDispose(engine.dispose);
  return engine;
});

final pathChangesProvider = StreamProvider<int>((ref) {
  final engine = ref.watch(vpnEngineProvider);
  return engine is AndroidVpnEngine ? engine.pathChanges : const Stream.empty();
});

final sessionProvider = StreamProvider<VpnSession>((ref) {
  final engine = ref.watch(vpnEngineProvider);
  return engine.changes;
});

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
