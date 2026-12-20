import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

const studioKey = 'ui.studio';
const auraStyle = <String, String>{
  'accent': 'A58AFF',
  'background': 'waves',
  'black': 'on',
  'layout': 'aura',
  'power': 'aura',
};
const savedThemesKey = 'ui.themes';

const List<Color> studioColors = [
  PvColors.accent,
  Color(0xFF437AFF),
  Color(0xFF12BC93),
  Color(0xFFFFA522),
  Color(0xFF9968FF),
  Color(0xFFFA6097),
];

Map<String, String> studioValues(String? raw) {
  try {
    final map = jsonDecode(raw ?? '{}');
    if (map is Map<String, dynamic>) {
      return {
        for (final e in map.entries)
          if (e.value is String) e.key: e.value as String,
      };
    }
  } on FormatException {
    return {};
  }
  return {};
}

final studioProvider = Provider<Map<String, String>>((ref) {
  final raw = ref.watch(optionProvider(studioKey)).value;
  return raw == null ? auraStyle : studioValues(raw);
});
final auraProvider = Provider<bool>(
  (ref) => ref.watch(studioProvider)['layout'] != 'panels',
);

Color accentOf(Map<String, String> style) {
  final accent = int.tryParse(style['accent'] ?? '', radix: 16);
  if (accent == null || accent < 0 || accent > 0xffffff) return PvColors.accent;
  return Color(0xff000000 | accent);
}

String colorCode(Color color) => (color.toARGB32() & 0xffffff)
    .toRadixString(16)
    .padLeft(6, '0')
    .toUpperCase();

/// Только выбранный файл. Сохраняем уменьшенный первый кадр без метаданных
/// и исходного пути. Эту картинку можно использовать и в сохранённых темах.
Future<Uint8List> preparePicture(Uint8List bytes, {required int limit}) async {
  if (bytes.length > 10 * 1024 * 1024 ||
      bytes.length < 12 ||
      !(bytes[0] == 0xff && bytes[1] == 0xd8 ||
          bytes[0] == 137 &&
              bytes[1] == 80 &&
              bytes[2] == 78 &&
              bytes[3] == 71 ||
          ascii.decode(bytes.sublist(8, 12), allowInvalid: true) == 'WEBP')) {
    throw const FormatException();
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  try {
    final image = await ui.ImageDescriptor.encoded(buffer);
    try {
      final w = image.width;
      final h = image.height;
      if (w * h > 16000000 || w <= 0 || h <= 0) throw const FormatException();
      final factor = (limit / (w > h ? w : h)).clamp(0.0, 1.0);
      final codec = await image.instantiateCodec(
        targetWidth: (w * factor).round().clamp(1, limit),
        targetHeight: (h * factor).round().clamp(1, limit),
      );
      try {
        final frame = (await codec.getNextFrame()).image;
        try {
          final data = await frame.toByteData(format: ui.ImageByteFormat.png);
          if (data == null) throw const FormatException();
          return data.buffer.asUint8List();
        } finally {
          frame.dispose();
        }
      } finally {
        codec.dispose();
      }
    } finally {
      image.dispose();
    }
  } finally {
    buffer.dispose();
  }
}

Future<File> _pictureFile(String key) async {
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(key)) throw const FormatException();
  final root = await getApplicationSupportDirectory();
  return File(p.join(root.path, 'themes', '$key.png'));
}

Future<String> savePicture(File file, {required bool wallpaper}) async {
  if (await file.length() > 10 * 1024 * 1024) throw const FormatException();
  final bytes = await preparePicture(
    await file.readAsBytes(),
    limit: wallpaper ? 1920 : 384,
  );
  return await _saveBytes(bytes);
}

Future<String> _saveBytes(Uint8List bytes) async {
  final key = sha256.convert(bytes).toString();
  final target = await _pictureFile(key);
  await target.parent.create(recursive: true);
  await target.writeAsBytes(bytes, flush: true);
  return key;
}

/// Передаём только оформление. Ссылки, сеть, имена серверов и локальные
/// пути в пакет попасть не могут. Импортированные картинки декодируем заново.
abstract final class ThemePackage {
  static const int maxBytes = 28 * 1024 * 1024;
  static const images = {'wallpaper', 'off', 'busy', 'on'};
  static const fields = {
    'background',
    'accent',
    'onColor',
    'statusColor',
    'clock',
    'card',
    'layout',
    'radius',
    'dynamic',
    'depth',
    'black',
    'scheme',
    'power',
    'buttonSize',
    'logo',
    'status',
    'timer',
    'hint',
    'subscription',
    'traffic',
    'blur',
    'transparency',
  };
  static Map<String, String> _options(Map<String, Object?> source) {
    final style = <String, String>{};
    for (final e in source.entries) {
      final v = e.value;
      if (!fields.contains(e.key) ||
          v is! String ||
          !RegExp(r'^[a-zA-Z0-9]{1,28}$').hasMatch(v)) {
        throw const FormatException();
      }
      if (e.key == 'transparency' &&
          (int.tryParse(v) == null || int.parse(v) > 100)) {
        throw const FormatException();
      }
      style[e.key] = v;
    }
    if (style.isEmpty) throw const FormatException();
    return style;
  }

  static Future<Uint8List> encode(Map<String, String> draft) async {
    final style = _options({
      for (final e in draft.entries)
        if (fields.contains(e.key)) e.key: e.value,
    });
    final assets = <String, String>{};
    for (final key in images) {
      final id = draft[key];
      if (id == null || key == 'wallpaper' && draft['background'] != 'photo') {
        continue;
      }
      final file = await _pictureFile(id);
      assets[key] = base64Encode(await file.readAsBytes());
    }
    final result = utf8.encode(
      jsonEncode({
        'format': 'pvpnass-theme-1',
        'style': style,
        'images': assets,
      }),
    );
    if (result.length > maxBytes) throw const FormatException();
    return result;
  }

  static Future<Map<String, String>> decode(Uint8List data) async {
    if (data.length > maxBytes) throw const FormatException();
    final raw = jsonDecode(utf8.decode(data));
    if (raw case {
      'format': 'pvpnass-theme-1',
      'style': final Map<String, Object?> style,
      'images': final Map<String, Object?> assets,
    }) {
      final draft = _options(style);
      if ((draft['background'] == 'photo') != assets.containsKey('wallpaper')) {
        throw const FormatException();
      }
      final cleaned = <String, Uint8List>{};
      for (final e in assets.entries) {
        final v = e.value;
        if (!images.contains(e.key) || v is! String) {
          throw const FormatException();
        }
        cleaned[e.key] = await preparePicture(
          base64Decode(v),
          limit: e.key == 'wallpaper' ? 1920 : 384,
        );
      }
      for (final e in cleaned.entries) {
        draft[e.key] = await _saveBytes(e.value);
      }
      return draft;
    }
    throw const FormatException();
  }
}

// Riverpod не экспортирует тип фабрики family.
// ignore: specify_nonobvious_property_types
final _pictures = FutureProvider.family<File, String>(
  (ref, key) => _pictureFile(key),
);

class StudioPicture extends ConsumerWidget {
  const StudioPicture(
    this.id, {
    required this.fallback,
    this.fit = BoxFit.contain,
    super.key,
  });
  final String id;
  final Widget fallback;
  final BoxFit fit;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = ref.watch(_pictures(id)).value;
    if (file == null) return fallback;
    return Image.file(
      file,
      fit: fit,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

double buttonSize(Map<String, String> style) => switch (style['buttonSize']) {
  'small' => .82,
  'large' => 1.18,
  _ => 1,
};
Color studioColor(Map<String, String> style, String key, Color fallback) {
  final v = int.tryParse(style[key] ?? '', radix: 16);
  return v == null || v < 0 || v > 0xffffff ? fallback : Color(0xff000000 | v);
}

double studioRadius(Map<String, String> style, double fallback) =>
    switch (style['radius']) {
      'sharp' => 8,
      'regular' => 16,
      'round' => 28,
      _ => fallback,
    };
// Карточки, навигация и модальные окна применяют один и тот же выбор.
bool usesGlass(Map<String, String> style) =>
    (style['card'] ?? 'liquid') == 'liquid' &&
    style['blur'] != 'off' &&
    style['transparency'] != '0';

Color panelColor(Map<String, String> style, Color surface, double fallback) {
  if (!usesGlass(style)) return surface;
  final opacity = double.tryParse(style['transparency'] ?? '');
  return surface.withValues(
    alpha: opacity == null ? fallback : 1 - opacity.clamp(0, 100) * .008,
  );
}

TextStyle clockStyle(Map<String, String> style, TextStyle base, double size) =>
    base.copyWith(
      fontSize: size,
      letterSpacing: style['clock'] == 'tech' ? 2.4 : 1.1,
      fontFamily: style['clock'] == 'tech' ? 'monospace' : base.fontFamily,
      fontWeight: style['clock'] == 'thin' ? FontWeight.w300 : FontWeight.w400,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
