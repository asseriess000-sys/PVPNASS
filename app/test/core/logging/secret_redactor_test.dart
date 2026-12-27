import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/core/logging/secret_redactor.dart';
import 'package:pvpnass/data/import/import_service.dart';

// Все «секреты» здесь поддельные (D13): example.com, случайные UUID.
void main() {
  String r(String s) => SecretRedactor.redact(s);

  test('covers every supported import scheme and quoted headers', () {
    for (final scheme in ImportService.deepLinkSchemes) {
      expect(r('$scheme://add?url=private'), '$scheme://***');
    }
    for (final value in [
      '{"Authorization":"Bearer private","x-hwid":"private"}',
      'Set-Cookie: a=private, b=private',
      'access_token=private&refresh_token=private',
      r'C:\Users\Name private\AppData',
    ]) {
      expect(r(value), isNot(contains('private')));
    }
  });

  group('ссылки', () {
    test('ссылка подписки: хост остаётся, токен в пути — нет', () {
      expect(
        r('GET https://sub.example.com/AbCdEf123456 failed'),
        'GET https://sub.example.com/*** failed',
      );
    });

    test('логин и пароль в http-ссылке скрываются', () {
      expect(
        r('proxy http://user:secret@10.0.0.1:8080/path'),
        'proxy http://***@10.0.0.1:8080/***',
      );
    });

    test('ссылка без пути не меняется (секрета нет)', () {
      expect(r('see https://example.com'), 'see https://example.com');
    });

    test('ссылки узлов скрываются целиком', () {
      for (final scheme in [
        'vless',
        'vmess',
        'trojan',
        'ss',
        'hysteria2',
        'hy2',
        'wireguard',
      ]) {
        final out = r(
          'node $scheme://secret@host.example.com:443?x=1#Name end',
        );
        expect(out, 'node $scheme://*** end', reason: scheme);
      }
    });

    test('deep link с вложенной ссылкой подписки', () {
      expect(
        r('open pvpnass://add?url=https%3A%2F%2Fsub.example.com%2Ftoken'),
        'open pvpnass://***',
      );
    });
  });

  group('идентификаторы и ключи', () {
    test('UUID', () {
      expect(
        r('user 3f1c2b9a-7d4e-4c1a-9b2e-0a1b2c3d4e5f connected'),
        'user <uuid> connected',
      );
    });

    test('параметры pbk/sid/password в строке', () {
      expect(
        r('pbk=AbcDef123&sid=0123ab&password=hunter2&sni=example.com'),
        'pbk=***&sid=***&password=***&sni=example.com',
      );
    });

    test('секретные поля JSON-конфига Xray', () {
      const json =
          '{"id": "3f1c2b9a-7d4e-4c1a-9b2e-0a1b2c3d4e5f", "password":"p@ss", '
          '"publicKey": "Zm9v", "shortIds": ["ab", "cd"], "address": "example.com"}';
      final out = r(json);
      expect(out, contains('"id": "***"'));
      expect(out, contains('"password": "***"'));
      expect(out, contains('"publicKey": "***"'));
      expect(out, contains('"shortIds": "***"'));
      expect(out, contains('"address": "example.com"'));
    });

    test('заголовок x-hwid и авторизация', () {
      expect(r('x-hwid: abc123def'), 'x-hwid: ***');
      expect(r('Authorization: Bearer xyz'), 'Authorization: ***');
    });

    test('длинный base64-блок (тело подписки)', () {
      final blob = 'dmxlc3M6Ly8' * 10;
      expect(r('body=$blob'), 'body=<blob:${blob.length}>');
    });

    test('имя пользователя Windows в пути', () {
      expect(
        r(r'C:\Users\Ivan\AppData\Roaming\pvpnass\logs'),
        r'C:\Users\<user>\AppData\Roaming\pvpnass\logs',
      );
    });
  });

  test('обычный текст не меняется', () {
    const s = 'Подключено за 812 мс, сервер «Нидерланды», порт 443';
    expect(r(s), s);
  });

  test('на образце подписки (fixtures) не остаётся ни одного секрета', () {
    // Обезличенная подписка той же структуры, что у владельца.
    final links = File('../fixtures/subscription/remnawave-links.txt')
        .readAsStringSync();
    final out = r(links);
    expect(
      RegExp('[0-9a-f]{8}-[0-9a-f]{4}-', caseSensitive: false).hasMatch(out),
      isFalse,
    );
    expect(out, isNot(contains('pbk=')));
    expect(out, isNot(contains('@')));
    expect(out, contains('vless://***'));
    expect(out, contains('hysteria2://***'));
  });
}
