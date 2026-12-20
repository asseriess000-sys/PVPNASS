import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:pvpnass/data/updates/releases.dart';

const int _limit = 128 * 1024 * 1024;

bool trustedDownload(Uri url) =>
    url.scheme == 'https' &&
    url.port == 443 &&
    url.userInfo.isEmpty &&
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
          if (length > _limit) throw const FormatException('size');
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
    final sink = file.openWrite();
    try {
      await sink.addStream(
        stream.map((chunk) {
          size += chunk.length;
          if (size > _limit) throw const FormatException('size');
          if (total != null && total > 0 && onProgress != null) {
            final percent = (size * 100 ~/ total).clamp(0, 100);
            if (percent > last &&
                (percent == 100 || throttle.elapsedMilliseconds >= 120)) {
              last = percent;
              throttle.reset();
              onProgress(percent);
            }
          }
          return chunk;
        }),
      );
    } finally {
      await sink.close();
    }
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
  ReleaseDownload({this.onProgress});
  final void Function(int)? onProgress;
  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
  void close() => _client.close(force: true);
  Future<void> fetch(ReleaseAsset asset, File destination) async {
    if (!validPackage(asset, platformAsset ?? '')) {
      throw const FormatException('url');
    }
    var url = asset.url;
    for (var step = 0; step < 4; step++) {
      final request = await _client.getUrl(url);
      request.followRedirects = false;
      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );
      if (response.isRedirect) {
        final next = url.resolve(
          response.headers.value(HttpHeaders.locationHeader) ?? '',
        );
        if (!trustedDownload(next)) throw const FormatException('redirect');
        await response.drain<void>().timeout(const Duration(seconds: 10));
        url = next;
        continue;
      }
      if (response.statusCode != 200 || response.contentLength > _limit) {
        throw const FormatException('response');
      }
      await stageRelease(
        response.timeout(const Duration(seconds: 25)),
        destination,
        asset.digest,
        total: response.contentLength,
        onProgress: onProgress,
      );
      return;
    }
    throw const FormatException('redirects');
  }
}
