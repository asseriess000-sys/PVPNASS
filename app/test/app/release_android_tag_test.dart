import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/updates/download.dart';
import 'package:pvpnass/data/updates/release_transport.dart';
import 'package:pvpnass/data/updates/releases.dart';

const _platform = 'android-arm64-v8a.apk';

ReleaseAsset _asset(String version, String suffix) {
  final name = 'PVPNASS-$version-$_platform';
  return ReleaseAsset(
    ReleaseVersion.parse(version)!,
    name,
    'd' * 64,
    Uri.https(
      'github.com',
      '/$releaseRepo/releases/download/v$version$suffix/$name',
    ),
  );
}

Map<String, Object?> _item(ReleaseAsset asset) => {
  'draft': false,
  'tag_name': asset.url.pathSegments[4],
  'prerelease': asset.version.preview,
  'assets': [
    {
      'name': asset.file,
      'digest': 'sha256:${asset.digest}',
      'size': 82,
      'state': 'uploaded',
      'browser_download_url': asset.url.toString(),
    },
  ],
};

class _Pages implements ReleaseTransport {
  int number = 0;
  @override
  Future<ReleaseResponse> open(Uri url, {String? etag}) async {
    number++;
    final page = number == 3 || number == 5 ? 2 : 1;
    expect(
      url,
      Uri.https('api.github.com', '/repos/$releaseRepo/releases', {
        'per_page': '100',
        'page': '$page',
      }),
    );
    if (number == 1) {
      expect(etag, isNull);
      return ReleaseResponse(200, const {
        'etag': '"old"',
      }, Stream.value(utf8.encode('[{"id":1}]')));
    }
    if (number == 2) {
      expect(etag, '"old"');
      return const ReleaseResponse(304, {
        'etag': '"new"',
        'link': '<https://unrelated.invalid/?page=99>; rel="next"',
      }, Stream.empty());
    }
    if (page == 2) {
      expect(etag, isNull);
      return ReleaseResponse(
        200,
        const {},
        Stream.value(utf8.encode('[{"id":2}]')),
      );
    }
    expect(etag, '"new"');
    if (number == 4) return const ReleaseResponse(304, {}, Stream.empty());
    return const ReleaseResponse(304, {
      'link': '<https://unrelated.invalid/>; rel="prev"',
    }, Stream.empty());
  }

  @override
  void close() {}
}

void main() {
  test('Android considers only tags and APK versions it can install', () {
    for (final suffix in ['', '-android']) {
      for (final version in [
        '0.1.0-beta.1',
        '1.0.0-rc.3',
        '1.0.9',
        '1.0.9-beta.10',
      ]) {
        final file = _asset(version, suffix);
        expect(validPackage(file, _platform), isTrue);
        expect(
          selectRelease(
            [_item(file)],
            current: '0.0.1',
            platform: _platform,
            preview: true,
          )!.version.name,
          version,
        );
      }
      final stable = _asset('1.0.9', suffix);
      for (final version in [
        '1.0.10+20',
        '1.0.10-rc.1+20',
        '1.0.10-beta.1+21',
        '1.0.10-beta.0',
        '1.0.10-rc.01',
        '01.0.10',
        '1.00.10',
        '1.0.010',
      ]) {
        final invalid = _asset(version, suffix);
        expect(validPackage(invalid, _platform), isFalse, reason: version);
        expect(
          selectRelease(
            [_item(invalid), _item(stable)],
            current: '1.0.9-beta.2',
            platform: _platform,
            preview: true,
          )!.version.name,
          '1.0.9',
          reason: version,
        );
      }
    }
    expect(installedRelease('1.0.10+20', '2020'), '1.0.10');
    expect(installedRelease('1.0.9-beta.1+18', '2018'), '1.0.9-beta.1');
  });

  test('304 preserves cached bytes and refreshes ETag and pagination independently', () async {
    final pages = _Pages();
    final feed = ReleaseFeed(transport: (_) => pages);
    for (final count in [1, 2, 2, 1]) {
      final rows = await feed.fetch('1.0.9');
      expect(rows, hasLength(count));
      expect(rows.first, containsPair('id', 1));
    }
    expect(pages.number, 6);
  });
}
