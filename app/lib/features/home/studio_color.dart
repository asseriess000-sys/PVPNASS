import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

Future<Color?> chooseStudioColor(
  BuildContext context, {
  required Color initial,
  required String title,
}) => showDialog<Color>(
  context: context,
  animationStyle: MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : null,
  builder: (context) => _ColorEditor(initial: initial, title: title),
);

class _ColorEditor extends StatefulWidget {
  const _ColorEditor({required this.initial, required this.title});
  final Color initial;
  final String title;
  @override
  State<_ColorEditor> createState() => _ColorEditorState();
}

class _ColorEditorState extends State<_ColorEditor> {
  late HSVColor _color = HSVColor.fromColor(widget.initial);
  late final TextEditingController _code = TextEditingController(
    text: colorCode(widget.initial),
  );
  bool _sliders = false;
  bool _invalid = false;
  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _pick(HSVColor next) {
    final text = colorCode(next.toColor());
    setState(() {
      _invalid = false;
      _color = next;
      _code.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    });
  }

  void _hex(String input) {
    final raw = input.trim().replaceFirst(RegExp('^#'), '');
    setState(() {
      _invalid = !RegExp(r'^[a-fA-F0-9]{6}$').hasMatch(raw);
      if (!_invalid) {
        final next = HSVColor.fromColor(
          Color(0xff000000 | int.parse(raw, radix: 16)),
        );
        _color = next.saturation == 0 ? next.withHue(_color.hue) : next;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final next = _color.toColor();
    final tone = HSVColor.fromAHSV(1, _color.hue, 1, 1).toColor();
    final hue = _color.hue;
    Widget swatch(Color color, {bool restore = false}) => Material(
      color: color,
      shape: CircleBorder(side: BorderSide(color: theme.colorScheme.outline)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: restore ? () => _pick(HSVColor.fromColor(widget.initial)) : null,
        child: SizedBox.square(
          dimension: 48,
          child: restore
              ? Icon(
                  Icons.undo_rounded,
                  semanticLabel: l.studioColorOrigin,
                  color: color.computeLuminance() > .179
                      ? Colors.black
                      : Colors.white,
                )
              : null,
        ),
      ),
    );
    Widget adjust(String name, double value, ValueChanged<double> change) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OptionHelp(
              title: name,
              message: name == l.studioColorSat
                  ? l.appearanceSaturationHelp
                  : l.appearanceLightnessHelp,
              child: Text(
                '$name · ${(value * 100).round()}%', // i18n-ignore percent
                style: theme.textTheme.labelLarge,
              ),
            ),
            Semantics(
              label: name,
              child: Slider(value: value, divisions: 100, onChanged: change),
            ),
          ],
        );
    return SurfaceDialog(
      constraints: const BoxConstraints(maxWidth: 430),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(19, 19, 19, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OptionHelp(
              title: widget.title,
              message: l.appearanceHueHelp,
              child: Text(widget.title, style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height = (width * .62).clamp(128.0, 198.0);
                void at(Offset p) => _pick(
                  _color
                      .withSaturation((p.dx / width).clamp(0, 1))
                      .withValue((1 - p.dy / height).clamp(0, 1)),
                );
                return Semantics(
                  label: l.studioColorMix,
                  hint: l.studioColorCanvas,
                  child: GestureDetector(
                    key: const Key('studio-color-plane'),
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (e) => at(e.localPosition),
                    onPanStart: (e) => at(e.localPosition),
                    onPanUpdate: (e) => at(e.localPosition),
                    child: SizedBox(
                      height: height,
                      child: Stack(
                        fit: StackFit.expand,
                        clipBehavior: Clip.none,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: LinearGradient(
                                colors: [Colors.white, tone],
                              ),
                            ),
                            child: const DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(16),
                                ),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.transparent, Colors.black],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left:
                                (_color.saturation * width).clamp(
                                  5,
                                  width - 5,
                                ) -
                                11,
                            top:
                                ((1 - _color.value) * height).clamp(
                                  5,
                                  height - 5,
                                ) -
                                11,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: next,
                                border: Border.all(
                                  width: 3,
                                  color: Colors.white,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black54,
                                    blurRadius: 5,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            Semantics(
              label: l.studioColorHue,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: 14,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xffff0000),
                          Color(0xffffff00),
                          Color(0xff00ff00),
                          Color(0xff00ffff),
                          Color(0xff0000ff),
                          Color(0xffff00ff),
                          Color(0xffff0000),
                        ],
                      ),
                    ),
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      overlayShape: SliderComponentShape.noOverlay,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 11,
                      ),
                      activeTrackColor: Colors.transparent,
                      inactiveTrackColor: Colors.transparent,
                      thumbColor: Colors.white,
                    ),
                    child: SizedBox(
                      height: 48,
                      child: Slider(
                        key: const Key('studio-color-hue'),
                        value: hue,
                        max: 360,
                        semanticFormatterCallback: (v) => '${v.round()}°',
                        onChanged: (v) => _pick(_color.withHue(v)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Tooltip(
                  message: l.studioColorOrigin,
                  child: swatch(widget.initial, restore: true),
                ),
                swatch(next),
                SizedBox(
                  width: 180,
                  child: TextField(
                    key: const Key('studio-color-hex'),
                    controller: _code,
                    autocorrect: false,
                    enableSuggestions: false,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [LengthLimitingTextInputFormatter(7)],
                    decoration: InputDecoration(
                      labelText: l.studioColorField,
                      prefixText: _code.text.startsWith('#') ? '' : '#',
                      errorText: _invalid ? l.studioColorError : null,
                      errorMaxLines: 4,
                    ),
                    onChanged: _hex,
                    onSubmitted: (_) {
                      if (!_invalid) Navigator.pop(context, _color.toColor());
                    },
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('studio-color-fine'),
                onPressed: () => setState(() => _sliders = !_sliders),
                icon: Icon(_sliders ? Icons.expand_less : Icons.tune),
                label: Text(l.studioColorExact),
              ),
            ),
            if (_sliders) ...[
              adjust(
                l.studioColorSat,
                _color.saturation,
                (v) => _pick(_color.withSaturation(v)),
              ),
              adjust(
                l.studioColorLight,
                _color.value,
                (v) => _pick(_color.withValue(v)),
              ),
            ],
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
                  key: const Key('studio-color-apply'),
                  onPressed: _invalid
                      ? null
                      : () => Navigator.pop(context, next),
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
