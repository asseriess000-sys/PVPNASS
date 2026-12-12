import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';

/// Фон приложения: почти чёрный с едва заметным красным «свечением» сверху (§7.1).
///
/// Свечение — обычный радиальный градиент (дёшево для видеокарты),
/// а [RepaintBoundary] не даёт фону перерисовываться вместе с содержимым.
class GlowBackground extends StatelessWidget {
  const GlowBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          // Сначала сплошной фон, поверх — свечение, которое к краям становится
          // полностью прозрачным. Если рисовать градиент без сплошной подложки,
          // его полупрозрачная часть показывает то, что под окном (найдено на
          // рендере: экран становился розовым вместо почти чёрного).
          child: ColoredBox(
            color: theme.scaffoldBackgroundColor,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -1.1),
                  radius: 1.1,
                  colors: [
                    PvColors.accent.withValues(alpha: dark ? 0.075 : 0.045),
                    PvColors.accent.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        BackdropGroup(child: child),
      ],
    );
  }
}
