part of 'manual_transport.dart';

/// Сервер уже разобран строгим JSON-парсером, дубликаты ключей запрещены.
/// Заменяем только лексемы выбранных полей. Повторный jsonEncode всего
/// объекта поменял бы пробелы, экранирование и запись больших чисел.
String _patch(
  String raw,
  ManualTransportTarget target,
  Map<ManualTransportField, String> edits,
) {
  final patch = _ProfileText(raw);
  var settings = patch.skip(0);
  for (final key in <Object>[
    'outbounds',
    target.outbound - 1,
    'streamSettings',
    'finalmask',
    if (target.udp) 'udp' else 'tcp',
    0,
    'settings',
  ]) {
    settings =
        patch.find(settings, key) ?? (throw ManualTransportProblem.invalid);
  }
  for (final entry in edits.entries) {
    var owner = settings;
    if (target.udp && entry.key == ManualTransportField.delay) {
      final rows = patch.find(settings, 'noise')!;
      owner = patch.find(rows, 0)!;
    }
    final original = target._fields[entry.key];
    // Сохраняем исходную форму строки или числа, где это возможно.
    final value = original is String
        ? entry.value
        : int.tryParse(entry.value) ?? entry.value;
    patch.set(
      owner,
      entry.key.name,
      jsonEncode(value),
      insert: original == null,
    );
  }
  return patch.apply();
}

final class _ProfileText {
  _ProfileText(this.raw);
  final String raw;
  final _edits = <(int, int, String)>[];

  int skip(int start) {
    var offset = start;
    while (offset < raw.length && raw.codeUnitAt(offset) <= 32) {
      offset++;
    }
    return offset;
  }

  int _end(int start) {
    final first = raw.codeUnitAt(start);
    if (first == 123 || first == 91) {
      return Json.containerEnd(raw, start) ??
          (throw ManualTransportProblem.invalid);
    }
    var cursor = start;
    if (first == 34) {
      while (++cursor < raw.length) {
        final code = raw.codeUnitAt(cursor);
        if (code == 34) return cursor + 1;
        if (code == 92) cursor++;
      }
      throw ManualTransportProblem.invalid;
    }
    while (cursor < raw.length) {
      final code = raw.codeUnitAt(cursor);
      if (code <= 32 || code == 44 || code == 93 || code == 125) break;
      cursor++;
    }
    return cursor;
  }

  /// Возвращает начало значения нужного поля или элемента списка.
  int? find(int parent, Object key) {
    var cursor = skip(parent + 1);
    var index = 0;
    while (cursor < raw.length) {
      final code = raw.codeUnitAt(cursor);
      if (code == 125 || code == 93) return null;
      if (key is String) {
        final end = _end(cursor);
        final actual = jsonDecode(raw.substring(cursor, end)) as String;
        cursor = skip(skip(end) + 1);
        if (actual == key) return cursor;
      } else if (index++ == key) {
        return cursor;
      }
      cursor = skip(_end(cursor));
      if (raw.codeUnitAt(cursor) != 44) return null;
      cursor = skip(cursor + 1);
    }
    return null;
  }

  void set(int parent, String name, String value, {required bool insert}) {
    final start = find(parent, name);
    if (start != null && !insert) {
      _edits.add((start, _end(start), value));
      return;
    }
    if (!insert || start != null) throw ManualTransportProblem.invalid;
    var at = _end(parent) - 1;
    while (raw.codeUnitAt(at - 1) <= 32) {
      at--;
    }
    _edits.add((at, at, ',"$name":$value'));
  }

  String apply() {
    // Вставки в одну позицию применяем в обратном порядке.
    var result = raw;
    final ordered = _edits.indexed.toList()
      ..sort((a, b) {
        final byOffset = b.$2.$1.compareTo(a.$2.$1);
        return byOffset != 0 ? byOffset : b.$1.compareTo(a.$1);
      });
    for (final (_, (start, end, value)) in ordered) {
      result = result.replaceRange(start, end, value);
    }
    return result;
  }
}
