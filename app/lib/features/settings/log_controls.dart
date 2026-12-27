import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/logging/log_settings.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

String recordingLabel(AppLocalizations l, Level level) => switch (level) {
  Level.off => l.statsLogOff,
  Level.error => l.statsLogErrors,
  Level.warning => l.statsLogWarnings,
  Level.info => l.statsLogInfo,
  _ => l.statsLogDebug,
};

String retentionLabel(AppLocalizations l, LogRetention value) =>
    switch (value) {
      LogRetention.hour => l.statsOneHour,
      LogRetention.sixHours => l.statsSixHours,
      LogRetention.day => l.statsOneDay,
      LogRetention.week => l.statsOneWeek,
      LogRetention.bounded => l.statsAllEntries,
    };

Future<bool> confirmLogRemoval(
  BuildContext context, {
  required bool clearAll,
  bool tunnelOnly = false,
}) async {
  final l = AppLocalizations.of(context);
  final (title, body) = switch ((clearAll, tunnelOnly)) {
    (false, _) => (l.statsShorter, l.statsPurgeHint),
    (true, true) => (l.statsTunnelClear, l.statsTunnelKeep),
    (true, false) => (l.statsClearPrompt, l.statsClearHint),
  };
  return await showDialog<bool>(
        context: context,
        builder: (dialog) => SurfaceAlert(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              key: const Key('log-cancel-removal'),
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
            ),
            FilledButton(
              key: const Key('log-confirm-removal'),
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(clearAll ? l.deleteAction : l.saveAction),
            ),
          ],
        ),
      ) ??
      false;
}

Future<LogSettings?> editLogSettings(
  BuildContext context,
  LogSettings current,
) {
  final l = AppLocalizations.of(context);
  final theme = Theme.of(context);
  var level = current.level;
  var retention = current.retention;
  return showDialog<LogSettings>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, update) => SurfaceAlert(
        title: Text(l.statsSettings),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            OptionHelpLabel(
              title: l.statsRecording,
              message: l.tipRecord,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            for (final option in LogSettings.levels)
              _Option(
                key: Key('record-${option.name}'),
                label: recordingLabel(l, option),
                selected: option == level,
                choose: () => update(() => level = option),
              ),
            if (level == Level.off)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l.statsRecordingOff,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 18),
            OptionHelpLabel(
              title: l.statsRetention,
              message: l.tipRetention,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            for (final option in LogRetention.values)
              _Option(
                key: Key('keep-${option.name}'),
                label: retentionLabel(l, option),
                selected: option == retention,
                choose: () => update(() => retention = option),
              ),
            const SizedBox(height: 10),
            Text(l.statsLimit, style: theme.textTheme.bodySmall),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('save-log-settings'),
            onPressed: () => Navigator.pop(
              dialog,
              LogSettings(level: level, retention: retention),
            ),
            child: Text(l.saveAction),
          ),
        ],
      ),
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.selected,
    required this.choose,
    super.key,
  });
  final String label;
  final bool selected;
  final VoidCallback choose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = InkWell(
      onTap: choose,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? theme.colorScheme.secondary : null,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(label)),
            ],
          ),
        ),
      ),
    );
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: true,
      child: selected
          ? Frost(flat: true, radius: 14, highlight: true, child: content)
          : content,
    );
  }
}
