import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/settings/android_app_list.dart';
import 'package:pvpnass/data/settings/routing_import.dart';
import 'package:pvpnass/data/settings/routing_source.dart';

void main() {
  const csv = 'sample.chat, sample.mail';
  const installed = {'sample.chat', 'sample.mail', 'system.notes'};
  const current = {'system.notes'};

  test('explicit package CSV, Base64 and directives support Add, Set and Invert', () {
    final encoded = base64Url
        .encode(utf8.encode('sample.chat\nsample.mail'))
        .replaceAll('=', '');
    for (final input in [
      csv,
      '\uFEFFsample.chat\r\nsample.mail\r\n',
      'sample.chat,sample.mail,sample.mail',
      'base64:$encoded',
      'per-app-proxy-enable: 1\nper-app-proxy-mode: proxy\nper-app-proxy-list: $csv',
      '#per-app-proxy-mode: on\n#per-app-proxy-list-add: $csv',
    ]) {
      final result = AndroidAppList.parse(input, mode: 'allow');
      expect(result.action, AppListAction.add);
      expect(result.selection(result.action, installed, current), installed);
      expect(result.selection(AppListAction.replace, installed, current), {
        'sample.chat',
        'sample.mail',
      });
      expect(
        result.selection(AppListAction.invert, installed, current),
        current,
      );
    }
    expect(
      AndroidAppList.parse('per-app-proxy-list-set: $csv', mode: 'deny').action,
      AppListAction.replace,
    );
    expect(
      AndroidAppList.parse(
        'per-app-proxy-mode: bypass\nper-app-proxy-list-invert: $csv',
        mode: 'deny',
      ).action,
      AppListAction.invert,
    );
  });

  test('never infer a mode switch, ignore unknown IDs or decode in a loop', () {
    for (final bad in [
      '',
      'app',
      'test.0chat',
      'test.a..b',
      'test.one,,test.two',
      'bad-char.one',
      'test.app\u202e',
      'test.app\x00',
      'test.chat,test.mail,',
      'test.app://bad',
      'com.a\n#per-app-proxy-enable: 0',
      'per-app-proxy-enable: 0\nper-app-proxy-list: $csv',
      'per-app-proxy-list: $csv\nper-app-proxy-list-set: $csv',
      'per-app-proxy-mode: bypass\nper-app-proxy-list: $csv',
      'per-app-proxy-mode: off\nper-app-proxy-list: $csv',
      'per-app-proxy-mode: proxy',
      'per-app-proxy-list: $csv\n#routing: xyz',
      'http://site.example/apps.txt',
      'https://site.example/apps.csv?a=token',
      'https://site.example/apps.json',
      'https://127.0.0.1/list.txt',
      'base64:===',
      'base64:${base64.encode(utf8.encode("base64:QQ=="))}',
      'test.${"x" * 256}',
      List.filled(AndroidAppList.maxPackages + 1, 'test.app').join(','),
    ]) {
      expect(
        () => AndroidAppList.parse(bad, mode: 'allow'),
        throwsFormatException,
      );
    }
    expect(() => AndroidAppList.parse(csv, mode: 'all'), throwsFormatException);
    final list = AndroidAppList.parse(csv, mode: 'allow');
    expect(
      () => list.selection(AppListAction.add, {'sample.mail'}, {}),
      throwsFormatException,
    );
    expect(
      () => list.selection(AppListAction.replace, installed, {'missing.app'}),
      throwsFormatException,
    );
  });

  test(
    'package URL is a one-shot proposal only, limited to a plain list',
    () async {
      const url = 'https://example.org/apps.csv';
      final remote = AndroidAppList.parse(
        'per-app-proxy-list-set: $url',
        mode: 'allow',
      );
      expect(remote.url?.uri.toString(), url);
      expect(remote.ids, isEmpty);
      expect(
        () => remote.selection(AppListAction.add, installed, current),
        throwsFormatException,
      );
      for (final nested in [
        url,
        'per-app-proxy-list-invert: $csv',
        '://autorouting/add/$url',
        '<html>error</html>',
      ]) {
        expect(
          () => remote.withDownload(nested, mode: 'allow'),
          throwsFormatException,
        );
      }
      final cancelled = RoutingRequest()..cancel();
      await expectLater(
        cancelled.load(remote.url!),
        throwsA(RoutingImportIssue.invalid),
      );
      await expectLater(
        cancelled.loadPackages(
          RoutingSource.parse('https://site.example/rules.json')!,
        ),
        throwsA(RoutingImportIssue.invalid),
      );
      final ok = await RoutingRequest.read(
        Stream.value(utf8.encode(csv)),
        status: 200,
        length: -1,
        packages: true,
        type: 'text/csv',
      );
      expect(
        remote.withDownload(ok, mode: 'allow').action,
        AppListAction.replace,
      );
      await expectLater(
        RoutingRequest.read(
          const Stream.empty(),
          status: 200,
          length: 65537,
          packages: true,
        ),
        throwsA(RoutingImportIssue.tooLarge),
      );
      await expectLater(
        RoutingRequest.read(
          const Stream.empty(),
          status: 200,
          length: 0,
          packages: true,
          type: 'application/json',
        ),
        throwsA(RoutingImportIssue.storage),
      );
    },
  );
}
