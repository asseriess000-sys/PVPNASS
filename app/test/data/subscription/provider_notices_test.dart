import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';

const _source = 'https://provider.invalid/a-private-path';
const _link = 'https://news.invalid/maintenance';

ProviderExtras _headers(Map<String, String> fields) =>
    SubscriptionDirectives(fields).extras([Uri.parse(_source)]);

void main() {
  test(
    'two banner formats, no commands or untrusted text on the public card',
    () {
      final encoded = base64.encode(utf8.encode('Технические работы'));
      for (final fields in [
        {
          'Banner-Text': encoded,
          'Banner-Button-Text': 'Details',
          'Banner-Url': _link,
          'Banner-Bg-Color': '#3972cc',
        },
        {
          'sub-info-text': 'base64:$encoded',
          'sub-info-button-text': 'Details',
          'sub-info-button-link': _link,
          'sub-info-color': 'blue',
        },
      ]) {
        final extra = _headers(fields);
        expect(extra.notice?.text, 'Технические работы');
        expect(extra.notice?.button, 'Details');
        expect(extra.notice?.url, Uri.parse(_link));
        expect(extra.notice?.accent, 0x3972cc);
        expect(extra.hint, 'provider1:b');
        final restored = ProviderExtras.restore(extra.encode(), extra.hint);
        expect(restored?.notice?.digest, extra.notice?.digest);
        expect(restored?.notice?.accent, extra.notice?.accent);
        final raw = ProviderInbox.updated(null, extra, dated: false);
        expect(raw, isNot(contains('Технические работы')));
        expect(raw, isNot(contains(_link)));
        expect(raw, isNot(contains('Details')));
      }
      final body = SubscriptionDirectives({})
        ..comment('#banner-text: $encoded')
        ..comment('#banner-button-url: $_link');
      expect(body.extras(const []).notice, isNull);
      final mixed = _headers({
        'banner-text': 'base64:$encoded',
        'sub-info-button-link': _link,
        'sub-info-button-text': 'Do not combine',
      });
      expect(mixed.notice?.url, isNull);
      expect(mixed.notice?.button, isNull);
    },
  );

  test(
    'do not show unsafe messages, secrets or links from provider metadata',
    () {
      for (final text in [
        '',
        '0',
        'base64:!',
        'hello\u202e',
        'title\nhttps://private.invalid',
        'token=fixture',
        'a@b.invalid',
        '0.0.0.0',
        '<script>',
        'javascript:open()',
        'password: value',
        'a' * 513,
        List.filled(201, 'я').join(),
      ]) {
        expect(_headers({'sub-info-text': text}).notice, isNull);
      }
      for (final link in [
        _source,
        'https://news.invalid/a-private-path',
        'https://user@news.invalid',
        'http://news.invalid',
        'https://10.0.0.1/',
        'https://news.invalid/token',
        'https://news.invalid/?subscription=hidden',
        'https://news.invalid/#private',
        'https://news.invalid/%0d%0a',
        'https://news.invalid:8080/action',
        'mailto:info@example.invalid',
        'pvpnass://routing/off',
      ]) {
        final item = _headers({
          'banner-text': 'Routine maintenance',
          'banner-button-text': 'More',
          'banner-button-url': link,
        }).notice;
        expect(item?.text, 'Routine maintenance');
        expect(item?.url, isNull);
        expect(item?.button, isNull);
      }
      expect(
        _headers({'sub-info-text': 'News today', 'sub-info-button-link': _link})
            .notice
            ?.url,
        isNull,
      );
      expect(
        _headers({
          'sub-info-text': 'News today',
          'sub-info-button-text': 'x' * 26,
          'sub-info-button-link': _link,
        }).notice?.url,
        isNull,
      );
      expect(ProviderInbox.visible('{', nearExpiry: false), isNull);
      expect(
        ProviderInbox.visible('{"notice":"bad"}', nearExpiry: false),
        isNull,
      );
    },
  );

  test('idempotent read state, expiry priority, no stale acknowledgement', () {
    ProviderExtras news(String text, String tint) => _headers({
      'sub-info-text': text,
      'sub-info-color': tint,
      'sub-expire': '1',
      'sub-expire-button-link': _link,
    });
    final extra = news('Information', 'green');
    final initial = ProviderInbox.updated(null, extra, dated: true);
    final normal = ProviderInbox.visible(initial, nearExpiry: false)!;
    final expiry = ProviderInbox.visible(initial, nearExpiry: true)!;
    expect(normal.expiry, isFalse);
    expect(expiry.expiry, isTrue);
    expect(expiry.unread, isTrue);
    final read = ProviderInbox.markRead(initial, normal);
    expect(ProviderInbox.visible(read, nearExpiry: false)?.unread, isFalse);
    expect(ProviderInbox.visible(read, nearExpiry: true)?.unread, isTrue);
    final styled = ProviderInbox.updated(
      read,
      news('Information', 'red'),
      dated: true,
    );
    expect(ProviderInbox.visible(styled, nearExpiry: false)?.unread, isFalse);
    final changed = ProviderInbox.updated(
      styled,
      news('New information', 'red'),
      dated: true,
    );
    expect(ProviderInbox.markRead(changed, normal), isNull);
    expect(ProviderInbox.visible(changed, nearExpiry: false)?.unread, isTrue);
    expect(ProviderInbox.updated(read, news('0', 'red'), dated: false), isNull);
    final incy = _headers({
      'banner-text': 'Routine maintenance',
      'expiry-banner-text': 'Renew',
      'expiry-banner-button-url': _link,
    });
    final state = ProviderInbox.updated(null, incy, dated: true);
    expect(ProviderInbox.visible(state, nearExpiry: true)?.expiry, isFalse);
    final only = _headers({'expiry-banner-text': 'Renew'});
    final scheduled = ProviderInbox.updated(null, only, dated: true);
    expect(ProviderInbox.visible(scheduled, nearExpiry: false), isNull);
    expect(ProviderInbox.visible(scheduled, nearExpiry: true)?.expiry, isTrue);
  });
}
