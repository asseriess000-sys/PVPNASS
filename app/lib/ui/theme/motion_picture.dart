import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ffmpeg_kit_flutter_new_video/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_video/return_code.dart';
import 'package:flutter/foundation.dart';
import 'package:lottie/lottie.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pvpnass/data/themes/sticker_media.dart';

abstract final class StudioMedia {
  static const int maxSource = 25 * 1024 * 1024;
  static const int maxImage = 10 * 1024 * 1024;

  static Future<LottieComposition> loadVector(Uint8List clean) async =>
      _parseVector(await VectorSticker.validatedJson(clean));

  static LottieComposition _parseVector(Uint8List bytes) {
    final composition = LottieComposition.parseJsonBytes(bytes);
    if (composition.images.isNotEmpty ||
        composition.duration.inMilliseconds <= 0 ||
        composition.duration.inMilliseconds > 5100) {
      throw const FormatException();
    }
    return composition;
  }

  // При выборе стикера нужны и очищенные байты для черновика, и готовая
  // модель для экрана. Получаем оба значения за один разбор в изоляте.
  static Future<({Uint8List encoded, LottieComposition composition})>
  prepareVector(Uint8List data) async {
    if (data.length > VectorSticker.maxFile) throw const FormatException();
    return await compute(_prepareVector, data);
  }

  static Future<({Uint8List encoded, LottieComposition composition})>
  _prepareVector(Uint8List data) async {
    final result = await VectorSticker.prepare(data);
    return (encoded: result.encoded, composition: _parseVector(result.json));
  }

  static Future<Uint8List> _cleanVector(Uint8List data) async =>
      (await _prepareVector(data)).encoded;

  /// Распаковка и разбор вектора идут вне потока интерфейса. В копии и
  /// экспортируемые темы исходные видео и дорожки со звуком не попадают.
  static Future<Uint8List?> motion(
    Uint8List input, {
    required bool wallpaper,
    required bool allowVideo,
  }) async {
    if (VectorSticker.matches(input)) {
      if (input.length > VectorSticker.maxFile) throw const FormatException();
      return await compute(_cleanVector, input);
    }
    var data = input;
    final format = LoopPicture.videoFormat(data);
    if (format != null) {
      if (!allowVideo || data.length > maxSource) throw const FormatException();
      data = await _convert(data, format, wallpaper);
    }
    if (!LoopPicture.matches(data)) {
      if (format == null) return null;
      // Однокадровый GIF конвертер может вернуть обычным WebP.
      if (!LoopPicture.webp(data)) throw const FormatException();
      return await raster(
        data,
        limit: wallpaper ? LoopPicture.maxWallpaper : LoopPicture.maxSticker,
      );
    }
    final clean = LoopPicture.clean(data, wallpaper: wallpaper);
    await _readImage(
      clean,
      limit: wallpaper ? LoopPicture.maxWallpaper : LoopPicture.maxSticker,
      verify: true,
    );
    return clean;
  }

  static List<String> videoArguments(
    String format,
    String input,
    String output, {
    required bool wallpaper,
  }) {
    if (!const {'mov', 'matroska', 'gif'}.contains(format)) {
      throw const FormatException();
    }
    final side = wallpaper ? LoopPicture.maxWallpaper : LoopPicture.maxSticker;
    final fps = wallpaper ? 18 : 24;
    return [
      '-hide_banner',
      '-nostdin',
      '-loglevel',
      'quiet',
      '-max_alloc',
      '67108864',
      '-protocol_whitelist',
      'file',
      '-format_whitelist',
      format,
      '-threads',
      '2',
      '-max_pixels',
      '16777216',
      '-f',
      format,
      if (format == 'mov') ...['-enable_drefs', '0', '-use_absolute_path', '0'],
      if (format == 'matroska') ...['-c:v', 'libvpx-vp9'],
      '-i',
      input,
      '-map',
      '0:v:0',
      '-map_metadata',
      '-1',
      '-map_chapters',
      '-1',
      '-an',
      '-sn',
      '-dn',
      '-t',
      if (wallpaper) '6' else '4',
      '-vf',
      "fps=$fps,scale='min($side,iw)':'min($side,ih)':force_original_aspect_ratio=decrease:force_divisible_by=2:flags=bicubic,setsar=1",
      '-frames:v',
      if (wallpaper) '108' else '96',
      '-threads',
      '2',
      '-c:v',
      'libwebp_anim',
      '-quality',
      if (wallpaper) '72' else '82',
      '-compression_level',
      '3',
      '-loop',
      '0',
      '-fs',
      '${LoopPicture.maxFile}',
      '-f',
      'webp',
      output,
    ];
  }

  static Future<Uint8List> _convert(
    Uint8List bytes,
    String format,
    bool wallpaper,
  ) async {
    // Только наши временные имена. Имя с телефона никогда не попадает
    // в аргументы, внешние плейлисты и ссылки в контейнерах не разрешаем.
    final dir = await (await getTemporaryDirectory()).createTemp('pv-media-');
    try {
      final source = File(p.join(dir.path, 'source.bin'));
      final target = File(p.join(dir.path, 'result.webp'));
      await source.writeAsBytes(bytes);
      final done = Completer<bool>();
      final session = await FFmpegKit.executeWithArgumentsAsync(
        videoArguments(format, source.path, target.path, wallpaper: wallpaper),
        (s) async {
          try {
            final code = await s.getReturnCode();
            if (!done.isCompleted) done.complete(ReturnCode.isSuccess(code));
          } on Object {
            if (!done.isCompleted) done.complete(false);
          }
        },
      );
      final success = await done.future.timeout(
        const Duration(seconds: 35),
        onTimeout: () async {
          final id = session.getSessionId();
          if (id != null) await FFmpegKit.cancel(id);
          return false;
        },
      );
      if (!success ||
          !target.existsSync() ||
          await target.length() > LoopPicture.maxFile) {
        throw const FormatException();
      }
      return await target.readAsBytes();
    } finally {
      try {
        await dir.delete(recursive: true);
      } on FileSystemException {
        // ОС освободит кэш, если отменённый декодер ещё закрывает файл.
      }
    }
  }

  static Future<Uint8List> raster(Uint8List data, {required int limit}) =>
      _readImage(data, limit: limit, verify: false);

  /// Для сетки нужен только первый кадр. Не перекодируем его в PNG и
  /// не кладём в общий ImageCache. Владельцем изображения становится сетка.
  static Future<ui.Image> thumbnail(Uint8List bytes) => _withDecoder(
    bytes,
    limit: 128,
    maxPixels: 1024 * 1024,
    decode: (codec) async => (await codec.getNextFrame()).image,
  );

  static Future<Uint8List> _readImage(
    Uint8List bytes, {
    required int limit,
    required bool verify,
  }) => _withDecoder(
    bytes,
    limit: limit,
    maxPixels: 16000000,
    decode: (codec) async {
      if (verify) {
        if (codec.frameCount < 1 || codec.frameCount > 120) {
          throw const FormatException();
        }
        for (var i = 0; i < codec.frameCount; i++) {
          (await codec.getNextFrame()).image.dispose();
        }
        return bytes;
      }
      final frame = (await codec.getNextFrame()).image;
      try {
        final data = await frame.toByteData(format: ui.ImageByteFormat.png);
        if (data == null || data.lengthInBytes > maxImage) {
          throw const FormatException();
        }
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        frame.dispose();
      }
    },
  );

  static Future<T> _withDecoder<T>(
    Uint8List bytes, {
    required int limit,
    required int maxPixels,
    required Future<T> Function(ui.Codec codec) decode,
  }) async {
    if (bytes.length > maxImage ||
        bytes.length < 12 ||
        limit <= 0 ||
        limit > 1920 ||
        !(bytes[0] == 0xff && bytes[1] == 0xd8 ||
            bytes[0] == 137 &&
                bytes[1] == 80 &&
                bytes[2] == 78 &&
                bytes[3] == 71 ||
            LoopPicture.webp(bytes))) {
      throw const FormatException();
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final image = await ui.ImageDescriptor.encoded(buffer);
      try {
        final w = image.width;
        final h = image.height;
        if (w * h > maxPixels || w <= 0 || h <= 0) {
          throw const FormatException();
        }
        final factor = (limit / (w > h ? w : h)).clamp(0.0, 1.0);
        final codec = await image.instantiateCodec(
          targetWidth: (w * factor).round().clamp(1, limit),
          targetHeight: (h * factor).round().clamp(1, limit),
        );
        try {
          return await decode(codec);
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
}
