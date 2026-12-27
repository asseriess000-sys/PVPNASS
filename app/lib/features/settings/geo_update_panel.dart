import 'dart:async';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/settings/geo_data.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

String geoVersionLabel(String tag, String locale) =>
    DateFormat.yMd(locale).add_Hms().format(geoReleaseDate(tag)!.toLocal());

const _days = [0, 1, 3, 7, 30];

String _period(AppLocalizations l, int days) => switch (days) {
  0 => l.geoScheduleOff,
  1 => l.geoScheduleDay,
  3 => l.geoScheduleThree,
  7 => l.geoScheduleWeek,
  30 => l.geoScheduleMonth,
  _ => throw const FormatException(),
};

String? _result(AppLocalizations l, String? code) => switch (code) {
  null => null,
  'saved' => l.geoOnlineSaved,
  'current' => l.geoOnlineCurrent,
  'cancel' => l.geoOnlineCancelled,
  'invalid' => l.geoOnlineInvalid,
  'incompatible' => l.geoOnlineIncompatible,
  'storage' => l.geoOnlineStorage,
  'busy' || 'stale' => l.geoOnlineBusy,
  'schedule' => l.geoScheduleError,
  _ => l.geoOnlineNetwork,
};

final class _Selection {
  const _Selection({
    required this.pending,
    required this.fallback,
    required this.days,
    required this.compact,
    required this.running,
    this.selected,
    this.previous,
    this.offer,
    this.bytes,
    this.attempt,
    this.result,
  });

  factory _Selection.read(Map<String, Object?>? raw) {
    if (raw == null) throw const FormatException();
    String? tag(String key) {
      final value = raw[key];
      if (value == null) return null;
      if (geoReleaseDate(value) == null) throw const FormatException();
      return value as String;
    }

    final selected = tag('selected');
    final previous = tag('previous');
    final candidate = tag('tag');
    final bytes = raw['bytes'];
    final pending = raw['pending'];
    final fallback = raw['fallback'];
    final available = raw['available'];
    final days = raw['days'];
    final compact = raw['compact'];
    final attempt = raw['attempt'];
    final result = raw['result'];
    if (pending is! bool ||
        fallback is! bool ||
        available is! bool ||
        compact is! bool ||
        days != null && (days is! int || !_days.contains(days)) ||
        (attempt == null) != (result == null) ||
        attempt != null &&
            (attempt is! int || attempt <= 0 || attempt > 253402300799999) ||
        result != null && result is! String ||
        previous != null &&
            (selected == null || previous.compareTo(selected) >= 0) ||
        available && (candidate == null || candidate == selected) ||
        (candidate == null) != (bytes == null) ||
        bytes != null &&
            (bytes is! int || bytes < 2 || bytes > 48 * 1024 * 1024)) {
      throw const FormatException();
    }
    return _Selection(
      days: days as int?,
      compact: compact,
      running: raw['running'] == true,
      attempt: attempt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(attempt as int),
      result: result as String?,
      selected: selected,
      previous: previous,
      pending: pending,
      fallback: fallback,
      offer: available ? candidate : null,
      bytes: bytes as int?,
    );
  }

  final String? selected;
  final String? previous;
  final bool pending;
  final bool fallback;
  final int? days;
  final bool compact;
  final bool running;
  final DateTime? attempt;
  final String? result;
  final String? offer;
  final int? bytes;
}

class GeoUpdatePanel extends StatefulWidget {
  const GeoUpdatePanel({required this.onChanged, super.key});
  final VoidCallback onChanged;

  @override
  State<GeoUpdatePanel> createState() => _GeoUpdatePanelState();
}

class _GeoUpdatePanelState extends State<GeoUpdatePanel> {
  static const _channel = MethodChannel('pvpnass/geo-updates');
  String? _action;
  String? _message;
  _Selection? _choice;
  Completer<Map<String, Object?>?>? _closed;

  @override
  void initState() {
    super.initState();
    // При открытии читаем только локальный выбор и состояние расписания.
    unawaited(_run('status'));
  }

  @override
  void dispose() {
    _closed?.complete();
    if (_action != null && _action != 'status') _cancel();
    super.dispose();
  }

  void _cancel() {
    // Окончательный статус вернёт исходная операция.
    _channel.invokeMethod<bool>('cancel').ignore();
  }

  Future<void> _run(String action, [Object? argument]) async {
    if (_action != null) return;
    setState(() {
      _action = action;
      _message = null;
    });
    String? message;
    final closed = _closed = Completer<Map<String, Object?>?>();
    try {
      final raw = await Future.any([
        _channel.invokeMapMethod<String, Object?>(action, argument),
        closed.future,
      ]).timeout(Duration(seconds: action == 'install' ? 190 : 50));
      if (!mounted) return;
      final data = _Selection.read(raw);
      _choice = data;
      if (action == 'check' && data.offer == null) message = 'current';
      if (argument is String) {
        message = 'saved';
        widget.onChanged();
      }
    } on TimeoutException {
      _cancel();
      message = 'network';
    } on PlatformException catch (error) {
      message = switch (error.code) {
        'invalid' ||
        'incompatible' ||
        'storage' ||
        'schedule' ||
        'busy' ||
        'stale' ||
        'cancel' => error.code,
        _ => 'network',
      };
    } on FormatException {
      message = 'invalid';
    } on Object {
      message = 'unavailable';
    } finally {
      _closed = null;
    }
    if (!mounted) return;
    setState(() {
      _message = message;
      _action = null;
    });
  }

  Future<void> _confirm(String action, String tag, String label) async {
    final l = AppLocalizations.of(context);
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => SurfaceAlert(
        title: Text(label),
        content: Text(
          action ==
                  'install' // i18n-ignore action identifier
              ? l.geoOnlineApprove
              : l.geoOnlineUndoHint,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('geo-online-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(label),
          ),
        ],
      ),
    );
    if (mounted && accepted == true) await _run(action, tag);
  }

  Future<void> _schedule(int selected) async {
    final l = AppLocalizations.of(context);
    final next = await showDialog<int>(
      context: context,
      builder: (context) => SurfaceAlert(
        title: Text(l.geoSchedule),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final days in _days)
              ListTile(
                key: Key('geo-days-$days'),
                contentPadding: EdgeInsets.zero,
                selected: days == selected,
                title: Text(_period(l, days)),
                trailing: days == selected
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.pop(context, days),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
        ],
      ),
    );
    if (!mounted || next == null || next == selected) return;
    if (next != 0) {
      final enable = await showDialog<bool>(
        context: context,
        builder: (context) => SurfaceAlert(
          title: Text(_period(l, next)),
          content: Text(l.geoSchedulePrompt),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              key: const Key('geo-schedule-accept'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.geoScheduleAccept),
            ),
          ],
        ),
      );
      if (!mounted || enable != true) return;
    }
    await _run('schedule', next);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final data = _choice;
    final selected = data?.selected;
    final offer = _message == null ? data?.offer : null;
    final message = _result(l, _message);
    final busy = _action != null;
    String version(String value) => geoVersionLabel(value, l.localeName);
    Widget note(String text, {bool warning = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: warning ? TextStyle(color: theme.colorScheme.error) : null,
      ),
    );
    return Frost(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OptionHelpLabel(
            title: l.geoOnlineTitle,
            message: l.geoOnlineHelp,
            style: theme.textTheme.titleMedium,
          ),
          note(l.geoOnlineSource),
          if (data != null)
            note(
              selected == null
                  ? l.geoOnlineBundled
                  : '${l.geoOnlineSelected} ${version(selected)}',
            ),
          if (data?.fallback == true) note(l.geoOnlineFallback, warning: true),
          if (data?.pending == true) note(l.geoOnlinePending),
          if (message != null)
            Semantics(
              liveRegion: true,
              child: note(
                message,
                warning: !const {
                  'current',
                  'saved',
                  'cancel',
                }.contains(_message),
              ),
            ),
          if (busy) ...[
            Semantics(
              liveRegion: true,
              child: note(switch (_action) {
                'check' => l.geoOnlineChecking,
                'install' => l.geoOnlineInstalling,
                _ => l.geoDataChecking,
              }),
            ),
            if (_action == 'check' || _action == 'install')
              OutlinedButton(
                key: const Key('geo-online-cancel'),
                onPressed: _cancel,
                child: Text(
                  MaterialLocalizations.of(context).cancelButtonLabel,
                ),
              ),
          ] else ...[
            if (offer != null) ...[
              note(
                '${l.geoOnlineOffered} ${version(offer)}\n${l.geoDataSize(NumberFormat.decimalPattern(l.localeName).format(data!.bytes))}',
              ),
              FilledButton(
                key: const Key('geo-online-install'),
                onPressed: () => _confirm('install', offer, l.geoOnlineInstall),
                child: Text(l.geoOnlineInstall),
              ),
              const SizedBox(height: 8),
            ],
            OutlinedButton(
              key: const Key('geo-online-check'),
              onPressed: () => _run(data == null ? 'status' : 'check'),
              child: Text(data == null ? l.refreshAction : l.geoOnlineCheck),
            ),
            if (selected != null) ...[
              if (data?.previous case final previous?) ...[
                const SizedBox(height: 12),
                note('${l.geoOnlinePrevious} ${version(previous)}'),
                OutlinedButton(
                  key: const Key('geo-online-restore'),
                  onPressed: () =>
                      _confirm('restore', selected, l.geoOnlineRestore),
                  child: Text(l.geoOnlineRestore),
                ),
              ],
              TextButton(
                key: const Key('geo-online-reset'),
                onPressed: () => _confirm('reset', selected, l.geoOnlineReset),
                child: Text(l.geoOnlineReset),
              ),
            ],
            if (data != null) ...[
              const Divider(height: 32),
              OptionHelpLabel(
                title: l.geoSchedule,
                message: l.geoScheduleHelp,
                style: theme.textTheme.titleMedium,
              ),
              if (data.days case final days?)
                OutlinedButton(
                  key: const Key('geo-schedule'),
                  onPressed: () => _schedule(days),
                  child: Text(_period(l, days)),
                )
              else
                note(l.geoScheduleError, warning: true),
              if (data.running) ...[
                note(l.geoScheduleBusy),
                TextButton(
                  onPressed: () => _run('status'),
                  child: Text(l.refreshAction),
                ),
              ] else if (data.attempt case final attempt?) ...[
                const SizedBox(height: 10),
                note(
                  '${l.geoScheduleLast}\n${DateFormat.yMd(l.localeName).add_Hm().format(attempt)}',
                ),
                note(
                  _result(l, data.result)!,
                  warning: !const {
                    'saved',
                    'current',
                    'cancel',
                  }.contains(data.result),
                ),
              ],
              const Divider(height: 32),
              OptionHelpLabel(
                title: l.geoAgent,
                message: l.geoAgentHelp,
                style: theme.textTheme.titleMedium,
              ),
              SwitchListTile(
                key: const Key('geo-agent'),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  data.compact ? 'PVPNASS/1' : 'PVPNASS/1 (android geodata)', // i18n-ignore literal HTTP User-Agent
                ),
                value: data.compact,
                onChanged: (value) => _run('agent', value),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
