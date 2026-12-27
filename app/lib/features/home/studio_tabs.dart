import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/frost.dart';

/// Все вкладки видны без бокового жеста. На узком экране или при крупных
/// подписях они занимают два ряда. Порядок обхода с клавиатуры не меняется.
class StudioTabs extends StatelessWidget {
  const StudioTabs({
    required this.selected,
    required this.labels,
    required this.select,
    super.key,
  });
  final int selected;
  final List<String> labels;
  final ValueChanged<int> select;
  static const _order = [0, 3, 5, 4, 1, 2];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.colorScheme;
    final motion = !MediaQuery.disableAnimationsOf(context);
    return Frost(
      padding: const EdgeInsets.all(4),
      child: LayoutBuilder(
        builder: (_, box) {
          final scale = MediaQuery.textScalerOf(context);
          final cols = box.maxWidth >= scale.scale(58) * _order.length ? 6 : 3;
          final rows = _order.length ~/ cols;
          final at = _order.indexOf(selected);
          final height = scale.scale(16).clamp(28, 52).toDouble() + 20;
          final width = box.maxWidth / cols;
          return SizedBox(
            height: height * rows,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedAlign(
                  alignment: AlignmentDirectional(
                    2 * (at % cols) / (cols - 1) - 1,
                    rows == 1 ? 0 : (at < cols ? -1 : 1),
                  ),
                  curve: Curves.easeOutCubic,
                  duration: motion ? PvDurations.selection : Duration.zero,
                  child: Container(
                    width: width,
                    height: height,
                    decoration: BoxDecoration(
                      color: Color.alphaBlend(
                        palette.secondary.withValues(alpha: .22),
                        palette.surface,
                      ),
                      border: Border.all(
                        color: palette.secondary.withValues(alpha: .55),
                      ),
                      borderRadius: BorderRadius.circular(PvRadii.lg),
                    ),
                  ),
                ),
                Theme(
                  data: theme.copyWith(canvasColor: Colors.transparent),
                  child: Wrap(
                    children: [
                      for (final i in _order)
                        SizedBox(
                          width: width,
                          height: height,
                          child: ChoiceChip(
                            key: ValueKey('theme-tab-$i'),
                            selected: selected == i,
                            onSelected: (_) => select(i),
                            showCheckmark: false,
                            padding: EdgeInsets.zero,
                            labelPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                            ),
                            side: BorderSide.none,
                            color: const WidgetStatePropertyAll(
                              Colors.transparent,
                            ),
                            label: SizedBox(
                              width: width - 8,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  labels[i],
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontSize: width < 72 ? 13 : 14,
                                    color: palette.onSurface,
                                    fontWeight: selected == i
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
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
