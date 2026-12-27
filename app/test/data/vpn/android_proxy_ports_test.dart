import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/proxy_account.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';

import '../xray/config_builder_golden_test.dart' as fixtures;

const _socks = LocalAuth('fixture1', 'fixture-port-one');
const _http = LocalAuth('fixture2', 'fixture-port-two');

void main() {
  for (final mode in ['proxy', 'combined']) {
    for (final ports in ['both', 'http', 'socks']) {
      test('$mode with $ports keeps accounts scoped to each local port', () {
        final settings = {
          AndroidProxy.modeKey: mode,
          if (ports == 'http') AndroidProxy.socksEnabled: 'off',
          if (ports == 'socks') AndroidProxy.httpEnabled: 'off',
          if (mode == 'combined') 'dns.local': 'on',
        };
        for (final node in [
          fixtures.jsonNode(),
          fixtures.link('socks://fixture.invalid:1080'),
        ]) {
          final config = AndroidProfile.build(
            node,
            settings,
            proxyAuth: _socks,
            httpAuth: _http,
          );
          final inbounds = (config['inbounds']! as List)
              .cast<Map<String, Object?>>();
          expect(inbounds.map((b) => b['protocol']), [
            if (mode == 'combined') 'tun',
            if (ports != 'http') 'socks',
            if (ports != 'socks') 'http',
            if (mode == 'combined') 'dokodemo-door',
          ]);
          for (final inbound in inbounds) {
            final protocol = inbound['protocol'];
            if (protocol != 'socks' && protocol != 'http') continue;
            final socks = protocol == 'socks';
            final account = socks ? _socks : _http;
            final options = inbound['settings']! as Map<String, Object?>;
            expect(inbound['listen'], '127.0.0.1');
            expect(inbound['port'], socks ? 10808 : 10809);
            expect(options['accounts'], [
              {'user': account.user, 'pass': account.password},
            ]);
            if (socks) {
              expect(options['udp'], isFalse);
              expect(options['auth'], 'password');
            }
          }
          final text = jsonEncode(config);
          if (ports == 'http') expect(text, isNot(contains(_socks.password)));
          if (ports == 'socks') expect(text, isNot(contains(_http.password)));
          final preview = AndroidProfile.build(
            node,
            settings,
            proxyAuth: const LocalAuth('preview', 'preview'),
          );
          final masked = jsonEncode(preview);
          expect(masked, contains('preview'));
          expect(masked, isNot(contains(_socks.password)));
          expect(masked, isNot(contains(_http.password)));
        }
      });
    }

    test('$mode refuses invalid flags, duplicate or disabled ports', () {
      for (final invalid in [
        {AndroidProxy.socksEnabled: 'off', AndroidProxy.httpEnabled: 'off'},
        {AndroidProxy.socksEnabled: 'invalid'},
        {AndroidProxy.httpEnabled: 'invalid'},
        {AndroidProxy.socksKey: '10809'},
        {AndroidProxy.socksEnabled: 'off', AndroidProxy.httpKey: '80'},
        if (mode == 'combined')
          {
            AndroidProxy.socksEnabled: 'off',
            'dns.local': 'on',
            'dns.localPort': '10809',
          },
      ]) {
        expect(
          () => AndroidProfile.build(fixtures.jsonNode(), {
            AndroidProxy.modeKey: mode,
            ...invalid,
          }),
          throwsFormatException,
        );
      }
      expect(
        () => AndroidProfile.build(fixtures.jsonNode(), {
          AndroidProxy.modeKey: mode,
          AndroidProxy.socksEnabled: 'off',
          AndroidProxy.httpKey: '10808',
          if (mode == 'combined') 'dns.local': 'on',
          'dns.localPort': '10809',
        }),
        returnsNormally,
      );
    });
  }

  test(
    'old common credentials and independent passwords use one secure entry',
    () async {
      final secrets = InMemorySecureStore();
      await secrets.write(
        ProxyAccount.secret,
        jsonEncode([_socks.user, _socks.password]),
      );
      final common = await AndroidProxy.sessionAccounts({
        ProxyAccount.enabled: 'on',
      }, secrets);
      expect(common.http?.password, _socks.password);
      expect(common.socks?.password, _socks.password);
      await secrets.write(
        ProxyAccount.secret,
        ProxyAccount.encodeSplit((socks: _socks, http: _http)),
      );
      const mode = {ProxyAccount.enabled: ProxyAccount.split};
      final both = await AndroidProxy.sessionAccounts(mode, secrets);
      expect(both.socks?.password, _socks.password);
      expect(both.http?.password, _http.password);
      await expectLater(ProxyAccount.read(secrets), throwsFormatException);
      for (final preset in [
        (socks: null, http: _http),
        (socks: _socks, http: null),
        (socks: null, http: null),
      ]) {
        await secrets.write(
          ProxyAccount.secret,
          ProxyAccount.encodeSplit(preset),
        );
        final a = await AndroidProxy.sessionAccounts(mode, secrets);
        final b = await AndroidProxy.sessionAccounts(mode, secrets);
        expect(a.socks!.password == b.socks!.password, preset.socks != null);
        expect(a.http!.password == b.http!.password, preset.http != null);
        expect(a.socks!.password, isNot(a.http!.password));
        expect(ProxyAccount.valid(a.http!.user, a.http!.password), isTrue);
        expect(ProxyAccount.valid(a.socks!.user, a.socks!.password), isTrue);
        expect(await secrets.keys(), {ProxyAccount.secret});
      }
    },
  );

  test(
    'missing or malformed credentials never fall back to another port',
    () async {
      final secrets = InMemorySecureStore();
      const mode = {ProxyAccount.enabled: ProxyAccount.split};
      await expectLater(
        AndroidProxy.sessionAccounts(mode, secrets),
        throwsFormatException,
      );
      for (final invalid in [
        'not JSON',
        jsonEncode(['first', 'test-fixture']),
        jsonEncode({'version': 2, 'http': null}),
        jsonEncode({'version': 1, 'http': null, 'socks': null}),
        jsonEncode({
          'version': 2,
          'http': ['first', ''],
          'socks': null,
        }),
        jsonEncode({
          'version': 2,
          'http': null,
          'socks': ['a', 'test-fixture'],
        }),
        jsonEncode({'version': 2, 'http': null, 'socks': null, 'extra': true}),
      ]) {
        await secrets.write(ProxyAccount.secret, invalid);
        await expectLater(
          AndroidProxy.sessionAccounts(mode, secrets),
          throwsFormatException,
        );
      }
    },
  );
}
