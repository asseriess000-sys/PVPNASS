import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/backup/backup_cipher.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/sharing/profile_transfer.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

typedef _Result = ({ImportNodes? preview});

Future<void> saveProfileFile(
  BuildContext context,
  SubscriptionRow source,
) async {
  final l = AppLocalizations.of(context);
  final ProfileTransfer transfer;
  try {
    final dependencies = ProviderScope.containerOf(context, listen: false);
    transfer = await ProfileTransfer.prepare(
      dependencies.read(appDatabaseProvider),
      dependencies.read(secureStoreProvider),
      source,
    );
  } on Object catch (error) {
    if (context.mounted) {
      notice(
        context,
        _message(l, error, exporting: true),
        kind: NoticeKind.error,
      );
    }
    return;
  }
  if (!context.mounted ||
      ModalRoute.of(context)?.isCurrent == false ||
      WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
    return;
  }
  final result = await showPrivateDialog<_Result>(
    context: context,
    builder: (_) => _ProfileFileDialog(transfer: transfer),
  );
  if (result != null && context.mounted) {
    notice(context, l.fileSaved, kind: NoticeKind.success);
  }
}

/// Результат ещё не записан. Пользователь сможет отменить добавление
/// в обычном предпросмотре, где также видны количество и тип записей.
Future<ImportNodes?> openProfileFile(
  BuildContext context,
  Uint8List file,
) async {
  final result = await showPrivateDialog<_Result>(
    context: context,
    builder: (_) => _ProfileFileDialog(file: file),
  );
  return result?.preview;
}

String _message(AppLocalizations l, Object error, {required bool exporting}) =>
    switch (error) {
      BackupIssue.empty => l.backupEmpty,
      BackupIssue.locked => l.backupLocked,
      BackupIssue.tooLarge => l.profileFileLarge,
      BackupIssue.changed => l.backupChanged,
      BackupIssue.storage => l.backupStorage,
      BackupIssue.missingSecret => l.backupMissing,
      _ => exporting ? l.profileFileBlocked : l.profileFileInvalid,
    };

class _ProfileFileDialog extends StatefulWidget {
  const _ProfileFileDialog({this.transfer, this.file});
  final ProfileTransfer? transfer;
  final Uint8List? file;

  @override
  State<_ProfileFileDialog> createState() => _ProfileFileDialogState();
}

class _ProfileFileDialogState extends State<_ProfileFileDialog>
    with WidgetsBindingObserver {
  final _first = TextEditingController();
  final _again = TextEditingController();
  bool _busy = false;
  bool _picker = false;
  int _revision = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _first.dispose();
    _again.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed || _picker) return;
    // Даже при мгновенном возврате из фона нельзя автоматически открыть
    // системное окно сохранения или показать результат расшифровки.
    _revision++;
    _first.clear();
    _again.clear();
    setState(() {
      _busy = false;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_busy ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final l = AppLocalizations.of(context);
    final transfer = widget.transfer;
    final password = _first.text;
    if (!BackupCipher.validPassword(password)) {
      setState(() => _error = l.backupBadPassword);
      return;
    }
    if (transfer != null && password != _again.text) {
      setState(() => _error = l.backupMismatch);
      return;
    }
    FocusScope.of(context).unfocus();
    _first.clear();
    _again.clear();
    final pending = ++_revision;
    bool active() =>
        mounted &&
        pending == _revision &&
        ModalRoute.of(context)?.isCurrent == true;
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      if (transfer == null) {
        final preview = await ProfileTransfer.open(widget.file!, password);
        if (mounted && active()) Navigator.pop(context, (preview: preview));
      } else {
        final file = await transfer.encrypt(password);
        if (!active()) return;
        _picker = true;
        final saved = await FilePicker.saveFile(
          fileName: 'PVPNASS-servers.pvpnodes',
          bytes: file,
          lockParentWindow: true,
        );
        if (mounted && active()) {
          Navigator.pop(context, saved == null ? null : (preview: null));
        }
      }
    } on Object catch (error) {
      if (active()) {
        setState(() {
          _error = _picker
              ? l.backupStorage
              : _message(l, error, exporting: transfer != null);
        });
      }
    } finally {
      _picker = false;
      if (active()) setState(() => _busy = false);
    }
  }

  Widget _password(
    TextEditingController field,
    String label, {
    bool next = false,
  }) => TextField(
    key: Key(field == _first ? 'profiles-password' : 'profiles-repeat'),
    controller: field,
    obscureText: true,
    autocorrect: false,
    enableSuggestions: false,
    enableIMEPersonalizedLearning: false,
    keyboardType: TextInputType.visiblePassword,
    textInputAction: next ? TextInputAction.next : TextInputAction.done,
    onSubmitted: next ? null : (_) => _submit(),
    onChanged: (_) {
      if (_error != null) setState(() => _error = null);
    },
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: const Icon(Icons.lock_outline_rounded),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final transfer = widget.transfer;
    final theme = Theme.of(context);
    return SurfaceAlert(
      title: Text(transfer == null ? l.profileFileOpen : l.profileFileAction),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (transfer != null) ...[
            Text(
              l.profileFileSummary(transfer.count, transfer.profiles),
              style: theme.textTheme.titleSmall,
            ),
            Text(l.profileFileWarning),
          ],
          Text(l.profileFileLocal),
          if (_busy)
            const LinearProgressIndicator()
          else ...[
            _password(_first, l.profileFilePassword, next: transfer != null),
            if (transfer != null) ...[
              _password(_again, l.backupConfirm),
              Text(l.backupRequired, style: theme.textTheme.bodySmall),
            ],
          ],
          if (_error case final message?)
            Text(message, style: TextStyle(color: theme.colorScheme.error)),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('profiles-cancel'),
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        if (!_busy)
          FilledButton(
            key: const Key('profiles-confirm'),
            onPressed: _submit,
            child: Text(transfer == null ? l.profileFilePreview : l.backupSave),
          ),
      ],
    );
  }
}
