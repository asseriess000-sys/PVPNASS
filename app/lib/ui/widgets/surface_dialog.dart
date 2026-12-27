import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';

/// Dialog оставляет системные отступы и сдвиг над клавиатурой.
/// Цвет, кромку и размытие рисуем один раз, тем же слоем, что и у меню.
class SurfaceDialog extends StatelessWidget {
  const SurfaceDialog({
    required this.child,
    this.constraints = const BoxConstraints(maxWidth: 480),
    this.insetPadding = const EdgeInsets.symmetric(
      horizontal: 18,
      vertical: 22,
    ),
    super.key,
  });
  final Widget child;
  final BoxConstraints constraints;
  final EdgeInsets insetPadding;
  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    shadowColor: Colors.transparent,
    elevation: 0,
    shape: const RoundedRectangleBorder(),
    insetPadding: insetPadding,
    constraints: constraints,
    child: Frost(menu: true, child: child),
  );
}

class SurfaceAlert extends StatelessWidget {
  const SurfaceAlert({
    required this.title,
    required this.content,
    this.actions = const [],
    this.icon,
    this.scrollable = true,
    this.insetPadding = const EdgeInsets.symmetric(
      horizontal: 18,
      vertical: 22,
    ),
    super.key,
  });

  final Widget title;
  final Widget content;
  final Widget? icon;
  final bool scrollable;
  final List<Widget> actions;
  final EdgeInsets insetPadding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SurfaceDialog(
      insetPadding: insetPadding,
      child: LayoutBuilder(
        builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
          final compact = box.maxWidth < 335 || box.maxHeight < 360;
          final inset = compact ? PvSpace.md : PvSpace.lg;
          final together =
              box.maxHeight < 320 * scale || box.maxWidth < 210 * scale;
          final heading = Semantics(
            namesRoute: true,
            header: true,
            child: DefaultTextStyle(
              style: theme.textTheme.titleLarge!.copyWith(
                color: theme.colorScheme.onSurface,
              ),
              child: title,
            ),
          );
          final buttons = Padding(
            padding: const EdgeInsets.only(top: PvSpace.md),
            child: OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: 8,
              overflowSpacing: 4,
              children: actions,
            ),
          );
          final body = DefaultTextStyle(
            style: theme.textTheme.bodyMedium!.copyWith(
              color: theme.colorScheme.onSurface,
            ),
            child: content,
          );
          final parts = <Widget>[
            if (icon != null) ...[
              Center(child: icon),
              const SizedBox(height: 12),
            ],
            heading,
            const SizedBox(height: 16),
            if (PrivateDisplay.unavailable(context))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  AppLocalizations.of(context).privateDisplayUnavailable,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            if (scrollable)
              body
            else if (together)
              SizedBox(height: math.max(190, box.maxHeight * .65), child: body)
            else
              Flexible(child: body),
            if (together && actions.isNotEmpty) buttons,
          ];
          final column = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: parts,
          );
          return Padding(
            padding: EdgeInsets.fromLTRB(
              inset,
              inset,
              inset,
              actions.isEmpty ? inset : PvSpace.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: scrollable || together
                      ? SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          child: column,
                        )
                      : column,
                ),
                if (!together && actions.isNotEmpty) buttons,
              ],
            ),
          );
        },
      ),
    );
  }
}

class SurfaceChoices extends StatelessWidget {
  const SurfaceChoices({
    required this.title,
    required this.children,
    super.key,
  });
  final Widget title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => SurfaceAlert(
    title: title,
    content: Column(mainAxisSize: MainAxisSize.min, children: children),
  );
}

class SurfaceMenuButton<T> extends StatelessWidget {
  const SurfaceMenuButton({
    required this.itemBuilder,
    required this.onSelected,
    required this.icon,
    this.tooltip,
    this.enabled = true,
    this.padding,
    this.initialValue,
    super.key,
  });
  final List<PopupMenuEntry<T>> Function(BuildContext) itemBuilder;
  final ValueChanged<T> onSelected;
  final Widget icon;
  final String? tooltip;
  final EdgeInsetsGeometry? padding;
  final bool enabled;
  final T? initialValue;

  @override
  Widget build(BuildContext context) => IconButton(
    padding: padding,
    tooltip: tooltip,
    icon: icon,
    onPressed: !enabled
        ? null
        : () async {
            final result = await showSurfaceMenu<T>(
              context: context,
              items: itemBuilder(context),
              initialValue: initialValue,
            );
            if (context.mounted && result != null) onSelected(result);
          },
  );
}

class SurfaceDropdown<T> extends StatelessWidget {
  const SurfaceDropdown({
    required this.items,
    required this.value,
    required this.onChanged,
    this.label,
    super.key,
  });
  final Map<T, Widget> items;
  final T? value;
  final ValueChanged<T> onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: items.isEmpty
        ? null
        : () async {
            final result = await showSurfaceMenu<T>(
              context: context,
              initialValue: value,
              items: [
                for (final item in items.entries)
                  CheckedPopupMenuItem(
                    value: item.key,
                    checked: value == item.key,
                    child: item.value,
                  ),
              ],
            );
            if (context.mounted && result != null) onChanged(result);
          },
    child: InputDecorator(
      isEmpty: value == null,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(Icons.expand_more_rounded),
      ),
      child: items[value],
    ),
  );
}

/// Сохраняем стандартные пункты Material с клавиатурным фокусом.
/// Положение ограничено безопасной областью и высотой над клавиатурой.
Future<T?> showSurfaceMenu<T>({
  required BuildContext context,
  required List<PopupMenuEntry<T>> items,
  T? initialValue,
}) {
  final box = context.findRenderObject()! as RenderBox;
  final safe = MediaQuery.paddingOf(context);
  final anchor =
      (box.localToGlobal(Offset.zero) - Offset(safe.left, safe.top)) & box.size;
  final selected = GlobalKey();
  return showDialog<T>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: .21),
    builder: (context) {
      final view = MediaQuery.of(context);
      final children = <Widget>[
        for (final item in items)
          if (initialValue != null && item.represents(initialValue))
            KeyedSubtree(key: selected, child: item)
          else
            item,
      ];
      if (initialValue != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final current = selected.currentContext;
          if (current != null && current.mounted) {
            Scrollable.ensureVisible(current, alignment: .5);
          }
        });
      }
      return Padding(
        padding: EdgeInsets.only(bottom: view.viewInsets.bottom),
        child: CustomSingleChildLayout(
          delegate: _MenuPosition(anchor),
          child: Frost(
            menu: true,
            radius: PvRadii.lg,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Semantics(
                container: true,
                role: SemanticsRole.menu,
                explicitChildNodes: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _MenuPosition extends SingleChildLayoutDelegate {
  const _MenuPosition(this.anchor);
  final Rect anchor;
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        minWidth: math.min(286, math.max(0, constraints.maxWidth - 24)),
        maxWidth: math.min(286, math.max(0, constraints.maxWidth - 24)),
        maxHeight: math.max(0, constraints.maxHeight - 24),
      );
  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final left = anchor.center.dx < size.width / 2
        ? anchor.left
        : anchor.right - childSize.width;
    final bottom = anchor.bottom + 5;
    final top = bottom + childSize.height < size.height - 12
        ? bottom
        : anchor.top - childSize.height - 5;
    return Offset(
      left
          .clamp(12, math.max(12, size.width - childSize.width - 12))
          .toDouble(),
      top
          .clamp(12, math.max(12, size.height - childSize.height - 12))
          .toDouble(),
    );
  }

  @override
  bool shouldRelayout(_MenuPosition old) => anchor != old.anchor;
}
