import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:pvpnass/domain/settings/studio_fields.dart';

typedef ThemePage = ({Map<String, String> style, Map<String, int> slots});

/// Формат 1 остаётся для одной темы без повторов. В формате 2 дневная
/// и ночная темы ссылаются только на номера изображений в том же файле.
/// Хеши, имена локальных файлов и названия личных тем сюда не попадают.
final class ThemeArchive {
  const ThemeArchive(this.pages, this.images);
  factory ThemeArchive._read(Uint8List data) {
    // Миллионы пустых вложенных объектов расходуют память ещё до проверки
    // схемы. Сами стили занимают считаные поля, длинными могут быть только
    // base64-строки. Учитываем экранированные кавычки.
    var quoted = false;
    var tokens = 0;
    for (var i = 0; i < data.length; i++) {
      final c = data[i];
      if (quoted && c == 92) {
        i++;
      } else if (c == 34) {
        quoted = !quoted;
      } else if (!quoted && (c == 91 || c == 123 || c == 44 || c == 58)) {
        if (++tokens > 256) throw const FormatException();
      }
    }
    final raw = jsonDecode(utf8.decode(data));
    if (raw is! Map<String, Object?> || raw.length != 3) {
      throw const FormatException();
    }
    final pages = <ThemePage>[];
    final bytes = <Uint8List>[];
    if (raw case {
      'format': 'pvpnass-theme-1',
      'style': final Map<String, Object?> style,
      'images': final Map<String, Object?> pictures,
    }) {
      final slots = <String, int>{};
      final cache = <String, int>{};
      for (final entry in pictures.entries) {
        final value = entry.value;
        if (value is! String || !StudioFields.images.contains(entry.key)) {
          throw const FormatException();
        }
        slots[entry.key] = cache.putIfAbsent(value, () {
          bytes.add(base64Decode(value));
          return bytes.length - 1;
        });
      }
      pages.add((style: checked(style), slots: slots));
    } else if (raw case {
      'format': 'pvpnass-theme-2',
      'views': final List<Object?> views,
      'images': final List<Object?> pictures,
    }) {
      if (views.length > 2 || pictures.length > 8) {
        throw const FormatException();
      }
      for (final view in views) {
        if (view
            case {
              'style': final Map<String, Object?> style,
              'slots': final Map<String, Object?> source,
            }
            when view is Map<String, Object?> && view.length == 2) {
          final slots = <String, int>{};
          for (final entry in source.entries) {
            final value = entry.value;
            if (value is! int) throw const FormatException();
            slots[entry.key] = value;
          }
          pages.add((style: checked(style), slots: slots));
        } else {
          throw const FormatException();
        }
      }
      for (final pic in pictures) {
        if (pic is! String) throw const FormatException();
        bytes.add(base64Decode(pic));
      }
    } else {
      throw const FormatException();
    }
    return ThemeArchive(pages, bytes).._verify();
  }

  static const int maxBytes = 28 * 1024 * 1024;
  static const int maxImage = 10 * 1024 * 1024;
  static const int _inlineLimit = 96 * 1024;

  final List<ThemePage> pages;
  final List<Uint8List> images;

  static Map<String, String> checked(Map<String, Object?> source) {
    final result = <String, String>{};
    for (final entry in source.entries) {
      final value = entry.value;
      if (value is! String || !StudioFields.valid(entry.key, value)) {
        throw const FormatException();
      }
      result[entry.key] = value;
    }
    if (result.isEmpty) throw const FormatException();
    return result;
  }

  void _verify() {
    if (pages.isEmpty || pages.length > 2 || images.length > 8) {
      throw const FormatException();
    }
    final used = <int>{};
    for (final page in pages) {
      checked(page.style);
      if ((page.style['background'] == 'photo') !=
          page.slots.containsKey('wallpaper')) {
        throw const FormatException();
      }
      for (final slot in page.slots.entries) {
        if (!StudioFields.images.contains(slot.key) ||
            slot.value < 0 ||
            slot.value >= images.length) {
          throw const FormatException();
        }
        used.add(slot.value);
      }
    }
    if (used.length != images.length ||
        images.any((bytes) => bytes.isEmpty || bytes.length > maxImage)) {
      throw const FormatException();
    }
    if (pages.length == 2) {
      final modes = pages.map((e) => e.style['scheme']).toSet();
      if (!modes.contains('day') || !modes.contains('night')) {
        throw const FormatException();
      }
    }
  }

  Future<Uint8List> encode() async {
    _verify();
    final length = images.fold<int>(0, (n, v) => n + (v.length + 2) ~/ 3 * 4);
    if (length > maxBytes) throw const FormatException();
    return length < _inlineLimit ? _write(this) : await compute(_write, this);
  }

  static Uint8List _write(ThemeArchive file) {
    final first = file.pages.first;
    final simple =
        file.pages.length == 1 && file.images.length == first.slots.length;
    final bytes = utf8.encode(
      jsonEncode(
        simple
            ? {
                'format': 'pvpnass-theme-1',
                'style': first.style,
                'images': {
                  for (final e in first.slots.entries)
                    e.key: base64Encode(file.images[e.value]),
                },
              }
            : {
                'format': 'pvpnass-theme-2',
                'views': [
                  for (final page in file.pages)
                    {'style': page.style, 'slots': page.slots},
                ],
                'images': file.images.map(base64Encode).toList(),
              },
      ),
    );
    if (bytes.length > maxBytes) throw const FormatException();
    return bytes;
  }

  static Future<ThemeArchive> decode(Uint8List data) async {
    if (data.isEmpty || data.length > maxBytes) throw const FormatException();
    return data.length < _inlineLimit
        ? ThemeArchive._read(data)
        : await compute(ThemeArchive._read, data);
  }
}
