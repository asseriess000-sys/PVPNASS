import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/backup/backup_cipher.dart';
import 'package:pvpnass/data/backup/backup_phone.dart';
import 'package:pvpnass/data/backup/backup_reset.dart';
import 'package:pvpnass/data/backup/local_backup.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/backup_files.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

enum BackupAction { create, restore, reset }

enum _Result { done, cleanup, restart, phone }

Future<bool> showBackupDialog(BuildContext context, BackupAction action) async {
  FocusScope.of(context).unfocus();
  final result = await showPrivateDialog<_Result>(
    context: context,
    protect: action != BackupAction.reset,
    barrierDismissible: false,
    builder: (_) => _BackupDialog(action),
  );
  if (result == null) return false;
  if (context.mounted) {
    final l = AppLocalizations.of(context);
    final message = switch (result) {
      _Result.cleanup => l.backupCleanup,
      _Result.restart => l.backupRestart,
      _Result.phone => l.backupPhoneIncomplete,
      _Result.done => switch (action) {
        BackupAction.create => l.fileSaved,
        BackupAction.restore => l.backupComplete,
        BackupAction.reset => l.backupResetDone,
      },
    };
    notice(
      context,
      message,
      kind: result == _Result.done ? NoticeKind.success : NoticeKind.error,
    );
  }
  return true;
}

class BackupTile extends StatelessWidget {
  const BackupTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget action(BackupAction type, IconData icon, String label) =>
        TextButton.icon(
          key: ValueKey(type),
          onPressed: () => showBackupDialog(context, type),
          icon: Icon(icon),
          label: Text(label),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 26),
        OptionHelpLabel(
          title: l.backupTitle,
          message: l.backupHint,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(l.backupHint, style: theme.textTheme.bodySmall),
        Wrap(
          spacing: 8,
          children: [
            action(
              BackupAction.create,
              Icons.lock_outline_rounded,
              l.backupExport,
            ),
            action(
              BackupAction.restore,
              Icons.restore_outlined,
              l.backupRestore,
            ),
          ],
        ),
        const Divider(height: 26),
        Text(l.backupResetHint, style: theme.textTheme.bodySmall),
        action(
          BackupAction.reset,
          Icons.settings_backup_restore_rounded,
          l.backupReset,
        ),
      ],
    );
  }
}

class _BackupDialog extends ConsumerStatefulWidget {
  const _BackupDialog(this.action);
  final BackupAction action;

  @override
  ConsumerState<_BackupDialog> createState() => _BackupDialogState();
}

class _BackupDialogState extends ConsumerState<_BackupDialog> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  BackupExport? _export;
  BackupRestore? _restore;
  BackupReset? _reset;
  BackupPhone? _phone;
  Uint8List? _file;
  BackupIssue? _issue;
  String? _fieldError;
  bool _busy = true;
  bool _writing = false;

  bool get _creating => widget.action == BackupAction.create;
  bool get _resetting => widget.action == BackupAction.reset;
  bool get _password => !_resetting && _restore == null;
  bool get _blocked => _issue != null && _issue != BackupIssue.locked;
  LocalBackup get _backup => LocalBackup(
    db: ref.read(appDatabaseProvider),
    secrets: ref.read(secureStoreProvider),
    pictures: const ThemeBackupPictures(),
  );

  bool _idle() {
    if (!mounted) return false;
    final session = ref.read(vpnEngineProvider).current;
    return session.phase == VpnPhase.disconnected ||
        session.phase == VpnPhase.error &&
            session.error != VpnError.cleanupFailed;
  }

  Future<void> _invalidate() async {
    if (!_idle()) throw BackupIssue.active;
    if (ref.read(vpnEngineProvider) is AndroidVpnEngine) {
      await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        if (!_creating && !_idle()) throw BackupIssue.active;
        if (!_creating && ref.read(vpnEngineProvider) is AndroidVpnEngine) {
          _phone = BackupPhone();
        }
        switch (widget.action) {
          case BackupAction.create:
            final data = await _backup.capture();
            if (!mounted) {
              data.dispose();
              return;
            }
            _export = data;
          case BackupAction.restore:
            final file = await ref.read(backupFilesProvider).pick();
            if (!mounted) return;
            if (file == null) {
              Navigator.of(context).pop();
              return;
            }
            BackupCipher.checkHeader(file);
            _file = file;
          case BackupAction.reset:
            _reset = await BackupReset.preview(
              ref.read(appDatabaseProvider),
              ref.read(secureStoreProvider),
              phone: _phone,
            );
        }
      } on Object catch (error) {
        _issue = error is BackupIssue ? error : BackupIssue.storage;
      }
      if (mounted) setState(() => _busy = false);
    });
  }

  void _forget() {
    _first.clear();
    _second.clear();
  }

  @override
  void dispose() {
    _export?.dispose();
    _forget();
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  Future<void> _proceed() async {
    if (_busy || _blocked) return;
    final l = AppLocalizations.of(context);
    final password = _first.text;
    if (_password) {
      if (!BackupCipher.validPassword(password)) {
        setState(() => _fieldError = l.backupBadPassword);
        return;
      }
      if (_creating && password != _second.text) {
        setState(() => _fieldError = l.backupMismatch);
        return;
      }
    }
    FocusScope.of(context).unfocus();
    _forget();
    setState(() {
      _busy = true;
      _writing = _creating || !_password;
      _issue = null;
      _fieldError = null;
    });
    try {
      if (_creating) {
        final bytes = await _export!.encrypt(password);
        if (!mounted) return;
        final saved = await ref.read(backupFilesProvider).save(bytes);
        if (mounted) Navigator.of(context).pop(saved ? _Result.done : null);
        return;
      }
      if (!_idle()) throw BackupIssue.active;
      if (_password) {
        _restore = await _backup.preview(_file!, password);
        _file = null;
        if (mounted) setState(() => _busy = false);
        return;
      }

      final cleaned = _resetting
          ? await _reset!.apply(idle: _idle, invalidateProfile: _invalidate)
          : await _backup.restore(
              _restore!,
              idle: _idle,
              invalidateProfile: _invalidate,
              phone: _phone,
            );
      if (!mounted) return;
      var result = cleaned ? _Result.done : _Result.cleanup;
      if (_phone?.incomplete == true) result = _Result.phone;
      try {
        await ref.read(appPreferencesProvider.notifier).reloadFromStorage();
      } on Object {
        if (cleaned) result = _Result.restart;
      }
      if (mounted) Navigator.of(context).pop(result);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _writing = false;
        _issue = error is BackupIssue ? error : BackupIssue.storage;
      });
    }
  }

  String _describe(AppLocalizations l, BackupIssue issue) => switch (issue) {
    BackupIssue.invalid => l.backupInvalid,
    BackupIssue.unsupported => l.backupUnsupported,
    BackupIssue.tooLarge => l.backupLarge,
    BackupIssue.locked => l.backupLocked,
    BackupIssue.empty => l.backupEmpty,
    BackupIssue.missingSecret => l.backupMissing,
    BackupIssue.changed => l.backupChanged,
    BackupIssue.active => l.backupActive,
    BackupIssue.storage => l.backupStorage,
  };

  Widget _secretField(
    String title,
    TextEditingController controller, {
    bool next = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title),
      const SizedBox(height: 5),
      Semantics(
        label: title,
        child: TextField(
          key: Key(next ? 'backup-first' : 'backup-final'),
          controller: controller,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          enableIMEPersonalizedLearning: false,
          keyboardType: TextInputType.visiblePassword,
          textInputAction: next ? TextInputAction.next : TextInputAction.done,
          onSubmitted: next ? null : (_) => _proceed(),
          onChanged: (_) {
            if (_fieldError != null || _issue == BackupIssue.locked) {
              setState(() {
                _fieldError = null;
                _issue = null;
              });
            }
          },
          decoration: const InputDecoration(
            isDense: true,
            prefixIcon: Icon(Icons.lock_outline_rounded),
          ),
        ),
      ),
    ],
  );

  Widget _summary(AppLocalizations l, BackupSummary data, int bytes) {
    final material = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final text = theme.textTheme.bodyMedium;
    final local = data.created.toLocal();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.secondary.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(
              l.backupAt(
                material.formatMediumDate(local),
                material.formatTimeOfDay(TimeOfDay.fromDateTime(local)),
                material.formatDecimal(bytes),
              ),
              style: text?.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              l.backupCounts(data.subscriptions, data.servers, data.profiles),
            ),
            Text(l.backupItems(data.favorites, data.folders, data.routes)),
            Text(l.backupMore(data.settings, data.pictures)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final title = switch (widget.action) {
      BackupAction.create => l.backupExport,
      BackupAction.restore => l.backupImport,
      BackupAction.reset => l.backupReset,
    };
    final button = switch (widget.action) {
      BackupAction.create => l.backupSave,
      BackupAction.restore => _password ? l.backupOpen : l.backupReplace,
      BackupAction.reset => l.backupReset,
    };
    final error =
        _fieldError ?? (_issue == null ? null : _describe(l, _issue!));
    final unchanged = _reset?.count == 0;
    final destructive = !_creating && !_password;
    return PopScope(
      canPop: !_writing,
      child: SurfaceAlert(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (_busy) ...[
              const LinearProgressIndicator(),
              Text(
                _writing
                    ? l.backupWriting
                    : _creating
                    ? l.backupPreparing
                    : l.backupChecking,
              ),
            ] else if (!_blocked) ...[
              if (_export case final export?) ...[
                _summary(l, export.summary, export.bytes),
                Text(l.backupPrivate),
                if (export.summary.hiddenUrls > 0)
                  Text(
                    l.backupHiddenUrls(export.summary.hiddenUrls),
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                Text(l.backupLocal, style: theme.textTheme.bodySmall),
              ],
              if (_restore case final restore?) ...[
                _summary(l, restore.summary, restore.bytes),
                Text(
                  l.backupWillReplace(
                    restore.currentSubscriptions,
                    restore.currentServers,
                  ),
                ),
                if (_phone != null) Text(l.backupRestorePhone),
                Text(l.backupLocal, style: theme.textTheme.bodySmall),
              ],
              if (_reset case final reset?)
                if (unchanged)
                  Text(l.backupDefaults)
                else ...[
                  Text(l.backupResetCount(reset.count)),
                  Text(l.backupResetKeep),
                  if (_phone != null) Text(l.backupResetPhone),
                ],
              if (_password) ...[
                Text(_creating ? l.backupRequired : l.backupOpenHint),
                _secretField(l.backupPassword, _first, next: _creating),
                if (_creating) _secretField(l.backupConfirm, _second),
              ],
            ],
            if (error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
          ],
        ),
        actions: [
          if (!_writing)
            TextButton(
              key: const Key('backup-cancel'),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                _blocked || unchanged
                    ? material.okButtonLabel
                    : material.cancelButtonLabel,
              ),
            ),
          if (!_busy && !_blocked && !unchanged)
            FilledButton(
              key: const Key('backup-continue'),
              style: destructive
                  ? FilledButton.styleFrom(
                      backgroundColor: theme.colorScheme.error,
                      foregroundColor: theme.colorScheme.onError,
                    )
                  : null,
              onPressed: _proceed,
              child: Text(button, textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }
}
