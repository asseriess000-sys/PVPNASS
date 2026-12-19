import 'dart:io';
import 'dart:typed_data';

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

Future<Uint8List> verifyRelease(
  Stream<List<int>> stream,
  String expected,
) async {
  final buffer = BytesBuilder(copy: false);
  await for (final chunk in stream) {
    if (buffer.length + chunk.length > _limit) {
      throw const FormatException('size');
    }
    buffer.add(chunk);
  }
  final bytes = buffer.takeBytes();
  if (bytes.isEmpty ||
      sha256.convert(bytes).toString() != expected.toLowerCase()) {
    throw const FormatException('checksum');
  }
  return bytes;
}

/// Только явно выбранный файл из проверенного ответа GitHub. Никаких
/// конфигов подключения и автоматического запуска загруженной программы.
class ReleaseDownload {
  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
  void close() => _client.close(force: true);
  Future<Uint8List> fetch(ReleaseAsset asset) async {
    if (asset.url.scheme != 'https' ||
        asset.url.host != 'github.com' ||
        asset.url.port != 443 ||
        asset.url.userInfo.isNotEmpty ||
        !asset.url.path.startsWith('/$releaseRepo/releases/download/') ||
        asset.url.pathSegments.last != asset.file) {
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
      return await verifyRelease(
        response.timeout(const Duration(seconds: 25)),
        asset.digest,
      );
    }
    throw const FormatException('redirects');
  }
}
