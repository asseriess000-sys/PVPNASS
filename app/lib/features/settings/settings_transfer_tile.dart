import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/files/android_documents.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/settings_transfer.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/settings/backup_tile.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class SettingsTransferTile extends ConsumerStatefulWidget {
  const SettingsTransferTile({super.key});

  @override
  ConsumerState<SettingsTransferTile> createState() => _SettingsTransferState();
}

class _SettingsTransferState extends ConsumerState<SettingsTransferTile> {
  bool busy = false;
  final _documents = AndroidDocuments();

  @override
  void dispose() {
    _documents.cancel();
    super.dispose();
  }

  Future<SettingsTransfer?> _pick() async {
    if (Platform.isAndroid) {
      final bytes = await _documents.pick(LocalDocumentKind.settings);
      return bytes == null ? null : SettingsTransfer.decode(bytes);
    }
    final choice = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (choice == null) return null;
    final file = choice.files.single;
    final path = file.path;
    if (path == null || file.size > SettingsTransfer.maxBytes) {
      throw const FormatException();
    }
    // Размер файла мог измениться после выбора.
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in File(path).openRead()) {
      if (bytes.length + chunk.length > SettingsTransfer.maxBytes) {
        throw const FormatException();
      }
      bytes.add(chunk);
    }
    return SettingsTransfer.decode(bytes.takeBytes());
  }

  String _describe(AppLocalizations l, MapEntry<String, String> entry) {
    final value = entry.value;
    final toggle = value == 'on' ? l.previewOn : l.previewOff;
    return switch (entry.key) {
      'ui.font' => l.scalePercent(int.parse(value)),
      'ui.glass' => [
        l.qualityLabel,
        switch (value) {
          'high' => l.qualityHigh,
          'balanced' => l.qualityBalanced,
          'low' => l.qualityLow,
          _ => l.qualityAuto,
        },
      ].join(' · '),
      'ui.motion' => '${l.animationsLabel} · $toggle',
      'ui.swipeFolders' => '${l.swipeFolders} · $toggle',
      'ui.haptics' => '${l.hapticLabel} · $toggle',
      ProbeSettings.samples => '${l.pingSamples} · $value',
      ProbeSettings.timeout =>
        '${l.pingTimeout} · ${l.pingSeconds(int.parse(value))}',
      _ => throw const FormatException(),
    };
  }

  Future<void> _transfer({required bool exporting}) async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    final db = ref.read(appDatabaseProvider);
    setState(() => busy = true);
    try {
      if (exporting) {
        final bytes = await SettingsTransfer.encode(db);
        if (!mounted) return;
        final path = await FilePicker.saveFile(
          fileName: 'PVPNASS-settings.json',
          bytes: bytes,
        );
        if (path != null && mounted) {
          notice(context, l.fileSaved, kind: NoticeKind.success);
        }
        return;
      }
      final transfer = await _pick();
      if (transfer == null || !mounted) return;
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => SurfaceAlert(
          title: Text(l.prefsConfirm),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final entry in transfer.values.entries)
                Text(_describe(l, entry)),
              const SizedBox(height: 12),
              Text(l.prefsChange),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.saveAction),
            ),
          ],
        ),
      );
      if (accepted != true || !mounted) return;
      await transfer.apply(db);
      if (mounted) notice(context, l.prefsRestored, kind: NoticeKind.success);
    } on FormatException {
      if (mounted) notice(context, l.prefsInvalid, kind: NoticeKind.error);
    } on Object {
      if (mounted) notice(context, l.storageFailed, kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OptionHelpLabel(
            title: l.prefsTransfer,
            message: l.tipPreferences,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(l.prefsScope, style: Theme.of(context).textTheme.bodySmall),
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                icon: const Icon(Icons.file_upload_outlined),
                label: Text(l.prefsExport),
                onPressed: busy ? null : () => _transfer(exporting: true),
              ),
              TextButton.icon(
                icon: const Icon(Icons.file_download_outlined),
                label: Text(l.prefsImport),
                onPressed: busy ? null : () => _transfer(exporting: false),
              ),
            ],
          ),
          const BackupTile(),
        ],
      ),
    );
  }
}
