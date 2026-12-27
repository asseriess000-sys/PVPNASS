import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Проверяем ARB-файлы напрямую: в обоих языках одинаковый набор строк,
// и у каждой английской строки есть описание для переводчика.
void main() {
  Map<String, dynamic> load(String lang) =>
      jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync())
          as Map<String, dynamic>;

  Set<String> keys(Map<String, dynamic> arb) =>
      arb.keys.where((k) => !k.startsWith('@')).toSet();

  final en = load('en');
  final ru = load('ru');

  test('в RU и EN одинаковые ключи', () {
    expect(keys(ru), keys(en));
  });

  test('у каждой строки шаблона есть описание', () {
    for (final key in keys(en)) {
      final meta = en['@$key'];
      expect(meta, isA<Map<String, dynamic>>(), reason: key);
      expect((meta as Map)['description'], isNotEmpty, reason: key);
    }
  });

  test('плейсхолдеры совпадают в обоих языках', () {
    final placeholder = RegExp(r'\{(\w+)\}');
    for (final key in keys(en)) {
      Set<String> names(String s) =>
          placeholder.allMatches(s).map((m) => m[1]!).toSet();
      expect(names(ru[key] as String), names(en[key] as String), reason: key);
    }
  });

  test('русские строки действительно на русском (кроме имён и названий протоколов)', () {
    // Названия сервисов и режимов совпадают с обозначениями в протоколах
    // и в настройках других клиентов. Проверяем каждое точное значение.
    const fixed = {
      'releaseTag': 'v{version}',
      'releaseHash': 'SHA-256\n{checksum}',
      'methodGet': 'GET',
      'methodHead': 'HEAD',
      'methodTcp': 'TCP',
      'methodIcmp': 'ICMP',
      'serviceGoogle': 'Google',
      'serviceCloudflare': 'Cloudflare',
      'serviceApple': 'Apple',
      'pingKeep': 'Keepalive',
      'pingFresh': 'Default',
      'pingDouble': 'Double',
    };
    for (final entry in fixed.entries) {
      expect(ru[entry.key], entry.value);
      expect(en[entry.key], entry.value);
    }
    final exceptions = {'appTitle', 'languageEnglish', ...fixed.keys};
    final cyrillic = RegExp('[а-яА-ЯёЁ]');
    for (final key in keys(ru).difference(exceptions)) {
      expect(cyrillic.hasMatch(ru[key] as String), isTrue, reason: key);
    }
  });
}
