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
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';

class LogView extends StatefulWidget {
  const LogView({this.readEntries, super.key});
  final Future<List<String>> Function()? readEntries;
  @override
  State<LogView> createState() => _LogViewState();
}

class _LogViewState extends State<LogView> {
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  String query = '';
  bool preparing = false;
  String level = '';
  late Future<List<String>> entries = load();
  Future<List<String>> load() async {
    if (widget.readEntries case final read?) {
      return (await read()).map(SecretRedactor.redact).toList();
    }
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
          if (!snapshot.hasData ||
              snapshot.connectionState == ConnectionState.waiting) {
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
            if (preparing) return;
            setState(() => preparing = true);
            try {
              // Фиксируем именно этот набор. Обновление журнала и смена
              // фильтра не могут подменить данные после просмотра.
              final small =
                  filtered.length <= 20 &&
                  filtered.every((line) => line.length < 1024);
              final report = small
                  ? _prepareReport(filtered)
                  : await compute(_prepareReport, filtered);
              if (!context.mounted) return;
              FocusManager.instance.primaryFocus?.unfocus();
              final approved = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => _ReportView(report, export: export),
                ),
              );
              if (approved != true || !context.mounted) return;
              final text = report.join('\n');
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
            } finally {
              if (mounted) setState(() => preparing = false);
            }
          }

          return GlowBackground(
            child: SafeArea(
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        children: [
                          TextField(
                            controller: search,
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.search_rounded),
                              labelText: l.logsSearch,
                              suffixIcon: query.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: const Icon(Icons.close_rounded),
                                      tooltip: MaterialLocalizations.of(context)
                                          .clearButtonTooltip,
                                      onPressed: () => setState(() {
                                        search.clear();
                                        query = '';
                                      }),
                                    ),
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
                                key: const Key('copy-logs'),
                                onPressed: filtered.isEmpty || preparing
                                    ? null
                                    : () => act(export: false),
                                icon: Icon(
                                  Icons.copy,
                                  semanticLabel: l.copyAction,
                                ),
                              ),
                              IconButton(
                                key: const Key('export-logs'),
                                onPressed: filtered.isEmpty || preparing
                                    ? null
                                    : () => act(export: true),
                                icon: Icon(
                                  Icons.save_alt,
                                  semanticLabel: l.logsExport,
                                ),
                              ),
                            ],
                          ),
                          if (preparing) const LinearProgressIndicator(),
                        ],
                      ),
                    ),
                  ),
                  if (filtered.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text(
                          snapshot.requireData.isEmpty
                              ? l.logsEmpty
                              : l.logsNoMatches,
                        ),
                      ),
                    )
                  else
                    _entries(filtered),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// Даже в старых записях могли оставаться домены провайдера и адреса.
// Повторная обработка применяется только к копии для отчёта.
List<String> _prepareReport(List<String> rows) {
  final url = RegExp(r'https?://[^\s"<>]+', caseSensitive: false);
  final ipv4 = RegExp(r'\b(?:\d{1,3}\.){3}\d{1,3}\b');
  final ipv6 = RegExp(
    r'(?<![\w:])(?:[\da-fA-F]{0,4}:){2,7}[\da-fA-F]{0,4}(?![\w:])',
  );
  String clean(String line) {
    final timeEnd = line.indexOf(' ');
    final skip =
        timeEnd > 0 && DateTime.tryParse(line.substring(0, timeEnd)) != null
        ? timeEnd
        : 0;
    return line.substring(0, skip) +
        SecretRedactor.redact(line.substring(skip))
            .replaceAll(url, SecretRedactor.mask)
            .replaceAll(ipv4, SecretRedactor.mask)
            .replaceAllMapped(
              ipv6,
              (m) => InternetAddress.tryParse(m[0]!) == null
                  ? m[0]!
                  : SecretRedactor.mask,
            );
  }

  return rows.map(clean).toList();
}

Widget _entries(List<String> rows) => SliverList.builder(
  itemCount: rows.length,
  itemBuilder: (context, index) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surface.withValues(
        alpha: index.isEven ? .84 : .54,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SelectableText(
        rows[index],
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface,
          height: 1.5,
        ),
      ),
    );
  },
);

class _ReportView extends StatelessWidget {
  const _ReportView(this.rows, {required this.export});
  final List<String> rows;
  final bool export;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: GlassHeader(
                  l.logsPreview,
                  onBack: () => Navigator.pop(context, false),
                ),
              ),
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                        child: Text(l.logsReview),
                      ),
                    ),
                    _entries(rows),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  key: const Key('confirm-report'),
                  onPressed: () => Navigator.pop(context, true),
                  icon: Icon(export ? Icons.save_alt : Icons.copy),
                  label: Text(export ? l.logsExport : l.copyAction),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
