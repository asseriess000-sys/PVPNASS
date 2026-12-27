import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

enum NoticeKind { info, success, error }

/// Причина и следующий шаг читаются по отдельности, в том числе при
/// крупном шрифте. В диалоге подписки объяснение остаётся рядом с кнопкой.
class FailureDescription extends StatelessWidget {
  const FailureDescription(this.title, this.action, {super.key});
  final String title;
  final String action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (action.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              action,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

void notice(
  BuildContext context,
  String text, {
  NoticeKind kind = NoticeKind.info,
  String? nextStep,
  VoidCallback? undo,
}) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final (icon, tint) = switch (kind) {
    NoticeKind.success => (
      Icons.check_circle_outline_rounded,
      theme.brightness == Brightness.dark
          ? PvColors.signal
          : PvLightColors.signal,
    ),
    NoticeKind.error => (Icons.error_outline_rounded, colors.error),
    NoticeKind.info => (Icons.info_outline_rounded, colors.secondary),
  };
  final wide = MediaQuery.sizeOf(context).width > 480;
  final available =
      MediaQuery.sizeOf(context).height -
      MediaQuery.viewInsetsOf(context).bottom;
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        width: wide ? 420 : null,
        margin: !wide && available > 520
            ? const EdgeInsets.fromLTRB(12, 6, 12, 86)
            : null,
        elevation: 0,
        duration: Duration(seconds: kind == NoticeKind.error ? 6 : 3),
        backgroundColor: Colors.transparent,
        padding: EdgeInsets.zero,
        content: Frost(
          menu: true,
          radius: PvRadii.lg,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 20, color: tint),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: nextStep != null
                    ? ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: available * .5),
                        child: SingleChildScrollView(
                          child: FailureDescription(text, nextStep),
                        ),
                      )
                    : Text(
                        text,
                        maxLines: undo == null ? null : 2,
                        overflow: undo == null ? null : TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
              ),
              if (undo != null)
                Flexible(
                  child: TextButton(
                    onPressed: () {
                      messenger.hideCurrentSnackBar();
                      undo();
                    },
                    child: Text(AppLocalizations.of(context).undoAction),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
}

Future<bool> confirmRemoval(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) {
        final l = AppLocalizations.of(context);
        return SurfaceAlert(
          title: Text(l.deletePrompt),

          content: Text(name),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.deleteAction),
            ),
          ],
        );
      },
    ) ??
    false;

Future<String?> editText(
  BuildContext context,
  String title,
  String initial, {
  bool multiline = false,
  String? reset,
  bool Function(String)? valid,
}) {
  final fieldKey = GlobalKey<FormFieldState<String>>();
  return showDialog<String>(
    context: context,
    builder: (context) => SurfaceAlert(
      title: Text(title),
      content: SizedBox(
        width: 420,
        child: TextFormField(
          autofocus: true,
          key: fieldKey,
          initialValue: initial,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (s) => valid != null && !valid((s ?? '').trim())
              ? AppLocalizations.of(context).invalidSetting
              : null,
          decoration: const InputDecoration(errorMaxLines: 4),
          minLines: multiline ? 3 : 1,
          maxLines: multiline ? 6 : 1,
          autocorrect: false,
          enableSuggestions: false,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        if (reset != null)
          TextButton(
            onPressed: () => fieldKey.currentState?.didChange(reset),
            child: Text(AppLocalizations.of(context).resetValue),
          ),
        FilledButton(
          onPressed: () {
            final field = fieldKey.currentState!;
            if (field.validate()) {
              Navigator.pop(context, (field.value ?? '').trim());
            }
          },
          child: Text(AppLocalizations.of(context).saveAction),
        ),
      ],
    ),
  );
}
