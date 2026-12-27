import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/updates/installer.dart';
import 'package:pvpnass/data/updates/releases.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('pvpnass/vpn');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const digest =
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';
  const file = 'PVPNASS-1.0.9-beta.2-android-arm64-v8a.apk';
  final asset = ReleaseAsset(
    ReleaseVersion.parse('1.0.9-beta.2')!,
    file,
    digest,
    Uri.https(
      'github.com',
      '/$releaseRepo/releases/download/v1.0.9-beta.2/$file',
    ),
    size: 3,
    previewEnabled: true,
  );
  late File staged;
  late List<String> events;
  late bool active;
  late bool cancelled;
  late bool consent;
  late bool selected;
  late bool access;
  late bool lockdown;
  String? preflightError;
  String? installError;
  bool? submitted;
  InstallPrompt? prompt;
  void Function()? onConfirm;

  setUp(() async {
    final folder = await Directory.systemTemp.createTemp('pvpnass-qa-');
    staged = File('${folder.path}/$file');
    await staged.writeAsString('abc');
    events = [];
    selected = active = consent = true;
    submitted = true;
    cancelled = access = lockdown = false;
    preflightError = installError = null;
    prompt = null;
    onConfirm = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      final args = call.arguments as Map<Object?, Object?>;
      events.add(call.method);
      expect(args['path'], staged.path);
      expect(args['digest'], digest);
      expect(args['abi'], 'arm64-v8a');
      expect(args['size'], 3);
      expect(args['version'], '1.0.9-beta.2');
      expect(args['beta'], true);
      switch (call.method) {
        case 'releasePrepare':
          if (preflightError != null) {
            throw PlatformException(code: preflightError!);
          }
          return {
            'access': access,
            'active': active,
            'lockdown': lockdown,
            'session': 'current',
            'build': 2019,
          };
        case 'installUpdate':
          expect(args['confirmed'], true);
          expect(args['session'], 'current');
          expect(args['fingerprint'], digest);
          expect(args['build'], 2019);
          expect(args['system'], false);
          if (installError != null) {
            throw PlatformException(code: installError!);
          }
          return submitted;
        default:
          fail('Unexpected VPN or installation command');
      }
    });
  });
  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    if (staged.existsSync()) await staged.delete();
    if (staged.parent.existsSync()) await staged.parent.delete();
  });

  Future<InstallStatus> run() => handoffAndroidRelease(
    asset,
    staged,
    platform: 'android-arm64-v8a.apk',
    cancelled: () => cancelled,
    selected: ({refresh = false}) async {
      events.add(refresh ? 'refresh' : 'local');
      return selected;
    },
    confirm: (check) async {
      events.add('consent');
      prompt = check;
      onConfirm?.call();
      return consent;
    },
    confirmSystem: () async => fail('Unexpected fallback'),
    fingerprint: () async {
      events.add('snapshot');
      return digest;
    },
    installing: () => events.add('installing'),
  );

  test(
    'active VPN is never stopped and no network call follows confirmation',
    () async {
      access = lockdown = true;
      expect(await run(), InstallStatus.started);
      expect(prompt, (
        active: true,
        access: true,
        lockdown: true,
        proxy: false,
      ));
      expect(events, [
        'local',
        'releasePrepare',
        'refresh',
        'consent',
        'snapshot',
        'local',
        'installing',
        'local',
        'installUpdate',
      ]);
    },
  );

  test(
    'Later keeps the tunnel and never requests install permission',
    () async {
      access = true;
      consent = false;
      expect(await run(), InstallStatus.later);
      expect(events, ['local', 'releasePrepare', 'refresh', 'consent']);
    },
  );

  test('disconnected install cannot turn on a VPN and OS cancellation stays distinct', () async {
    active = false;
    submitted = null;
    expect(await run(), InstallStatus.cancelled);
    expect(prompt?.active, false);
    expect(events.last, 'installUpdate');
  });

  test('a channel change or cancel invalidates consent', () async {
    onConfirm = () => selected = false;
    expect(await run(), InstallStatus.changed);
    expect(events, isNot(contains('installUpdate')));
    selected = true;
    onConfirm = () => cancelled = true;
    expect(await run(), InstallStatus.cancelled);
    expect(events, isNot(contains('installUpdate')));
  });

  test(
    'archive rejection never displays a permission request or hands off an APK',
    () async {
      for (final reason in [
        'signature',
        'version',
        'abi',
        'sdk',
        'space',
        'package',
        'digest',
        'archive',
        'handler',
      ]) {
        events.clear();
        preflightError = reason;
        await expectLater(
          run(),
          throwsA(
            isA<PlatformException>().having((e) => e.code, 'code', reason),
          ),
        );
        expect(events, ['local', 'releasePrepare']);
      }
    },
  );

  test(
    'permission refusal and competing session changes never trigger a retry',
    () async {
      for (final reason in ['access', 'busy', 'storage']) {
        events.clear();
        installError = reason;
        await expectLater(
          run(),
          throwsA(
            isA<PlatformException>().having((e) => e.code, 'code', reason),
          ),
        );
        expect(events.where((e) => e == 'installUpdate'), hasLength(1));
      }
    },
  );

  test(
    'a detached activity can leave a system installer reading the local APK',
    () async {
      installError = 'interrupted';
      await expectLater(
        withStagedInstaller(staged, run),
        throwsA(isA<PlatformException>()),
      );
      expect(staged.existsSync(), true);
    },
  );

  group('local Linux installer', () {
    var canStop = true;
    var stopped = true;
    var accepted = true;
    var pending = false;
    Future<InstallStatus> linux() => handoffLinuxRelease(
      selected: ({refresh = false}) async {
        events.add(refresh ? 'refresh' : 'local');
        return selected;
      },
      verify: () async {
        events.add('digest');
      },
      confirm: (check) async {
        events.add('consent');
        prompt = check;
        return consent;
      },
      cancelled: () => cancelled,
      idle: () => !active,
      installing: () => events.add('installing'),
      control: (
        canStop: () => canStop,
        stop: () async {
          events.add('stop');
          active = !stopped;
          return stopped;
        },
        resume: () async {
          events.add('resume');
        },
      ),
      launch: () async {
        events.add('gio');
        if (pending) throw TimeoutException('launcher');
        return accepted;
      },
    );
    setUp(() {
      canStop = stopped = accepted = true;
      pending = false;
    });

    test('only local work after the user permits interruption', () async {
      expect(await linux(), InstallStatus.started);
      expect(prompt?.active, true);
      expect(events, [
        'refresh',
        'consent',
        'digest',
        'local',
        'installing',
        'stop',
        'gio',
      ]);
    });
    test(
      'protected sessions and failed cleanup prevent package handoff',
      () async {
        canStop = false;
        expect(await linux(), InstallStatus.busy);
        expect(events, isNot(contains('stop')));
        canStop = true;
        stopped = false;
        expect(await linux(), InstallStatus.busy);
        expect(events, isNot(contains('gio')));
      },
    );
    test(
      'the original session is eligible for restore on launcher error only',
      () async {
        accepted = false;
        expect(await linux(), InstallStatus.failed);
        expect(events.last, 'resume');
        events.clear();
        active = false;
        expect(await linux(), InstallStatus.failed);
        expect(prompt?.active, false);
        expect(events, isNot(contains('stop')));
        expect(events, isNot(contains('resume')));
      },
    );
    test('later and a revoked channel keep the VPN untouched', () async {
      consent = false;
      expect(await linux(), InstallStatus.later);
      consent = true;
      selected = false;
      expect(await linux(), InstallStatus.changed);
      expect(events, isNot(contains('stop')));
    });
    test('an unconfirmed desktop handoff retains the DEB and does not reconnect blindly', () async {
      pending = true;
      expect(
        await withStagedInstaller(staged, linux, keepOnStart: true),
        InstallStatus.uncertain,
      );
      expect(staged.existsSync(), isTrue);
      expect(events, isNot(contains('resume')));
    });
  });
}
