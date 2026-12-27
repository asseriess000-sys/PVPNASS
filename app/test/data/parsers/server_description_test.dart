import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/domain/nodes/node_name.dart';
import 'package:pvpnass/domain/nodes/server_description.dart';

void main() {
  const base = 'socks://fixture.invalid:1080';
  String caption(String text) => base64Url.encode(utf8.encode(text));
  String link(String text) => '$base#Demo?serverDescription=$text';

  test('full JSON keeps a safe caption separate from every stored source', () {
    String profile(Object? value) => jsonEncode({
      'remarks': 'Demo',
      'meta': {'serverDescription': value},
      'outbounds': [
        {
          'protocol': 'socks',
          'settings': {'address': 'fixture.invalid', 'port': 1080},
        },
      ],
    });
    ServerNodeRow row(String raw, {String? paired}) => ServerNodeRow(
      id: 1,
      stableKey: 'demo',
      kind: 'server',
      name: 'Demo',
      protocol: 'socks',
      address: 'fixture.invalid',
      port: 1080,
      rawSource: raw,
      providerJson: paired,
      tags: '[]',
      sortOrder: 0,
      isFavorite: false,
    );
    final json = profile('Быстрый выбор');
    final full = row(json);
    expect(NodeRows.description(full, metadata: true), 'Быстрый выбор');
    expect(NodeRows.description(full, metadata: false), isNull);
    expect(NodeRows.toNode(full)?.rawSource, json);
    final paired = row(base, paired: json);
    expect(NodeRows.description(paired, metadata: true), 'Быстрый выбор');
    expect(paired.providerJson, json);
    expect(paired.rawSource, base);
    expect(
      NodeRows.description(
        row(link(caption('Local')), paired: json),
        metadata: true,
      ),
      'Local',
    );
    expect(
      NodeRows.description(row(profile('🟢' * 40)), metadata: true),
      '🟢' * 30,
    );
    expect(
      NodeRows.description(
        row(json.replaceFirst('"meta":', '"meta":{},"meta":')),
        metadata: true,
      ),
      isNull,
    );
    expect(
      NodeRows.description(
        row(json.replaceFirst('"meta":', '"settings":')),
        metadata: true,
      ),
      isNull,
    );
    for (final unsafe in [
      null,
      33,
      'token=private',
      'private@example.org',
      'https://other.invalid',
      '192.0.2.1',
      '::1',
      'line\nline',
      'hidden\u202e',
      'secret value',
      'a' * 32,
    ]) {
      expect(
        NodeRows.description(row(profile(unsafe)), metadata: true),
        isNull,
      );
    }
  });

  test(
    'description is separate from the label and does not change the source',
    () {
      for (final note in ['Подпись', '🇪🇺 Автовыбор', '🟢 Fast + video']) {
        for (final encoded in [
          caption(note),
          caption(note).replaceAll('=', ''),
          'base64:${caption(note)}',
          Uri.encodeComponent(base64Encode(utf8.encode(note))),
        ]) {
          final url = link(encoded);
          final node = (LinkParser.parse(url) as LinkParsed).node;
          expect(node.name, 'Demo');
          expect(node.rawSource, url);
          expect(ServerDescription.fromLink(url), note);
          final legacy = NodeName.parse('Demo?serverDescription=$encoded');
          expect(legacy.display, 'Demo');
          expect(legacy.original, contains('serverDescription='));
          expect(legacy.sortKey, 'demo');
        }
      }
    },
  );

  test('oversized UTF-8 is truncated without breaking surrogate pairs', () {
    final emoji = '🟢' * 40;
    final text = ServerDescription.fromLink(link(caption(emoji)));
    expect(text, '🟢' * 30);
    expect(ServerDescription.fromLink(link('a' * 257)), isNull);
  });

  test(
    'malformed, duplicated, hidden and non-caption fields stay out of labels',
    () {
      for (final raw in [
        '',
        'not base64',
        '%FF',
        '%',
        '%GY',
        '====',
        'a',
        '${caption('one')}&serverDescription=${caption('two')}',
        caption('https://example.invalid/path'),
        caption('example.invalid/profile'),
        caption('token=demo'),
        caption('line\nline two'),
        caption('text\u202eabc'),
      ]) {
        final url = link(raw);
        expect(ServerDescription.fromLink(url), isNull);
        expect((LinkParser.parse(url) as LinkParsed).node.name, 'Demo');
      }
      expect(
        ServerDescription.fromLink(
          '$base?serverDescription=${caption('Demo')}#Server',
        ),
        isNull,
      );
      expect(ServerDescription.title('Server?TLS'), 'Server?TLS');
      expect(
        ServerDescription.fromLink(
          '{"remarks":"#Demo?serverDescription=QQ=="}',
        ),
        isNull,
      );
    },
  );
}
