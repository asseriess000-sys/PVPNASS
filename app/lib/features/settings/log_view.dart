import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pvpnass/core/logging/secret_redactor.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

class LogView extends StatefulWidget {
  const LogView({super.key});
  @override
  State<LogView> createState() => _LogViewState();
}

class _LogViewState extends State<LogView> {
  String query = '';
  String level = '';
  late Future<List<String>> entries = load();
  Future<List<String>> load() async {
    final dir = await getApplicationSupportDirectory();
    // Чтение и повторная маскировка нескольких МБ не блокируют окно.
    return await compute(_readLogs, dir.path);
  }

  static List<String> _readLogs(String root) {
    final records = <String>[];
    for (final name in ['pvpnass.2.log', 'pvpnass.1.log', 'pvpnass.log']) {
      final file = File(p.join(root, 'logs', name));
      List<String> lines;
      try {
        lines = file.readAsLinesSync();
      } on PathNotFoundException {
        // При ротации файл мог сменить имя прямо во время чтения.
        continue;
      }
      for (final line in lines) {
        if (line.startsWith('  ') && records.isNotEmpty) {
          records[records.length - 1] += '\n${SecretRedactor.redact(line)}';
        } else {
          records.add(SecretRedactor.redact(line));
        }
      }
    }
    return records.reversed.toList();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.logsTitle),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, semanticLabel: l.refreshAction),
            onPressed: () => setState(() => entries = load()),
          ),
        ],
      ),
      body: FutureBuilder(
        future: entries,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text(l.storageFailed));
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final needle = query.trim().toLowerCase();
          final filtered = snapshot.requireData
              .where(
                (s) =>
                    (level.isEmpty ||
                        s.startsWith(
                          ' $level ',
                          s.indexOf(' ').clamp(0, s.length),
                        )) &&
                    (needle.isEmpty || s.toLowerCase().contains(needle)),
              )
              .toList();
          Future<void> act({required bool export}) async {
            try {
              final text = filtered.join('\n');
              if (export) {
                final path = await FilePicker.saveFile(
                  fileName: 'pvpnass.log',
                  bytes: utf8.encode(text),
                );
                if (path == null) return;
              } else {
                await Clipboard.setData(ClipboardData(text: text));
              }
              if (context.mounted) {
                notice(
                  context,
                  export ? l.fileSaved : l.copiedNotice,
                  kind: NoticeKind.success,
                );
              }
            } on Object {
              if (context.mounted) {
                notice(context, l.storageFailed, kind: NoticeKind.error);
              }
            }
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    labelText: l.logsSearch,
                  ),
                  onChanged: (v) => setState(() => query = v),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final (k, t) in [
                      ('', l.logAll),
                      ('INFO', l.logInfo),
                      ('WARN', l.logWarn),
                      ('ERROR', l.logError),
                      ('DEBUG', l.logDebug),
                    ])
                      ChoiceChip(
                        label: Text(t),
                        selected: level == k,
                        onSelected: (_) => setState(() => level = k),
                      ),
                    IconButton(
                      onPressed: filtered.isEmpty
                          ? null
                          : () => act(export: false),
                      icon: Icon(Icons.copy, semanticLabel: l.copyAction),
                    ),
                    IconButton(
                      onPressed: filtered.isEmpty
                          ? null
                          : () => act(export: true),
                      icon: Icon(Icons.save_alt, semanticLabel: l.logsExport),
                    ),
                  ],
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(child: Text(l.logsEmpty))
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (context, i) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 9,
                            ),
                            color: i.isEven
                                ? Theme.of(context).colorScheme.surface
                                : null,
                            child: SelectableText(
                              filtered[i],
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface,
                                  ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
