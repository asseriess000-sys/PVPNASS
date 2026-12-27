import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/filter_flags.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/network_type.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/glass_card.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

enum _Reason { wifi, cellular, quota }

/// Снимок для одного построения списка. Фильтр не меняет выбранный сервер,
/// порядок строк, доступ к профилям и состояние подключения.
final class NetworkFilter {
  NetworkFilter({
    this.network = NetworkType.unknown,
    this.byNetwork = false,
    this.byQuota = false,
    Iterable<SubscriptionRow> subscriptions = const [],
    Set<int> exempt = const {},
    DateTime? now,
  }) : _exempt = Set.unmodifiable(exempt) {
    if (byQuota) {
      final time = now ?? DateTime.now();
      for (final sub in subscriptions) {
        if (_spent(sub, time)) _exhausted.add(sub.id);
      }
    }
  }

  factory NetworkFilter.watch(
    WidgetRef ref,
    List<SubscriptionRow> subs, {
    required bool android,
  }) {
    final byNetwork =
        android && ref.watch(optionProvider(networkKey)).value == 'on';
    final byQuota = ref.watch(optionProvider(quotaKey)).value == 'on';
    final exempt = <int>{};
    if ((byNetwork || byQuota) && subs.isNotEmpty) {
      final flags = ref.watch(filterFlagsProvider);
      final disabled = flags.hasError ? null : flags.value;
      for (final sub in subs) {
        // Пока не получены настройки провайдера, оставляем его список целым.
        if (disabled == null ||
            disabled.contains(SubscriptionHeaders.filterKey(sub.id))) {
          exempt.add(sub.id);
        }
      }
    }
    return NetworkFilter(
      network: byNetwork
          ? ref.watch(networkTypeProvider).value ?? NetworkType.unknown
          : NetworkType.unknown,
      byNetwork: byNetwork,
      byQuota: byQuota,
      subscriptions: subs,
      exempt: exempt,
    );
  }

  static const networkKey = 'ui.filterNetwork';
  static const quotaKey = 'ui.filterQuota';
  final NetworkType network;
  final bool byNetwork;
  final bool byQuota;
  final Set<int> _exempt;
  final _exhausted = <int>{};
  bool get active => byNetwork || byQuota;

  static bool _spent(SubscriptionRow sub, DateTime now) {
    final total = sub.totalBytes;
    final up = sub.uploadBytes;
    final down = sub.downloadBytes;
    if (total == null ||
        total <= 0 ||
        up == null ||
        up < 0 ||
        down == null ||
        down < 0) {
      return false;
    }
    final refill = sub.refillAt;
    if (refill != null &&
        !refill.isAfter(now) &&
        (sub.lastUpdatedAt == null || sub.lastUpdatedAt!.isBefore(refill))) {
      return false;
    }
    // Сумма двух больших 64-битных счётчиков могла бы переполниться.
    return up >= total - down;
  }

  // Распознаём только явно заданные метки. Протокол транспорта Xray,
  // слово «mobile» в названии страны или IP сервера ничего не определяют.
  static final _wifi = RegExp(
    r'(?:^|[^\p{L}\p{N}])only[\s_‐‑–-]+wi[\s‐‑–-]?fi(?=$|[^\p{L}\p{N}])',
    caseSensitive: false,
    unicode: true,
  );
  static final _mobile = RegExp(
    r'(?:^|[^\p{L}\p{N}])only[\s_‐‑–-]+mobile(?=$|[^\p{L}\p{N}])',
    caseSensitive: false,
    unicode: true,
  );

  // Строки Drift неизменяемы. Expando не удерживает удалённые профили и
  // позволяет не разбирать теги заново на каждом шаге поиска или сортировки.
  static final _marks = Expando<NetworkKind>();

  static NetworkKind _classify(ServerNodeRow row) {
    var wifi = _wifi.hasMatch(row.name);
    var mobile = _mobile.hasMatch(row.name);
    if (row.tags != '[]' && row.tags.isNotEmpty && row.tags.length <= 8192) {
      try {
        final Object? tags = jsonDecode(row.tags);
        if (tags is List<Object?>) {
          for (final tag in tags.whereType<String>()) {
            wifi = wifi || _wifi.hasMatch(tag);
            mobile = mobile || _mobile.hasMatch(tag);
          }
        }
      } on FormatException {
        // Пропускаем повреждённые теги и не выводим данные подписки.
      }
    }
    if (wifi == mobile) return NetworkKind.unknown;
    return wifi ? NetworkKind.wifi : NetworkKind.cellular;
  }

  _Reason? _reason(ServerNodeRow? row) {
    if (!active ||
        row == null ||
        row.kind != NodeRows.kindServer ||
        _exempt.contains(row.subscriptionId)) {
      return null;
    }
    if (byQuota && _exhausted.contains(row.subscriptionId)) {
      return _Reason.quota;
    }
    if (!byNetwork || network.kind == NetworkKind.unknown) return null;
    final mark = _marks[row] ??= _classify(row);
    // Метка only Wi-Fi объединяет беспроводной и проводной доступ.
    // При этом в информации о сети сохраняется фактический тип Ethernet.
    if (network.kind == mark ||
        network.kind == NetworkKind.ethernet && mark == NetworkKind.wifi) {
      return null;
    }
    return switch (mark) {
      NetworkKind.wifi => _Reason.wifi,
      NetworkKind.cellular => _Reason.cellular,
      _ => null,
    };
  }

  bool hides(ServerNodeRow row) => _reason(row) != null;

  String? warning(AppLocalizations l, ServerNodeRow? current) =>
      switch (_reason(current)) {
        _Reason.wifi => l.networkFilterWifiWarning,
        _Reason.cellular => l.networkFilterMobileWarning,
        _Reason.quota => l.networkFilterQuotaWarning,
        null => null,
      };

  String hint(AppLocalizations l) => !active
      ? l.networkFilterOff
      : [
          if (byNetwork) _description(l, network),
          if (byQuota) l.networkFilterQuotaShort,
        ].join(' · ');
}

String _description(AppLocalizations l, NetworkType type) => [
  switch (type.kind) {
    NetworkKind.unknown => l.networkFilterUnknown,
    NetworkKind.wifi => l.networkFilterWifi,
    NetworkKind.cellular => l.networkFilterMobile,
    NetworkKind.ethernet => l.networkFilterEthernet,
  },
  if (type.kind != NetworkKind.unknown && type.metered != null)
    if (type.metered!) l.networkFilterMetered else l.networkFilterUnmetered,
].join(' · ');

Future<void> showNetworkFilter(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const _FilterEditor());

class _FilterEditor extends ConsumerStatefulWidget {
  const _FilterEditor();
  @override
  ConsumerState<_FilterEditor> createState() => _FilterEditorState();
}

class _FilterEditorState extends ConsumerState<_FilterEditor> {
  bool? network;
  bool? quota;
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final android = ref.watch(vpnEngineProvider) is AndroidVpnEngine;
    final currentNetwork = ref.watch(optionProvider(NetworkFilter.networkKey));
    final currentQuota = ref.watch(optionProvider(NetworkFilter.quotaKey));
    final useNetwork = network ?? (currentNetwork.value == 'on');
    final useQuota = quota ?? (currentQuota.value == 'on');
    final ready =
        !busy && currentQuota.hasValue && (!android || currentNetwork.hasValue);
    final type = android
        ? ref.watch(networkTypeProvider).value ?? NetworkType.unknown
        : NetworkType.unknown;
    final style = Theme.of(context).textTheme.bodySmall;
    return SurfaceAlert(
      title: Text(l.networkFilterLabel),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (android) ...[
            Row(
              children: [
                Icon(switch (type.kind) {
                  NetworkKind.wifi => Icons.wifi_rounded,
                  NetworkKind.cellular => Icons.signal_cellular_alt_rounded,
                  NetworkKind.ethernet => Icons.settings_ethernet_rounded,
                  NetworkKind.unknown => Icons.signal_wifi_off_rounded,
                }, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(_description(l, type))),
              ],
            ),
            const SizedBox(height: 8),
            OptionHelp(
              title: l.networkFilterNetwork,
              message: l.networkFilterNetworkHint,
              child: GlassSwitch(
                key: const Key(NetworkFilter.networkKey),
                title: Text(l.networkFilterNetwork),
                value: useNetwork,
                onChanged: ready ? (v) => setState(() => network = v) : null,
              ),
            ),
            Text(l.networkFilterNetworkHint, style: style),
            const Divider(height: 24),
          ],
          OptionHelp(
            title: l.networkFilterQuota,
            message: l.networkFilterQuotaHint,
            child: GlassSwitch(
              key: const Key(NetworkFilter.quotaKey),
              title: Text(l.networkFilterQuota),
              value: useQuota,
              onChanged: ready ? (v) => setState(() => quota = v) : null,
            ),
          ),
          Text(l.networkFilterQuotaHint, style: style),
          const SizedBox(height: 12),
          Text(l.networkFilterSelection, style: style),
          if (currentQuota.hasError || android && currentNetwork.hasError)
            Text(l.storageFailed),
        ],
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          key: const Key('network-filter-save'),
          onPressed: !ready
              ? null
              : () async {
                  setState(() => busy = true);
                  try {
                    final db = ref.read(appDatabaseProvider);
                    await db.transaction(() async {
                      if (android && network != null) {
                        await db.settingsDao.put(
                          NetworkFilter.networkKey,
                          useNetwork ? 'on' : 'off',
                        );
                      }
                      if (quota != null) {
                        await db.settingsDao.put(
                          NetworkFilter.quotaKey,
                          useQuota ? 'on' : 'off',
                        );
                      }
                    });
                    if (context.mounted) Navigator.pop(context);
                  } on Object {
                    if (context.mounted) {
                      setState(() => busy = false);
                      notice(context, l.storageFailed, kind: NoticeKind.error);
                    }
                  }
                },
          child: Text(l.saveAction),
        ),
      ],
    );
  }
}

class NetworkFilterNotice extends StatelessWidget {
  const NetworkFilterNotice({
    required this.filter,
    required this.current,
    required this.hiddenCount,
    required this.showingAll,
    required this.onToggle,
    super.key,
  });
  final NetworkFilter filter;
  final ServerNodeRow? current;
  final int hiddenCount;
  final bool showingAll;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final warning = filter.warning(l, current);
    if (!filter.active || !showingAll && hiddenCount <= 0 && warning == null) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  warning == null
                      ? Icons.filter_alt_outlined
                      : Icons.info_outline_rounded,
                  size: 20,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    showingAll
                        ? l.networkFilterPaused
                        : hiddenCount <= 0
                        ? l.networkFilterSelected
                        : l.networkFilterHidden(hiddenCount),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            if (warning != null) ...[
              const SizedBox(height: 5),
              Text(warning, style: theme.textTheme.bodySmall),
            ],
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: const Key('network-filter-toggle'),
                onPressed: onToggle,
                child: Text(
                  showingAll ? l.networkFilterResume : l.networkFilterShowAll,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
