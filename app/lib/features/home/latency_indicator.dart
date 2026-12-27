import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/automatic_choice.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';

enum LatencyStatus { empty, checking, reachable, failed, stale }

bool isEstimatedSample(WidgetRef ref, ServerNodeRow row) {
  if (row.lastDelayAt == null || (row.lastDelayMs ?? 0) <= 0) return false;
  final engine = ref.read(vpnEngineProvider);
  // Важен способ, которым измерена эта строка. Текущее значение
  // переключателя само по себе не подтверждает происхождение числа.
  return engine is AndroidVpnEngine && engine.isHttpEstimate(row);
}

/// Положительный ответ даже с большой задержкой означает доступность.
/// У неудачной пробы есть дата, у непроверенной строки её нет.
class LatencySample {
  const LatencySample(
    this.ms,
    this.at, {
    this.testing = false,
    this.estimated = false,
  });

  final int? ms;
  final DateTime? at;
  final bool testing;
  final bool estimated;

  /// Оценка относится только к видимым цифрам свежего ответа. Нулевое
  /// время не показываем даже при округлении самой короткой пробы.
  int? estimateFor(LatencyStatus state) {
    final raw = ms;
    if (!estimated ||
        state != LatencyStatus.reachable ||
        at == null ||
        raw == null ||
        raw <= 0) {
      return null;
    }
    return (raw / 3.3).round().clamp(1, raw);
  }

  LatencyStatus status(DateTime now) {
    if (testing) return LatencyStatus.checking;
    if (at != null && !AutomaticChoice.recent(at, now)) {
      return LatencyStatus.stale;
    }
    // Демонстрационные числа в настройках и студии не получают выдуманную дату.
    if ((ms ?? 0) > 0) return LatencyStatus.reachable;
    return at == null ? LatencyStatus.empty : LatencyStatus.failed;
  }

  String clock({bool seconds = false}) {
    final local = at!.toLocal();
    return [
      local.hour,
      local.minute,
      if (seconds) local.second,
    ].map((v) => '$v'.padLeft(2, '0')).join(':');
  }

  String describe(BuildContext context, LatencyStatus state) {
    final l = AppLocalizations.of(context);
    if (state == LatencyStatus.empty) return l.pingV2Unmeasured;
    if (state == LatencyStatus.checking) return l.pingRunning;
    final estimate = estimateFor(state);
    return [
      if (state == LatencyStatus.stale) l.pingV2Stale,
      if ((ms ?? 0) > 0) ...[
        if (state == LatencyStatus.reachable) l.pingV2Reachable,
        if (estimate == null)
          l.delayValue(ms!)
        else
          l.pingEstimateDetails(
            l.pingEstimateValue(estimate),
            l.delayValue(ms!),
          ),
      ] else
        l.pingV2Unreachable,
      if (at != null)
        l.pingV2At(
          MaterialLocalizations.of(context).formatShortDate(at!.toLocal()),
          clock(seconds: true),
        ),
    ].join(' · ');
  }
}

Color _signal(ThemeData theme) => theme.brightness == Brightness.dark
    ? PvColors.signal
    : PvLightColors.signal;

Widget _icon(ThemeData theme, LatencyStatus state) {
  final colors = theme.colorScheme;
  final (icon, tint) = switch (state) {
    LatencyStatus.reachable => (Icons.check_rounded, _signal(theme)),
    LatencyStatus.failed => (Icons.priority_high_rounded, colors.error),
    LatencyStatus.stale => (Icons.schedule_rounded, colors.onSurfaceVariant),
    LatencyStatus.checking => (Icons.hourglass_top_rounded, colors.secondary),
    LatencyStatus.empty => (Icons.remove_rounded, colors.onSurfaceVariant),
  };
  return Icon(icon, size: 18, color: tint);
}

/// Легенда показывает все исходы, включая отрицательный. Даты в примере
/// не придумываем и никаких запросов к серверам здесь не выполняем.
class LatencyLegend extends StatelessWidget {
  const LatencyLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        for (final (state, label) in [
          (LatencyStatus.reachable, l.pingV2Reachable),
          (LatencyStatus.failed, l.pingV2Unreachable),
          (LatencyStatus.stale, l.pingV2Stale),
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _icon(theme, state),
              const SizedBox(width: 4),
              Flexible(child: Text(label, style: theme.textTheme.bodySmall)),
            ],
          ),
      ],
    );
  }
}

/// Даже при выборе точки TalkBack читает точное время ответа.
class LatencyIndicator extends ConsumerWidget {
  const LatencyIndicator(
    this.ms, {
    this.lastDelayAt,
    this.testing = false,
    this.estimated = false,
    this.longPress = false,
    this.label,
    this.style,
    this.preview,
    this.subscriptionId,
    super.key,
  });
  final int? subscriptionId;
  final int? ms;
  final DateTime? lastDelayAt;
  final bool testing;
  final bool estimated;
  final bool longPress;
  final String? label;
  final TextStyle? style;
  final String? preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final mode =
        preview ?? homeOption(ref, ProbeSettings.display, subscriptionId);
    final sample = LatencySample(
      ms,
      lastDelayAt,
      testing: testing,
      estimated: estimated,
    );
    final state = sample.status(DateTime.now());
    final measured = !testing && lastDelayAt != null;
    final showTime =
        measured &&
        homeOption(ref, ProbeSettings.showTime, subscriptionId) == 'on';
    final value = ms ?? 0;
    final l = AppLocalizations.of(context);
    final Widget body;
    if (mode == 'check' || state != LatencyStatus.reachable) {
      body = _icon(theme, state);
    } else {
      final estimate = sample.estimateFor(state);
      body = _positive(
        theme,
        mode,
        value,
        estimate == null ? l.delayValue(value) : l.pingEstimateValue(estimate),
      );
    }
    final description = sample.describe(context, state);
    final content = Semantics(
      label: [?label, description].join(' · '),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: !showTime
            ? body
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  body,
                  Text(
                    sample.clock(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
      ),
    );
    // В списке эти жесты уже открывают меню сервера с этой же сводкой.
    // В карточке показываем её только по запросу, без всплытия при наведении.
    if (!measured || !longPress) return content;
    void show() => notice(
      context,
      sample.describe(context, sample.status(DateTime.now())),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: show,
      onSecondaryTap: show,
      child: content,
    );
  }

  Widget _positive(ThemeData theme, String? mode, int value, String text) {
    if (mode != 'both' && mode != 'bars' && mode != 'dot') {
      return Text(text, style: style, textAlign: TextAlign.center);
    }
    final strength = value < 80
        ? 4
        : value < 150
        ? 3
        : value < 300
        ? 2
        : 1;
    final tint = strength >= 3
        ? _signal(theme)
        : strength == 2
        ? theme.colorScheme.secondary
        : theme.colorScheme.error;
    if (mode == 'dot') {
      return Icon(Icons.circle_rounded, size: 12, color: tint);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 4; i++)
              Container(
                width: 3,
                height: 5 + i * 3,
                margin: const EdgeInsets.symmetric(horizontal: 1),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(1.5),
                  color: i < strength
                      ? tint
                      : theme.colorScheme.onSurface.withValues(alpha: .2),
                ),
              ),
          ],
        ),
        if (mode == 'both') ...[
          const SizedBox(width: 4),
          Text(text, style: style),
        ],
      ],
    );
  }
}
