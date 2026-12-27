import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/app/app_updates.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/updates/download.dart';
import 'package:pvpnass/data/updates/installer.dart';
import 'package:pvpnass/data/updates/release_notes.dart';
import 'package:pvpnass/data/updates/releases.dart';
import 'package:pvpnass/data/vpn/endpoint_probe.dart';

void main() {
  test(
    'download accepts only exact release bytes and trusted redirect hosts',
    () async {
      const abc =
          'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';
      Stream<List<int>> data(int last) => Stream.fromIterable([
        [97],
        [98, last],
      ]);
      expect(await verifyRelease(data(99), abc), 3);
      final folder = await Directory.systemTemp.createTemp('pvpnass-test-');
      addTearDown(() => folder.delete(recursive: true));
      final file = File('${folder.path}/update.apk');
      await expectLater(
        stageRelease(data(100), file, abc),
        throwsFormatException,
      );
      expect(file.existsSync(), isFalse);
      final progress = <int>[];
      await stageRelease(
        data(99),
        file,
        abc,
        total: 3,
        onProgress: progress.add,
      );
      expect(progress.last, 100);
      expect(await file.readAsBytes(), [97, 98, 99]);
      await expectLater(
        stageRelease(data(100), file, abc),
        throwsA(isA<FileSystemException>()),
      );
      expect(await file.readAsBytes(), [97, 98, 99]);
      await expectLater(verifyRelease(data(100), abc), throwsFormatException);
      await expectLater(
        verifyRelease(const Stream.empty(), abc),
        throwsFormatException,
      );
      expect(
        trustedDownload(
          Uri.parse('https://release-assets.githubusercontent.com/build'),
        ),
        isTrue,
      );
      for (final url in [
        'http://release-assets.githubusercontent.com/x',
        'https://objects.githubusercontent.com.evil.example/path',
        'https://objects.githubusercontent.com:8443/path',
        'https://someone@objects.githubusercontent.com/path',
      ]) {
        expect(trustedDownload(Uri.parse(url)), isFalse);
      }
    },
  );
  test(
    'staged APK survives a delayed installer and is cleaned on return',
    () async {
      for (final success in [true, false]) {
        final folder = await Directory.systemTemp.createTemp('stage-test-');
        addTearDown(() async {
          if (folder.existsSync()) await folder.delete(recursive: true);
        });
        final apk = await File('${folder.path}/PVPNASS-example.apk')
            .writeAsBytes([1, 2]);
        final result = Completer<InstallStatus>();
        final pending = withStagedInstaller(apk, () => result.future);
        await Future<void>.delayed(Duration.zero);
        expect(await apk.readAsBytes(), [1, 2]);
        if (success) {
          result.complete(InstallStatus.started);
          expect(await pending, InstallStatus.started);
        } else {
          result.completeError(const FormatException());
          await expectLater(pending, throwsFormatException);
        }
        expect(folder.existsSync(), isFalse);
      }
    },
  );
  const win = 'windows-x64-setup.exe';
  const arm = 'android-arm64-v8a.apk';
  Map<String, Object?> release(
    String version,
    String platform, {
    bool draft = false,
    bool invalid = false,
  }) {
    final tag = 'v$version${platform == arm ? '-android' : ''}';
    final file = 'PVPNASS-$version-$platform';
    return {
      'tag_name': tag,
      'draft': draft,
      'prerelease': version.contains('-'),
      'assets': [
        {
          'name': file,
          'digest': invalid ? 'bad' : 'sha256:${'a' * 64}',
          'browser_download_url':
              'https://github.com/$releaseRepo/releases/download/$tag/$file',
        },
      ],
    };
  }

  test('1.0.8 is recognized and never downgraded by the published feed', () {
    const builds = {
      win: '17',
      'android-armeabi-v7a.apk': '1017',
      arm: '2017',
      'android-x86_64.apk': '4017',
    };
    for (final entry in builds.entries) {
      final current = installedRelease('1.0.8+17', entry.value);
      expect(current, '1.0.8');
      expect(
        selectRelease(
          [release('1.0.7', entry.key)],
          current: current,
          platform: entry.key,
          preview: false,
        ),
        isNull,
      );
      expect(
        selectRelease(
          [release(current, entry.key)],
          current: '1.0.7',
          platform: entry.key,
          preview: false,
        )?.file,
        'PVPNASS-1.0.8-${entry.key}',
      );
    }
  });

  test('1.0.7 is recognized on Windows and all three Android builds', () {
    const builds = {
      win: '16',
      'android-armeabi-v7a.apk': '1016',
      arm: '2016',
      'android-x86_64.apk': '4016',
    };
    for (final entry in builds.entries) {
      final installed = installedRelease('1.0.7+16', entry.value);
      expect(installed, '1.0.7');
      final feed = [release('1.0.7', entry.key)];
      ReleaseAsset? check(String current) => selectRelease(
        feed,
        current: current,
        platform: entry.key,
        preview: false,
      );
      expect(check('1.0.6')?.file, 'PVPNASS-1.0.7-${entry.key}');
      expect(check(installed), isNull);
    }
  });

  test(
    'verified Android fallback needs consent and rechecks file and VPN',
    () async {
      for (final code in ['15', '1015', '2015', '4015']) {
        expect(installedRelease('1.0.6+15', code), '1.0.6');
      }
      for (final code in ['13', '1013', '2013', '4013']) {
        expect(installedRelease('1.0.5+13', code), '1.0.5');
      }
      for (final code in ['12', '1012', '2012', '4012']) {
        expect(installedRelease('1.0.4+12', code), '1.0.4');
      }
      for (final scenario in [
        'automatic',
        'declined',
        'accepted',
        'busy',
        'cancelled',
        'invalid',
        'once',
      ]) {
        final calls = <String>[];
        Future<InstallStatus> run() => installAndroidUpdate(
          launch: ({required system}) async {
            calls.add(system ? 'system' : 'auto');
            if (scenario == 'automatic') return true;
            if (scenario == 'cancelled') return null;
            if (!system || scenario == 'once') {
              throw PlatformException(code: 'system_installer');
            }
            return true;
          },
          confirmSystem: () async {
            calls.add('prompt');
            return scenario != 'declined';
          },
          verify: () async {
            calls.add('verify');
            if (scenario == 'invalid') throw const FormatException();
          },
          cancelled: () => false,
          idle: () => scenario != 'busy',
        );
        switch (scenario) {
          case 'automatic':
            expect(await run(), InstallStatus.started);
            expect(calls, ['auto']);
          case 'cancelled':
            expect(await run(), InstallStatus.cancelled);
            expect(calls, ['auto']);
          case 'busy':
            expect(await run(), InstallStatus.busy);
            expect(calls, ['auto', 'prompt']);
          case 'declined':
            expect(await run(), InstallStatus.cancelled);
            expect(calls, ['auto', 'prompt']);
          case 'invalid':
            await expectLater(run(), throwsFormatException);
            expect(calls, ['auto', 'prompt', 'verify']);
          default:
            if (scenario == 'once') {
              await expectLater(run(), throwsA(isA<PlatformException>()));
            } else {
              expect(await run(), InstallStatus.started);
            }
            expect(calls, ['auto', 'prompt', 'verify', 'system']);
        }
      }
    },
  );

  test('release notes belong only to the selected asset and language', () {
    for (final code in ['11', '1011', '2011', '4011']) {
      expect(installedRelease('1.0.3+11', code), '1.0.3');
    }
    const body =
        '## Новое\r\n- **Заголовок** — Текст\n## New\n- Test\n## Fixes\n- [file](https://test.invalid)\n## Download\n- package';
    final found = selectRelease(
      [
        {...release('1.0.3', win), 'body': body},
        {...release('1.0.4', arm), 'body': '## New\n- other'},
      ],
      current: '1.0.2',
      platform: win,
      preview: false,
    )!;
    final ru = releaseNotes(found.notes, 'ru');
    expect(ru.length, 1);
    expect(ru[ChangeKind.added]!.single, (
      title: 'Заголовок',
      detail: '— Текст',
    ));
    final en = releaseNotes(found.notes, 'en');
    expect(en.length, 1);
    expect(en[ChangeKind.added]!.single.detail, 'Test');
    expect(releaseNotes('## New\n- ${'x' * 65536}', 'en'), isEmpty);
    expect(releaseNotes('## Installation\n- next', 'ru'), isEmpty);
  });

  test(
    'GitHub throttling rejects duplicate manual and background checks',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var calls = 0;
      final reset = DateTime.now().add(const Duration(minutes: 10));
      final scope = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          releasesProvider.overrideWithValue((_) async {
            calls++;
            throw ReleaseRateLimit(reset);
          }),
        ],
      );
      addTearDown(scope.dispose);
      final controller = scope.read(updateProvider.notifier);
      await controller.check();
      await controller.check();
      await controller.check(automatic: true);
      expect(calls, 1);
      expect(controller.retryAt, reset);
      expect(scope.read(updateProvider).status, UpdateStatus.limited);
    },
  );

  test('malformed release cannot hide a valid update for either platform', () {
    for (final platform in [arm, win]) {
      final next = selectRelease(
        [release('1.0.2', platform), release('1.0.${'9' * 24}', platform)],
        current: '1.0.1',
        platform: platform,
        preview: false,
      );
      expect(next?.version.name, '1.0.2');
    }
    for (final build in ['10', '1010', '2010', '4010']) {
      expect(installedRelease('1.0.2+10', build), '1.0.2');
    }
  });

  test('exact ABI wins across separate tags with the same version', () {
    final first = release('1.0.2', 'android-universal.apk');
    final second = release('1.0.2', arm);
    for (final feed in [
      [first, second],
      [second, first],
    ]) {
      final next = selectRelease(
        feed,
        current: '1.0.1',
        platform: arm,
        preview: false,
      );
      expect(next?.file, 'PVPNASS-1.0.2-$arm');
    }
  });

  test('updates are bound to repository, version, architecture and folder', () {
    for (final platform in [arm, win]) {
      final next = selectRelease(
        [release('1.0.1', platform)],
        current: '1.0.0',
        platform: platform,
        preview: false,
      )!;
      expect(validPackage(next, platform), isTrue);
      expect(validPackage(next, platform == arm ? win : arm), isFalse);
      expect(
        validPackage(
          ReleaseAsset(
            next.version,
            next.file,
            next.digest,
            next.url.replace(query: 'bad'),
          ),
          platform,
        ),
        isFalse,
      );
      expect(
        validPackage(
          ReleaseAsset(
            next.version,
            next.file,
            next.digest,
            next.url.replace(host: 'fake.invalid'),
          ),
          platform,
        ),
        isFalse,
      );
      expect(installedRelease('1.0.1+9', '2009'), '1.0.1');
      expect(
        selectRelease(
          [release('1.0.1', platform)],
          current: '1.0.1',
          platform: platform,
          preview: true,
        ),
        isNull,
      );
    }
    const dir = r'C:\User Data\PVPNASS';
    expect(windowsUpdateArgs(null, dir), isEmpty);
    expect(windowsUpdateArgs(r'C:\Other', dir), isEmpty);
    expect(windowsUpdateArgs('$dir\\', dir), [
      '/SP-',
      '/SILENT',
      '/NORESTART',
      '/PVPNASSUPDATE=1',
      '/DIR=$dir',
    ]);
  });

  test('RC3 selects its own stable package from a shared tag exactly once', () {
    const packages = {
      win: '7',
      arm: '2007',
      'android-armeabi-v7a.apk': '1007',
      'android-x86_64.apk': '4007',
    };
    const tag = 'v1.0.0';
    const extra = ['windows-x64.zip', 'windows-x64-setup.exe.sha256'];
    final stable = {
      'tag_name': tag,
      'draft': false,
      'prerelease': false,
      'assets': [
        for (final suffix in [...extra, ...packages.keys])
          {
            'name': 'PVPNASS-1.0.0-$suffix',
            'digest': 'sha256:${'b' * 64}',
            'browser_download_url':
                'https://github.com/$releaseRepo/releases/download/$tag/PVPNASS-1.0.0-$suffix',
          },
      ],
    };
    final feed = [
      release('1.0.0-rc.3', arm),
      release('1.0.1', win, draft: true),
      stable,
      release('1.0.0-rc.3', win),
    ];
    for (final entry in packages.entries) {
      final rc = installedRelease('1.0.0', entry.value);
      for (final preview in [false, true]) {
        final next = selectRelease(
          feed,
          current: rc,
          platform: entry.key,
          preview: preview,
        );
        expect(next?.file, 'PVPNASS-1.0.0-${entry.key}');
        expect(next?.version.name, '1.0.0');
        expect(
          selectRelease(
            feed,
            current: next!.version.name,
            platform: entry.key,
            preview: preview,
          ),
          isNull,
        );
      }
    }
  });

  test('versions compare numbers, channels, builds and platform tags', () {
    expect(installedRelease('0.1.0', '2002'), '0.1.0-beta.1');
    expect(installedRelease('0.1.0', '3'), '0.1.0-beta.2');
    expect(installedRelease('0.1.0', '2003'), '0.1.0-beta.2');
    expect(installedRelease('0.1.0', '2004'), '0.1.0-beta.3');
    expect(installedRelease('0.1.0', '4'), '0.1.0-beta.3');
    expect(installedRelease('1.0.0', '5'), '1.0.0-rc.1');
    expect(installedRelease('1.0.0', '2005'), '1.0.0-rc.1');
    expect(installedRelease('1.0.0', '2006'), '1.0.0-rc.2');
    expect(installedRelease('1.0.0', '6'), '1.0.0-rc.2');
    for (final build in ['7', '1007', '2007', '4007']) {
      expect(installedRelease('1.0.0', build), '1.0.0-rc.3');
    }
    for (final build in ['8', '1008', '2008', '4008']) {
      expect(installedRelease('1.0.0', build), '1.0.0');
      expect(installedRelease('1.0.0+8', build), '1.0.0');
    }
    for (final platform in [arm, win]) {
      expect(
        selectRelease(
          [release('1.0.0', platform)],
          current: '1.0.0-rc.1',
          platform: platform,
          preview: false,
        )?.version.name,
        '1.0.0',
      );
      expect(
        selectRelease(
          [release('1.0.0', platform)],
          current: '1.0.0',
          platform: platform,
          preview: false,
        ),
        isNull,
      );
    }
    final versions = [
      '0.1.0-beta.1-android',
      '0.1.0-beta.2',
      '0.1.0-beta.10',
      '0.1.0-rc.1',
      '0.1.0',
      '0.1.0+2',
      '0.9.0',
      '0.10.0',
    ];
    for (var i = 1; i < versions.length; i++) {
      expect(
        ReleaseVersion.parse(versions[i])!
            .compareTo(ReleaseVersion.parse(versions[i - 1])!),
        greaterThan(0),
      );
    }
    final items = [
      release('0.1.0-beta.1', win),
      release('0.1.0-beta.1', arm),
      release('0.1.0', win),
      release('0.2.0-rc.1', win),
      release('0.3.0', win, draft: true),
    ];
    expect(
      selectRelease(
        items,
        current: '0.1.0-beta.1',
        platform: win,
        preview: true,
      )?.version.name,
      '0.2.0-rc.1',
    );
    expect(
      selectRelease(
        items,
        current: '0.1.0-beta.1',
        platform: win,
        preview: false,
      )?.version.name,
      '0.1.0',
    );
    expect(
      selectRelease(
        items,
        current: '0.1.0-beta.1',
        platform: arm,
        preview: true,
      ),
      isNull,
    );
    expect(
      selectRelease([], current: '0.1.0', platform: win, preview: true),
      isNull,
    );
    for (final bad in [
      release('1.0.0', win, invalid: true),
      release('1.0.0', 'windows-arm64-setup.exe'),
    ]) {
      expect(
        () => selectRelease(
          [bad],
          current: '0.1.0',
          platform: win,
          preview: true,
        ),
        throwsFormatException,
      );
    }
  });
  test(
    'disabled checks are silent, manual check and offline failure',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var calls = 0;
      final scope = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          appVersionProvider.overrideWithValue('0.1.0'),
          releasesProvider.overrideWithValue((_) async {
            if (++calls == 2) throw StateError('offline');
            return [release('0.2.0', platformAsset!)];
          }),
        ],
      );
      addTearDown(scope.dispose);
      await db.settingsDao.put('updates.auto', 'off');
      final controller = scope.read(updateProvider.notifier);
      await controller.check(automatic: true);
      expect(calls, 0);
      await controller.check();
      expect(scope.read(updateProvider).status, UpdateStatus.available);
      await controller.resumed();
      expect(calls, 1);
      await controller.check();
      expect(scope.read(updateProvider).status, UpdateStatus.failed);
    },
  );
  test('ICMP requires a reply, not a ping summary', () {
    expect(
      EndpointProbe.parseReply(
        'Reply from 192.0.2.1: bytes=32 time<1ms TTL=128',
        windows: true,
      ),
      1,
    );
    expect(
      EndpointProbe.parseReply(
        'Ответ от 192.0.2.1: число байт=32 время=51мс TTL=115',
        windows: true,
      ),
      51,
    );
    expect(
      EndpointProbe.parseReply(
        'Reply from 192.0.2.1: Destination host unreachable.',
        windows: true,
      ),
      isNull,
    );
    expect(
      EndpointProbe.parseReply(
        '64 bytes from 192.0.2.1: icmp_seq=1 ttl=51 time=8.91 ms',
        windows: false,
      ),
      9,
    );
  });
}
