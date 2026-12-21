import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

const buttonProperties = {
  'power',
  'buttonSize',
  'dynamic',
  'off',
  'busy',
  'on',
  'buttonMotion',
  'buttonArtSize',
  'buttonFrame',
  'buttonBadge',
  'onColor',
};

Map<String, String> buttonOf(Map<String, String> style) => {
  'power': style['power'] ?? 'aura',
  for (final entry in style.entries)
    if (buttonProperties.contains(entry.key)) entry.key: entry.value,
};

Map<String, String> applyButton(
  Map<String, String> style,
  Map<String, String> button,
) => {
  for (final entry in style.entries)
    if (!buttonProperties.contains(entry.key)) entry.key: entry.value,
  ...buttonOf(button),
};

Future<String?> nameArtwork(
  BuildContext context,
  Map<String, String> library, {
  required bool button,
  String? previous,
}) {
  final l = AppLocalizations.of(context);
  return editText(
    context,
    button ? l.studioButtonName : l.themeName,
    previous ?? '',
    valid: (v) =>
        v.isNotEmpty &&
        v.length <= 40 &&
        !RegExp(r'[\x00-\x1f\u202a-\u202e\u2066-\u2069]').hasMatch(v) &&
        (v == previous ||
            !library.keys.any((name) => name.toLowerCase() == v.toLowerCase())),
  );
}

enum _Action { edit, rename, duplicate, replace, delete }

class StudioLibraryEntry extends StatelessWidget {
  const StudioLibraryEntry({
    required this.name,
    required this.library,
    required this.button,
    required this.style,
    required this.update,
    required this.select,
    this.reserved = const {},
    super.key,
  });
  final String name;
  final bool button;
  final Map<String, String> library;
  final Set<String> reserved;
  final Map<String, String> style;
  final Future<void> Function(Map<String, String>) update;
  final void Function(Map<String, String>, {String? editAs}) select;

  Future<void> _act(BuildContext context, _Action action) async {
    final l = AppLocalizations.of(context);
    switch (action) {
      case _Action.edit:
        select(studioValues(library[name]), editAs: name);
      case _Action.rename:
      case _Action.duplicate:
        final rename = action == _Action.rename;
        final newName = await nameArtwork(
          context,
          {...library, for (final name in reserved) name: ''},
          button: button,
          previous: rename ? name : null,
        );
        if (newName == null || !context.mounted) return;
        final copy = {...library, newName: library[name]!};
        if (rename && newName != name) copy.remove(name);
        await update(copy);
      case _Action.replace:
        final approved = await showDialog<bool>(
          context: context,
          builder: (ctx) => SurfaceAlert(
            title: Text(l.studioUpdate),
            content: Text(l.studioReplace(name)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l.saveAction),
              ),
            ],
          ),
        );
        if (approved != true || !context.mounted) return;
        await update({
          ...library,
          name: jsonEncode(button ? buttonOf(style) : style),
        });
      case _Action.delete:
        if (await confirmRemoval(context, name) && context.mounted) {
          await update({...library}..remove(name));
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final current = studioValues(library[name]);
    final spec = button ? applyButton(style, current) : current;
    final day =
        spec['scheme'] == 'day' ||
        spec['scheme'] == null &&
            Theme.of(context).brightness == Brightness.light;
    final theme = day ? AppTheme.light(spec) : AppTheme.dark(spec);
    final menus = {
      if (!button) _Action.edit: (Icons.edit_outlined, l.editAction),
      _Action.rename: (Icons.drive_file_rename_outline, l.renameAction),
      _Action.duplicate: (Icons.copy_all_rounded, l.studioCopy),
      _Action.replace: (Icons.published_with_changes_rounded, l.studioUpdate),
      _Action.delete: (Icons.delete_outline_rounded, l.deleteAction),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerHighest
            .withValues(alpha: .48),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('studio-entry-$button-$name'),
          onTap: () => select(current),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 2, 8),
            child: Row(
              children: [
                IgnorePointer(
                  child: RepaintBoundary(
                    child: Theme(
                      data: theme,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(button ? 32 : 14),
                        child: SizedBox(
                          width: button ? 58 : 84,
                          height: 58,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (!button)
                                StudioBackground(style: spec, thumbnail: true),
                              Center(
                                child: SizedBox.square(
                                  dimension: button ? 54 : 45,
                                  child: FittedBox(
                                    child: PowerEffect(
                                      thumbnail: true,
                                      preview: spec,
                                      phase: VpnPhase.disconnected,
                                      label: '',
                                      onPressed: () {},
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: Theme.of(context).textTheme.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (!button) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 4,
                          children: [
                            for (final color in [
                              accentOf(spec),
                              studioColor(
                                spec,
                                'onColor',
                                theme.colorScheme.secondary,
                              ),
                              theme.scaffoldBackgroundColor,
                            ])
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .outlineVariant,
                                  ),
                                ),
                                child: const SizedBox.square(dimension: 14),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                SurfaceMenuButton<_Action>(
                  key: ValueKey('studio-more-$button-$name'),
                  tooltip: l.editAction,
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected: (action) => _act(context, action),
                  itemBuilder: (_) => [
                    for (final entry in menus.entries)
                      PopupMenuItem(
                        value: entry.key,
                        child: Row(
                          children: [
                            Icon(entry.value.$1, size: 20),
                            const SizedBox(width: 10),
                            Expanded(child: Text(entry.value.$2)),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
