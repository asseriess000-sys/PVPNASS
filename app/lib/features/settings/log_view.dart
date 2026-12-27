import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/core/logging/app_logger.dart';
import 'package:pvpnass/core/logging/log_report.dart';
import 'package:pvpnass/core/logging/log_settings.dart';
import 'package:pvpnass/core/logging/secret_redactor.dart';
import 'package:pvpnass/core/logging/tunnel_event.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/vpn_error_text.dart';
import 'package:pvpnass/features/settings/diagnostics_page.dart';
import 'package:pvpnass/features/settings/log_controls.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';

class LogView extends ConsumerStatefulWidget {
  const LogView({this.readEntries, this.tunnelOnly = false, super.key});
  final Future<List<String>> Function()? readEntries;
  final bool tunnelOnly;
  @override
  ConsumerState<LogView> createState() => _LogViewState();
}

class _LogViewState extends ConsumerState<LogView> {
  final search = TextEditingController();
  String query = '';
  bool preparing = false;
  String level = '';
  AppLogger? _logger;
  StreamSubscription<void>? _changes;
  Timer? _timer;
  late Future<List<String>> entries;
  AppLocalizations? _labels;

  @override
  void initState() {
    super.initState();
    if (widget.readEntries == null) {
      _logger = ref.read(appLoggerProvider);
      _changes = _logger?.fileOutput?.changes.listen((_) {
        // Группируем события, чтобы при серии ошибок не перечитывать
        // архив по одному разу на каждое сообщение.
        _timer ??= Timer(const Duration(milliseconds: 600), reload);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final labels = AppLocalizations.of(context);
    if (labels == _labels) return;
    _labels = labels;
    entries = load(labels);
  }

  @override
  void dispose() {
    unawaited(_changes?.cancel());
    _timer?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<List<String>> load(AppLocalizations labels) async {
    final files = _logger?.fileOutput;
    if (widget.tunnelOnly) {
      final read = widget.readEntries;
      final events = read != null
          ? (await read()).map(TunnelEvent.parse).whereType<TunnelEvent>()
          : await files?.readTunnel() ?? const <TunnelEvent>[];
      return [for (final event in events) _tunnelLine(labels, event)];
    }
    if (widget.readEntries case final read?) {
      return (await read()).map(SecretRedactor.redact).toList();
    }
    return files == null ? [] : await files.readEntries();
  }

  void reload() {
    _timer?.cancel();
    _timer = null;
    if (!mounted) return;
    final next = load(_labels!);
    setState(() {
      entries = next;
    });
  }

  Future<void> _configure() async {
    final logger = _logger;
    final output = logger?.fileOutput;
    if (preparing || logger == null || output == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final selected = await editLogSettings(
      context,
      LogSettings(level: logger.minimumLevel, retention: output.retention),
    );
    if (!mounted || selected == null) return;
    if (selected.retention.shorterThan(output.retention) &&
        !await confirmLogRemoval(context, clearAll: false)) {
      return;
    }
    if (!mounted) return;
    final db = ref.read(appDatabaseProvider);
    setState(() => preparing = true);
    try {
      await db.transaction(() async {
        await db.settingsDao.put(LogSettings.levelKey, selected.level.name);
        await db.settingsDao.put(
          LogSettings.retentionKey,
          selected.retention.name,
        );
      });
      // Запрет записи действует и у уже подключённых обработчиков ошибок.
      logger.minimumLevel = selected.level;
      if (output.retention != selected.retention) {
        await output.setRetention(selected.retention);
      }
    } on Object {
      if (mounted) {
        notice(
          context,
          AppLocalizations.of(context).storageFailed,
          kind: NoticeKind.error,
        );
      }
    } finally {
      preparing = false;
      reload();
    }
  }

  Future<void> _clear() async {
    final output = _logger?.fileOutput;
    if (preparing || output == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!await confirmLogRemoval(
          context,
          clearAll: true,
          tunnelOnly: widget.tunnelOnly,
        ) ||
        !mounted) {
      return;
    }
    setState(() => preparing = true);
    try {
      if (widget.tunnelOnly) {
        await output.clearTunnel();
      } else {
        await output.clear();
      }
      if (!mounted) return;
      search.clear();
      query = '';
      level = '';
      notice(
        context,
        AppLocalizations.of(context).statsCleared,
        kind: NoticeKind.success,
      );
    } on Object {
      if (mounted) {
        notice(
          context,
          AppLocalizations.of(context).storageFailed,
          kind: NoticeKind.error,
        );
      }
    } finally {
      preparing = false;
      reload();
    }
  }

  Future<void> act(List<String> filtered, {required bool export}) async {
    if (preparing) return;
    final l = AppLocalizations.of(context);
    setState(() => preparing = true);
    try {
      // Фиксируем именно этот набор. Обновление журнала и смена
      // фильтра не могут подменить данные после просмотра.
      final small =
          filtered.length <= 20 && filtered.every((line) => line.length < 1024);
      final report = small
          ? prepareLogReport(filtered)
          : await compute(prepareLogReport, filtered);
      if (!mounted) return;
      FocusManager.instance.primaryFocus?.unfocus();
      final approved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => _ReportView(report, export: export)),
      );
      if (approved != true || !mounted) return;
      final text = report.join('\n');
      if (export) {
        final path = await FilePicker.saveFile(
          fileName: widget.tunnelOnly ? 'pvpnass-tunnel.log' : 'pvpnass.log',
          bytes: utf8.encode(text),
        );
        if (path == null) return;
      } else {
        await Clipboard.setData(ClipboardData(text: text));
      }
      if (mounted) {
        notice(
          context,
          export ? l.fileSaved : l.copiedNotice,
          kind: NoticeKind.success,
        );
      }
    } on Object {
      if (mounted) {
        notice(context, l.storageFailed, kind: NoticeKind.error);
      }
    } finally {
      if (mounted) setState(() => preparing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final logger = _logger;
    final output = logger?.fileOutput;
    return FutureBuilder(
      future: entries,
      builder: (context, snapshot) {
        final rows = snapshot.data ?? const <String>[];
        final needle = query.trim().toLowerCase();
        final filtered = rows
            .where(
              (s) =>
                  (level.isEmpty ||
                      s.startsWith(
                        ' $level ',
                        s.indexOf(' ').clamp(0, s.length),
                      )) &&
                  (needle.isEmpty || s.toLowerCase().contains(needle)),
            )
            .toList(growable: false);
        final canReport =
            filtered.isNotEmpty &&
            !preparing &&
            snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError;
        return DiagnosticsPage(
          title: widget.tunnelOnly ? l.statsTunnelTitle : l.logsTitle,
          action: PressFeedback(
            child: Frost(
              radius: 24,
              child: IconButton(
                tooltip: l.refreshAction,
                icon: const Icon(Icons.refresh_rounded),
                onPressed: preparing ? null : reload,
              ),
            ),
          ),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              sliver: SliverToBoxAdapter(
                child: Frost(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.tunnelOnly) ...[
                        Text(
                          l.statsTunnelScope,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (logger != null && output != null) ...[
                        InkWell(
                          key: const Key('log-settings'),
                          onTap: preparing ? null : _configure,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                const GlassGlyph(Icons.tune_rounded),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l.statsSettings,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      Text(
                                        [
                                          if (logger.minimumLevel ==
                                              Level.debug)
                                            l.logAll
                                          else
                                            recordingLabel(
                                              l,
                                              logger.minimumLevel,
                                            ),
                                          retentionLabel(l, output.retention),
                                        ].join(' · '),
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded),
                              ],
                            ),
                          ),
                        ),
                        if (logger.minimumLevel == Level.off)
                          Text(
                            l.statsRecordingOff,
                            style: theme.textTheme.bodySmall,
                          ),
                        const SizedBox(height: 12),
                      ],
                      TextField(
                        controller: search,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search_rounded),
                          labelText: l.logsSearch,
                          filled: true,
                          fillColor: theme.colorScheme.onSurface.withValues(
                            alpha: .045,
                          ),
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
                      const SizedBox(height: 12),
                      Text(
                        l.statsLogFilters,
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final (k, t) in [
                            ('', l.logAll),
                            if (!widget.tunnelOnly) ('DEBUG', l.logDebug),
                            ('INFO', l.logInfo),
                            ('WARN', l.logWarn),
                            ('ERROR', l.logError),
                          ])
                            diagnosticChoice(
                              context,
                              key: Key('log-filter-$k'),
                              label: t,
                              selected: level == k,
                              choose: () => setState(() => level = k),
                            ),
                        ],
                      ),
                      const Divider(height: 18),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          Text(
                            l.statsCount(filtered.length, rows.length),
                            style: theme.textTheme.bodySmall,
                          ),
                          Wrap(
                            children: [
                              IconButton(
                                key: const Key('copy-logs'),
                                onPressed: canReport
                                    ? () => act(filtered, export: false)
                                    : null,
                                icon: const Icon(Icons.copy_rounded),
                                tooltip: l.copyAction,
                              ),
                              IconButton(
                                key: const Key('export-logs'),
                                onPressed: canReport
                                    ? () => act(filtered, export: true)
                                    : null,
                                icon: const Icon(Icons.save_alt_rounded),
                                tooltip: l.logsExport,
                              ),
                              if (output != null)
                                IconButton(
                                  key: const Key('clear-logs'),
                                  onPressed:
                                      preparing ||
                                          (!snapshot.hasError && rows.isEmpty)
                                      ? null
                                      : _clear,
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                  ),
                                  tooltip: l.statsClear,
                                ),
                            ],
                          ),
                        ],
                      ),
                      if (preparing ||
                          snapshot.connectionState == ConnectionState.waiting)
                        const LinearProgressIndicator(),
                    ],
                  ),
                ),
              ),
            ),
            if (snapshot.hasError ||
                (filtered.isEmpty &&
                    snapshot.connectionState == ConnectionState.done))
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    snapshot.hasError
                        ? l.storageFailed
                        : rows.isEmpty
                        ? l.logsEmpty
                        : l.logsNoMatches,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              _entries(filtered),
          ],
        );
      },
    );
  }
}

// Документ для просмотра и экспорта строится заново из перечислений.
// Даже для старой версии журнала ни одна произвольная строка не попадёт
// в отчёт о работе туннеля.
String _tunnelLine(AppLocalizations l, TunnelEvent event) {
  final message = switch (event.step) {
    TunnelStep.connecting => l.statusBusy,
    TunnelStep.connected => l.statusOn,
    TunnelStep.recovering => l.statsTunnelRecovery,
    TunnelStep.waiting => l.statsTunnelWaiting,
    TunnelStep.response => l.statsTunnelResponse,
    TunnelStep.disconnecting => l.statusStopping,
    TunnelStep.disconnected => l.statusOff,
    TunnelStep.error => vpnErrorText(
      l,
      event.error,
      event.android
          ? 'android'
          : event.linux
          ? 'linux'
          : null,
    ),
  };
  final level = switch (event.step.level) {
    Level.warning => 'WARN',
    Level.error => 'ERROR',
    _ => 'INFO',
  };
  return '${event.time.toIso8601String()} $level $message';
}

Widget _entries(List<String> rows, {bool preview = false}) =>
    SliverList.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final theme = Theme.of(context);
        final style = theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface,
          height: 1.5,
        );
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
          child: Frost(
            flat: true,
            row: true,
            radius: 15,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            // В предпросмотре показываем точный текст будущего файла.
            child: preview
                ? SelectableText(rows[index], style: style)
                : _Entry(rows[index], style),
          ),
        );
      },
    );

class _Entry extends StatelessWidget {
  const _Entry(this.row, this.style);
  final String row;
  final TextStyle? style;
  static final _header = RegExp('^([^ ]{19,32}) (INFO|WARN|ERROR|DEBUG) +');

  @override
  Widget build(BuildContext context) {
    final header = _header.firstMatch(row);
    final time = header == null
        ? null
        : DateTime.tryParse(header[1]!)?.toLocal();
    if (header == null || time == null) {
      return SelectableText(row, style: style);
    }
    final colors = Theme.of(context).colorScheme;
    final level = header[2]!;
    final (icon, color) = switch (level) {
      'ERROR' => (Icons.error_outline_rounded, colors.error),
      'WARN' => (Icons.warning_amber_rounded, colors.secondary),
      'DEBUG' => (Icons.bug_report_outlined, colors.onSurfaceVariant),
      _ => (Icons.info_outline_rounded, colors.onSurfaceVariant),
    };
    final when = [
      MaterialLocalizations.of(context).formatCompactDate(time),
      time.toIso8601String().substring(11, 23),
    ].join(' ');
    final label = Theme.of(context).textTheme.labelSmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 5),
                Text(level, style: label?.copyWith(color: color)),
              ],
            ),
            Text(
              when,
              style: label?.copyWith(
                color: colors.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SelectableText(row.substring(header.end), style: style),
      ],
    );
  }
}

class _ReportView extends StatelessWidget {
  const _ReportView(this.rows, {required this.export});
  final List<String> rows;
  final bool export;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DiagnosticsPage(
      title: l.logsPreview,
      onBack: () => Navigator.pop(context, false),
      footer: Padding(
        padding: const EdgeInsets.all(12),
        child: FilledButton.icon(
          key: const Key('confirm-report'),
          onPressed: () => Navigator.pop(context, true),
          icon: Icon(export ? Icons.save_alt : Icons.copy),
          label: Text(export ? l.logsExport : l.copyAction),
        ),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Text(l.logsReview),
          ),
        ),
        _entries(rows, preview: true),
      ],
    );
  }
}
