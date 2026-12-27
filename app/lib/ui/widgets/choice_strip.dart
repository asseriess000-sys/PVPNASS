import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';

/// Одно выделение перемещается между вариантами. Когда надписи перестают
/// помещаться, сохраняем порядок фокуса и разрешаем две строки или столбец.
class ChoiceStrip<T extends Object> extends StatelessWidget {
  const ChoiceStrip({
    required this.options,
    required this.selected,
    required this.onChanged,
    this.controlKey,
    super.key,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final Key Function(T)? controlKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.colorScheme;
    final text = theme.textTheme.labelLarge!.copyWith(
      fontWeight: FontWeight.w600,
      height: 1.24,
      letterSpacing: 0,
    );
    final scale = MediaQuery.textScalerOf(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : PvDurations.selection;
    final active = BoxDecoration(
      color: palette.secondary,
      borderRadius: BorderRadius.circular(PvRadii.lg),
      boxShadow: [
        BoxShadow(
          color: palette.shadow.withValues(alpha: .08),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ],
    );
    final direction = Directionality.of(context);
    final children = options.entries.toList(growable: false);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          palette.onSurface.withValues(alpha: .055),
          palette.surface,
        ),
        borderRadius: BorderRadius.circular(PvRadii.panel),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: LayoutBuilder(
          builder: (_, box) {
            assert(children.length > 1, 'At least two options are required');
            var requiredWidth = 48.0;
            var height = 48.0;
            for (final item in children) {
              final metrics = TextPainter(
                text: TextSpan(text: item.value, style: text),
                textScaler: scale,
                textDirection: direction,
                maxLines: 1,
              )..layout();
              height = math.max(height, metrics.height + 16);
              requiredWidth = math.max(requiredWidth, metrics.width + 16);
              metrics.dispose();
            }
            final columns = switch (children.length) {
              final n when requiredWidth * n <= box.maxWidth => n,
              4 when requiredWidth * 2 <= box.maxWidth => 2,
              _ => 1,
            };
            final cellWidth = box.maxWidth / columns;
            final stacked = columns == 1;
            Widget choice(MapEntry<T, String> item) {
              final picked = selected == item.key;
              return Semantics(
                selected: picked,
                inMutuallyExclusiveGroup: true,
                button: true,
                child: AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  decoration: stacked && picked ? active : null,
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      key: controlKey?.call(item.key),
                      borderRadius: BorderRadius.circular(PvRadii.lg),
                      onTap: () => onChanged(item.key),
                      child: Container(
                        alignment: Alignment.center,
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Text(
                          item.value,
                          textAlign: TextAlign.center,
                          style: text.copyWith(
                            color: picked
                                ? palette.onSecondary
                                : palette.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }

            if (stacked) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children.map(choice).toList(growable: false),
              );
            }
            final index = children.indexWhere((item) => item.key == selected);
            return SizedBox(
              height: height * (children.length ~/ columns),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (index >= 0)
                    AnimatedAlign(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      alignment: AlignmentDirectional(
                        2 * (index % columns) / (columns - 1) - 1,
                        columns == children.length
                            ? 0
                            : (index < columns ? -1 : 1),
                      ),
                      child: Container(
                        width: cellWidth,
                        height: height,
                        decoration: active,
                      ),
                    ),
                  Column(
                    children: [
                      for (
                        var start = 0;
                        start < children.length;
                        start += columns
                      )
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final item
                                  in children.skip(start).take(columns))
                                Expanded(child: choice(item)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
