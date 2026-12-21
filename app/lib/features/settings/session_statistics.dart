import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/diagnostics_page.dart';
import 'package:pvpnass/features/settings/session_timeline.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';

class SessionStatistics extends ConsumerWidget {
  const SessionStatistics({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final timeline = ref.watch(sessionTimelineProvider);
    final session =
        ref.watch(sessionProvider).value ??
        ref.watch(vpnEngineProvider).current;
    final started = timeline.startedAt;
    final mat = MaterialLocalizations.of(context);
    final format = NumberFormat(
      '0.##',
      Localizations.localeOf(context).toLanguageTag(),
    );
    final units = l.trafficUnits.split(' ');
    String size(int? bytes) {
      if (bytes == null || bytes < 0) return l.statsNoData;
      var value = bytes.toDouble();
      var i = 0;
      while (value >= 1024 && i < units.length - 1) {
        value /= 1024;
        i++;
      }
      return '${format.format(value)} ${units[i]}';
    }

    return DiagnosticsPage(
      title: l.statsTitle,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          sliver: SliverList.list(
            children: [
              if (started == null)
                Frost(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 32,
                  ),
                  child: Column(
                    children: [
                      const GlassGlyph(Icons.insights_rounded),
                      const SizedBox(height: 12),
                      Text(
                        switch (session.phase) {
                          VpnPhase.connecting => l.statusBusy,
                          VpnPhase.disconnecting => l.statusStopping,
                          VpnPhase.error => l.statusFailed,
                          _ => l.statusOff,
                        },
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(l.statsInactive, textAlign: TextAlign.center),
                    ],
                  ),
                )
              else ...[
                if (session.phase == VpnPhase.connecting)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(l.statusBusy, textAlign: TextAlign.center),
                  ),
                Frost(
                  padding: const EdgeInsets.all(18),
                  child: _Pair(
                    first: _Value(
                      l.statsDuration,
                      _duration(session.seconds),
                      icon: Icons.timer_outlined,
                    ),
                    second: _Value(
                      l.statsStart,
                      [
                        mat.formatCompactDate(started),
                        mat
                            .formatTimeOfDay(
                              TimeOfDay.fromDateTime(started),
                              alwaysUse24HourFormat:
                                  MediaQuery.alwaysUse24HourFormatOf(context),
                            )
                            .replaceAll(' ', '\u00a0'),
                      ].join(' '),
                      icon: Icons.schedule_rounded,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _RatePanel(
                  key: ValueKey(started),
                  timeline: timeline,
                  session: session,
                ),
                const SizedBox(height: 12),
                Frost(
                  padding: const EdgeInsets.all(18),
                  child: _Pair(
                    first: _Value(
                      l.downloadLabel,
                      size(session.receivedBytes),
                      icon: Icons.south_rounded,
                    ),
                    second: _Value(
                      l.uploadLabel,
                      size(session.sentBytes),
                      icon: Icons.north_rounded,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 14, 8, 0),
                child: Text(
                  l.statsLocal,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _duration(int seconds) => [
  seconds ~/ 3600,
  seconds ~/ 60 % 60,
  seconds % 60,
].map((n) => n.toString().padLeft(2, '0')).join(':');

class _Pair extends StatelessWidget {
  const _Pair({required this.first, required this.second});
  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (box.maxWidth < 19 * MediaQuery.textScalerOf(context).scale(16)) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, const SizedBox(height: 14), second],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: 14),
          Expanded(child: second),
        ],
      );
    },
  );
}

class _Value extends StatelessWidget {
  const _Value(this.label, this.value, {required this.icon, this.color});
  final String label;
  final String value;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: color ?? theme.colorScheme.secondary),
            const SizedBox(width: 6),
            Expanded(child: Text(label, style: theme.textTheme.labelLarge)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _RatePanel extends StatefulWidget {
  const _RatePanel({required this.timeline, required this.session, super.key});
  final SessionTimeline timeline;
  final VpnSession session;

  @override
  State<_RatePanel> createState() => _RatePanelState();
}

class _RatePanelState extends State<_RatePanel> {
  int _minutes = 1;
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final down = theme.colorScheme.secondary;
    final up = theme.colorScheme.onSurface;
    final session = widget.session;
    final samples = widget.timeline.window(_minutes * 60);
    final selectedIndex = samples.indexWhere((p) => p.second == _selected);
    final selected = selectedIndex < 0 ? null : samples[selectedIndex];
    final newest = session.seconds;
    final first = math.max(0, newest - _minutes * 60);
    final peak = samples.fold(0, (m, s) => math.max(m, math.max(s.down, s.up)));
    final format = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    String rate(int? value) => value == null
        ? l.statsNoData
        : '${format.format(value)} ${l.speedUnit}';
    final available =
        session.phase == VpnPhase.connected && session.hasRateSample;
    final received = available ? session.downloadKiB : null;
    final sent = available ? session.uploadKiB : null;
    return Frost(
      highlight: true,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.statsActivity, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final m in [1, 5, 15])
                diagnosticChoice(
                  context,
                  key: Key('stats-period-$m'),
                  label: l.statsMinutes(m),
                  selected: _minutes == m,
                  choose: () => setState(() {
                    _minutes = m;
                    _selected = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _Pair(
            first: _Value(
              l.downloadLabel,
              rate(selected?.down ?? received),
              icon: Icons.south_rounded,
              color: down,
            ),
            second: _Value(
              l.uploadLabel,
              rate(selected?.up ?? sent),
              icon: Icons.north_rounded,
              color: up,
            ),
          ),
          if (samples.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(rate(peak), style: theme.textTheme.bodySmall),
            LayoutBuilder(
              builder: (context, box) {
                void inspect(double x) {
                  final along = (x - 5) / math.max(1.0, box.maxWidth - 10);
                  final time = first + (newest - first) * along.clamp(0, 1);
                  final nearest = samples.reduce(
                    (a, b) => (a.second - time).abs() <= (b.second - time).abs()
                        ? a
                        : b,
                  );
                  if (_selected != nearest.second) {
                    setState(() => _selected = nearest.second);
                  }
                }

                final index = selectedIndex < 0
                    ? samples.length - 1
                    : selectedIndex;
                String describe(int i) {
                  final s = samples[i];
                  return [
                    _duration(s.second),
                    '${l.downloadLabel} ${rate(s.down)}',
                    '${l.uploadLabel} ${rate(s.up)}',
                  ].join(' · ');
                }

                void choose(int i) => setState(() {
                  _selected = samples[i].second;
                });
                return Semantics(
                  label: l.statsActivity,
                  value: describe(index),
                  decreasedValue: index > 0 ? describe(index - 1) : null,
                  increasedValue: index + 1 < samples.length
                      ? describe(index + 1)
                      : null,
                  onDecrease: index > 0 ? () => choose(index - 1) : null,
                  onIncrease: index + 1 < samples.length
                      ? () => choose(index + 1)
                      : null,
                  child: GestureDetector(
                    key: const Key('stats-graph'),
                    excludeFromSemantics: true,
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) => inspect(d.localPosition.dx),
                    onHorizontalDragUpdate: (d) => inspect(d.localPosition.dx),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: Size(box.maxWidth, 126),
                        painter: _RatePainter(
                          samples: samples,
                          first: first,
                          last: newest,
                          peak: math.max(1, peak),
                          selected: selected,
                          downColor: down,
                          upColor: up,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              children: [
                Text(_duration(first), style: theme.textTheme.bodySmall),
                Text(l.statsCurrent, style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 12),
            if (selected == null)
              Text(l.statsChartHint, style: theme.textTheme.bodySmall)
            else
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(
                    _duration(selected.second),
                    key: const Key('stats-point'),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _selected = null),
                    child: Text(l.statsResetPoint),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

class _RatePainter extends CustomPainter {
  const _RatePainter({
    required this.samples,
    required this.first,
    required this.last,
    required this.peak,
    required this.selected,
    required this.downColor,
    required this.upColor,
  });
  final List<RateSample> samples;
  final int first;
  final int last;
  final int peak;
  final RateSample? selected;
  final Color downColor;
  final Color upColor;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = upColor.withValues(alpha: .13);
    final w = size.width - 10;
    final h = size.height - 14;
    if (w <= 0 || h <= 0) return;
    for (var i = 0; i <= 4; i++) {
      final y = 7 + h * i / 4;
      canvas.drawLine(Offset(5, y), Offset(w + 5, y), grid);
    }
    double x(int t) =>
        last == first ? w + 5 : 5 + w * (t - first) / (last - first);
    double y(int rate) => 7 + h * (1 - rate / peak);
    if (selected case final s?) {
      canvas.drawLine(
        Offset(x(s.second), 2),
        Offset(x(s.second), size.height - 2),
        Paint()..color = upColor.withValues(alpha: .5),
      );
    }
    void plot(Color color, int Function(RateSample) value, double stroke) {
      final path = Path();
      final dot = Paint()..color = color;
      int? previous;
      for (final sample in samples) {
        final px = x(sample.second);
        final py = y(value(sample));
        if (previous == null || sample.gap || sample.second - previous > 4) {
          // После сна нет показаний. Не соединяем края пробела линией.
          path.moveTo(px, py);
          canvas.drawCircle(Offset(px, py), 1.8, dot);
        } else {
          path.lineTo(px, py);
        }
        previous = sample.second;
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke,
      );
      final mark = selected ?? samples.last;
      canvas.drawCircle(
        Offset(x(mark.second), y(value(mark))),
        stroke + 1,
        dot,
      );
    }

    plot(downColor, (s) => s.down, 3.2);
    plot(upColor, (s) => s.up, 1.55);
  }

  @override
  bool shouldRepaint(_RatePainter oldDelegate) =>
      oldDelegate.samples != samples ||
      oldDelegate.selected != selected ||
      oldDelegate.first != first ||
      oldDelegate.last != last ||
      oldDelegate.downColor != downColor ||
      oldDelegate.upColor != upColor;
}
