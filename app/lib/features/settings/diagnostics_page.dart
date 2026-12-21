import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';

/// Та же геометрия и полупрозрачная заливка, что у вариантов в настройках.
ChoiceChip diagnosticChoice(
  BuildContext context, {
  required Key key,
  required String label,
  required bool selected,
  required VoidCallback choose,
}) {
  final colors = Theme.of(context).colorScheme;
  return ChoiceChip(
    key: key,
    showCheckmark: false,
    backgroundColor: colors.onSurface.withValues(alpha: .045),
    selectedColor: colors.secondary.withValues(alpha: .20),
    side: BorderSide(
      color: selected
          ? colors.secondary.withValues(alpha: .84)
          : colors.onSurface.withValues(alpha: .13),
    ),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    labelPadding: const EdgeInsets.symmetric(horizontal: 6),
    label: Text(
      label,
      softWrap: true,
      maxLines: 12,
      overflow: TextOverflow.visible,
      style: TextStyle(color: colors.onSurface),
    ),
    selected: selected,
    onSelected: (_) => choose(),
  );
}

class DiagnosticsPage extends StatelessWidget {
  const DiagnosticsPage({
    required this.title,
    required this.slivers,
    this.action,
    this.footer,
    this.onBack,
    super.key,
  });

  final String title;
  final Widget? action;
  final Widget? footer;
  final VoidCallback? onBack;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: GlowBackground(
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: LayoutBuilder(
              builder: (context, box) {
                final header = Padding(
                  padding: const EdgeInsets.all(14),
                  child: GlassHeader(
                    title,
                    onBack: onBack ?? () => Navigator.maybePop(context),
                    action: action,
                  ),
                );
                // На маленьком экране с клавиатурой прокручиваем и заголовок.
                final pinned =
                    box.maxHeight >= 320 &&
                    MediaQuery.textScalerOf(context).scale(16) <= 32;
                return Column(
                  children: [
                    if (pinned) header,
                    Expanded(
                      child: CustomScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        slivers: [
                          if (!pinned) SliverToBoxAdapter(child: header),
                          if (!pinned && footer != null)
                            SliverToBoxAdapter(child: footer),
                          ...slivers,
                          const SliverToBoxAdapter(child: SizedBox(height: 22)),
                        ],
                      ),
                    ),
                    if (pinned && footer != null) footer!,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}
