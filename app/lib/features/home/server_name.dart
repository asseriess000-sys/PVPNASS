import 'package:country_flags/country_flags.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/domain/nodes/node_name.dart';

class ServerName extends StatelessWidget {
  const ServerName(
    this.name, {
    this.maxLines,
    this.separateFlag = false,
    this.section = false,
    super.key,
  });
  final String name;
  final int? maxLines;
  final bool section;
  final bool separateFlag;
  static final _flags = RegExp(
    r'[\u{1F1E6}-\u{1F1FF}]{2}\uFE0F?',
    unicode: true,
  );
  static String? singleFlag(String name) {
    final codes = NodeName.parse(name).countryCodes;
    return codes.length == 1 && name.replaceAll(_flags, '').trim().isNotEmpty
        ? codes.single
        : null;
  }

  static final _arrows = RegExp(r'⬇\uFE0F?');
  static final _emptySuffix = RegExp(r'(?:\s*[|│┃])+\s*$');

  @override
  Widget build(BuildContext context) {
    final parsed = NodeName.parse(name);
    var label = parsed.display.replaceAll(_flags, '').trim();
    // У некоторых источников последнее поле пустое. Одинокую черту
    // на следующей строке убираем только при отрисовке короткого имени.
    if (separateFlag) {
      final compact = label.replaceFirst(_emptySuffix, '').trim();
      if (compact.isNotEmpty) label = compact;
    }
    if (section) label = label.replaceAll(_arrows, '').trim();
    if (parsed.countryCodes.isEmpty) {
      return Text(
        label.isEmpty ? parsed.display : label,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
      );
    }
    if (separateFlag && parsed.countryCodes.length == 1 && label.isNotEmpty) {
      return Text(label, maxLines: maxLines, overflow: TextOverflow.ellipsis);
    }
    return Text.rich(
      TextSpan(
        children: [
          for (final code in parsed.countryCodes)
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 9),
                child: ServerFlag(code),
              ),
            ),
          TextSpan(text: label),
        ],
      ),
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      semanticsLabel: parsed.display,
    );
  }
}

class ServerFlag extends StatelessWidget {
  const ServerFlag(this.code, {super.key});
  final String code;

  @override
  Widget build(BuildContext context) {
    const theme = ImageTheme(width: 27, height: 18, shape: RoundedRectangle(3));
    // В country_flags рисунок ЕС есть только в справочнике валют.
    if (code == 'EU') return CountryFlag.fromCurrencyCode('EUR', theme: theme);
    final iso = code == 'UK' ? 'GB' : code;
    if (FlagCode.fromCountryCode(iso) != null) {
      return CountryFlag.fromCountryCode(iso, theme: theme);
    }
    return SizedBox(width: 27, child: FittedBox(child: Text(code)));
  }
}
