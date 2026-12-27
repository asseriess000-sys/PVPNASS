import 'dart:io';
import 'dart:math';

import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/features/home/automatic_choice.dart';
import 'package:pvpnass/features/home/server_groups.dart';

/// Выбор при старте ограничен текущей подпиской и тем же видом маршрутов.
/// Используем только уже готовые замеры. Даже при медленном обновлении
/// подписки не оставляем пользователя ждать автоматического подключения.
Future<int?> startSelection(
  AppDatabase db, {
  DateTime? now,
  Random? random,
  bool? android,
}) => db.transaction(() async {
  final settings = await db.settingsDao.all();
  const key = SubscriptionRepository.selectedNodeKey;
  final id = int.tryParse(settings[key] ?? '');
  if (id == null) return null;
  final row = await db.serverNodesDao.byId(id);
  if (row == null ||
      row.kind != NodeRows.kindServer ||
      row.address == 'demo.invalid') {
    return null;
  }
  final options = ProviderOptions.effective(settings, row.subscriptionId);
  if (options['vpn.autoConnect'] != 'on' ||
      NodeRows.toNode(row)?.isSupported != true) {
    return null;
  }
  final mode = options['vpn.startChoice'];
  if (mode != 'fastest' && mode != 'random') return id;
  final onAndroid = android ?? Platform.isAndroid;
  final selector = AutomaticChoice(
    current: row,
    preferJson: options['vpn.useProfileRules'] != 'off',
    protectPairs: onAndroid,
  );
  final rows = await db.serverNodesDao.bySubscription(row.subscriptionId);
  final candidates = [
    for (final group in ServerGroup.collect(rows))
      if (group.first.kind == NodeRows.kindServer)
        ?selector.candidate(group, group.variants.toList()),
  ];
  final stamp = now ?? DateTime.now();
  ServerNodeRow? next;
  if (mode == 'fastest') {
    next = selector.best(
      candidates,
      (r) =>
          AutomaticChoice.recent(r.lastDelayAt, stamp) ? r.lastDelayMs : null,
    );
  } else {
    final choices = [
      for (final item in candidates)
        if ((!onAndroid ||
                ((item.lastDelayMs ?? 0) > 0 &&
                    AutomaticChoice.recent(item.lastDelayAt, stamp))) &&
            selector.supported(item))
          item,
    ];
    if (choices.isNotEmpty) {
      next = choices[(random ?? Random()).nextInt(choices.length)];
    }
  }
  if (next == null || next.id == id) return id;
  await db.settingsDao.put(key, next.id.toString());
  return next.id;
});
