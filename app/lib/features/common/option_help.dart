import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';

/// Справка — сосед переключателя. Внутри SwitchListTile обе кнопки
/// объединились бы в один элемент для экранного диктора.
class OptionHelp extends StatelessWidget {
  const OptionHelp({
    required this.title,
    required this.message,
    required this.child,
    super.key,
  });

  final String title;
  final String message;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: ListTileTheme.merge(
          contentPadding: const EdgeInsetsDirectional.only(start: 16),
          horizontalTitleGap: 8,
          child: child,
        ),
      ),
      Padding(
        padding: const EdgeInsetsDirectional.only(end: 4),
        child: OptionHelpButton(title: title, message: message),
      ),
    ],
  );
}

/// В группе вариантов кнопка остаётся в заголовке, а варианты получают
/// всю ширину панели, включая крупный текст на узком экране.
class OptionHelpLabel extends StatelessWidget {
  const OptionHelpLabel({
    required this.title,
    required this.message,
    this.style,
    super.key,
  });

  final String title;
  final String message;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: style)),
      OptionHelpButton(title: title, message: message),
    ],
  );
}

class OptionHelpButton extends StatefulWidget {
  const OptionHelpButton({
    required this.title,
    required this.message,
    super.key,
  });

  final String title;
  final String message;

  @override
  State<OptionHelpButton> createState() => _OptionHelpButtonState();
}

class _OptionHelpButtonState extends State<OptionHelpButton> {
  final _focus = FocusNode();
  bool _open = false;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Future<void> _show() async {
    if (_open) return;
    _open = true;
    final platform = Theme.of(context).platform;
    final mobile =
        platform == TargetPlatform.android || platform == TargetPlatform.iOS;
    final motion = MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null;
    final card = _HelpCard(
      title: widget.title,
      message: widget.message,
      mobile: mobile,
    );
    try {
      if (mobile) {
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          sheetAnimationStyle: motion,
          backgroundColor: Colors.transparent,
          elevation: 0,
          barrierColor: Colors.black.withValues(alpha: .36),
          builder: (context) => SafeArea(
            top: false,
            minimum: EdgeInsets.fromLTRB(
              12,
              12,
              12,
              12 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 480,
                maxHeight: MediaQuery.sizeOf(context).height * .76,
              ),
              child: card,
            ),
          ),
        );
      } else {
        final box = context.findRenderObject()! as RenderBox;
        final anchor = box.localToGlobal(Offset.zero) & box.size;
        await showDialog<void>(
          context: context,
          barrierColor: Colors.black.withValues(alpha: .14),
          animationStyle: motion,
          useSafeArea: false,
          builder: (context) {
            final padding = MediaQuery.paddingOf(context);
            return Padding(
              padding: padding.copyWith(
                bottom: math.max(
                  padding.bottom,
                  MediaQuery.viewInsetsOf(context).bottom,
                ),
              ),
              child: CustomSingleChildLayout(
                delegate: _NextToOption(
                  anchor.shift(-Offset(padding.left, padding.top)),
                ),
                child: card,
              ),
            );
          },
        );
      }
    } finally {
      _open = false;
      if (mounted && ModalRoute.isCurrentOf(context) == true) {
        _focus.requestFocus();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context).optionHelpTitle(widget.title);
    return SizedBox.square(
      dimension: 48,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: IconButton(
          focusNode: _focus,
          onPressed: _show,
          icon: Icon(
            Icons.help_outline_rounded,
            semanticLabel: label,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            size: 21,
          ),
        ),
      ),
    );
  }
}

class _HelpCard extends StatelessWidget {
  const _HelpCard({
    required this.title,
    required this.message,
    required this.mobile,
  });

  final String title;
  final String message;
  final bool mobile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Frost(
      key: const Key('option-help-surface'),
      menu: true,
      radius: mobile ? 24 : 18,
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.only(top: 8, end: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    namesRoute: true,
                    header: true,
                    child: Text(title, style: theme.textTheme.titleLarge),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      height: 1.45,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton.filledTonal(
            key: const Key('option-help-close'),
            tooltip: MaterialLocalizations.of(context).closeButtonLabel,
            autofocus: true,
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}

/// Ограничиваем подсказку границами окна и разрешаем прокрутку,
/// даже когда весь рабочий стол меньше её обычной ширины.
class _NextToOption extends SingleChildLayoutDelegate {
  const _NextToOption(this.anchor);
  final Rect anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: math.min(360, math.max(0, constraints.maxWidth - 24)),
        maxHeight: math.max(0, constraints.maxHeight - 24),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final below = anchor.bottom + 4;
    final top = below + childSize.height <= size.height - 12
        ? below
        : anchor.top - childSize.height - 4;
    return Offset(
      (anchor.right - childSize.width)
          .clamp(12, math.max(12, size.width - childSize.width - 12))
          .toDouble(),
      top
          .clamp(12, math.max(12, size.height - childSize.height - 12))
          .toDouble(),
    );
  }

  @override
  bool shouldRelayout(_NextToOption oldDelegate) =>
      oldDelegate.anchor != anchor;
}
