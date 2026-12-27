import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';

const _address = 'https://news.invalid/abcdef?code=fcb%201234';

void main() {
  final now = DateTime.utc(2026, 12, 27);

  test('no implicit consent, invalid records cannot opt in or crash', () {
    for (final encoded in [
      null,
      '',
      'not JSON',
      '[]',
      '{"localMessages":true}',
      '{"localMessages":"enabled"}',
      '{"notice":{"text":"Hello"}}',
      'a' * 262144,
    ]) {
      final result = ProviderHistory.read(encoded);
      expect(result.enabled, isFalse);
      expect(result.add(['First'], _address, now), same(result));
    }
    final info = ProviderExtras.parse(email: 'contact@example.invalid');
    final after = ProviderHistory.empty.attach(info.encode());
    expect(ProviderHistory.read(after).enabled, isTrue);
    expect(ProviderExtras.restore(after, info.hint)?.email, info.email);
    expect(ProviderHistory.disabled.attach(after), info.encode());
    expect(
      ProviderHistory.disabled.attach(ProviderHistory.empty.attach(null)),
      isNull,
    );
  });

  test(
    'retains a bounded, immutable, newest-first set and preserves extras',
    () {
      var history = ProviderHistory.empty;
      for (var index = 0; index < 14; index++) {
        final text = 'Notice $index';
        history = history.add(
          [text, text],
          _address,
          now.add(Duration(minutes: index)),
        );
      }
      final latest = history.items.first;
      expect(history.items, hasLength(10));
      expect(latest.text, 'Notice 13');
      expect(history.items.last.text, 'Notice 4');
      expect(() => history.items.add(latest), throwsUnsupportedError);
      expect(history.add(['Notice 5'], _address, now), same(history));
      final encoded = history.attach('{"future":true}');
      expect(ProviderHistory.read(encoded).same(history), isTrue);
      expect(ProviderHistory.disabled.attach(encoded), '{"future":true}');
      expect(ProviderHistory.empty.same(history), isFalse);
      expect(ProviderHistory.disabled.same(ProviderHistory.empty), isFalse);
    },
  );

  test('serializes only text, excludes links, credentials, controls and private parts', () {
    for (final address in [
      'http://plain.invalid',
      'https:path',
      'https://name:p@example.invalid',
    ]) {
      expect(ProviderHistory.empty.add(['Text'], address, now).items, isEmpty);
    }
    final history = ProviderHistory.empty.add(
      [
        null,
        '0',
        'https://link.invalid',
        'vless://test',
        'contact@example.invalid',
        'www.example.invalid',
        'news.example.invalid/path',
        'Name\u202e control',
        'Code abcdef',
        'Code fcb 1234',
        'sample identifier 0123456',
        'key sampleabcdefghijklmnopqrst',
        'x' * 513,
        ' Update available ',
        'Обновление на выходных',
      ],
      _address,
      now,
    );
    expect(history.items.map((row) => row.text), [
      'Update available',
      'Обновление на выходных',
    ]);
    final encoded = history.attach(null)!;
    expect(encoded, isNot(contains('invalid')));
    expect(jsonDecode(encoded), {
      'localMessages': [
        for (final entry in history.items)
          {'text': entry.text, 'time': now.millisecondsSinceEpoch},
      ],
    });
    final invalid = ProviderHistory.read(
      '{"localMessages":[{"text":"https://link.invalid","time":1},{"text":"Bad date","time":-1},null]}',
    );
    expect(invalid.items, isEmpty);
  });
}
