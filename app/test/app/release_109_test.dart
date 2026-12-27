import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/app/app_updates.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/updates/download.dart';
import 'package:pvpnass/data/updates/release_transport.dart';
import 'package:pvpnass/data/updates/releases.dart';

const _arm = 'android-arm64-v8a.apk';
const _deb = 'linux-x64.deb';
const _digest =
    'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';

class _Transport implements ReleaseTransport {
  _Transport(this.reply);

  final ReleaseResponse Function(Uri, String?) reply;
  final calls = <(Uri, String?)>[];
  bool closed = false;

  @override
  void close() => closed = true;

  @override
  Future<ReleaseResponse> open(Uri url, {String? etag}) async {
    calls.add((url, etag));
    return reply(url, etag);
  }
}

Map<String, Object?> _item(
  String version, {
  String platform = _arm,
  String suffix = '',
  bool? prerelease,
  int size = 3,
  String state = 'uploaded',
  String digest = _digest,
}) {
  final tag = 'v$version$suffix';
  final file = 'PVPNASS-$version-$platform';
  return {
    'tag_name': tag,
    'draft': false,
    'prerelease': prerelease ?? version.contains('-'),
    'published_at': '2026-12-27T00:00:00Z',
    'assets': [
      {
        'name': file,
        'digest': 'sha256:$digest',
        'size': size,
        'state': state,
        'browser_download_url':
            'https://github.com/$releaseRepo/releases/download/$tag/$file',
      },
    ],
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('installed preview versions survive platforms stripping suffixes', () {
    expect(installedRelease('1.0.9+18', '18'), '1.0.9-beta.1');
    expect(installedRelease('1.0.9', '2018'), '1.0.9-beta.1');
    expect(installedRelease('1.0.9+19', '19'), '1.0.9-beta.2');
    expect(installedRelease('1.0.9-beta.10+20', '2020'), '1.0.9-beta.10');
    for (final offset in [0, 1000, 2000, 4000]) {
      for (final suffix in [1, 2]) {
        final build = 17 + suffix + offset;
        final version = '1.0.9-beta.$suffix';
        expect(installedRelease(version, '$build'), version);
        expect(installedRelease('$version+$build', '$build'), version);
        expect(installedRelease('1.0.9', '$build'), version);
      }
    }
    expect(installedRelease('1.0.9', '2020'), '1.0.9');
  });

  test('beta is opt-in even on first launch of a beta installation', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final scope = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        appVersionProvider.overrideWithValue('1.0.9-beta.2'),
        releasesProvider.overrideWithValue(
          (_) async => [
            _item('1.0.9-beta.10', platform: platformAsset!),
            _item('1.0.8', platform: platformAsset!),
          ],
        ),
      ],
    );
    addTearDown(scope.dispose);
    final controller = scope.read(updateProvider.notifier);
    await controller.check();
    expect(scope.read(updateProvider).asset, isNull);
    expect(scope.read(updateProvider).status, UpdateStatus.awaitingStable);
    await db.settingsDao.put('updates.beta', 'on');
    await controller.check();
    expect(scope.read(updateProvider).asset?.version.name, '1.0.9-beta.10');
    await db.settingsDao.put('updates.beta', 'off');
    expect(
      await controller.selected(scope.read(updateProvider).asset!),
      isFalse,
    );
    await controller.check();
    expect(scope.read(updateProvider).asset, isNull);
  });

  test(
    're-check catches replaced APK and channel changes during a request',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final pending = Completer<List<Object?>>();
      var count = 0;
      final scope = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          releasesProvider.overrideWithValue((_) async {
            if (++count == 3) return await pending.future;
            return [
              _item(
                '1.0.9',
                platform: platformAsset!,
                digest: count == 1 ? _digest : 'b' * 64,
              ),
            ];
          }),
        ],
      );
      addTearDown(scope.dispose);
      final controller = scope.read(updateProvider.notifier);
      await controller.check();
      final asset = scope.read(updateProvider).asset!;
      expect(await controller.selected(asset), isTrue);
      expect(await controller.selected(asset, refresh: true), isFalse);
      final check = controller.check();
      while (count != 3) {
        await Future<void>.delayed(Duration.zero);
      }
      await db.settingsDao.put('updates.beta', 'on');
      pending.complete([_item('1.0.10', platform: platformAsset!)]);
      await check;
      expect(scope.read(updateProvider).asset, isNull);
    },
  );

  test(
    'page-specific ETags and safe pagination pick later compatible releases',
    () async {
      final clients = <_Transport>[];
      final feed = ReleaseFeed(
        transport: (_) {
          final transport = _Transport((url, tag) {
            expect(url.host, 'api.github.com');
            expect(url.path, '/repos/$releaseRepo/releases');
            final page = url.queryParameters['page']!;
            if (tag != null) {
              expect(tag, '"$page"');
              return const ReleaseResponse(304, {}, Stream.empty());
            }
            return ReleaseResponse(200, {
              if (page == '1')
                'link': '<https://untrusted.invalid/>; rel="next"',
              'etag': '"$page"',
            }, Stream.value(utf8.encode(jsonEncode([_item('1.0.$page')]))));
          });
          clients.add(transport);
          return transport;
        },
      );
      for (var i = 0; i < 2; i++) {
        final items = await feed.fetch('1.0.0');
        expect(
          selectRelease(
            items,
            current: '1.0.0',
            platform: _arm,
            preview: false,
          )?.version.name,
          '1.0.2',
        );
        expect(clients[i].closed, isTrue);
        expect(clients[i].calls, hasLength(2));
      }
    },
  );

  test(
    'a failed or unlimited next page never returns partial results',
    () async {
      for (final status in [200, 304, 403, 429, 500]) {
        final client = _Transport((url, _) {
          if (url.queryParameters['page'] != '1' && status != 200) {
            return ReleaseResponse(status, const {
              'retry-after': '200',
            }, const Stream.empty());
          }
          return ReleaseResponse(200, const {
            'link': '<ignored>; rel="next"',
          }, Stream.value(utf8.encode('[]')));
        });
        await expectLater(
          ReleaseFeed(transport: (_) => client).fetch('1.0.8'),
          throwsA(
            status == 403 || status == 429
                ? isA<ReleaseRateLimit>()
                : isA<HttpException>(),
          ),
        );
        expect(client.closed, isTrue);
        expect(client.calls.length, status == 200 ? 8 : 2);
      }
    },
  );

  test(
    'Android metadata and package bytes never fall back after native error',
    () async {
      const channel = MethodChannel('pvpnass/vpn');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        switch (call.method) {
          case 'releaseOpen':
            return {'status': 200, 'headers': <String, String>{}};
          case 'releaseRead':
            throw PlatformException(code: 'release_network');
          default:
            return null;
        }
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final feed = ReleaseFeed(transport: AndroidReleaseTransport.new);
      await expectLater(
        feed.fetch('PVPNASS/test'),
        throwsA(isA<PlatformException>()),
      );
      expect(calls, ['releaseOpen', 'releaseRead', 'releaseClose']);
    },
  );

  test(
    'redirect stays bound to one transfer and exact digest and length',
    () async {
      final dir = await Directory.systemTemp.createTemp('pvpnass-pkg-');
      addTearDown(() => dir.delete(recursive: true));
      final asset = selectRelease(
        [_item('1.0.9')],
        current: '1.0.8',
        platform: _arm,
        preview: false,
      )!;
      final path = File('${dir.path}/test.apk');
      final client = _Transport((url, etag) {
        expect(etag, isNull);
        if (url.host == 'github.com') {
          return const ReleaseResponse(302, {
            'location': 'https://release-assets.githubusercontent.com/package',
          }, Stream.empty());
        }
        return ReleaseResponse(200, const {
          'content-length': '3',
        }, Stream.value([97, 98, 99]));
      });
      final download = ReleaseDownload(platform: _arm, transport: client);
      try {
        await download.fetch(asset, path);
        expect(await path.readAsBytes(), [97, 98, 99]);
        expect(client.calls, hasLength(2));
      } finally {
        download.close();
      }
      expect(client.closed, isTrue);
    },
  );

  test('release, beta and installer selection follow the same channel', () {
    for (final platform in [_arm, _deb]) {
      final tag = platform == _deb ? '-linux' : '-android';
      final feed = [
        _item('1.0.9-beta.2', platform: platform),
        _item('1.0.9-beta.10', platform: platform, suffix: tag),
        _item('1.0.8', platform: platform),
      ];
      ReleaseAsset? select(String current, {bool beta = true}) => selectRelease(
        feed.reversed.toList(),
        current: current,
        platform: platform,
        preview: beta,
      );
      expect(select('1.0.9-beta.2', beta: false), isNull);
      final next = select('1.0.9-beta.2');
      expect(next?.version.name, '1.0.9-beta.10');
      expect(validPackage(next!, platform), isTrue);
      feed.add(_item('1.0.9', platform: platform));
      expect(select('1.0.9-beta.10')?.version.name, '1.0.9');
      expect(select('1.0.9-beta.10', beta: false)?.version.name, '1.0.9');
      feed.add(_item('1.0.10', platform: platform));
      expect(select('1.0.9')?.version.name, '1.0.10');
    }
  });

  test('unpublished and contradictory assets cannot hide a compatible one', () {
    for (final bad in [
      _item('1.0.10', prerelease: true),
      _item('1.0.10-beta.1', prerelease: false),
      _item('1.0.10', size: 0),
      _item('1.0.10', size: 1 << 29),
      _item('1.0.10', state: 'starter'),
      _item('1.0.10', suffix: '-linux'),
      {..._item('1.0.10'), 'published_at': null},
      {..._item('1.0.10'), 'draft': true},
    ]) {
      final found = selectRelease(
        [_item('1.0.9'), bad],
        current: '1.0.8',
        platform: _arm,
        preview: true,
      );
      expect(found?.version.name, '1.0.9', reason: bad.toString());
    }
  });

  test('a valid hash never waives the announced content length', () async {
    final dir = await Directory.systemTemp.createTemp('pvpnass-109-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/test.apk');
    for (final size in [2, 4]) {
      await expectLater(
        stageRelease(Stream.value([97, 98, 99]), file, _digest, total: size),
        throwsFormatException,
      );
      expect(file.existsSync(), isFalse);
    }
  });
}
