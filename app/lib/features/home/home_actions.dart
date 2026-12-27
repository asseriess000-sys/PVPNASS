import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/domain/settings/home_actions.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/frost.dart';

extension _Labels on HomeAction {
  IconData get icon => switch (this) {
    HomeAction.search => Icons.search_rounded,
    HomeAction.ping => Icons.bolt_rounded,
    HomeAction.refresh => Icons.sync_rounded,
    HomeAction.routes => Icons.alt_route_rounded,
    HomeAction.filter => Icons.filter_alt_outlined,
    HomeAction.themes => Icons.palette_outlined,
  };
  String title(AppLocalizations l) => switch (this) {
    HomeAction.search => l.searchServers,
    HomeAction.ping => l.pingButton,
    HomeAction.refresh => l.refreshSubscription,
    HomeAction.routes => l.studioQuickRoutes,
    HomeAction.filter => l.networkFilterLabel,
    HomeAction.themes => l.themeStudio,
  };
}

class ActionShelf extends StatelessWidget {
  const ActionShelf({
    required this.style,
    required this.commands,
    this.preview = false,
    this.fullSize = false,
    super.key,
  });
  final Map<String, String> style;
  final Map<HomeAction, VoidCallback?> commands;
  final bool preview;
  final bool fullSize;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final items = HomeAction.read(style['quickItems']);
    final theme = Theme.of(context);
    final buttons = [
      for (final action in items)
        if (preview || commands.containsKey(action)) action,
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: Frost(
          previewStyle: preview ? style : null,
          radius: studioRadius(style, 28),
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: preview && !fullSize ? 1 : 4,
              horizontal: 6,
            ),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: preview ? 3 : 6,
              children: [
                for (final action in buttons)
                  if (preview)
                    Padding(
                      padding: EdgeInsets.all(fullSize ? 11 : 4),
                      child: Icon(
                        action.icon,
                        size: fullSize ? 21 : 12,
                        color: theme.colorScheme.secondary,
                      ),
                    )
                  else
                    IconButton(
                      key: ValueKey('home-action-${action.name}'),
                      tooltip: action.title(l),
                      onPressed: commands[action],
                      icon: Icon(action.icon, size: 21),
                      style: IconButton.styleFrom(
                        foregroundColor: theme.colorScheme.secondary,
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ShortcutEditor extends StatelessWidget {
  const ShortcutEditor({required this.style, required this.change, super.key});
  final Map<String, String> style;
  final void Function(String key, String value) change;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final shown = style['shortcuts'] == 'on';
    final items = HomeAction.read(style['quickItems']);
    void save(List<HomeAction> selected) =>
        change('quickItems', selected.map((e) => e.name).join(','));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OptionHelp(
          title: l.studioShortcuts,
          message: l.studioShortcutHint,
          child: SwitchListTile(
            key: const Key('studio-show-actions'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.studioShortcuts),
            subtitle: Text(l.studioShortcutHint),
            value: shown,
            onChanged: (v) => change('shortcuts', v ? 'on' : 'off'),
          ),
        ),
        if (shown) ...[
          for (final action in items)
            Row(
              key: ValueKey('chosen-${action.name}'),
              children: [
                Icon(action.icon, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(action.title(l))),
                IconButton(
                  tooltip: l.studioEarlier,
                  icon: const Icon(Icons.arrow_upward_rounded, size: 19),
                  onPressed: action == items.first
                      ? null
                      : () {
                          final reordered = [...items]
                            ..remove(action)
                            ..insert(items.indexOf(action) - 1, action);
                          save(reordered);
                        },
                ),
                IconButton(
                  tooltip: l.deleteAction,
                  icon: const Icon(
                    Icons.remove_circle_outline_rounded,
                    size: 19,
                  ),
                  onPressed: items.length == 1
                      ? null
                      : () => save([...items]..remove(action)),
                ),
              ],
            ),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final action in HomeAction.values.where(
                (item) => !items.contains(item),
              ))
                ActionChip(
                  key: ValueKey('add-home-${action.name}'),
                  avatar: const Icon(Icons.add_rounded, size: 17),
                  label: Text(action.title(l)),
                  onPressed: () => save([...items, action]),
                ),
            ],
          ),
        ],
        OptionHelp(
          title: l.studioFolders,
          message: l.studioFoldersHelp,
          child: SwitchListTile(
            key: const Key('studio-show-folders'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.studioFolders),
            subtitle: Text(l.studioFoldersHelp),
            value: style['folders'] == 'on',
            onChanged: (v) => change('folders', v ? 'on' : 'off'),
          ),
        ),
      ],
    );
  }
}
