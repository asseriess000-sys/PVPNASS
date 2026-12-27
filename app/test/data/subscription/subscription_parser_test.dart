import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/data/subscription/stable_key.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';

import '../../support/fixtures.dart';

const _uuid = 'd3ee0e18-a3dd-4f32-9b5a-d665e2e44fad';

/// Пример полного конфига Xray в стиле Remnawave XRAY_JSON (поддельный).
Map<String, Object?> xrayConfig(String remarks, String host) => {
  'remarks': remarks,
  'dns': {
    'servers': ['1.1.1.1'],
  },
  'inbounds': [
    {'tag': 'socks', 'protocol': 'socks', 'port': 10808},
  ],
  'outbounds': [
    {
      'tag': 'proxy',
      'protocol': 'vless',
      'settings': {
        'vnext': [
          {
            'address': host,
            'port': 443,
            'users': [
              {'id': _uuid, 'encryption': 'none'},
            ],
          },
        ],
      },
      'streamSettings': {'network': 'raw', 'security': 'reality'},
    },
    {'tag': 'direct', 'protocol': 'freedom'},
  ],
  'routing': {'rules': <Object?>[]},
};

Matcher failsWith(SubscriptionFailureCode code) =>
    throwsA(isA<SubscriptionFailure>().having((f) => f.code, 'code', code));

void main() {
  test('DoH URL inside base64 JSON is not a subscription link', () {
    final config = xrayConfig('FI', 'fi.example.com')
      ..['dns'] = {
        'servers': ['https://dns.example.com/dns-query'],
      };
    final parsed = SubscriptionParser.parse(
      TextCodecs.toBase64(jsonEncode(config)),
    );
    expect(parsed.format, SubscriptionFormat.xrayJsonObject);
    expect((parsed.nodes.single.node as XrayJsonNode).config, config);
  });

  test('HTML with app links is never imported as a server list', () {
    const body = '<html><body>\nsocks://sample.invalid:1080\n</body></html>';
    for (final raw in [body, TextCodecs.toBase64(body)]) {
      expect(
        () => SubscriptionParser.parse(raw),
        failsWith(SubscriptionFailureCode.htmlPage),
      );
    }
  });

  test('a repeated line keeps the same key as the original', () {
    const raw = 'socks://sample.invalid:1080#A';
    final original = SubscriptionParser.parse(raw).nodes.single;
    final doubled = SubscriptionParser.parse('$raw\n$raw');
    expect(doubled.nodes.single.stableKey, original.stableKey);
    expect(doubled.duplicatesRemoved, 1);
  });

  group('реальная структура подписки Remnawave (fixtures)', () {
    late ParsedSubscription parsed;
    setUp(
      () => parsed = SubscriptionParser.parse(
        Fixtures.read('subscription/remnawave-base64.txt'),
      ),
    );

    test('формат base64, 11 серверов + 2 разделителя, без ошибок', () {
      expect(parsed.format, SubscriptionFormat.base64Links);
      expect(parsed.nodes, hasLength(11));
      expect(parsed.separators, hasLength(2));
      expect(parsed.failures, isEmpty);
      expect(parsed.duplicatesRemoved, 0);
    });

    test('разделители ⬇️ — заголовки секций, на своих местах', () {
      expect(parsed.entries[1], isA<SubscriptionSeparator>());
      final sep = parsed.entries[8] as SubscriptionSeparator;
      expect(sep.kind, SeparatorKind.section);
      expect(sep.title, contains('ОБХОД'));
    });

    test('«Автовыбор» получает бейдж, остальные — нет', () {
      expect(parsed.nodes.first.isAutoSelect, isTrue);
      expect(parsed.nodes.skip(1).where((n) => n.isAutoSelect), isEmpty);
    });

    test('«тёзки» из реальной подписки: тот же сервер под другим именем — не дубли', () {
      final names = parsed.nodes.map((n) => n.node.name).toList();
      expect(names, contains('🇳🇱 Нидерланды | Reality (резерв)'));
      expect(names, contains('🇳🇱 Нидерланды | YouTube'));
      final nl = parsed.nodes.where(
        (n) => n.node.summary.address == 'nl1.example.com',
      );
      expect(nl, hasLength(3));
      expect(nl.map((n) => n.stableKey).toSet(), hasLength(3));
    });

    test('счётчики по протоколам', () {
      expect(parsed.countOf(ProxyProtocol.vless), 9);
      expect(parsed.countOf(ProxyProtocol.hysteria2), 2);
    });

    test('plain-вариант того же тела даёт те же записи', () {
      final plain = SubscriptionParser.parse(
        Fixtures.read('subscription/remnawave-links.txt'),
      );
      expect(plain.format, SubscriptionFormat.plainLinks);
      expect(
        plain.entries.map(_key).toList(),
        parsed.entries.map(_key).toList(),
      );
    });

    test('стабильные ключи уникальны и не зависят от имени', () {
      final keys = parsed.entries.map(_key).toList();
      expect(keys.toSet(), hasLength(keys.length));
      final node = parsed.nodes[2].node as LinkNode;
      expect(
        StableKey.of(node.copyWith(name: 'переименован')),
        parsed.nodes[2].stableKey,
      );
      expect(
        parsed.nodes[2].stableKey,
        isNot(
          StableKey.of(
            node.copyWith(outbound: node.outbound.copyWith(port: 1)),
          ),
        ),
      );
    });
  });

  group('заглушка HWID и информационные строки', () {
    test('заглушка «не поддерживается» — notice, а не сервер', () {
      final p = SubscriptionParser.parse(
        Fixtures.read('subscription/hwid-not-supported-base64.txt'),
      );
      expect(p.nodes, isEmpty);
      expect(p.separators.single.kind, SeparatorKind.notice);
      expect(p.separators.single.title, 'Приложение не поддерживается');
    });

    test('узел с нулевым UUID на настоящем адресе — тоже пустышка', () {
      final p = SubscriptionParser.parse(
        'vless://00000000-0000-0000-0000-000000000000@x.example.com:443#Осталось 0 ГБ',
      );
      expect(p.separators.single.kind, SeparatorKind.notice);
    });
  });

  group('форматы и грязные данные', () {
    test('base64 без паддинга, CRLF, пробелы, BOM, комментарии', () {
      const body =
          '﻿# комментарий\r\n'
          '  vless://$_uuid@a.example.com:443#A  \r\n'
          '\r\n'
          'trojan://p@b.example.com:443#B\r\n';
      final b64 = TextCodecs.toBase64(body).replaceAll('=', '');
      final p = SubscriptionParser.parse('$b64\n');
      expect(p.format, SubscriptionFormat.base64Links);
      expect(p.nodes.map((n) => n.node.name), ['A', 'B']);
    });

    test('полный повтор (то же подключение и имя) отбрасывается', () {
      final p = SubscriptionParser.parse(
        'vless://$_uuid@a.example.com:443#A\n'
        'vless://$_uuid@A.EXAMPLE.COM:443?fp=chrome#A\n',
      );
      expect(p.nodes, hasLength(1));
      expect(p.duplicatesRemoved, 1);
    });

    // Найдено живым тестом 2026-11-19: в реальной подписке 3 группы из 29
    // записей с одинаковым подключением и РАЗНЫМИ именами (один сервер в
    // разных секциях). Это не дубликаты — пропасть они не должны.
    test('одно подключение под разными именами — разные записи', () {
      const body =
          'vless://$_uuid@a.example.com:443?security=tls#🇳🇱 Нидерланды\n'
          'vless://$_uuid@a.example.com:443?security=tls#Секция-2 ⬇️\n'
          'vless://$_uuid@a.example.com:443?security=tls&fp=firefox#🇩🇪 Германия\n'
          'vless://$_uuid@a.example.com:443?security=tls&alpn=h2#🇫🇮 Финляндия\n';
      final p = SubscriptionParser.parse(body);
      expect(p.nodes.map((n) => n.node.name), [
        '🇳🇱 Нидерланды',
        '🇩🇪 Германия',
        '🇫🇮 Финляндия',
      ]);
      expect(p.duplicatesRemoved, 0);
      final keys = p.nodes.map((n) => n.stableKey).toList();
      expect(keys.toSet(), hasLength(3), reason: 'ключи уникальны');
      // Ключи не зависят от порядка записей — избранное не «перескочит».
      final reversed = SubscriptionParser.parse(
        body.trim().split('\n').reversed.join('\n'),
      );
      expect(reversed.nodes.map((n) => n.stableKey).toSet(), keys.toSet());
    });

    test('плохие строки — в failures с номером строки, без текста', () {
      final p = SubscriptionParser.parse(
        'vless://$_uuid@a.example.com:443#A\n'
        'tuic://x@t.example.com:443\n'
        'vless://broken\n'
        'просто текст\n',
      );
      expect(p.nodes, hasLength(1));
      expect(p.failures, [
        const EntryFailure(
          position: 2,
          reason: EntryFailureReason.unsupportedScheme,
          scheme: 'tuic',
        ),
        const EntryFailure(
          position: 3,
          reason: EntryFailureReason.malformed,
          scheme: 'vless',
        ),
        const EntryFailure(position: 4, reason: EntryFailureReason.malformed),
      ]);
    });

    test('JSON-массив полных конфигов (XRAY_JSON)', () {
      final p = SubscriptionParser.parse(
        jsonEncode([
          xrayConfig('🇳🇱 JSON 1', 'j1.example.com'),
          xrayConfig('🇩🇪 JSON 2', 'j2.example.com'),
          {
            'remarks': 'без серверов',
            'outbounds': [
              {'protocol': 'freedom'},
            ],
          },
          'не объект',
        ]),
      );
      expect(p.format, SubscriptionFormat.xrayJsonArray);
      expect(p.nodes, hasLength(2));
      final n = p.nodes.first.node as XrayJsonNode;
      expect(n.name, '🇳🇱 JSON 1');
      expect(n.summary.address, 'j1.example.com');
      expect(n.summary.protocol, 'vless');
      expect(n.summary.security, 'reality');
      expect(p.failures.map((f) => f.position), [3, 4]);
    });

    test('одиночный JSON-конфиг и JSON в base64', () {
      final single = jsonEncode(xrayConfig('One', 'one.example.com'));
      expect(
        SubscriptionParser.parse(single).format,
        SubscriptionFormat.xrayJsonObject,
      );
      expect(
        SubscriptionParser.parse(TextCodecs.toBase64(single)).nodes,
        hasLength(1),
      );
    });

    test('ключ JSON-узла не зависит от порядка полей и тега', () {
      final a = SubscriptionParser.parse(
        jsonEncode(xrayConfig('A', 'h.example.com')),
      );
      final cfg = xrayConfig('B', 'h.example.com');
      final outbound =
          (cfg['outbounds']! as List).first as Map<String, Object?>;
      final reordered = {
        'streamSettings': outbound['streamSettings'],
        'settings': outbound['settings'],
        'protocol': 'vless',
        'tag': 'other-tag',
      };
      final b = SubscriptionParser.parse(
        jsonEncode({
          ...cfg,
          'outbounds': [reordered],
        }),
      );
      expect(b.nodes.single.stableKey, a.nodes.single.stableKey);
    });

    test('WireGuard и servers[] в JSON: адрес достаём из любой формы', () {
      final p = SubscriptionParser.parse(
        jsonEncode({
          'outbounds': [
            {
              'protocol': 'wireguard',
              'settings': {
                'address': ['10.0.0.2/32'],
                'peers': [
                  {'endpoint': '[2001:db8::5]:51820'},
                ],
              },
            },
          ],
        }),
      );
      expect(p.nodes.single.node.summary.address, '2001:db8::5');
      expect(p.nodes.single.node.summary.port, 51820);
      expect(p.nodes.single.node.name, '[2001:db8::5]:51820');
    });

    test('пусто / HTML / мусор — понятные коды ошибок', () {
      expect(
        () => SubscriptionParser.parse('  \n '),
        failsWith(SubscriptionFailureCode.emptyResponse),
      );
      expect(
        () => SubscriptionParser.parse(
          '<!DOCTYPE html><html><body>login</body></html>',
        ),
        failsWith(SubscriptionFailureCode.htmlPage),
      );
      expect(
        () => SubscriptionParser.parse('@@@ not a subscription @@@'),
        failsWith(SubscriptionFailureCode.unknownFormat),
      );
      expect(
        () => SubscriptionParser.parse('{"a":1}'),
        failsWith(SubscriptionFailureCode.unknownFormat),
      );
    });

    test('свои правила разделителей и автовыбора', () {
      const rules = EntryRules(
        separatorMarkers: ['===='],
        autoSelectPatterns: ['BEST'],
      );
      final p = SubscriptionParser.parse(
        'vless://$_uuid@a.example.com:443#==== Европа ====\n'
        'vless://$_uuid@b.example.com:443#best server\n',
        rules: rules,
      );
      expect(p.separators.single.title, '==== Европа ====');
      expect(p.nodes.single.isAutoSelect, isTrue);
    });
  });

  group('заголовки ответа (2.4)', () {
    test('fixtures успешного ответа Remnawave', () {
      final m = SubscriptionHeaders.parse(
        Fixtures.headers('subscription/remnawave-headers.txt'),
      );
      expect(m.title, '🔴 PVPNASS Fixture');
      expect(m.updateIntervalHours, 2);
      expect(m.traffic!.isUnlimited, isTrue);
      expect(m.traffic!.neverExpires, isTrue);
      expect(m.traffic!.remainingBytes, isNull);
      expect(m.refillAt, DateTime.utc(2026));
      expect(m.supportUrl, 'https://t.me/example_support');
      expect(m.webPageUrl, 'https://sub.example.com/fixture-page');
      expect(m.announce, contains('\n'), reason: 'многострочное объявление');
      expect(m.announce, startsWith('📢'));
      expect(m.routing, isNull, reason: 'пустой routing');
      expect(m.fileName, 'fixture-subscription');
      expect(m.hwid.active, isTrue);
      expect(m.hwid.notSupported, isFalse);
      expect(m.hwid.limitReached, isFalse);
    });

    test('fixtures заглушки: x-hwid-not-supported', () {
      final m = SubscriptionHeaders.parse(
        Fixtures.headers('subscription/hwid-not-supported-headers.txt'),
      );
      expect(m.hwid.notSupported, isTrue);
      expect(
        m.hwid.limitReached,
        isFalse,
        reason: 'limit=true вместе с not-supported — это не лимит',
      );
    });

    test('трафик с лимитом, срок, регистр имён, миллисекунды', () {
      final m = SubscriptionHeaders.parse({
        'Subscription-Userinfo': 'upload=1073741824; download=2147483648; total=10737418240; expire=1767225600000',
        'X-HWID-Max-Devices-Reached': 'true',
      });
      final t = m.traffic!;
      expect(t.isUnlimited, isFalse);
      expect(t.usedBytes, 3221225472);
      expect(t.remainingBytes, 7516192768);
      expect(t.expiresAt, DateTime.utc(2026));
      expect(t.isExpiredAt(DateTime.utc(2025, 12, 31)), isFalse);
      expect(t.isExpiredAt(DateTime.utc(2026, 1, 2)), isTrue);
      expect(m.hwid.limitReached, isTrue);
    });

    test('перерасход не уходит в минус; пустые значения — нули', () {
      final m = SubscriptionHeaders.parse({
        'subscription-userinfo': 'upload=; download=5; total=3; expire=',
      });
      expect(m.traffic!.remainingBytes, 0);
      expect(m.traffic!.uploadBytes, 0);
      expect(m.traffic!.neverExpires, isTrue);
    });

    test('опасные ссылки отбрасываются, UTF-8 «как есть» чинится', () {
      final m = SubscriptionHeaders.parse({
        'support-url': 'javascript:alert(1)',
        'profile-web-page-url': 'tg://resolve?domain=x',
        // «Тест» в UTF-8, прочитанный как Latin-1.
        'profile-title': latin1.decode(utf8.encode('Тест')),
        'content-disposition': "attachment; filename*=UTF-8''%D0%9F%D0%BE%D0%B4%D0%BF%D0%B8%D1%81%D0%BA%D0%B0",
        'profile-update-interval': '0.5',
      });
      expect(m.supportUrl, isNull);
      expect(m.webPageUrl, 'tg://resolve?domain=x');
      expect(m.title, 'Тест');
      expect(m.fileName, 'Подписка');
      expect(m.displayTitle, 'Тест');
      expect(m.updateIntervalHours, 1);
    });

    test('нет заголовков — пустые сведения', () {
      final m = SubscriptionHeaders.parse({});
      expect(m.title, isNull);
      expect(m.traffic, isNull);
      expect(m.displayTitle, isNull);
      expect(m.hwid.active, isFalse);
    });
    test(
      'non-finite header values and invalid timestamps do not crash import',
      () {
        final m = SubscriptionHeaders.parse({
          'subscription-userinfo':
              'download=NaN;upload=Infinity;expire=9223372036854775807',
          'profile-update-interval': 'NaN',
          'subscription-refill-date': '9223372036854775807',
        });
        expect(m.traffic!.usedBytes, 0);
        expect(m.traffic!.expiresAt, isNull);
        expect(m.refillAt, isNull);
        expect(m.updateIntervalHours, isNull);
      },
    );
  });
}

String _key(SubscriptionEntry e) => switch (e) {
  NodeEntry(:final stableKey) ||
  SubscriptionSeparator(:final stableKey) => stableKey,
};
