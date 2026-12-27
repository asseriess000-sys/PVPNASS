import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

/// Окно меняет только параметры видимой области. Один и тот же оригинал
/// можно кадрировать по-разному в светлой и тёмной темах без второй копии.
Future<Map<String, String>?> choosePhotoPosition(
  BuildContext context,
  Map<String, String> draft,
  ThemeData preview,
) => showDialog<Map<String, String>>(
  context: context,
  animationStyle: MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : null,
  builder: (context) => _Position(draft: draft, preview: preview),
);

class _Position extends StatefulWidget {
  const _Position({required this.draft, required this.preview});
  final Map<String, String> draft;
  final ThemeData preview;
  @override
  State<_Position> createState() => _PositionState();
}

class _PositionState extends State<_Position> {
  late double x = studioPercent(widget.draft, 'photoX', 50).toDouble();
  late double y = studioPercent(widget.draft, 'photoY', 50).toDouble();
  late double zoom = studioPercent(widget.draft, 'photoZoom', 0).toDouble();
  double _initial = 0;

  Map<String, String> get values => {
    'photoX': x.round().toString(),
    'photoY': y.round().toString(),
    'photoZoom': zoom.round().toString(),
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final screen = MediaQuery.sizeOf(context);
    final ratio = screen.aspectRatio.clamp(.38, 2.4);
    Widget adjust(
      String id,
      String title,
      double current,
      ValueChanged<double> change,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OptionHelp(
          title: title,
          message:
              id ==
                  'photoZoom' // i18n-ignore storage key
              ? l.appearancePictureHelp
              : l.appearancePositionHelp,
          child: Text(
            '$title · ${(id == 'photoZoom' ? current + 100 : current).round()}%', // i18n-ignore percent
            style: text.labelLarge,
          ),
        ),
        Semantics(
          label: title,
          child: Slider(
            key: Key('studio-position-$id'),
            max: 100,
            divisions: 100,
            value: current,
            semanticFormatterCallback: (v) =>
                '${(id == 'photoZoom' ? v + 100 : v).round()}%',
            onChanged: (v) => setState(() => change(v)),
          ),
        ),
      ],
    );
    return SurfaceDialog(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(19, 15, 19, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(l.studioPhotoPosition, style: text.titleLarge),
                ),
                IconButton(
                  tooltip: l.resetValue,
                  icon: const Icon(Icons.restart_alt),
                  onPressed: () => setState(() {
                    x = 50;
                    y = 50;
                    zoom = 0;
                  }),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: (screen.height * .33).clamp(150, 315),
                ),
                child: AspectRatio(
                  aspectRatio: ratio,
                  child: LayoutBuilder(
                    builder: (context, box) => GestureDetector(
                      key: const Key('studio-position-drag'),
                      onScaleStart: (_) => _initial = 100 + zoom,
                      onScaleUpdate: (e) => setState(() {
                        zoom = (_initial * e.scale - 100).clamp(0, 100);
                        x = (x - e.focalPointDelta.dx * 100 / box.maxWidth)
                            .clamp(0, 100);
                        y = (y - e.focalPointDelta.dy * 100 / box.maxHeight)
                            .clamp(0, 100);
                      }),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          studioRadius(widget.draft, 18),
                        ),
                        child: Theme(
                          data: widget.preview,
                          child: StudioBackground(
                            style: {...widget.draft, ...values, 'dimming': '0'},
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(l.studioPhotoPositionHint, style: text.bodySmall),
            const SizedBox(height: 13),
            adjust('photoZoom', l.studioPhotoScale, zoom, (v) => zoom = v),
            adjust('photoX', l.studioPhotoHoriz, x, (v) => x = v),
            adjust('photoY', l.studioPhotoVert, y, (v) => y = v),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: 8,
              overflowSpacing: 6,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(material.cancelButtonLabel),
                ),
                FilledButton(
                  key: const Key('studio-position-save'),
                  onPressed: () => Navigator.pop(context, values),
                  child: Text(l.saveAction),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
