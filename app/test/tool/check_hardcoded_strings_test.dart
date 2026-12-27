import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_hardcoded_strings.dart';

void main() {
  List<String> reasons(String src) =>
      scanSource('x.dart', src).map((v) => '${v.line}:${v.reason}').toList();

  test('текст прямо в Text(...) — нарушение', () {
    expect(reasons("final w = Text('Connect');"), ['1:текст в виджете']);
  });

  test('кириллица в обычной строке — нарушение', () {
    expect(reasons("final s = 'Подключено';"), ['1:кириллица в коде']);
  });

  test('UI-параметры label/tooltip/hintText — нарушение', () {
    expect(
      reasons("Foo(\n  label: 'Name',\n  tooltip: \"Help\",\n  key: 'k',\n)"),
      ['2:текст в виджете', '3:текст в виджете'],
    );
  });

  test('строки из ARB и служебные строки — не нарушение', () {
    expect(reasons('Text(l10n.homeEmptyTitle)'), isEmpty);
    expect(reasons("Image.asset('assets/images/logo.png')"), isEmpty);
    expect(reasons("const Key('language-selector')"), isEmpty);
    expect(reasons("final m = {'ru': 1};"), isEmpty);
  });

  test('журнал и ошибки разработчика — не нарушение', () {
    expect(reasons("logger.info('старт приложения', tag: 'app');"), isEmpty);
    expect(reasons("ref.read(p).warning('не сохранилось');"), isEmpty);
    expect(reasons("throw StateError('нет базы');"), isEmpty);
    expect(reasons("ArgumentError.value(k, 'key', 'пустой ключ')"), isEmpty);
  });

  test('комментарии с русским текстом — не нарушение', () {
    expect(
      reasons("// Почему так: 'пример'\n/* ещё 'текст' */ var a = 1;"),
      isEmpty,
    );
  });

  test('пометка i18n-ignore', () {
    expect(reasons("title: 'PVPNASS', // i18n-ignore: бренд"), isEmpty);
  });

  test('многострочные и raw-строки, номер строки верный', () {
    expect(reasons("var a = r'C:\\x';\nvar b = '''\nпривет\n''';"), [
      '2:кириллица в коде',
    ]);
  });

  test('тернарный оператор не путается с именованным параметром', () {
    expect(reasons("final s = ok ? 'a' : 'b';"), isEmpty);
    // Регрессия: `message : '…'` в тернарном выражении не принимать за параметр.
    expect(
      reasons(r"final t = tag == null ? message : '[$tag] $message';"),
      isEmpty,
    );
    // А тип `String?` перед именованным параметром не ломает его распознавание.
    expect(reasons("Foo(String? x, {label: 'Hi'})"), ['1:текст в виджете']);
  });
}
