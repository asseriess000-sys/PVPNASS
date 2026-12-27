import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/settings/routing_import.dart';
import 'package:pvpnass/data/settings/routing_source.dart';
import 'package:pvpnass/features/settings/app_commands.dart';

void main() {
  const url = 'https://routes.example.org/private/demo.json';
  const json = '{"Name":"Office","ProxySites":["full:media.test"]}';
  final data = base64Url.encode(utf8.encode(json)).replaceAll('=', '');

  test('routing imports once, autorouting only proposes a schedule', () async {
    final direct = RoutingSource.parse(url)!;
    expect(direct.auto, isFalse);
    expect(direct.activate, isFalse);
    expect(direct.toString(), isNot(contains('private')));
    expect(RoutingSource.parse('incy://routing/onadd/$url')!.auto, isFalse);
    final command = 'pvpnass://autorouting/add/${Uri.encodeComponent(url)}';
    final entry = RoutingSource.parse(command)!;
    expect(
      AppCommand.parse(Uri.parse(command), android: true),
      AppCommand.route,
    );
    expect(AppCommand.parse(Uri.parse(command), android: false), isNull);
    expect(AppCommand.parse(Uri.parse('pvpnass://autorouting/off')), isNull);
    expect(entry.uri.toString(), url);
    expect(entry.auto, isTrue);
    expect(entry.activate, isFalse);
    expect(
      (await RoutingSource.parse('://autorouting/onadd/$url')!.decode(json))
          .activateRequested,
      isTrue,
    );
    expect(RoutingSource.parse('incy://routing/add/$data'), isNull);
    for (final body in ['\uFEFF$json', data, 'incy://routing/add/$data']) {
      expect((await direct.decode(body)).name, 'Office');
    }
    for (final body in [
      url,
      '://autorouting/add/$url',
      '<html>error</html>',
      '{"Name":"a","Name":"b","ProxySites":["test"]}',
    ]) {
      await expectLater(
        direct.decode(body),
        throwsA(isA<RoutingImportIssue>()),
      );
    }
  });

  test('GitHub blob transforms only the expected origin and layout', () {
    const link = 'https://github.com/account/repo/blob/main/rules/DEFAULT.JSON';
    final parsed = RoutingSource.parse('incy://autorouting/onadd/$link')!;
    expect(
      parsed.uri.toString(),
      'https://raw.githubusercontent.com/account/repo/main/rules/DEFAULT.JSON',
    );
    expect(parsed.auto, isTrue);
    expect(parsed.activate, isTrue);
    expect(RoutingSource.parse(link.replaceFirst('blob', 'tree')), isNull);
    expect(
      RoutingSource.parse(
        link.replaceFirst('github.com', 'github.com.example.org'),
      )!.uri.host,
      'github.com.example.org',
    );
  });

  test('no credentials, parameters, local origins, disguised paths or double escapes', () {
    for (final invalid in [
      'http://example.org/a.json',
      'https://localhost/a.json',
      'https://x.local/a.json',
      'https://x.home.arpa/a.json',
      'https://127.0.0.1/a.json',
      'https://[::1]/a.json',
      'https://user@example.org/a.json',
      'https://@example.org/a.json',
      'https://example.org:8443/a.json',
      'https://example.org/a.json?q=1',
      'https://example.org/a.json#b',
      r'https://example.org/a\b.json',
      'https://example.org/../a.json',
      'https://example.org/%2e%2e/a.json',
      'https://example.org/a%2fb.json',
      'https://example.org/a\u202eb.json',
      'https://example.org/a.html',
      'https://example.org//a.json',
      'https://x.xn--80adxhks/a.json',
      'https://example.org/%0a/a.json',
      'incy://routing/add/${Uri.encodeComponent(Uri.encodeComponent(url))}',
      'incy://autorouting/add/https%3A%2F%2Fhost%Q',
      'opaque://routing/add/$url',
    ]) {
      expect(RoutingSource.parse(invalid), isNull, reason: invalid);
    }
  });

  test('only public IPv4 answers, including mixed DNS replies', () {
    final public = InternetAddress('8.8.8.8');
    expect(RoutingRequest.destination([public]), same(public));
    expect(
      () => RoutingRequest.destination([]),
      throwsA(RoutingImportIssue.invalid),
    );
    for (final address in [
      '0.1.1.1',
      '10.0.0.1',
      '100.64.0.1',
      '100.127.255.254',
      '127.1.2.3',
      '169.254.169.254',
      '172.16.0.1',
      '172.31.0.1',
      '192.0.0.1',
      '192.0.2.20',
      '192.168.10.1',
      '192.88.99.1',
      '198.18.0.1',
      '198.19.1.1',
      '198.51.100.1',
      '203.0.113.1',
      '224.0.0.1',
      '255.255.255.255',
      '::1',
      '::ffff:127.0.0.1',
      'fe80::1',
    ]) {
      expect(
        () => RoutingRequest.destination([public, InternetAddress(address)]),
        throwsA(RoutingImportIssue.invalid),
        reason: address,
      );
    }
  });

  test('HTTP handoff rejects redirects, compression, HTML, excess and truncated bodies', () async {
    Future<String> reply({
      int status = 200,
      int length = -1,
      String? type,
      String? encoding,
      List<List<int>>? chunks,
    }) => RoutingRequest.read(
      Stream.fromIterable(chunks ?? [utf8.encode(json)]),
      status: status,
      length: length,
      type: type,
      encoding: encoding,
    );
    expect(await reply(type: 'application/json'), json);
    expect(await reply(type: 'text/plain', encoding: 'identity'), json);
    for (final status in [
      301,
      302,
      304,
      307,
      308,
      401,
      403,
      404,
      410,
      429,
      500,
      503,
    ]) {
      await expectLater(
        reply(status: status),
        throwsA(RoutingImportIssue.storage),
      );
    }
    await expectLater(
      reply(type: 'text/html'),
      throwsA(RoutingImportIssue.storage),
    );
    await expectLater(
      reply(encoding: 'gzip'),
      throwsA(RoutingImportIssue.storage),
    );
    await expectLater(reply(length: 1), throwsA(RoutingImportIssue.invalid));
    await expectLater(
      reply(length: RoutingImport.maxBytes + 1),
      throwsA(RoutingImportIssue.tooLarge),
    );
    await expectLater(
      reply(
        chunks: [
          Uint8List(RoutingImport.maxBytes),
          [1],
        ],
      ),
      throwsA(RoutingImportIssue.tooLarge),
    );
    await expectLater(
      reply(
        chunks: [
          [255],
        ],
      ),
      throwsA(RoutingImportIssue.invalid),
    );
    final request = RoutingRequest()..cancel();
    await expectLater(
      request.load(RoutingSource.parse(url)!),
      throwsA(RoutingImportIssue.outdated),
    );
  });
}
