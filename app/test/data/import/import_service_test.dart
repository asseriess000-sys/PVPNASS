import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/parsers/link_uri.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';

import '../../support/fixtures.dart';

const _sub = 'https://sub.example.com/fixture-token';
const _uuid = 'd3ee0e18-a3dd-4f32-9b5a-d665e2e44fad';
final String _enc = Uri.encodeComponent(_sub);

List<SubscriptionLink> subs(ImportResult r) {
  if (r is! ImportSubscriptions) fail('ожидалась подписка, получено $r');
  return r.links;
}

ImportFailureCode failure(ImportResult r) {
  if (r is! ImportFailure) fail('ожидалась ошибка, получено $r');
  return r.code;
}

void main() {
  test(
    'welcome accepts one panel, never a batch, node, or embedded redirect',
    () {
      const inner =
          'https://one.invalid/token?url=https://two.invalid/x&name=ignored';
      for (final raw in [
        inner,
        'happ://add/$inner',
        'pvpnass://add?url=${Uri.encodeComponent(inner)}',
      ]) {
        expect(
          subs(ImportService.singleSubscription(raw)).single,
          const SubscriptionLink(inner),
        );
      }
      for (final raw in [
        '',
        'socks://test.invalid:1080',
        '$_sub\r\n$_sub',
        'https://test.invalid:65536/x',
        'https://example.invalid/x\tbad',
        'pvpnass://add/socks://test.invalid:1080',
        'pvpnass://add#?url=$_enc',
        'happ://add/$_enc%0D%0A$_enc',
      ]) {
        expect(ImportService.singleSubscription(raw), isA<ImportFailure>());
      }
      expect(subs(ImportService.analyze('$_sub\n$_sub')), hasLength(1));
    },
  );

  test(
    'transport parameter with @ cannot change credentials, address or port',
    () {
      final link = LinkUri.tryParse(
        'trojan://a@b@host.invalid:443?path=/@user&host=front.invalid#Name',
      )!;
      expect(
        (link.userInfo, link.host, link.port),
        ('a@b', 'host.invalid', 443),
      );
      expect(link.query.get('path'), '/@user');
      expect(LinkUri.tryParse('socks://[::1]suffix:80'), isNull);
    },
  );

  group('ссылка подписки', () {
    test('обычная, с пробелами вокруг, несколько штук', () {
      expect(subs(ImportService.analyze('  $_sub \n')), [
        const SubscriptionLink(_sub),
      ]);
      expect(
        subs(ImportService.analyze('$_sub\nhttp://b.example.com/x')),
        hasLength(2),
      );
    });

    test('toString не раскрывает токен', () {
      expect(
        const SubscriptionLink(_sub).toString(),
        isNot(contains('fixture-token')),
      );
    });
  });

  group('deep links своих и чужих клиентов (§5.7)', () {
    final cases = {
      'pvpnass://add?url=$_enc&name=${Uri.encodeComponent('Моя')}': 'Моя',
      'pvpnass://add?url=$_enc': null,
      'happ://add/$_sub': null,
      'v2raytun://import/$_sub': null,
      'v2raytun://import/$_enc': null, // ссылка внутри закодирована целиком
      'v2rayn://install-config?url=$_enc': null,
      'clash://install-config?url=$_enc&name=Clash': 'Clash',
      'sing-box://import-remote-profile?url=$_enc#Box': 'Box',
      'hiddify://import/$_sub#Hidd': 'Hidd',
      'PVPNASS://add?URL=$_enc': null, // регистр схемы и параметра
    };
    for (final MapEntry(key: link, value: name) in cases.entries) {
      test(link.split('?').first, () {
        expect(subs(ImportService.analyze(link)), [
          SubscriptionLink(_sub, name: name),
        ]);
      });
    }

    test('внутри deep link — ссылка сервера', () {
      final r = ImportService.analyze(
        'v2rayng://install-config?url=${Uri.encodeComponent('vless://$_uuid@v.example.com:443?security=tls#V')}',
      );
      expect(r, isA<ImportNodes>());
      expect((r as ImportNodes).parsed.nodes.single.node.name, 'V');
    });

    test('Happ crypt, пустой и вложенный deep link — понятные ошибки', () {
      expect(
        failure(ImportService.analyze('happ://crypt2/AbCdEf')),
        ImportFailureCode.encryptedLink,
      );
      expect(
        failure(ImportService.analyze('pvpnass://add')),
        ImportFailureCode.invalidDeepLink,
      );
      expect(
        failure(ImportService.analyze('pvpnass://add?url=')),
        ImportFailureCode.invalidDeepLink,
      );
      expect(
        failure(
          ImportService.analyze(
            'pvpnass://add?url=${Uri.encodeComponent('happ://add/x')}',
          ),
        ),
        ImportFailureCode.invalidDeepLink,
      );
      expect(
        failure(ImportService.analyze('pvpnass://add/not-a-link')),
        ImportFailureCode.invalidDeepLink,
      );
    });
  });

  group('серверы во вводе', () {
    test('одна ссылка (QR-код), список ссылок, base64-тело (файл)', () {
      final one = ImportService.analyze(
        'vless://$_uuid@v.example.com:443?security=tls#QR',
      );
      expect((one as ImportNodes).parsed.nodes, hasLength(1));

      final many = ImportService.analyze(
        Fixtures.read('subscription/remnawave-links.txt'),
      );
      expect((many as ImportNodes).parsed.nodes, hasLength(11));
      expect(many.parsed.separators, hasLength(2));

      final b64 = ImportService.analyze(
        Fixtures.read('subscription/remnawave-base64.txt'),
      );
      expect((b64 as ImportNodes).parsed.nodes, hasLength(11));
    });

    test('JSON-конфиг Xray (файл)', () {
      final json = jsonEncode({
        'remarks': 'Файл',
        'outbounds': [
          {
            'protocol': 'trojan',
            'settings': {
              'address': 't.example.com',
              'port': 443,
              'password': 'p',
            },
          },
        ],
      });
      final r = ImportService.analyze(json);
      expect((r as ImportNodes).parsed.nodes.single.node.name, 'Файл');
    });

    test('смесь: подписка + сервер → серверы (адрес подписки — нераспознанная строка)', () {
      final r = ImportService.analyze(
        '$_sub\nvless://$_uuid@v.example.com:443?security=tls#V',
      );
      expect((r as ImportNodes).parsed.nodes, hasLength(1));
      expect(r.parsed.failures, hasLength(1));
    });
  });

  group('ошибки', () {
    test('пусто, неподдерживаемый протокол, только сообщения, мусор', () {
      expect(failure(ImportService.analyze('  \n ')), ImportFailureCode.empty);
      expect(
        failure(ImportService.analyze('tuic://u:p@t.example.com:443')),
        ImportFailureCode.unsupportedLink,
      );
      final notice = ImportService.analyze(
        TextCodecs.toBase64(
          'vless://00000000-0000-0000-0000-000000000000@0.0.0.0:1#Подписка истекла',
        ),
      ) as ImportFailure;
      expect(notice.code, ImportFailureCode.noServers);
      expect(notice.notices, ['Подписка истекла']);
      expect(
        failure(ImportService.analyze('просто какой-то текст')),
        ImportFailureCode.unknownFormat,
      );
      expect(
        failure(ImportService.analyze('<html><body>x</body></html>')),
        ImportFailureCode.unknownFormat,
      );
      expect(
        failure(ImportService.analyze('vless://broken')),
        ImportFailureCode.unknownFormat,
      );
    });
  });
}
