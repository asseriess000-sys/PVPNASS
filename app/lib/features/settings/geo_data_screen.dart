import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/settings/geo_data.dart';
import 'package:pvpnass/domain/config/routing_geo_catalog.g.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/settings/about_panel.dart';
import 'package:pvpnass/features/settings/geo_update_panel.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

part 'geo_tag_finder.dart';

class GeoDataTile extends StatelessWidget {
  const GeoDataTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tile = ListTile(
      key: const Key('geo-data'),
      leading: const Icon(Icons.public_outlined),
      title: Text(l.geoDataTitle),
      subtitle: Text(l.geoDataSummary),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => const GeoDataScreen()),
      ),
    );
    if (!Platform.isAndroid) return tile;
    return OptionHelp(
      title: l.geoDataTitle,
      message: l.geoDataIntro,
      child: tile,
    );
  }
}

class GeoDataScreen extends StatefulWidget {
  const GeoDataScreen({super.key, this.check, this.android});
  final Stream<GeoReading> Function()? check;
  final bool? android;

  @override
  State<GeoDataScreen> createState() => _GeoDataScreenState();
}

class _GeoDataScreenState extends State<GeoDataScreen> {
  late final bool android = widget.android ?? Platform.isAndroid;
  late final List<GeoItem> files = GeoData.items(android: android);
  final Map<GeoItem, GeoReading> status = {};
  StreamSubscription<GeoReading>? subscription;
  int ticket = 0;
  bool running = false;
  bool stopped = false;
  bool stopping = false;

  void start() {
    if (running || stopping) return;
    final current = ++ticket;
    setState(() {
      running = true;
      stopped = false;
      status.clear();
    });
    final checks = widget.check ?? GeoData.check;
    void finish() {
      if (!mounted || current != ticket || !running) return;
      setState(() {
        for (final item in files) {
          if (!status.containsKey(item) ||
              status[item]!.health == GeoHealth.reading) {
            status[item] = GeoReading(item, GeoHealth.failed);
          }
        }
        running = false;
        subscription = null;
      });
    }

    try {
      subscription = checks().listen(
        (reading) {
          if (mounted && current == ticket && running) {
            setState(() => status[reading.item] = reading);
          }
        },
        onDone: finish,
        onError: (Object _) => finish(),
        cancelOnError: true,
      );
    } on Object {
      finish();
    }
  }

  Future<void> stop() async {
    if (!running || stopping) return;
    final current = ++ticket;
    final active = subscription;
    subscription = null;
    setState(() {
      running = false;
      stopped = true;
      stopping = true;
      status.removeWhere((_, value) => value.health == GeoHealth.reading);
    });
    await _release(active);
    if (mounted && ticket == current) setState(() => stopping = false);
  }

  static Future<void> _release(StreamSubscription<GeoReading>? active) async {
    try {
      await active?.cancel();
    } on Object {
      // Текущая проверка уже помечена устаревшей. Сбой канала при выходе
      // не должен помешать закрыть страницу или начать следующую проверку.
    }
  }

  @override
  void dispose() {
    ticket++;
    subscription?.cancel().ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final complete = status.length == files.length && !running && !stopped;
    final failed = status.values.any(
      (reading) =>
          reading.health == GeoHealth.failed ||
          reading.health == GeoHealth.mismatch,
    );
    int expected(GeoItem item) =>
        status[item]?.expectedBytes ?? item.database.bytes;
    final total = files.fold<int>(0, (n, item) => n + expected(item));
    final read = files.fold<double>(
      0,
      (n, item) => n + expected(item) * (status[item]?.fraction ?? 0),
    );
    final progress = (read / total).clamp(0.0, 1.0);
    final supported =
        Platform.isAndroid ||
        Platform.isWindows ||
        Platform.isLinux ||
        widget.check != null;
    final date = MaterialLocalizations.of(context)
        .formatCompactDate(DateTime.parse(geoCoreVerified));
    return _GeoPage(
      title: l.geoDataTitle,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 34),
        children: [
          Frost(
            padding: const EdgeInsets.all(16),
            highlight: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.geoDataVersion(geoCoreVersion, date),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(l.geoDataIntro),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('geo-find'),
                  onPressed: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const _TagFinder(pick: false),
                    ),
                  ),
                  icon: const Icon(Icons.manage_search_outlined),
                  label: Text(l.geoDataFind),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Frost(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.geoDataStatus, style: theme.textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(
                  android
                      ? l.geoOnlineCheckHint
                      : supported
                      ? l.geoDataCheckHint
                      : l.geoDataEmpty,
                ),
                const SizedBox(height: 12),
                if (running) ...[
                  LinearProgressIndicator(value: progress),
                  const SizedBox(height: 6),
                  Text(l.geoDataProgress((progress * 100).floor())),
                ] else if (stopped)
                  Text(l.geoDataStopped)
                else if (complete)
                  Text(l.geoDataComplete),
                if (failed)
                  Text(
                    l.geoDataWarning,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                if (supported)
                  FilledButton.icon(
                    key: const Key('geo-verify'),
                    icon: Icon(
                      running
                          ? Icons.stop_circle_outlined
                          : Icons.fact_check_outlined,
                    ),
                    label: Text(running ? l.geoDataCancel : l.geoDataCheck),
                    onPressed: stopping
                        ? null
                        : running
                        ? stop
                        : start,
                  ),
              ],
            ),
          ),
          for (final runtime in [false, if (android) true]) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 18, 8, 8),
              child: Text(
                runtime ? l.geoDataWorking : l.geoDataBundle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            Frost(
              child: Column(
                children: [
                  for (final file in files.where((e) => e.runtime == runtime))
                    _GeoRow(item: file, reading: status[file]),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Frost(
            child: ListTile(
              key: const Key('geo-updates'),
              title: Text(l.geoDataUpdates),
              subtitle: Text(android ? l.geoOnlineHint : l.geoDataUpdatesHint),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: android && (running || stopping)
                  ? null
                  : () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _GeoUpdates(
                          android: android,
                          onChanged: () {
                            if (mounted) {
                              setState(() {
                                status.clear();
                                stopped = false;
                              });
                            }
                          },
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GeoRow extends StatelessWidget {
  const _GeoRow({required this.item, required this.reading});
  final GeoItem item;
  final GeoReading? reading;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).languageCode,
    );
    final db = item.database;
    final current = reading;
    final (label, icon, error) = switch (current?.health) {
      GeoHealth.reading => (
        l.geoDataChecking,
        Icons.hourglass_top_rounded,
        false,
      ),
      GeoHealth.valid => (
        l.geoDataGood,
        Icons.check_circle_outline_rounded,
        false,
      ),
      GeoHealth.failed => (l.geoDataFailed, Icons.error_outline_rounded, true),
      GeoHealth.mismatch => (
        current?.tag == null ? l.geoDataInvalid : l.geoOnlineMismatch,
        Icons.warning_amber_rounded,
        true,
      ),
      GeoHealth.pending => (l.geoDataPending, Icons.schedule_rounded, false),
      null => (l.geoDataNotChecked, Icons.help_outline_rounded, false),
    };
    final tone = error ? theme.colorScheme.error : theme.colorScheme.secondary;
    final count = bundledRouteTags
        .where((tag) => tag.startsWith(db.prefix))
        .length;
    return ExpansionTile(
      key: PageStorageKey((db.file, item.runtime)),
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text(db.file),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (current?.tag case final tag?)
            Text(geoVersionLabel(tag, l.localeName)),
          if (!item.runtime || current != null)
            Text(
              l.geoDataSize(number.format(current?.expectedBytes ?? db.bytes)),
            ),
          if (!item.runtime) Text(l.geoDataCount(count)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: tone, size: 19),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  style: error ? TextStyle(color: tone) : null,
                ),
              ),
            ],
          ),
        ],
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        if (!item.runtime || current != null) ...[
          Text(l.geoDataExpected, style: theme.textTheme.labelLarge),
          // Позиция прокрутки текста и состояние раскрытия строки должны
          // попадать в разные ячейки PageStorage.
          SelectableText(
            current?.expectedSha ?? db.sha,
            key: const PageStorageKey('expected-sha'),
          ),
        ] else
          Text(l.geoDataCheckHint),
        if (current != null &&
            (current.health == GeoHealth.valid ||
                current.health == GeoHealth.mismatch)) ...[
          const SizedBox(height: 8),
          Text(l.geoDataCurrent(number.format(current.bytes))),
          if (current.sha case final digest?) ...[
            Text(l.geoDataActual, style: theme.textTheme.labelLarge),
            SelectableText(digest, key: const PageStorageKey('actual-sha')),
          ],
        ],
      ],
    );
  }
}

class _GeoUpdates extends StatelessWidget {
  const _GeoUpdates({required this.android, required this.onChanged});
  final bool android;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (!android) {
      return _GeoPage(
        title: l.geoDataUpdates,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l.geoDataHelp),
            const SizedBox(height: 12),
            const Frost(child: UpdatePanel()),
          ],
        ),
      );
    }
    return _GeoPage(
      title: l.geoDataUpdates,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GeoUpdatePanel(onChanged: onChanged),
            const SizedBox(height: 20),
            Text(l.geoOnlineApp),
            const SizedBox(height: 12),
            const Frost(child: UpdatePanel()),
          ],
        ),
      ),
    );
  }
}

class _GeoPage extends StatelessWidget {
  const _GeoPage({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: GlowBackground(
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: child,
          ),
        ),
      ),
    ),
  );
}
