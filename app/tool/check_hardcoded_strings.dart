// Проверка «никаких строк интерфейса в коде» (план 1.6, правило CLAUDE.md:
// все пользовательские строки — только через ARB).
//
// Запуск из папки app/:  dart run tool/check_hardcoded_strings.dart
// Код возврата 1, если найдены нарушения (так его ловит tools/check.ps1).
//
// Что считается нарушением в lib/ (кроме сгенерированных файлов):
//  1. строковый литерал с кириллицей — почти наверняка текст для человека;
//  2. литерал с буквами, переданный прямо в Text(...), Tooltip(...) или в
//     параметры label/tooltip/hintText/… — это видимый текст интерфейса.
//
// Не нарушение:
//  - текст для журнала и ошибок разработчика: аргументы logger.debug/info/
//    warning/error и исключений (StateError, ArgumentError…) — пользователь
//    их не видит, а владелец читает журнал по-русски;
//  - строка с пометкой `// i18n-ignore` в той же строке (например, имя бренда).
//
// Почему не полноценный анализатор Dart: свой маленький разборщик не тянет
// лишних зависимостей и понимает всё, что нам нужно (комментарии, виды строк).
import 'dart:io';

const _uiCalls = {'Text', 'SelectableText', 'Tooltip', 'TextSpan'};
const _uiNamedArgs = {
  'label',
  'labelText',
  'hintText',
  'helperText',
  'errorText',
  'tooltip',
  'semanticLabel',
  'semanticsLabel',
  'message',
  'title',
};
const _developerCalls = {
  'debug',
  'info',
  'warning',
  'error',
  'StateError',
  'ArgumentError',
  'value', // ArgumentError.value(...)
  'UnimplementedError',
  'UnsupportedError',
  'Exception',
  'FormatException',
  'assert',
  'debugPrint',
};

final _cyrillic = RegExp('[А-Яа-яЁё]');
final _letter = RegExp('[A-Za-zА-Яа-яЁё]');

class Violation {
  Violation(this.file, this.line, this.text, this.reason);
  final String file;
  final int line;
  final String text;
  final String reason;

  @override
  String toString() => '$file:$line  $reason  ${_short(text)}';

  static String _short(String s) =>
      s.length > 60 ? '${s.substring(0, 57).replaceAll('\n', ' ')}...' : s;
}

void main(List<String> args) {
  final root = Directory(args.isEmpty ? 'lib' : args.first);
  final violations = <Violation>[];
  for (final entity in root.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final path = entity.path.replaceAll(r'\', '/');
    if (path.endsWith('.g.dart') ||
        path.endsWith('.freezed.dart') ||
        path.contains('/l10n/gen/')) {
      continue;
    }
    violations.addAll(scanSource(path, entity.readAsStringSync()));
  }
  if (violations.isEmpty) {
    stdout.writeln('OK: строк интерфейса в коде не найдено');
    return;
  }
  stderr.writeln(
    'Найдены строки интерфейса в коде (вынесите в lib/l10n/*.arb):',
  );
  violations.forEach(stderr.writeln);
  exitCode = 1;
}

/// Разбирает исходник и возвращает нарушения. Отдельная функция — для тестов.
List<Violation> scanSource(String file, String src) {
  final lines = src.split('\n');
  final out = <Violation>[];
  // Стек вызовов: имя функции/конструктора перед каждой открытой скобкой.
  final calls = <String>[];
  var i = 0;
  var line = 1;
  var lastIdent = '';
  var namedArg = ''; // имя параметра, если перед строкой стоит `имя:`
  var ternaries = 0; // сколько ` ? ` ждут своего `:`

  bool ignored(int l) => lines[l - 1].contains('i18n-ignore');

  while (i < src.length) {
    final c = src[i];
    final next = i + 1 < src.length ? src[i + 1] : '';

    if (c == '\n') {
      line++;
      i++;
      continue;
    }
    // Комментарии пропускаем целиком: в них русский текст разрешён (D12).
    if (c == '/' && next == '/') {
      while (i < src.length && src[i] != '\n') {
        i++;
      }
      continue;
    }
    if (c == '/' && next == '*') {
      i += 2;
      while (i < src.length && !(src[i] == '*' && src[i + 1] == '/')) {
        if (src[i] == '\n') line++;
        i++;
      }
      i += 2;
      continue;
    }

    // Строковые литералы: '…', "…", '''…''', r'…'.
    final isRaw = (c == 'r' || c == 'R') && (next == "'" || next == '"');
    if (c == "'" || c == '"' || isRaw) {
      final start = line;
      if (isRaw) i++;
      final quote = src[i];
      final triple = src.startsWith(quote * 3, i);
      final close = triple ? quote * 3 : quote;
      i += close.length;
      final buf = StringBuffer();
      while (i < src.length && !src.startsWith(close, i)) {
        if (!isRaw && src[i] == r'\' && i + 1 < src.length) {
          buf.write(src[i + 1]);
          i += 2;
          continue;
        }
        if (src[i] == '\n') line++;
        buf.write(src[i]);
        i++;
      }
      i += close.length;

      final text = buf.toString();
      final call = calls.isEmpty ? '' : calls.last;
      final developer = _developerCalls.contains(call);
      if (!ignored(start) && !developer) {
        if (_cyrillic.hasMatch(text)) {
          out.add(Violation(file, start, text, 'кириллица в коде'));
        } else if (_letter.hasMatch(text) &&
            (_uiCalls.contains(call) && namedArg.isEmpty ||
                _uiNamedArgs.contains(namedArg))) {
          out.add(Violation(file, start, text, 'текст в виджете'));
        }
      }
      namedArg = '';
      lastIdent = '';
      continue;
    }

    if (_isIdentStart(c)) {
      final s = i;
      while (i < src.length && _isIdentPart(src[i])) {
        i++;
      }
      lastIdent = src.substring(s, i);
      continue;
    }

    switch (c) {
      case '(':
        calls.add(lastIdent);
        lastIdent = '';
        namedArg = '';
      case ')':
        if (calls.isNotEmpty) calls.removeLast();
        namedArg = '';
      case '?' when i > 0 && src[i - 1] == ' ' && next == ' ':
        // ` ? ` с пробелами — тернарный оператор (форматтер всегда ставит
        // пробелы); `String?` без пробела — это тип, его не считаем.
        ternaries++;
        lastIdent = '';
      case ':' when ternaries > 0:
        // Двоеточие тернарного оператора — не именованный параметр.
        ternaries--;
        lastIdent = '';
      case ':':
        // `label: '…'` — запоминаем имя параметра до следующей строки/запятой.
        namedArg = lastIdent;
      case ',':
        namedArg = '';
        lastIdent = '';
      case ' ' || '\t' || '\r':
        break;
      default:
        if (c != '.') lastIdent = '';
    }
    i++;
  }
  return out;
}

bool _isIdentStart(String c) => RegExp(r'[A-Za-z_$]').hasMatch(c);

bool _isIdentPart(String c) => RegExp(r'[A-Za-z0-9_$]').hasMatch(c);
