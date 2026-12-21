import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/features/home/latency_indicator.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

/// Показываем результат последней завершённой пробы. Строка не исчезает
/// из-под пальца, пока пользователь ждёт ответ на повторную проверку.
enum LatencyFilter {
  all(null),
  reachable(LatencyStatus.reachable),
  failed(LatencyStatus.failed),
  empty(LatencyStatus.empty),
  stale(LatencyStatus.stale);

  LatencyFilter(this.status);
  final LatencyStatus? status;

  String label(AppLocalizations l) => switch (this) {
    all => l.pingV2FilterAll,
    reachable => l.pingV2Reachable,
    failed => l.pingV2Unreachable,
    empty => l.pingV2Unmeasured,
    stale => l.pingV2Stale,
  };

  bool matches(int? delay, DateTime? at, DateTime now) =>
      this == all || LatencySample(delay, at).status(now) == status;
}

class LatencyFilterButton extends StatelessWidget {
  const LatencyFilterButton({
    required this.filter,
    required this.onChanged,
    super.key,
  });
  final LatencyFilter filter;
  final ValueChanged<LatencyFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SurfaceMenuButton<LatencyFilter>(
      key: const Key('latency-filter'),
      icon: Icon(
        Icons.tune_rounded,
        size: 20,
        color: filter == LatencyFilter.all
            ? null
            : Theme.of(context).colorScheme.secondary,
        semanticLabel: l.pingV2Filter,
      ),
      initialValue: filter,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final item in LatencyFilter.values)
          CheckedPopupMenuItem(
            key: ValueKey('latency-filter-${item.name}'),
            value: item,
            checked: item == filter,
            child: Text(item.label(l)),
          ),
      ],
    );
  }
}
