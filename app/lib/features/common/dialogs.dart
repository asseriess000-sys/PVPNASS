import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';

enum NoticeKind { info, success, error }

void notice(
  BuildContext context,
  String text, {
  NoticeKind kind = NoticeKind.info,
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
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        width: wide ? 420 : null,
        margin:
            !wide &&
                MediaQuery.sizeOf(context).height -
                        MediaQuery.viewInsetsOf(context).bottom >
                    520
            ? const EdgeInsets.fromLTRB(12, 6, 12, 86)
            : null,
        elevation: 8,
        action: undo == null
            ? null
            : SnackBarAction(
                label: AppLocalizations.of(context).undoAction,
                textColor: colors.secondary,
                onPressed: undo,
              ),
        duration: Duration(seconds: kind == NoticeKind.error ? 6 : 3),
        backgroundColor: colors.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PvRadii.lg),
          side: BorderSide(color: tint.withValues(alpha: .38)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        content: Row(
          children: [
            Icon(icon, size: 20, color: tint),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                maxLines: undo == null ? null : 2,
                overflow: undo == null ? null : TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

Future<bool> confirmRemoval(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) {
        final l = AppLocalizations.of(context);
        return AlertDialog(
          title: Text(l.deletePrompt),
          scrollable: true,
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
    builder: (context) => AlertDialog(
      scrollable: true,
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
