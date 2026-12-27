import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/parsers/link_encoder.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';

import '../../support/fixtures.dart';

// Все UUID, ключи, пароли и адреса ниже — поддельные (fixtures, D13).
const _uuid = 'd3ee0e18-a3dd-4f32-9b5a-d665e2e44fad';
const _pbk = 'HUMciOvIjko-VxkwHYGud4ANiLMPHq2kmegbjUFxTQE';

LinkNode parsed(String link) {
  final r = LinkParser.parse(link);
  if (r is! LinkParsed) {
    fail('ожидался узел, получено ${(r as LinkRejected).reason}');
  }
  return r.node;
}

EntryFailureReason rejected(String link) {
  final r = LinkParser.parse(link);
  if (r is! LinkRejected) fail('ожидалась ошибка разбора');
  return r.reason;
}

/// parse(encode(узел)) должен дать тот же узел (кроме исходной строки).
void expectRoundTrip(LinkNode node) {
  final again = parsed(LinkEncoder.encode(node));
  expect(again.outbound, node.outbound, reason: 'outbound для ${node.name}');
  expect(again.name, node.name);
  expect(again.extra, node.extra);
  expect(again.issues.toSet(), node.issues.toSet());
}

void main() {
  group('fixtures реальной структуры подписки', () {
    final links = Fixtures.lines('subscription/remnawave-links.txt');

    test('все строки разбираются', () {
      for (final l in links) {
        expect(LinkParser.parse(l), isA<LinkParsed>(), reason: l);
      }
    });

    test('VLESS + Reality + Vision', () {
      final n = parsed(links[0]);
      expect(n.name, '🎯 Автовыбор VPN');
      final o = n.outbound;
      expect(o.protocol, ProxyProtocol.vless);
      expect(o.address, 'auto.example.com');
      expect(o.port, 443);
      expect(
        o.settings,
        const ProtocolSettings.vless(id: _uuid, flow: 'xtls-rprx-vision'),
      );
      expect(o.stream.network, TransportType.raw);
      expect(o.stream.headerType, 'none');
      final s = o.stream.security;
      expect(s.type, SecurityType.reality);
      expect(s.publicKey, _pbk);
      expect(s.shortId, 'a1b2c3d4');
      expect(s.spiderX, '/');
      expect(s.fingerprint, 'chrome');
      expect(s.serverName, 'www.nvidia.com');
      expect(n.extra, isEmpty, reason: 'все параметры распознаны');
      expect(n.issues, isEmpty);
    });

    test('IPv6 в скобках, пробелы и кавычки в имени сохраняются', () {
      final n = parsed(links[3]);
      expect(n.outbound.address, '2001:db8::10');
      expect(n.outbound.port, 8443);
      expect(n.name, '  🇺🇸🇩🇪 "Двойной" узел');
      expect(n.outbound.stream.security.fingerprint, 'firefox');
    });

    test('HTTPUpgrade + TLS, alpn h3 сохраняется как есть', () {
      final n = parsed(links[5]);
      expect(n.outbound.stream.network, TransportType.httpUpgrade);
      expect(n.outbound.stream.security.alpn, ['h3']);
      expect(n.outbound.stream.path, '/upgrade2');
      expect(n.outbound.stream.host, 'de2.example.com');
    });

    test('WebSocket: early data в path и heartbeatPeriod', () {
      final n = parsed(links[6]);
      expect(n.outbound.stream.network, TransportType.ws);
      expect(n.outbound.stream.path, '/ws?ed=2560');
      expect(n.outbound.stream.heartbeatPeriod, 30);
      expect(parsed(links[7]).outbound.stream.heartbeatPeriod, isNull);
    });

    test('Hysteria2: fm → finalmask, obfs salamander', () {
      final plain = parsed(links[9]);
      expect(plain.outbound.protocol, ProxyProtocol.hysteria2);
      expect(plain.outbound.stream.network, TransportType.hysteria);
      expect(plain.outbound.stream.security.type, SecurityType.tls);
      final quic = plain.outbound.stream.finalmask!['quicParams']! as Map;
      expect(quic['congestion'], 'bbr');
      expect(quic['maxIdleTimeout'], 60);

      final obfs = parsed(links[10]);
      final s = obfs.outbound.settings as Hysteria2Settings;
      expect(s.auth, 'fixture-hy2-auth-2');
      expect(s.obfs, 'salamander');
      expect(s.obfsPassword, 'fixture-obfs-password');
      expect((obfs.outbound.stream.finalmask!['udp']! as List).length, 1);
    });

    test('энкодер: parse(encode(x)) == x для каждого узла', () {
      links.map(parsed).forEach(expectRoundTrip);
    });
  });

  group('VMess', () {
    String v2rayN(Map<String, Object?> json, {bool urlSafe = false}) {
      var b = base64.encode(utf8.encode(jsonEncode(json)));
      if (urlSafe) b = b.replaceAll('+', '-').replaceAll('/', '_');
      return 'vmess://${b.replaceAll('=', '')}'; // без паддинга
    }

    test('v2rayN JSON: порт и aid строками, ws + tls', () {
      final n = parsed(
        v2rayN({
          'v': '2',
          'ps': '🇳🇱 VMess',
          'add': 'vm.example.com',
          'port': '8443',
          'id': _uuid,
          'aid': '0',
          'scy': 'auto',
          'net': 'ws',
          'type': 'none',
          'host': 'cdn.example.com',
          'path': '/vm',
          'tls': 'tls',
          'sni': 'cdn.example.com',
          'alpn': 'h2,http/1.1',
          'fp': 'chrome',
          'unknownField': 'keep-me',
        }, urlSafe: true),
      );
      expect(n.name, '🇳🇱 VMess');
      expect(n.outbound.port, 8443);
      expect(n.outbound.settings, const ProtocolSettings.vmess(id: _uuid));
      expect(n.outbound.stream.network, TransportType.ws);
      expect(n.outbound.stream.security.alpn, ['h2', 'http/1.1']);
      expect(n.extra, {'unknownField': 'keep-me'});
      expectRoundTrip(n);
    });

    test('v2rayN JSON: gRPC и mKCP раскладываются по своим полям', () {
      final grpc = parsed(
        v2rayN({
          'add': 'g.example.com',
          'port': 443,
          'id': _uuid,
          'net': 'grpc',
          'type': 'multi',
          'path': 'svc',
          'host': 'auth.example.com',
          'tls': 'tls',
        }),
      );
      expect(grpc.outbound.stream.serviceName, 'svc');
      expect(grpc.outbound.stream.mode, 'multi');
      expect(grpc.outbound.stream.authority, 'auth.example.com');
      expectRoundTrip(grpc);

      final kcp = parsed(
        v2rayN({
          'add': 'k.example.com',
          'port': 9000,
          'id': _uuid,
          'net': 'kcp',
          'type': 'wechat-video',
          'path': 'seed-123',
        }),
      );
      expect(kcp.outbound.stream.headerType, 'wechat-video');
      expect(kcp.outbound.stream.seed, 'seed-123');
      expect(kcp.name, 'k.example.com:9000', reason: 'нет имени → адрес');
      expectRoundTrip(kcp);
    });

    test('alterId > 0 — предупреждение, h2 — узел не поддерживается', () {
      final n = parsed(
        v2rayN({
          'add': 'old.example.com',
          'port': 80,
          'id': _uuid,
          'aid': 64,
          'net': 'h2',
        }),
      );
      expect(
        n.issues,
        containsAll([NodeIssue.vmessLegacyAlterId, NodeIssue.removedTransport]),
      );
      expect(n.isSupported, isFalse);
    });

    test('URI-вариант и Shadowrocket', () {
      final uri = parsed(
        'vmess://$_uuid@vm.example.com:443?type=grpc&serviceName=s&security=tls&encryption=aes-128-gcm#uri',
      );
      expect(
        uri.outbound.settings,
        const ProtocolSettings.vmess(id: _uuid, security: 'aes-128-gcm'),
      );
      expect(uri.outbound.stream.serviceName, 's');

      final sr = parsed(
        'vmess://${TextCodecs.toBase64('auto:$_uuid@sr.example.com:443')}'
        '?remarks=SR&obfs=websocket&path=/ws&obfsParam=cdn.example.com&tls=1',
      );
      expect(sr.name, 'SR');
      expect(sr.outbound.address, 'sr.example.com');
      expect(sr.outbound.stream.network, TransportType.ws);
      expect(sr.outbound.stream.host, 'cdn.example.com');
      expect(sr.outbound.stream.security.type, SecurityType.tls);
    });

    test('мусор после vmess:// — ошибка формата', () {
      expect(rejected('vmess://not-base64-!!!'), EntryFailureReason.malformed);
    });
  });

  group('Trojan', () {
    test(
      'TLS по умолчанию, peer как SNI, + в пароле не превращается в пробел',
      () {
        final n = parsed(
          'trojan://pa+ss%40word@tr.example.com:443?peer=sni.example.com#T',
        );
        expect(
          n.outbound.settings,
          const ProtocolSettings.trojan(password: 'pa+ss@word'),
        );
        expect(n.outbound.stream.security.type, SecurityType.tls);
        expect(n.outbound.stream.security.serverName, 'sni.example.com');
        expectRoundTrip(n);
      },
    );

    test('allowInsecure без pcs → предупреждение; с pcs — нет', () {
      final insecure = parsed('trojan://p@tr.example.com:443?allowInsecure=1');
      expect(insecure.issues, [NodeIssue.insecureIgnored]);
      expect(insecure.isSupported, isTrue, reason: 'это лишь предупреждение');
      final pin = List.filled(32, 'AB').join(':');
      final pinned = parsed(
        'trojan://p@tr.example.com:443?allowInsecure=1&pcs=$pin',
      );
      expect(pinned.issues, isEmpty);
      expect(pinned.outbound.stream.security.pinnedPeerCertSha256, pin);
    });
  });

  group('Shadowsocks', () {
    test('SIP002 base64url без паддинга + IPv6', () {
      final ui = TextCodecs.toBase64Url('chacha20-ietf-poly1305:fixture-pass');
      final n = parsed('ss://$ui@[2001:db8::1]:8388#SS');
      expect(
        n.outbound.settings,
        const ProtocolSettings.shadowsocks(
          method: 'chacha20-ietf-poly1305',
          password: 'fixture-pass',
        ),
      );
      expect(n.outbound.address, '2001:db8::1');
      expectRoundTrip(n);
    });

    test('Shadowsocks-2022: userinfo в %-кодировке, не base64', () {
      final n = parsed(
        'ss://2022-blake3-aes-128-gcm:Zml4dHVyZS1rZXktMTYtYnl0ZQ%3D%3D@ss.example.com:443#2022',
      );
      final s = n.outbound.settings as ShadowsocksSettings;
      expect(s.method, '2022-blake3-aes-128-gcm');
      expect(s.password, 'Zml4dHVyZS1rZXktMTYtYnl0ZQ==');
      final encoded = LinkEncoder.encode(n);
      expect(encoded, startsWith('ss://2022-blake3-aes-128-gcm:'));
      expectRoundTrip(n);
    });

    test('legacy: вся ссылка в base64', () {
      final n = parsed(
        'ss://${TextCodecs.toBase64('aes-256-gcm:fixture@ss.example.com:8388')}#Legacy',
      );
      expect(n.outbound.address, 'ss.example.com');
      expect(n.outbound.port, 8388);
      expect(n.name, 'Legacy');
    });

    test('плагин → узел не поддерживается (Xray не умеет плагины)', () {
      final ui = TextCodecs.toBase64Url('aes-128-gcm:p');
      final n = parsed(
        'ss://$ui@ss.example.com:443/?plugin=obfs-local%3Bobfs%3Dhttp#P',
      );
      expect(n.issues, [NodeIssue.shadowsocksPlugin]);
      expect(
        (n.outbound.settings as ShadowsocksSettings).pluginOptions,
        'obfs=http',
      );
      expectRoundTrip(n);
    });
  });

  group('Hysteria2', () {
    test('hy2://, прыжки по портам, pinSHA256, без пароля', () {
      final pin = List.filled(32, 'CD').join(':');
      final n = parsed(
        'hy2://h.example.com:443,20000-30000/?sni=h.example.com&insecure=1&pinSHA256=$pin#H',
      );
      final s = n.outbound.settings as Hysteria2Settings;
      expect(s.auth, '');
      expect(s.hopPorts, '443,20000-30000');
      expect(n.outbound.port, 443);
      expect(n.outbound.stream.security.pinnedPeerCertSha256, pin);
      expect(n.issues, isEmpty, reason: 'есть pin — insecure не нужен');
      expectRoundTrip(n);
    });

    test('insecure без pin → предупреждение', () {
      expect(parsed('hysteria2://a@h.example.com:443?insecure=1').issues, [
        NodeIssue.insecureIgnored,
      ]);
    });
  });

  group('WireGuard и SOCKS', () {
    test('wireguard:// со всеми полями', () {
      final n = parsed(
        'wireguard://cHJpdmF0ZS1rZXk%3D@wg.example.com:51820/?publickey=cHVibGljLWtleQ%3D%3D'
        '&address=10.0.0.2/32,fd00::2/128&reserved=1,2,3&mtu=1280#WG',
      );
      final s = n.outbound.settings as WireguardSettings;
      expect(s.secretKey, 'cHJpdmF0ZS1rZXk=');
      expect(s.publicKey, 'cHVibGljLWtleQ==');
      expect(s.addresses, ['10.0.0.2/32', 'fd00::2/128']);
      expect(s.reserved, [1, 2, 3]);
      expect(s.mtu, 1280);
      expectRoundTrip(n);
    });

    test('wireguard: плохой reserved и нет publickey — ошибка', () {
      expect(
        rejected('wg://k@wg.example.com:51820?publickey=p&reserved=1,999'),
        EntryFailureReason.malformed,
      );
      expect(
        rejected('wg://k@wg.example.com:51820'),
        EntryFailureReason.malformed,
      );
    });

    test('socks: base64 (v2rayN), как есть и без логина', () {
      final b64 = parsed(
        'socks://${TextCodecs.toBase64('user:pass')}@s.example.com:1080#S',
      );
      expect(
        b64.outbound.settings,
        const ProtocolSettings.socks(user: 'user', pass: 'pass'),
      );
      expectRoundTrip(b64);
      final plain = parsed('socks5://user:pass@s.example.com:1080');
      expect(
        plain.outbound.settings,
        const ProtocolSettings.socks(user: 'user', pass: 'pass'),
      );
      final anon = parsed('socks://s.example.com:1080');
      expect(anon.outbound.settings, const ProtocolSettings.socks());
      expectRoundTrip(anon);
    });
  });

  group('«грязные» ссылки', () {
    test('пробелы вокруг, эмодзи без кодирования, регистр параметров', () {
      final n = parsed(
        '  vless://$_uuid@V.example.com:443?TYPE=ws&Security=TLS&SNI=x.example.com&AllowInsecure=0#🇫🇮 Финляндия  \n',
      );
      expect(n.name, '🇫🇮 Финляндия', reason: 'строка обрезается целиком');
      expect(n.outbound.stream.network, TransportType.ws);
      expect(n.outbound.stream.security.type, SecurityType.tls);
      expect(n.outbound.stream.security.serverName, 'x.example.com');
      expect(n.issues, isEmpty);
    });

    test('неизвестные параметры сохраняются и возвращаются энкодером', () {
      final n = parsed(
        'vless://$_uuid@v.example.com:443?type=tcp&futureParam=42&x=a%26b#N',
      );
      expect(n.extra, {'futureParam': '42', 'x': 'a&b'});
      expect(LinkEncoder.encode(n), contains('futureParam=42'));
      expectRoundTrip(n);
    });

    test('битый %-код в имени не роняет разбор', () {
      expect(
        parsed('vless://$_uuid@v.example.com:443#100%25%zz').name,
        '100%%zz',
      );
    });

    test('xhttp extra и fm — JSON, сохраняются', () {
      final n = parsed(
        'vless://$_uuid@x.example.com:443?type=xhttp&mode=stream-one&path=%2Fx'
        '&extra=${Uri.encodeComponent('{"xPaddingBytes":"100-1000"}')}&security=tls',
      );
      expect(n.outbound.stream.network, TransportType.xhttp);
      expect(n.outbound.stream.xhttpExtra, {'xPaddingBytes': '100-1000'});
      expectRoundTrip(n);
    });

    test('splithttp/websocket/raw — синонимы', () {
      expect(
        parsed('vless://$_uuid@x.example.com:443?type=splithttp')
            .outbound
            .stream
            .network,
        TransportType.xhttp,
      );
      expect(
        parsed('vless://$_uuid@x.example.com:443?type=websocket')
            .outbound
            .stream
            .network,
        TransportType.ws,
      );
      expect(
        parsed('vless://$_uuid@x.example.com:443?type=raw')
            .outbound
            .stream
            .network,
        TransportType.raw,
      );
    });

    test('gRPC: имя сервиса в path', () {
      final n = parsed('vless://$_uuid@g.example.com:443?type=grpc&path=svc');
      expect(n.outbound.stream.serviceName, 'svc');
      expect(n.outbound.stream.path, isNull);
    });

    test('устаревший xtls и удалённый quic — помечаются', () {
      final x = parsed('vless://$_uuid@x.example.com:443?security=xtls');
      expect(x.issues, [NodeIssue.legacyXtls]);
      expect(x.isSupported, isFalse);
      expect(
        parsed('vless://$_uuid@x.example.com:443?type=quic&security=tls')
            .issues,
        [NodeIssue.removedTransport],
      );
    });
  });

  group('отказы', () {
    test('неизвестная схема', () {
      final r =
          LinkParser.parse('tuic://u:p@t.example.com:443') as LinkRejected;
      expect(r.reason, EntryFailureReason.unsupportedScheme);
      expect(r.scheme, 'tuic');
    });

    test('повреждённые ссылки', () {
      for (final bad in [
        'vless://$_uuid@v.example.com', // нет порта
        'vless://$_uuid@v.example.com:70000', // порт вне диапазона
        'vless://@v.example.com:443', // нет UUID
        'vless://$_uuid@:443', // нет адреса
        'vless://$_uuid@v.example.com:443?security=reality', // нет pbk
        'vless://$_uuid@v.example.com:443?type=carrier-pigeon',
        'vless://$_uuid@v.example.com:443?security=magic',
        'vless://$_uuid@[2001:db8::1:443', // незакрытая скобка
        'ss://bm90LWNyZWRz@s.example.com:1', // base64 без «:»
        'just text',
        '',
      ]) {
        expect(rejected(bad), EntryFailureReason.malformed, reason: bad);
      }
    });

    test('isNodeLink / schemeOf', () {
      expect(LinkParser.isNodeLink('HY2://a@b:1'), isTrue);
      expect(LinkParser.isNodeLink('https://sub.example.com'), isFalse);
      expect(LinkParser.schemeOf('  Trojan://x'), 'trojan');
    });
  });
}
