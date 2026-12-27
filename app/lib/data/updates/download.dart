import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:pvpnass/data/updates/release_transport.dart';
import 'package:pvpnass/data/updates/releases.dart';

bool trustedDownload(Uri url) =>
    url.scheme == 'https' &&
    url.port == 443 &&
    url.userInfo.isEmpty &&
    !url.hasFragment &&
    url.path.isNotEmpty &&
    const {
      'release-assets.githubusercontent.com',
      'objects.githubusercontent.com',
    }.contains(url.host);

Future<int> verifyRelease(Stream<List<int>> stream, String expected) async {
  var length = 0;
  final hash = await sha256
      .bind(
        stream.map((chunk) {
          length += chunk.length;
          if (length > releaseByteLimit) throw const FormatException('size');
          return chunk;
        }),
      )
      .single;
  if (length == 0 || hash.toString() != expected.toLowerCase()) {
    throw const FormatException('checksum');
  }
  return length;
}

/// Сначала запись порциями в закрытый каталог, затем проверка самого файла.
/// Даже большой установщик не нужно целиком хранить в памяти Flutter.
Future<void> stageRelease(
  Stream<List<int>> stream,
  File file,
  String digest, {
  int? total,
  void Function(int)? onProgress,
}) async {
  await file.create(exclusive: true);
  try {
    var size = 0;
    var last = -1;
    final throttle = Stopwatch()..start();
    final sink = await file.open(mode: FileMode.writeOnly);
    try {
      await for (final chunk in stream) {
        size += chunk.length;
        if (size > releaseByteLimit || total != null && size > total) {
          throw const FormatException('size');
        }
        await sink.writeFrom(chunk);
        if (total != null && total > 0 && onProgress != null) {
          final percent = (size * 100 ~/ total).clamp(0, 100);
          if (percent > last &&
              (percent == 100 || throttle.elapsedMilliseconds >= 120)) {
            last = percent;
            throttle.reset();
            onProgress(percent);
          }
        }
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
    if (total != null && size != total) throw const FormatException('size');
    await verifyRelease(file.openRead(), digest);
  } on Object {
    if (file.existsSync()) await file.delete();
    rethrow;
  }
}

bool validPackage(ReleaseAsset asset, String platform) {
  final version = asset.version.name;
  final name = asset.file;
  final tag = asset.url.pathSegments.elementAtOrNull(4);
  if (platform.startsWith('android-') &&
      ReleaseVersion.androidTag(tag ?? '')?.name != version) {
    return false;
  }
  if (platform.isEmpty ||
      !const {
        'android-arm64-v8a.apk',
        'android-armeabi-v7a.apk',
        'android-x86_64.apk',
        'windows-x64-setup.exe',
        'linux-x64.deb',
      }.contains(platform)) {
    return false;
  }
  return (name == 'PVPNASS-$version-$platform' ||
          platform.startsWith('android-') &&
              name == 'PVPNASS-$version-android-universal.apk') &&
      (tag == 'v$version' || tag == 'v$version-${platform.split('-').first}') &&
      asset.url ==
          Uri.https(
            'github.com',
            '/$releaseRepo/releases/download/$tag/$name',
          ) &&
      RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(asset.digest);
}

class ReleaseDownload {
  ReleaseDownload({
    this.onProgress,
    String? current,
    ReleaseTransport? transport,
    String? platform,
  }) : _transport = transport ?? ReleaseTransport(current ?? 'unknown'),
       _platform = platform ?? platformAsset ?? '';

  final void Function(int)? onProgress;
  final ReleaseTransport _transport;
  final String _platform;
  bool _closed = false;
  void close() {
    if (_closed) return;
    _closed = true;
    _transport.close();
  }

  Future<void> fetch(ReleaseAsset asset, File destination) async {
    if (!validPackage(asset, _platform)) throw const FormatException('url');
    var url = asset.url;
    for (var step = 0; step < 4; step++) {
      if (_closed) throw const HttpException('closed');
      final response = await _transport.open(url);
      if (_closed) throw const HttpException('closed');
      if (const {301, 302, 303, 307, 308}.contains(response.status)) {
        final location = response.headers['location'];
        if (location == null || location.isEmpty || location.length > 16384) {
          throw const FormatException('location');
        }
        final next = url.resolve(location);
        if (!trustedDownload(next)) throw const FormatException('redirect');
        // Закрываем предыдущий ответ перед следующим шагом. Не скачиваем
        // тело перенаправления, размер которого не связан с размером APK.
        await response.body.take(0).drain<void>();
        url = next;
        continue;
      }
      if (response.status != 200) throw const HttpException('response');
      final length = response.length;
      final size = asset.size ?? length;
      if (size == null ||
          size <= 0 ||
          size > releaseByteLimit ||
          length != null && length != size) {
        throw const FormatException('size');
      }
      await stageRelease(
        response.body.timeout(const Duration(seconds: 25)),
        destination,
        asset.digest,
        total: size,
        onProgress: onProgress,
      );
      return;
    }
    throw const FormatException('redirects');
  }
}
