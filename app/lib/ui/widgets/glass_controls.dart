import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class GlassButton extends StatelessWidget {
  const GlassButton({
    required this.onPressed,
    required this.icon,
    required this.label,
    super.key,
  });
  final VoidCallback? onPressed;
  final Widget icon;
  final Widget label;
  @override
  Widget build(BuildContext context) => FilledButton.icon(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 48),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PvRadii.sm),
      ),
    ),
    onPressed: onPressed,
    icon: icon,
    label: label,
  );
}

class GlassSwitch extends StatelessWidget {
  const GlassSwitch({
    required this.title,
    required this.value,
    required this.onChanged,
    super.key,
  });
  final Widget title;
  final bool value;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) => SwitchListTile(
    title: title,
    value: value,
    onChanged: onChanged,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(PvRadii.sm),
    ),
    activeThumbColor: Colors.white,
    activeTrackColor: Color.lerp(
      Theme.of(context).colorScheme.secondary,
      Colors.black,
      .09,
    ),
    inactiveTrackColor: Theme.of(context).colorScheme.onSurface
        .withValues(alpha: .095),
  );
}

class GlassSheet extends StatelessWidget {
  const GlassSheet({
    required this.title,
    required this.content,
    required this.actions,
    this.scrollable = true,
    super.key,
  });
  final Widget title;
  final Widget content;
  final List<Widget> actions;
  final bool scrollable;
  @override
  Widget build(BuildContext context) {
    return SurfaceAlert(
      scrollable: scrollable,
      title: title,
      content: content,
      actions: actions,
    );
  }
}
