import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pvpnass/data/themes/draft_pictures.dart';
import 'package:pvpnass/data/themes/sticker_media.dart';
import 'package:pvpnass/data/themes/theme_archive.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/settings/studio_fields.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/ui/theme/appearance_cycle.dart';
import 'package:pvpnass/ui/theme/motion_picture.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/ambient_clock.dart';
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
const savedButtonsKey = 'ui.buttons';

/// До 1.0.9 у встроенной «Малины» вместе с цветом менялся весь экран.
/// Обновляем только точный старый набор при чтении, не перезаписывая БД.
/// В паре день/ночь редактор дополнительно сохранял поле scheme.
bool _isPreviousAndroidBerry(Map<String, String> style) {
  if (defaultTargetPlatform != TargetPlatform.android ||
      style['layout'] != 'panels' ||
      style['power'] != 'classic' ||
      style['background'] != 'waves' ||
      style['accent'] != colorCode(PvColors.accent)) {
    return false;
  }
  final scheme = style['scheme'];
  return style.length == (scheme == null ? 4 : 5) &&
      (scheme == null || scheme == 'day' || scheme == 'night');
}

Map<String, String> currentStudioPreset(Map<String, String> style) {
  if (!_isPreviousAndroidBerry(style)) return style;
  return {
    ...auraStyle,
    'accent': colorCode(PvColors.accent),
    'scheme': ?style['scheme'],
  };
}

/// Пользователь может вручную в точности собрать старые панели. Сохраняем
/// их обычный тёмный фон явно, чтобы следующий запуск не принял выбор за
/// прежний встроенный вариант. Этот параметр также понимают старые версии.
Map<String, String> explicitStudioStyle(Map<String, String> style) =>
    _isPreviousAndroidBerry(style) ? {...style, 'black': 'off'} : style;

final draftPicturesProvider = Provider<DraftPictures>((ref) {
  final media = DraftPictures();
  ref.onDispose(media.dispose);
  return media;
});

// Один слушатель на все картинки. Временная потеря фокуса при видимом
// окне (например, на Windows) не должна заставлять рисунок исчезать.
final Provider<bool> studioVisibleProvider = Provider.autoDispose<bool>((ref) {
  bool visible(AppLifecycleState? state) =>
      state == null ||
      state == AppLifecycleState.resumed ||
      state == AppLifecycleState.inactive;
  final shown = visible(WidgetsBinding.instance.lifecycleState);
  final listener = AppLifecycleListener(
    onStateChange: (state) {
      if (ref.mounted && visible(state) != shown) ref.invalidateSelf();
    },
  );
  ref.onDispose(listener.dispose);
  return shown;
});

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

Map<String, String> savedStudioStyle({
  required String? cycle,
  required String? raw,
  required bool Function() day,
}) {
  final pair = studioValues(cycle);
  if (pair.containsKey('day') && pair.containsKey('night')) {
    final style = studioValues(pair[day() ? 'day' : 'night']);
    if (style.isNotEmpty) return currentStudioPreset(style);
  }
  return raw == null ? auraStyle : currentStudioPreset(studioValues(raw));
}

final savedStudioProvider = Provider<Map<String, String>>(
  (ref) => savedStudioStyle(
    cycle: ref.watch(appearanceValueProvider(studioCycleKey)),
    raw: ref.watch(appearanceValueProvider(studioKey)),
    day: () => ref.watch(activeDayProvider),
  ),
);

// Системный акцент живёт отдельно от черновика и сохранённых тем.
final studioProvider = Provider<Map<String, String>>((ref) {
  final saved = ref.watch(savedStudioProvider);
  final style = ref.watch(reduceTransparencyProvider)
      ? {...saved, 'transparency': '0'}
      : saved;
  if (ref.watch(appearanceValueProvider('ui.dynamicAccent')) != 'on') {
    return style;
  }
  final engine = ref.watch(vpnEngineProvider);
  if (engine is! AndroidVpnEngine) return style;
  final accent = int.tryParse(engine.device['accent'] ?? '');
  if (accent == null) return style;
  return {...style, 'accent': colorCode(Color(accent))};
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

/// Файлы из пакета могут содержать только готовую анимацию или изображение.
/// Запуск видеоконвертера разрешён только при явном выборе файла или стикера.
Future<Uint8List> preparePicture(
  Uint8List bytes, {
  required int limit,
  bool allowVideo = false,
}) async {
  if (bytes.length > StudioMedia.maxSource) throw const FormatException();
  final motion = await StudioMedia.motion(
    bytes,
    wallpaper: limit > 384,
    allowVideo: allowVideo,
  );
  if (motion != null) return motion;
  return await StudioMedia.raster(bytes, limit: limit);
}

Future<File> _pictureFile(String key) async {
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(key)) throw const FormatException();
  final root = await getApplicationSupportDirectory();
  return File(p.join(root.path, 'themes', '$key.png'));
}

Future<String> savePicture(File file, {required bool wallpaper}) async {
  if (await file.length() > StudioMedia.maxSource) {
    throw const FormatException();
  }
  return await saveStudioBytes(await file.readAsBytes(), wallpaper: wallpaper);
}

Future<String> saveStudioBytes(
  Uint8List source, {
  bool wallpaper = false,
  DraftPictures? draft,
}) async {
  final bytes = await preparePicture(
    source,
    limit: wallpaper ? 1920 : 384,
    allowVideo: true,
  );
  return await (draft?.stage(bytes) ?? _saveBytes(bytes));
}

/// Стикеры держим в памяти до подтверждения. Отмена не засоряет каталог
/// картинок и не сохраняет присланный другой программой файл.
class ButtonArtwork {
  ButtonArtwork._(this._data, this.poster, this._vector);
  final Uint8List _data;
  final Uint8List? poster;
  LottieComposition? _vector;
  LottieComposition? get vector => _vector;
  Future<LottieComposition>? _reload;

  static Future<ButtonArtwork> prepare(Uint8List input) async {
    if (VectorSticker.matches(input)) {
      final result = await StudioMedia.prepareVector(input);
      return ButtonArtwork._(result.encoded, null, result.composition);
    }
    final clean = await preparePicture(input, limit: 384, allowVideo: true);
    return ButtonArtwork._(
      clean,
      LoopPicture.matches(clean)
          ? await StudioMedia.raster(clean, limit: 200)
          : clean,
      null,
    );
  }

  Future<String> stage(DraftPictures draft) => draft.stage(_data);

  // Для возврата к выбору достаточно очищенного файла. Удаляем только
  // кадры этого стикера, включая его статическую версию.
  void releasePreview() {
    _vector = null;
    _reload = null;
    if (poster case final bytes?) {
      unawaited(MemoryImage(bytes).evict());
      if (!identical(bytes, _data)) unawaited(MemoryImage(_data).evict());
    }
  }

  Widget view({required bool animate}) {
    if (poster case final bytes?) {
      return RepaintBoundary(
        child: Image.memory(
          animate ? _data : bytes,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
      );
    }
    Widget show(LottieComposition value) => RepaintBoundary(
      child: Lottie(
        composition: value,
        animate: animate,
        fit: BoxFit.contain,
        frameRate: const FrameRate(24),
      ),
    );
    if (_vector case final value?) return show(value);
    // При назначении одного стикера трём состояниям восстанавливаем
    // композицию единожды. Запоздалый результат не меняет новый выбор.
    return FutureBuilder<LottieComposition>(
      key: ObjectKey(this),
      future: _reload ??= compute(StudioMedia.loadVector, _data),
      builder: (context, result) =>
          result.hasData ? show(result.requireData) : const SizedBox.shrink(),
    );
  }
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
  static const int maxBytes = ThemeArchive.maxBytes;
  static const Set<String> images = StudioFields.images;
  static const Set<String> fields = StudioFields.fields;

  static Future<Uint8List> encode(
    Map<String, String> draft, {
    Map<String, String>? other,
    DraftPictures? media,
  }) async {
    final ids = <String, int>{};
    final pages = <ThemePage>[];
    for (final theme in [draft, ?other]) {
      final slots = <String, int>{};
      for (final name in images) {
        final id = theme[name];
        if (id == null ||
            name == 'wallpaper' && theme['background'] != 'photo') {
          continue;
        }
        slots[name] = ids.putIfAbsent(id, () => ids.length);
      }
      pages.add((
        style: ThemeArchive.checked({
          for (final entry in theme.entries)
            if (fields.contains(entry.key)) entry.key: entry.value,
        }),
        slots: slots,
      ));
    }
    final assets = <Uint8List>[];
    var length = 0;
    for (final id in ids.keys) {
      final pending = media?[id];
      final file = pending == null ? await _pictureFile(id) : null;
      final size = pending?.length ?? await file!.length();
      length += (size + 2) ~/ 3 * 4;
      if (size > ThemeArchive.maxImage || length > maxBytes) {
        throw const FormatException();
      }
      assets.add(pending ?? await file!.readAsBytes());
    }
    return await ThemeArchive(pages, assets).encode();
  }

  /// Для ранее экспортированных одиночных тем.
  static Future<Map<String, String>> decode(
    Uint8List data, {
    DraftPictures? media,
  }) async => (await read(data, media: media, single: true)).first;

  static Future<List<Map<String, String>>> read(
    Uint8List data, {
    DraftPictures? media,
    bool single = false,
  }) async {
    final archive = await ThemeArchive.decode(data);
    if (single && archive.pages.length != 1) throw const FormatException();
    // Один стикер для нескольких состояний обрабатываем один раз. Фон
    // и кнопка проходят раздельные проверки разрешения и числа кадров.
    final cleaned = <(int, bool), Uint8List>{};
    for (final page in archive.pages) {
      for (final entry in page.slots.entries) {
        final wallpaper = entry.key == 'wallpaper';
        cleaned[(entry.value, wallpaper)] ??= await preparePicture(
          archive.images[entry.value],
          limit: wallpaper ? 1920 : 384,
        );
      }
    }
    final names = <(int, bool), String>{};
    for (final asset in cleaned.entries) {
      names[asset.key] =
          await (media?.stage(asset.value) ?? _saveBytes(asset.value));
    }
    return [
      for (final page in archive.pages)
        {
          ...page.style,
          for (final entry in page.slots.entries)
            entry.key: names[(entry.value, entry.key == 'wallpaper')]!,
        },
    ];
  }
}

typedef _Art = ({
  File? file,
  Uint8List? data,
  LottieComposition? vector,
  bool loop,
});

ImageProvider<Object> _image(_Art art) =>
    art.data != null ? MemoryImage(art.data!) : FileImage(art.file!);

// Файл рисунка с неизменным ключом не нужно перечитывать для каждого кадра.
// После ухода со страницы освобождаем модель вектора и её первый кадр.
// Riverpod не экспортирует тип фабрики family.
// ignore: specify_nonobvious_property_types
final _pictures = FutureProvider.autoDispose.family<_Art, String>((
  ref,
  key,
) async {
  _Art retain(_Art art) {
    if (art.loop && ref.mounted) {
      final image = _image(art);
      ref.onDispose(() => unawaited(image.evict()));
    }
    return art;
  }

  final selected = ref.read(draftPicturesProvider)[key];
  if (selected != null) {
    final vector = VectorSticker.matches(selected)
        ? await compute(StudioMedia.loadVector, selected)
        : null;
    return retain((
      file: null,
      data: selected,
      vector: vector,
      loop: LoopPicture.matches(selected),
    ));
  }
  final file = await _pictureFile(key);
  final header = await file
      .openRead(0, 30)
      .fold(BytesBuilder(copy: false), (b, c) => b..add(c));
  final start = header.takeBytes();
  if (VectorSticker.matches(start)) {
    if (await file.length() > VectorSticker.maxFile) {
      throw const FormatException();
    }
    final vector = await compute(
      StudioMedia.loadVector,
      await file.readAsBytes(),
    );
    return (file: file, data: null, vector: vector, loop: false);
  }
  return retain((
    file: file,
    data: null,
    vector: null,
    loop: LoopPicture.matches(start),
  ));
});

// Riverpod не экспортирует тип фабрики family.
// ignore: specify_nonobvious_property_types
final _posters = FutureProvider.autoDispose.family<ui.Image, String>((
  ref,
  key,
) async {
  final bytes =
      ref.read(draftPicturesProvider)[key] ??
      await (await _pictureFile(key)).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  try {
    final poster = (await codec.getNextFrame()).image;
    if (ref.mounted) {
      ref.onDispose(poster.dispose);
    } else {
      poster.dispose();
    }
    return poster;
  } finally {
    codec.dispose();
  }
});

class StudioPicture extends ConsumerWidget {
  const StudioPicture(
    this.id, {
    required this.fallback,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.animate = false,
    super.key,
  });
  final String id;
  final Widget fallback;
  final BoxFit fit;
  final Alignment alignment;
  final bool animate;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Скрытую вкладку оставляем смонтированной ради её состояния. Без
    // подписки на рисунок Riverpod освободит модель Lottie и кадр WebP.
    if (!TickerMode.valuesOf(context).enabled ||
        !ref.watch(studioVisibleProvider)) {
      return fallback;
    }
    final art = ref.watch(_pictures(id)).value;
    if (art == null) return fallback;
    final playing =
        animate &&
        (art.loop || art.vector != null) &&
        !MediaQuery.disableAnimationsOf(context) &&
        DecorationActivity.activeOf(context) &&
        ref.watch(motionAllowedProvider) &&
        ref.watch(glassQualityProvider) != GlassQuality.low;
    if (art.vector case final vector?) {
      return RepaintBoundary(
        child: ExcludeSemantics(
          child: Lottie(
            composition: vector,
            animate: playing,
            frameRate: const FrameRate(24),
            fit: fit,
            alignment: alignment,
          ),
        ),
      );
    }
    if (art.loop && !playing) {
      final first = ref.watch(_posters(id)).value;
      return first == null
          ? fallback
          : RawImage(image: first, fit: fit, alignment: alignment);
    }
    return RepaintBoundary(
      child: Image(
        image: _image(art),
        fit: fit,
        alignment: alignment,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

double buttonSize(Map<String, String> style) => switch (style['buttonSize']) {
  'small' => .82,
  'large' => 1.18,
  _ => 1,
};
int studioPercent(Map<String, String> style, String key, int fallback) =>
    (int.tryParse(style[key] ?? '') ?? fallback).clamp(0, 100);

Alignment photoFocus(Map<String, String> style) => Alignment(
  studioPercent(style, 'photoX', 50) / 50 - 1,
  studioPercent(style, 'photoY', 50) / 50 - 1,
);

Color gradientStart(Map<String, String> style) =>
    studioColor(style, 'gradientFrom', accentOf(style));
Color gradientEnd(Map<String, String> style) =>
    studioColor(style, 'gradientTo', const Color(0xff126889));
Color studioColor(Map<String, String> style, String key, Color fallback) {
  final v = int.tryParse(style[key] ?? '', radix: 16);
  return v == null || v < 0 || v > 0xffffff ? fallback : Color(0xff000000 | v);
}

/// Статус может стоять на поверхности или на слегка тонированной плашке.
/// Подбираем ближайший читаемый оттенок только для конкретного кадра.
Color studioStatusColor(Map<String, String> style, ColorScheme colors) {
  final dark = colors.brightness == Brightness.dark;
  final fallback = dark ? PvColors.signal : PvLightColors.signal;
  var ink = studioColor(
    style,
    'statusColor',
    studioColor(style, 'onColor', fallback),
  );
  for (var i = 0; i < 32; i++) {
    final fill = Color.alphaBlend(
      ink.withValues(alpha: .10),
      colors.surfaceContainerHighest,
    );
    final contrast =
        (ink.computeLuminance() + .05) / (fill.computeLuminance() + .05);
    if ((dark ? contrast : 1 / contrast) >= 4.5) break;
    ink = Color.lerp(ink, dark ? Colors.white : Colors.black, .09)!;
  }
  return ink;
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
    alpha: opacity == null ? fallback : 1 - opacity.clamp(0, 100) * .006,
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
