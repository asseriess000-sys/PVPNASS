import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/node_details.dart';
import 'package:pvpnass/features/home/server_groups.dart';
import 'package:pvpnass/features/home/server_name.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

/// Синхронизация сохраняет id знакомого узла. Две одноимённые строки
/// разных подписок и варианты «ссылка / балансировка» остаются независимыми.
typedef ServerFolders = Map<String, Set<int>>;

const folderKey = 'ui.serverFolders';
const customTabStart = 9;

ServerFolders decodeFolders(String? source) {
  if (source == null) return {};
  try {
    final data = jsonDecode(source);
    if (data is Map<String, dynamic>) {
      return {
        for (final item in data.entries)
          if (item.value case final List<dynamic> values)
            item.key: values.whereType<int>().toSet(),
      };
    }
  } on FormatException {
    return {};
  }
  return {};
}

final _lte = RegExp(
  r'(^|[^a-z0-9])(lte|4g|5g|лте)([^a-z0-9]|$)', // i18n-ignore: метки панели
  caseSensitive: false,
);
final _torrent = RegExp(
  'торрент|torrent|p2p', // i18n-ignore: метки панели
  caseSensitive: false,
);
final _game = RegExp(
  '🎮|игр(а|ы|ов)|gaming|game', // i18n-ignore: метки панели
  caseSensitive: false,
);

final _auto = RegExp(
  r'(^|[^a-zа-я0-9])(auto|авто)([^a-zа-я0-9]|$)', // i18n-ignore: метки панели
  caseSensitive: false,
);

/// Не создаём категории поставщика без подтверждения в списке.
Set<int> availableTabs(Iterable<ServerNodeRow> rows) {
  final ids = <int>{0, 1, 2};
  for (final row in rows) {
    if (row.kind != NodeRows.kindServer) continue;
    for (final i in const [3, 4, 5, 6, 7, 8]) {
      if (inFolder(row, i, null)) ids.add(i);
    }
    if (ids.length == customTabStart) break;
  }
  if (ids.length == 4 && ids.contains(6)) ids.remove(6);
  return ids;
}

bool inFolder(ServerNodeRow row, int tab, Set<int>? ids) => switch (tab) {
  1 => row.isFavorite,
  3 => _lte.hasMatch(row.name),
  4 => _torrent.hasMatch(row.name),
  5 => _game.hasMatch(row.name),
  6 =>
    !_lte.hasMatch(row.name) &&
        !_torrent.hasMatch(row.name) &&
        !_game.hasMatch(row.name) &&
        !_auto.hasMatch(row.name) &&
        !row.name.contains('📶'),
  7 => _auto.hasMatch(row.name),
  8 => row.name.contains('📶'),
  _ => ids == null || ids.contains(row.id),
};

/// Порядок стандартных папок не зависит от языка интерфейса.
/// «Все» остаётся доступной даже после сброса подписок.
List<int> orderedTabs(String? order, int count) {
  final standard = (order ?? '0,1,2,7,8,3,4,5,6')
      .split(',')
      .map(int.tryParse)
      .nonNulls
      .where((i) => i >= 0 && i < customTabStart);
  return {...standard, ...Iterable<int>.generate(count, (i) => i)}.toList();
}

Future<ServerFolders?> editServerFolder(
  BuildContext context,
  ServerFolders folders,
  List<ServerNodeRow> rows,
  Map<int, String> sources, {
  String? name,
}) {
  final l = AppLocalizations.of(context);
  final selection = {...?folders[name]};
  final nodes = rows.where((r) => r.kind == NodeRows.kindServer).toList();
  final balanced = ServerGroup.collect(nodes)
      .map((group) => group.balancer?.id)
      .nonNulls
      .toSet();
  final field = GlobalKey<FormFieldState<String>>();
  var query = '';
  return showDialog<ServerFolders>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) {
        final shown = nodes
            .where((r) => r.name.toLowerCase().contains(query))
            .toList();
        return SurfaceAlert(
          scrollable: false,
          title: Text(name == null ? l.newFolder : l.editFolder),
          content: SizedBox(
            width: 440,
            height: 460,
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      TextFormField(
                        key: field,
                        initialValue: name,
                        maxLength: 40,
                        decoration: InputDecoration(labelText: l.folderName),
                        validator: (v) {
                          final value = v?.trim() ?? '';
                          if (value.isEmpty ||
                              folders.keys.any(
                                (key) =>
                                    key != name &&
                                    key.toLowerCase() == value.toLowerCase(),
                              )) {
                            return l.invalidSetting;
                          }
                          return null;
                        },
                      ),
                      TextField(
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          hintText: l.searchServers,
                        ),
                        onChanged: (v) =>
                            update(() => query = v.trim().toLowerCase()),
                      ),
                      if (name != null)
                        TextButton.icon(
                          onPressed: () async {
                            if (await confirmRemoval(ctx, name) &&
                                ctx.mounted) {
                              Navigator.pop(ctx, {...folders}..remove(name));
                            }
                          },
                          icon: const Icon(Icons.folder_delete_outlined),
                          label: Text(l.removeFolder),
                        ),
                    ],
                  ),
                ),
                SliverList.builder(
                  itemCount: shown.length,
                  itemBuilder: (_, i) {
                    final row = shown[i];
                    return CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: ServerName(row.name),
                      subtitle: Text(
                        [
                          ?sources[row.subscriptionId ?? 0],
                          profileCaption(
                            row,
                            l,
                            balanced: balanced.contains(row.id),
                          ),
                        ].join(' · '),
                      ),
                      value: selection.contains(row.id),
                      onChanged: (v) => update(() {
                        if (v ?? false) {
                          selection.add(row.id);
                        } else {
                          selection.remove(row.id);
                        }
                      }),
                    );
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () {
                final input = field.currentState;
                if (input == null || !input.validate()) return;
                final title = input.value!.trim();
                Navigator.pop(ctx, <String, Set<int>>{
                  for (final entry in folders.entries)
                    if (entry.key == name)
                      title: selection
                    else
                      entry.key: entry.value,
                  if (name == null) title: selection,
                });
              },
              child: Text(l.saveAction),
            ),
          ],
        );
      },
    ),
  );
}

typedef ListOptions = ({
  ServerSort? sort,
  String size,
  List<int> order,
  Set<int> hidden,
});

typedef ServerChoiceAction = ({String title, String hint, VoidCallback run});

List<String> folderLabels(AppLocalizations l, bool aura) => [
  l.allGroups,
  l.favoritesTab,
  if (aura) l.fastTab else l.recommendedTab,
  l.folderLte,
  l.torrentNodes,
  l.gameNodes,
  l.moreNodes,
  l.autoFolder,
  l.mobileFolder,
];

Set<int> hiddenTabs(String? raw) => (raw ?? '')
    .split(',')
    .map(int.tryParse)
    .nonNulls
    .where((i) => i > 0 && i < customTabStart)
    .toSet();

Future<void> configureServerList(
  BuildContext context,
  WidgetRef ref, {
  required Set<int> available,
  required bool aura,
  SubscriptionRow? subscription,
  ServerChoiceAction? automatic,
  ServerChoiceAction? filter,
  bool fast = false,
}) async {
  final l = AppLocalizations.of(context);
  final db = ref.read(appDatabaseProvider);
  final Map<String, String> prefs;
  try {
    prefs = await db.settingsDao.all();
  } on Object {
    if (context.mounted) {
      notice(context, l.storageFailed, kind: NoticeKind.error);
    }
    return;
  }
  if (!context.mounted) return;
  String? option(String key) => prefs[key];
  final global = ServerSort.parse(option(ServerSort.key));
  final recommended = subscription == null || global != null
      ? null
      : ServerSort.parse(option(ServerSort.recommendation(subscription.id)));
  final general = ServerSort.resolve(global: global, recommended: recommended);
  final sortKey = subscription == null
      ? ServerSort.key
      : ServerSort.forSubscription(subscription.id);
  final original = subscription == null
      ? general
      : ServerSort.parse(option(sortKey));
  final result = await listOptions(
    context,
    original,
    option('ui.listDensity') ?? 'regular',
    general: general,
    providerDefault: recommended != null,
    subscriptionName: subscription?.name,
    automatic: automatic,
    filter: filter,
    fast: fast,
    available: available,
    aura: aura,
    orderValue: option('ui.tabOrder'),
    hiddenValue: option('ui.hiddenTabs'),
  );
  if (result == null || !context.mounted) return;
  try {
    await db.transaction(() async {
      if (result.sort != original) {
        if (result.sort case final sort?) {
          // Подписку могли удалить, пока было открыто окно настройки.
          if (subscription == null ||
              await db.subscriptionsDao.byId(subscription.id) != null) {
            await db.settingsDao.put(sortKey, sort.value);
          }
        } else {
          await db.settingsDao.remove(sortKey);
        }
      }
      await db.settingsDao.put('ui.listDensity', result.size);
      await db.settingsDao.put('ui.tabOrder', result.order.join(','));
      await db.settingsDao.put('ui.hiddenTabs', result.hidden.join(','));
    });
  } on Object {
    if (context.mounted) {
      notice(context, l.storageFailed, kind: NoticeKind.error);
    }
  }
}

Future<ListOptions?> listOptions(
  BuildContext context,
  ServerSort? currentSort,
  String currentSize, {
  required ServerSort general,
  required String? subscriptionName,
  required ServerChoiceAction? automatic,
  required bool fast,
  required bool aura,
  required Set<int> available,
  required String? orderValue,
  required String? hiddenValue,
  bool providerDefault = false,
  ServerChoiceAction? filter,
}) {
  final l = AppLocalizations.of(context);
  final labels = folderLabels(l, aura);
  final sorts = {
    ServerSort.latency: l.sortPing,
    ServerSort.alphabet: l.sortName,
    ServerSort.provider: l.sortOrder,
  };
  final choices = <ServerSort?>[
    if (subscriptionName != null && !fast) null,
    ...sorts.keys,
  ];
  // Сохраняем позиции и скрытые флаги остальных источников при фильтре.
  final order = orderedTabs(orderValue, labels.length);
  final hidden = hiddenTabs(hiddenValue);
  var size = currentSize;
  var sort = currentSort;
  var arranging = false;
  final wide = MediaQuery.sizeOf(context).width >= 680;
  Widget panel(BuildContext ctx) => StatefulBuilder(
    builder: (ctx, update) {
      final theme = Theme.of(ctx);
      final colors = theme.colorScheme;
      final rows = order.where(available.contains).toList();
      final selectedSort = fast ? ServerSort.latency : sort;
      final sizes = {
        'compact': l.listCompact,
        'medium': l.listMedium,
        'regular': l.listRegular,
        'large': l.listLarge,
      };
      void move(int i, int by) => update(() {
        final a = order.indexOf(rows[i]);
        final b = order.indexOf(rows[i + by]);
        final old = order[a];
        order[a] = order[b];
        order[b] = old;
      });
      Widget caption(String text, String help) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: OptionHelpLabel(
          title: text,
          message: help,
          style: theme.textTheme.labelMedium?.copyWith(
            letterSpacing: .6,
            color: colors.onSurfaceVariant,
          ),
        ),
      );
      return Frost(
        menu: true,
        radius: 30,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(21, 14, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l.sortLayout,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton.outlined(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    tooltip: MaterialLocalizations.of(ctx).closeButtonLabel,
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (filter != null)
                      OptionHelp(
                        title: filter.title,
                        message: l.tipFilter,
                        child: ListTile(
                          key: const Key('servers-network-filter'),
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.filter_alt_outlined,
                            color: colors.secondary,
                          ),
                          title: Text(filter.title),
                          subtitle: Text(filter.hint),
                          onTap: () {
                            Navigator.pop(ctx);
                            filter.run();
                          },
                        ),
                      ),
                    if (automatic != null)
                      ListTile(
                        key: const Key('auto-pick-server'),
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.speed_rounded,
                          color: colors.secondary,
                        ),
                        title: Text(automatic.title),
                        subtitle: Text(automatic.hint),
                        onTap: () {
                          Navigator.pop(ctx);
                          automatic.run();
                        },
                      ),
                    caption(l.listDensity, l.tipDensity),
                    LayoutBuilder(
                      builder: (ctx, box) {
                        final columns =
                            box.maxWidth >=
                                MediaQuery.textScalerOf(ctx).scale(302)
                            ? 4
                            : 2;
                        return Container(
                          decoration: BoxDecoration(
                            color: colors.scrim.withValues(alpha: .17),
                            borderRadius: BorderRadius.circular(17),
                          ),
                          padding: const EdgeInsets.all(3),
                          child: LayoutBuilder(
                            builder: (ctx, inner) => Wrap(
                              children: [
                                for (final entry in sizes.entries)
                                  SizedBox(
                                    width: inner.maxWidth / columns,
                                    child: Semantics(
                                      selected: size == entry.key,
                                      button: true,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: () =>
                                            update(() => size = entry.key),
                                        child: AnimatedContainer(
                                          duration:
                                              MediaQuery.disableAnimationsOf(
                                                ctx,
                                              )
                                              ? Duration.zero
                                              : const Duration(
                                                  milliseconds: 180,
                                                ),
                                          constraints: const BoxConstraints(
                                            minHeight: 44,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 3,
                                            vertical: 6,
                                          ),
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                            border: Border.all(
                                              color: size == entry.key
                                                  ? colors.secondary
                                                  : Colors.transparent,
                                            ),
                                            color: size == entry.key
                                                ? colors.secondary.withValues(
                                                    alpha: .16,
                                                  )
                                                : Colors.transparent,
                                          ),
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              entry.value,
                                              maxLines: 1,
                                              textAlign: TextAlign.center,
                                              style: theme.textTheme.labelMedium
                                                  ?.copyWith(
                                                    fontSize: columns == 4
                                                        ? 10.7
                                                        : 12,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    caption(l.folderVisibility, l.tipFolders),
                    Wrap(
                      spacing: 7,
                      runSpacing: 4,
                      children: [
                        for (final id in rows)
                          FilterChip(
                            selected: !hidden.contains(id),
                            showCheckmark: false,
                            avatar: Icon(
                              hidden.contains(id)
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            labelStyle: theme.textTheme.labelMedium,
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            side: BorderSide(
                              color: hidden.contains(id)
                                  ? colors.onSurface.withValues(alpha: .12)
                                  : colors.secondary.withValues(alpha: .55),
                            ),
                            selectedColor: colors.secondary.withValues(
                              alpha: .13,
                            ),
                            disabledColor: colors.secondary.withValues(
                              alpha: .10,
                            ),
                            backgroundColor: colors.onSurface.withValues(
                              alpha: .04,
                            ),
                            label: Text(labels[id]),
                            onSelected: id == 0
                                ? null
                                : (show) => update(() {
                                    if (show) {
                                      hidden.remove(id);
                                    } else {
                                      hidden.add(id);
                                    }
                                  }),
                          ),
                        ActionChip(
                          key: const Key('order-folders'),
                          backgroundColor: colors.onSurface.withValues(
                            alpha: .07,
                          ),
                          labelStyle: theme.textTheme.labelMedium,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          avatar: Icon(
                            arranging
                                ? Icons.check_rounded
                                : Icons.swap_vert_rounded,
                            size: 17,
                          ),
                          label: Text(
                            arranging
                                ? MaterialLocalizations.of(ctx).okButtonLabel
                                : l.orderTabsAction,
                          ),
                          onPressed: () => update(() => arranging = !arranging),
                        ),
                      ],
                    ),
                    if (arranging)
                      for (final (i, id) in rows.indexed)
                        Row(
                          children: [
                            Expanded(child: Text(labels[id])),
                            IconButton(
                              onPressed: i == 0 ? null : () => move(i, -1),
                              tooltip: l.moveTabUp,
                              icon: const Icon(Icons.arrow_upward_rounded),
                            ),
                            IconButton(
                              onPressed: i == rows.length - 1
                                  ? null
                                  : () => move(i, 1),
                              tooltip: l.moveTabDown,
                              icon: const Icon(Icons.arrow_downward_rounded),
                            ),
                          ],
                        ),
                    caption(
                      subscriptionName == null
                          ? l.sortTooltip
                          : l.sortForSubscription(subscriptionName),
                      l.tipSort,
                    ),
                    for (final (index, choice) in choices.indexed) ...[
                      if (index > 0) const Divider(height: 1),
                      ListTile(
                        key: ValueKey(
                          'server-sort-${choice?.value ?? 'inherit'}',
                        ),
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          choice != null
                              ? sorts[choice]!
                              : providerDefault
                              ? l.sortRecommended
                              : l.sortInherit,
                        ),
                        subtitle: choice == null ? Text(sorts[general]!) : null,
                        enabled: !fast,
                        selected: selectedSort == choice,
                        selectedColor: colors.secondary,
                        trailing: selectedSort == choice
                            ? Icon(Icons.check_rounded, color: colors.secondary)
                            : null,
                        onTap: fast ? null : () => update(() => sort = choice),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(l.gestureLegend, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('apply-server-view'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: () => Navigator.pop(ctx, (
                    sort: sort,
                    size: size,
                    order: order,
                    hidden: hidden,
                  )),
                  child: Text(l.saveAction),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
  if (wide) {
    return showDialog<ListOptions>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 482),
          child: panel(ctx),
        ),
      ),
    );
  }
  return showModalBottomSheet<ListOptions>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: Colors.black.withValues(alpha: .47),
    builder: (ctx) => SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 22, 20, 32),
      child: panel(ctx),
    ),
  );
}
