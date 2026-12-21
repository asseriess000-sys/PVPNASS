import 'package:pvpnass/domain/nodes/server_description.dart';

/// Разбор имени узла для отображения и сортировки (§5.6: «нормализовать
/// только для отображения/сортировки» — исходное имя не меняем).
///
/// Имена из панелей содержат флаги-эмодзи (иногда два подряд), пробелы
/// в начале, кавычки. Флаг-эмодзи — это пара «региональных букв»
/// (U+1F1E6…U+1F1FF): 🇳🇱 = 🇳 + 🇱 → код страны «NL». На Windows системный
/// шрифт флагов не рисует (проба 0.9), поэтому UI будет брать код страны
/// отсюда и рисовать флаг картинкой (задача 3.5b).
class NodeName {
  NodeName._(this.original, this.countryCodes, this.display, this.sortKey);

  factory NodeName.parse(String name) {
    final codes = <String>[];
    final rest = StringBuffer();
    // У старых импортов в имени могла сохраниться ещё и закодированная подпись.
    final title = ServerDescription.title(name);
    final runes = title.runes.toList();
    for (var i = 0; i < runes.length; i++) {
      final r = runes[i];
      if (_isRegional(r) && i + 1 < runes.length && _isRegional(runes[i + 1])) {
        codes.add(
          String.fromCharCodes([
            r - _regionalA + 0x41,
            runes[i + 1] - _regionalA + 0x41,
          ]),
        );
        i++;
        continue;
      }
      rest.writeCharCode(r);
    }
    final display = title.trim().replaceAll(_spaces, ' ');
    final sortKey = rest
        .toString()
        .replaceAll(_decorations, ' ')
        .replaceAll(_spaces, ' ')
        .trim()
        .toLowerCase();
    return NodeName._(name, codes, display, sortKey);
  }

  /// Имя как пришло от панели.
  final String original;

  /// Коды стран из флагов-эмодзи, по порядку: `['US', 'DE']`.
  final List<String> countryCodes;

  /// Имя для показа: без пробелов по краям и двойных пробелов.
  final String display;

  /// Ключ сортировки: без флагов, эмодзи-украшений и кавычек, в нижнем регистре.
  final String sortKey;

  String? get primaryCountry =>
      countryCodes.isEmpty ? null : countryCodes.first;

  static const _regionalA = 0x1F1E6;
  static bool _isRegional(int r) => r >= _regionalA && r <= 0x1F1FF;

  static final _spaces = RegExp(r'\s+');

  // Эмодзи-символы и кавычки, которые не должны влиять на порядок.
  static final _decorations = RegExp(
    '[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}\u{FE0F}\u{200D}"\'«»„“”]',
    unicode: true,
  );
}
