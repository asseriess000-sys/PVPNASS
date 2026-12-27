import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/parsers/link_encoder.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/data/xray/outbound_builder.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/nodes/websocket_headers.dart';

import '../../support/fixtures.dart';

String link(String headers, {String type = 'ws', String scheme = 'vless'}) =>
    '$scheme://sample@node.example.invalid:443?type=$type&security=tls'
    '&path=%2Fws%3Fed%3D2560&heartbeatPeriod=30'
    '&headers=${Uri.encodeComponent(headers)}';

LinkNode parse(String url) => (LinkParser.parse(url) as LinkParsed).node;
Map<String, Object?> ws(LinkNode node) {
  final stream =
      OutboundBuilder.build(node)['streamSettings']! as Map<String, Object?>;
  return stream['wsSettings']! as Map<String, Object?>;
}

void main() {
  final sample = Fixtures.read('subscription/websocket-headers.json').trim();
  for (final scheme in ['vless', 'trojan', 'vmess']) {
    test('$scheme URI preserves safe WebSocket fields and separate Host', () {
      final node = parse(link(sample, scheme: scheme));
      final expected = {
        'host': 'edge.example.invalid',
        'path': '/ws?ed=2560',
        'heartbeatPeriod': 30,
        'headers': {
          'User-Agent': 'Sample/1.0 (desktop)',
          'Accept': '*/*',
          'Accept-Language': 'en, ru;q=0.8',
          'Cache-Control': 'no-cache',
          'Pragma': 'no-cache',
        },
      };
      expect(ws(node), expected);
      expect(node.extra, isNot(contains('headers')));
      final copy = parse(LinkEncoder.encode(node));
      expect(ws(copy), expected);
      expect(copy.outbound.stream.wsHeaders, node.outbound.stream.wsHeaders);
      expect(
        copy.outbound.stream.wsHeaders.toString(),
        isNot(contains('Sample')),
      );
    });
  }

  test('fields are immutable and compared without insertion order', () {
    final map = {'accept': '*/*', 'pragma': 'no-cache'};
    final checked = WebSocketHeaders.checked(map)!;
    map.clear();
    final other = WebSocketHeaders.checked({
      'Pragma': 'no-cache',
      'Accept': '*/*',
    });
    expect(checked, other);
    expect(checked.hashCode, other.hashCode);
    expect(checked.values.clear, throwsUnsupportedError);
  });

  test('host in legacy form is promoted without sending two host fields', () {
    final settings = ws(parse(link('{"Host":"edge.example.invalid"}')));
    expect(settings['host'], 'edge.example.invalid');
    expect(settings.containsKey('headers'), isFalse);
    final noHost = ws(parse(link('{"User-Agent":"Sample/1.0"}')));
    expect(noHost.containsKey('host'), isFalse);
  });

  test('duplicate or ambiguous fields are rejected before normalisation', () {
    for (final payload in [
      '{"Host":"a","host":"a"}',
      '{"Pragma":"v1","Pragma":"v2"}',
      '{"Accept":"a","ACCEPT":"b"}',
      r'{"Accept":"a","\u0041ccept":"b"}',
    ]) {
      expect(LinkParser.parse(link(payload)), isA<LinkRejected>());
    }
    for (final suffix in [
      '&HEADERS=%7B%7D',
      '&headers=',
      '&%68eaders=%7B%7D',
      '&host=edge.example.invalid',
      '&host=a&host=b',
    ]) {
      expect(LinkParser.parse('${link(sample)}$suffix'), isA<LinkRejected>());
    }
  });

  test('rejects request controls, identifiers and untrusted values', () {
    for (final name in [
      'Authorization',
      'Cookie',
      'Proxy-Authorization',
      'X-Api-Key',
      'x-hwid',
      'Sec-WebSocket-Protocol',
      'Sec-WebSocket-Key',
      'X-Forwarded-For',
      'Forwarded',
      'Content-Length',
      'Upgrade',
      'Connection',
      'Set-Cookie',
      'Transfer-Encoding',
      'Origin',
      'X-Other',
      ':path',
      'Accept ',
      '',
    ]) {
      expect(
        LinkParser.parse(link(jsonEncode({name: 'sample'}))),
        isA<LinkRejected>(),
      );
    }
    for (final payload in [
      '',
      '{}',
      'true',
      '[]',
      'not-json',
      '{"Host":"invalid host"}',
      '{"Accept":["text/plain"]}',
      '{"Accept":{}}',
      '{"Accept":42}',
      '{"Accept":null}',
      '{"Accept":true}',
      '{"User-Agent":""}',
      '{"User-Agent":" x"}',
      '{"User-Agent":"x "}',
      r'{"User-Agent":"a\u0000b"}',
      r'{"User-Agent":"a\r\nb"}',
      r'{"User-Agent":"a\tb"}',
      '{"Accept":"%0D%0A"}',
      '{"User-Agent":"${'a' * 257}"}',
      '{"Accept":"${'a' * 2049}"}',
      '{"User-Agent":"https://example.invalid/synthetic"}',
    ]) {
      expect(LinkParser.parse(link(payload)), isA<LinkRejected>());
    }
  });

  test('VMess rejects duplicate keys in the outer and inner JSON', () {
    for (final text in [
      '"headers":{"Accept":"v1","Accept":"v2"}',
      '"headers":{"Accept":"v1"},"headers":{"Accept":"v2"}',
      '"headers":{"Accept":"v1"},"HEADERS":{"Pragma":"v2"}',
    ]) {
      final raw =
          '{"net":"ws","add":"example.invalid","port":443,"id":"sample",$text}';
      expect(
        LinkParser.parse('vmess://${TextCodecs.toBase64(raw)}'),
        isA<LinkRejected>(),
      );
    }
    final body = TextCodecs.toBase64('auto:sample@example.invalid:443');
    final url = 'vmess://$body?obfs=ws&headers=${Uri.encodeComponent(sample)}';
    expect(ws(parse(url))['host'], 'edge.example.invalid');
  });

  test('no headers copied to other transports or ordinary WS nodes', () {
    for (final type in ['tcp', 'grpc', 'httpupgrade', 'xhttp']) {
      final node = parse(link(sample, type: type));
      expect(node.outbound.stream.wsHeaders, isNull);
      expect(
        jsonEncode(OutboundBuilder.build(node)),
        isNot(contains('Sample/1.0')),
      );
    }
    final plain = link(sample).split('&headers=').first;
    expect(ws(parse(plain)).containsKey('headers'), isFalse);
  });
}
