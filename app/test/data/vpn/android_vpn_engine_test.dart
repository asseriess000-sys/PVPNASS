import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/server_switch.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

import '../xray/config_builder_golden_test.dart' as fixtures;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'automatic MTU follows the network, manual and old defaults stay fixed',
    () {
      const prefs = {'android.mtu': 'auto'};
      expect(AndroidProfile.mtu(prefs), 1280);
      expect(AndroidProfile.mtu(prefs, networkMtu: 512), 1280);
      expect(AndroidProfile.mtu(prefs, networkMtu: 9000), 1500);
      expect(AndroidProfile.mtu({}, networkMtu: 1400), 1500);
      expect(
        AndroidProfile.mtu({'android.mtu': '1380'}, networkMtu: 1400),
        1380,
      );
      final profile = AndroidProfile.build(
        fixtures.jsonNode(),
        prefs,
        networkMtu: 1412,
      );
      expect(jsonEncode(profile['inbounds']), contains('"mtu":1412'));
    },
  );
  test(
    'a manual proxy account requires validated protected credentials',
    () async {
      final store = InMemorySecureStore();
      await expectLater(AndroidProxy.credentials(store), throwsFormatException);
      for (final invalid in [
        ['ab', 'fixture-password'],
        ['fixture', '1234'],
        ['user:1', 'fixture-password'],
        ['fixture', 'with a space!!'],
        ['fixture', 'wrong\nheader'],
        ['fixture', 'a' * 97],
        ['untrusted', 'fixture-password', 'unexpected'],
      ]) {
        await store.write(AndroidProxy.secret, jsonEncode(invalid));
        await expectLater(
          AndroidProxy.credentials(store),
          throwsFormatException,
        );
      }
      await store.write(
        AndroidProxy.secret,
        jsonEncode(['fixture', 'fixture-password']),
      );
      final auth = await AndroidProxy.credentials(store);
      expect(auth.user, 'fixture');
      expect(auth.password, 'fixture-password');
    },
  );
  test(
    'combined VPN adds loopback ports and preserves profile rule targets',
    () {
      const auth = LocalAuth('fixture', 'fixture-password');
      for (final http in [true, false]) {
        final config = AndroidProfile.build(fixtures.jsonNode(), {
          'android.inbound': 'combined',
          if (!http) 'android.httpEnabled': 'off',
          'dns.local': 'on',
          'dns.localPort': '11553',
          'vpn.idleTimeout': '65',
        }, proxyAuth: auth);
        final inputs = (config['inbounds']! as List)
            .cast<Map<String, Object?>>();
        expect(inputs.map((i) => i['protocol']), [
          'tun',
          'socks',
          if (http) 'http',
          'dokodemo-door',
        ]);
        expect(inputs.skip(1).every((i) => i['listen'] == '127.0.0.1'), isTrue);
        expect(inputs.last['port'], 11553);
        final ports = inputs.where(
          (i) => i['protocol'] == 'socks' || i['protocol'] == 'http',
        );
        for (final p in ports) {
          expect((p['settings']! as Map)['accounts'], [
            {'user': auth.user, 'pass': auth.password},
          ]);
        }
        final rules = ((config['routing']! as Map)['rules']! as List)
            .cast<Map<String, Object?>>();
        expect(rules.first['inboundTag'], [inputs.last['tag']]);
        expect(rules.last['inboundTag'], [
          'tun-in',
          for (final p in ports) p['tag'],
        ]);
        expect(rules.last['outboundTag'], 'direct');
        expect(rules.last['domain'], ['geosite:private']);
        expect((config['policy']! as Map)['levels'], {
          '0': {'connIdle': 65},
        });
        expect(config.containsKey('api'), isFalse);
      }
    },
  );
  test('DNS override is independent from profile routing', () {
    final node = fixtures.jsonNode();
    final active = AndroidProfile.build(node, {});
    final changed = AndroidProfile.build(node, {
      'dns.remote': 'https://9.9.9.9/dns-query',
      'dns.query': 'useIpv6',
      'dns.useProfile': 'off',
    });
    expect(active['routing'], changed['routing']);
    expect(jsonEncode(changed['dns']), isNot(contains('8.8.8.8')));
    expect(jsonEncode(changed['dns']), contains('https://9.9.9.9/dns-query'));
    expect(jsonEncode(changed['dns']), contains('full:json.example.com'));
    expect((changed['dns']! as Map)['queryStrategy'], 'UseIPv6');
    expect(active, AndroidProfile.build(node, {}));
  });
  test('invalid DNS port or collision is rejected before connecting', () {
    final onlySocks = AndroidProxy.read({
      'android.inbound': 'combined',
      'android.httpEnabled': 'off',
      'android.socksPort': '10809',
    });
    expect(onlySocks?.socks, 10809);
    expect(onlySocks?.http, 0);
    expect(
      () => AndroidProfile.build(fixtures.jsonNode(), {
        'android.inbound': 'combined',
        'android.httpEnabled': 'off',
        'dns.local': 'on',
        'dns.localPort': '10809',
      }),
      returnsNormally,
    );
    for (final port in ['10808', '10809', '53', '65536', '-1', 'abc', '']) {
      expect(
        () => AndroidProfile.build(fixtures.jsonNode(), {
          'android.inbound': 'combined',
          'dns.local': 'on',
          'dns.localPort': port,
        }),
        throwsFormatException,
      );
    }
    for (final invalid in ['29', '3601', '1.2', '-1', 'bad']) {
      expect(XrayConfigOptions.readIdle(invalid), isNull);
    }
  });
  test(
    'Android proxy ports reject duplicates and invalid or reserved ports',
    () {
      expect(AndroidProxy.read({}), isNull);
      for (final raw in ['0', '1023', '10809', '65536', 'abcd', '10808 ']) {
        expect(
          () => AndroidProxy.read({
            AndroidProxy.modeKey: 'proxy',
            AndroidProxy.socksKey: raw,
          }),
          throwsFormatException,
        );
      }
      expect(
        () => AndroidProxy.read({AndroidProxy.modeKey: 'other'}),
        throwsFormatException,
      );
    },
  );
  test(
    'proxy-only regenerates credentials and retains provider rule targets',
    () {
      final node = fixtures.jsonNode();
      Map<String, Object?> build() => AndroidProfile.build(node, const {
        AndroidProxy.modeKey: 'proxy',
        AndroidProxy.httpKey: '3128',
      });
      final first = build();
      final inputs = (first['inbounds']! as List).cast<Map<String, Object?>>();
      expect(inputs.map((i) => i['protocol']), ['socks', 'http']);
      expect(inputs.map((i) => i['port']), [10808, 3128]);
      expect(inputs.every((i) => i['listen'] == '127.0.0.1'), isTrue);
      final socks = inputs.first['settings']! as Map<String, Object?>;
      final http = inputs.last['settings']! as Map<String, Object?>;
      expect(socks['udp'], isFalse);
      expect(socks['auth'], 'password');
      expect(socks['accounts'], http['accounts']);
      expect(first['inbounds'], isNot(equals(build()['inbounds'])));
      expect(
        first['routing'],
        containsPair('rules', contains(containsPair('outboundTag', 'direct'))),
      );
      expect(first.containsKey('api'), isFalse);
    },
  );
  test('domain detection only changes local rules on the Android TUN', () {
    Object? sniff(ServerNode node, Map<String, String> settings) {
      final config = AndroidProfile.build(node, settings);
      return (config['inbounds']! as List)
          .cast<Map<String, Object?>>()
          .single['sniffing'];
    }

    final link = fixtures.link('socks://example.invalid:1080');
    final profile = fixtures.jsonNode();
    const disabled = {'vpn.detectDomains': 'off'};
    expect(sniff(link, {}), containsPair('routeOnly', true));
    expect(sniff(link, disabled), isNull);
    expect(sniff(profile, disabled), sniff(profile, {}));
    expect(sniff(profile, {...disabled, 'vpn.useProfileRules': 'off'}), isNull);
  });
  test('bootstrap is limited to endpoints, respects an explicit DNS', () {
    final node = fixtures.jsonNode();
    for (final profile in ['on', 'off']) {
      for (final explicit in [false, true]) {
        final conf = AndroidProfile.build(node, {
          'vpn.useProfileRules': profile,
          if (explicit) 'dns.direct': '192.0.2.1',
        });
        final dns = conf['dns']! as Map<String, Object?>;
        final servers = dns['servers']! as List;
        final bootstrap = servers.whereType<Map<String, Object?>>().singleWhere(
          (s) => s['skipFallback'] == true,
        );
        expect(bootstrap['address'], explicit ? '192.0.2.1' : 'localhost');
        expect(bootstrap['domains'], ['full:json.example.com']);
      }
    }
  });

  test('only an unambiguous general TUN balancer receives untagged DNS', () {
    final node = fixtures.jsonNode() as XrayJsonNode;
    for (final mode in ['one', 'many', 'tagged', 'limited']) {
      final config = AndroidProfile.build(
        node.copyWith(
          config: {
            ...node.config,
            'dns': {
              if (mode == 'tagged') 'tag': 'custom',
              'servers': ['192.0.2.1'],
            },
            'routing': {
              'balancers': [
                {
                  'tag': 'pool',
                  'selector': ['proxy'],
                },
                if (mode == 'many')
                  {
                    'tag': 'other',
                    'selector': ['proxy'],
                  },
              ],
              'rules': [
                {
                  'inboundTag': ['socks'],
                  'network': 'tcp,udp',
                  'balancerTag': 'pool',
                  if (mode == 'limited') 'domain': ['example.com'],
                },
              ],
            },
          },
        ),
        {},
      );
      final dns = config['dns']! as Map;
      final rules = (config['routing']! as Map)['rules'] as List;
      expect(dns['tag'], switch (mode) {
        'one' => 'pvpnass-resolver',
        'tagged' => 'custom',
        _ => null,
      });
      if (mode == 'one') {
        expect(rules.last, {
          'inboundTag': ['pvpnass-resolver'],
          'balancerTag': 'pool',
        });
      } else {
        expect(jsonEncode(config), isNot(contains('pvpnass-resolver')));
      }
      expect(jsonEncode(node.config), isNot(contains('pvpnass-resolver')));
    }
  });
  test(
    'MTU and DNS routing use supported values and respect provider JSON',
    () {
      final settings = {
        'vpn.resolveRoutes': 'onDemand',
        'vpn.blockAds': 'on',
        'android.mtu': '1380',
      };
      final node = fixtures.jsonNode();
      final panel = AndroidProfile.build(node, settings);
      expect(panel['routing'], AndroidProfile.build(node, {})['routing']);
      final local = AndroidProfile.build(node, {
        ...settings,
        'vpn.useProfileRules': 'off',
      });
      expect(jsonEncode(local['routing']), contains('IPOnDemand'));
      expect(
        jsonEncode(local['routing']),
        contains('geosite:category-ads-all'),
      );
      expect(jsonEncode(local['inbounds']), contains('"mtu":1380'));
      expect(AndroidProfile.mtu({'android.mtu': '1'}), 1500);
    },
  );
  test(
    'DNS family applies to local rules only and preserves provider settings',
    () {
      for (final (setting, expected) in [
        ('useIpv4', 'UseIPv4'),
        ('useIpv6', 'UseIPv6'),
        ('bad', 'UseIP'),
      ]) {
        final config = AndroidProfile.build(fixtures.jsonNode(), {
          'vpn.useProfileRules': 'off',
          'dns.query': setting,
        });
        expect(
          (config['dns']! as Map<String, Object?>)['queryStrategy'],
          expected,
        );
        final panel = AndroidProfile.build(fixtures.jsonNode(), {
          'dns.query': setting,
        });
        expect(
          panel['dns'],
          AndroidProfile.build(fixtures.jsonNode(), {})['dns'],
        );
      }
    },
  );
  test('Android TUN keeps provider routes, excludes Win32 settings and public listeners', () {
    final config = AndroidProfile.build(fixtures.jsonNode(), {});
    final text = jsonEncode(config);
    expect(text, contains('geosite:private'));
    expect(text, contains('172.19.0.2/32'));
    expect(text, isNot(contains('autoSystem')));
    expect(text, isNot(contains('listen')));
    expect(config.containsKey('api'), isFalse);
    expect(config, contains('stats'));
    final own = AndroidProfile.build(fixtures.jsonNode(), {
      'vpn.useProfileRules': 'off',
    });
    expect(jsonEncode(own), isNot(contains('geosite:private')));
  });

  test('Android TUN across protocol fixtures', () {
    for (final entry in fixtures.cases().entries) {
      final config = AndroidProfile.build(entry.value.$1(), {});
      final incoming = config['inbounds']! as List<Object?>;
      expect((incoming.single! as Map<String, Object?>)['protocol'], 'tun');
      if (Platform.environment['PVPNASS_ANDROID_FIXTURES'] == '1') {
        final dir = Directory('build/android-profiles')
          ..createSync(recursive: true);
        File('${dir.path}/${entry.key}.json')
            .writeAsStringSync(jsonEncode(config));
      }
    }
  });

  test('Android ID is hashed and remains stable', () async {
    const source = AndroidDeviceInfoSource({
      'id': 'device-fixture',
      'version': '15',
      'model': 'Test',
    });
    final identity = await HwidService(
      source,
      InMemorySecureStore(),
    ).identity();
    expect(identity.hwid, HwidService.hashMachineId('device-fixture'));
    expect(identity.os, 'Android');
    expect(identity.osVersion, '15');
    expect(identity.model, 'Test');
  });

  group('Android platform commands with no native calls', () {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late AppDatabase db;
    late AndroidVpnEngine engine;
    late int id;
    late Completer<Map<Object?, Object?>> connect;
    late Completer<void> didStop;
    late Map<Object?, Object?> validation;
    late Map<Object?, Object?> stop;
    late Map<Object?, Object?> switched;
    Future<Object?> Function()? switchReply;
    Future<int> Function()? mtuReply;
    String? validationFailure;
    late List<String> calls;
    late Map<Object?, Object?> state;
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      id = await db.serverNodesDao.insert(
        ServerNodesCompanion.insert(
          stableKey: 'sample',
          name: 'Sample',
          protocol: 'socks',
          address: 'test.invalid',
          port: 1080,
          rawSource: 'socks://test.invalid:1080',
        ),
      );
      connect = Completer<Map<Object?, Object?>>();
      didStop = Completer<void>();
      validation = {};
      validationFailure = null;
      stop = {};
      switched = {};
      switchReply = null;
      mtuReply = null;
      calls = [];
      state = {'phase': 'disconnected'};
      messenger
        ..setMockMethodCallHandler(
          const MethodChannel('pvpnass/events'),
          (call) async => null,
        )
        ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
          calls.add(call.method);
          switch (call.method) {
            case 'device':
              return {'id': 'fixture'};
            case 'autoMtu':
              if (mtuReply != null) return await mtuReply!();
              return 1412;
            case 'state':
              return state;
            case 'connect':
              connect.complete(call.arguments as Map<Object?, Object?>);
            case 'validate':
              validation = call.arguments as Map<Object?, Object?>;
              return validationFailure;
            case 'switchServer':
              switched = call.arguments as Map<Object?, Object?>;
              return await switchReply?.call();
            case 'stop':
              stop = call.arguments as Map<Object?, Object?>;
              if (!didStop.isCompleted) didStop.complete();
            case 'measure':
              final args = call.arguments as Map<Object?, Object?>;
              expect(args['config'], isNot(contains('inbounds')));
              expect(args['config'], isNot(contains('"api"')));
              return 17;
          }
          return null;
        });
      engine = await AndroidVpnEngine.create(db);
    });
    tearDown(() async {
      await engine.dispose();
      await db.close();
      messenger
        ..setMockMethodCallHandler(AndroidVpnEngine.channel, null)
        ..setMockMethodCallHandler(const MethodChannel('pvpnass/events'), null);
    });
    test(
      'tile discards changed profiles and ignores display-only changes',
      () async {
        final item = (await db.serverNodesDao.byId(id))!;
        final other = item.copyWith(id: id + 1);
        final watch = AndroidProfileWatch();
        expect(watch.retain([item, other]), [id, id + 1]);
        expect(watch.retain([item.copyWith(isFavorite: true), other]), isNull);
        final edited = item.copyWith(rawSource: 'socks://example.invalid:2200');
        expect(watch.retain([edited, other]), [id + 1]);
        expect(watch.retain([edited, other]), isNull);
        expect(watch.retain([other]), [id + 1]);
        expect(watch.retain([other.copyWith(name: 'New name')]), isEmpty);
        expect(watch.retain([]), isEmpty);
      },
    );

    test(
      'tile only tracks unique additional server IDs for selectors',
      () async {
        final exit = await db.serverNodesDao.insert(
          ServerNodesCompanion.insert(
            stableKey: 'second',
            name: 'Exit',
            protocol: 'socks',
            address: 'second.invalid',
            port: 1080,
            rawSource: 'socks://second.invalid:1080',
          ),
        );
        await db.settingsDao.put(
          SiteSelector.key,
          SiteSelector.encode([
            for (final action in SelectorAction.values)
              if (action != SelectorAction.server)
                SiteSelector.parse(
                  action.name,
                  null,
                  '${action.name}.test',
                  action: action,
                ),
            SiteSelector.parse('Video', exit, 'video.test'),
            SiteSelector.parse('Music', exit, 'music.test'),
          ]),
        );
        engine.connect(id);
        final args = await connect.future.timeout(const Duration(seconds: 3));
        expect(args['selectorIds'], [exit]);
        expect(args['config'], contains('domain:direct.test'));
      },
    );

    test('proxy-only never passes package filters or a TUN inbound', () async {
      await db.settingsDao.put(AndroidProxy.modeKey, 'proxy');
      await db.settingsDao.put('android.mtu', 'auto');
      await db.settingsDao.put('android.mode', 'allow');
      await db.settingsDao.put('android.apps', 'app.one');
      await db.settingsDao.put(AndroidProxy.socksKey, '11080');
      expect(await engine.validateSwitch(id), isNull);
      expect(validation['mode'], 'proxy');
      expect(validation.containsKey('autoMtu'), isFalse);
      expect(calls, isNot(contains('autoMtu')));
      engine.connect(id);
      final args = await connect.future.timeout(const Duration(seconds: 3));
      expect(args['mode'], 'proxy');
      expect(args['packages'], isEmpty);
      expect(args['config'], isNot(contains('"protocol":"tun"')));
      expect(args['config'], contains('"port":11080'));
      expect(args['config'], isNot(equals(validation['config'])));
    });

    Future<void> active({bool proxy = false}) async {
      await engine.dispose();
      state = {
        'phase': 'connected',
        'node': id + 1,
        'proxyOnly': proxy,
        'eventSeq': 12,
        'sessionSeq': 10,
        'stopEpoch': 3,
      };
      engine = await AndroidVpnEngine.create(db);
      calls.clear();
    }

    Future<void> serviceEvent(Map<String, Object?> event) async {
      await messenger.handlePlatformMessage(
        'pvpnass/events',
        const StandardMethodCodec().encodeSuccessEnvelope(event),
        (_) {},
      );
      await Future<void>.delayed(Duration.zero);
    }

    test('a manual start carries the original native stop epoch even before the event arrives', () async {
      await engine.dispose();
      state = {'phase': 'disconnected', 'stopEpoch': 3, 'eventSeq': 11};
      engine = await AndroidVpnEngine.create(db)
        ..connect(id);
      state = {'phase': 'disconnected', 'stopEpoch': 4, 'eventSeq': 12};
      final command = await connect.future.timeout(const Duration(seconds: 3));
      expect(command['stopEpoch'], 3);
      expect(command['stopEpoch'], isNot(state['stopEpoch']));
    });

    for (final live in [false, true]) {
      for (final change in [
        'target',
        'exit',
        'provider',
        'exitName',
        'removed',
        'policy',
        'routes',
        'display',
      ]) {
        test(
          'Android MTU lookup checks $change before dispatch (live=$live)',
          () async {
            if (live) await active();
            Future<int> add(String name) => db.serverNodesDao.insert(
              ServerNodesCompanion.insert(
                stableKey: name,
                name: name,
                protocol: 'socks',
                address: '$name.invalid',
                port: 1080,
                rawSource: 'socks://$name.invalid:1080',
              ),
            );
            await add('previous');
            final exit = await add('exit');
            await db.settingsDao.put(
              SiteSelector.key,
              SiteSelector.encode([
                SiteSelector.parse('Video', exit, 'video.test'),
              ]),
            );
            await db.settingsDao.put('android.mtu', 'auto');
            final query = Completer<void>();
            final mtu = Completer<int>();
            mtuReply = () {
              query.complete();
              return mtu.future;
            };
            switchReply = () async => {
              'state': {...state, 'eventSeq': 14, 'sessionSeq': 14, 'node': id},
            };
            final result = live
                ? engine.switchWhileConnected(
                    id,
                    engine.stopEpoch,
                    restore: true,
                  )
                : Future.any<VpnError?>([
                    engine.changes
                        .firstWhere((s) => s.phase == VpnPhase.error)
                        .then((s) => s.error),
                    connect.future.then((_) => null),
                  ]);
            if (!live) engine.connect(id);
            await query.future.timeout(const Duration(seconds: 3));
            switch (change) {
              case 'target':
              case 'exit':
                await db.serverNodesDao.updateManual(
                  change == 'target' ? id : exit,
                  ServerNodesCompanion.insert(
                    stableKey: change == 'target' ? 'sample' : 'exit',
                    name: change == 'target' ? 'Sample' : 'exit',
                    protocol: 'socks',
                    address: 'new.invalid',
                    port: 1079,
                    rawSource: 'socks://new.invalid:1079',
                  ),
                );
              case 'provider':
                await db.serverNodesDao.updateManual(
                  id,
                  const ServerNodesCompanion(
                    providerJson: Value(
                      '{"outbounds":[{"protocol":"blackhole","tag":"block"}]}',
                    ),
                  ),
                );
              case 'exitName':
                await db.serverNodesDao.updateManual(
                  exit,
                  const ServerNodesCompanion(name: Value('Renamed')),
                );
              case 'removed':
                await db.serverNodesDao.remove(exit);
              case 'policy':
                await db.settingsDao.put('android.mode', 'deny');
                await db.settingsDao.put('android.apps', 'app.one');
              case 'routes':
                await db.settingsDao.put('vpn.customRouting', 'off');
              case 'display':
                for (final node in [id, exit]) {
                  await db.serverNodesDao.setFavorite(node, favorite: true);
                  await db.serverNodesDao.saveDelay(
                    node,
                    17,
                    DateTime.utc(2026),
                  );
                }
                await db.settingsDao.put('ping.display', 'icon');
            }
            mtu.complete(1412);
            final error = await result.timeout(const Duration(seconds: 3));
            if (change == 'display') {
              expect(error, isNull);
              expect(calls, contains(live ? 'switchServer' : 'connect'));
            } else {
              expect(error, VpnError.selectionChanged);
              expect(
                calls,
                isNot(anyElement(isIn(['switchServer', 'connect', 'stop']))),
              );
              if (live) {
                expect(engine.current.phase, VpnPhase.connected);
                expect(engine.current.nodeId, id + 1);
              }
            }
          },
        );
      }
    }

    test('a restarted session on the same node invalidates the previous confirmation', () async {
      await active();
      expect(await engine.validateSwitch(id), isNull);
      await serviceEvent({
        'phase': 'connected',
        'node': id + 1,
        'sessionSeq': 16,
        'eventSeq': 16,
        'stopEpoch': 3,
      });
      expect(
        await engine.switchWhileConnected(id, 3, restore: true),
        VpnError.selectionChanged,
      );
      expect(
        calls,
        isNot(anyElement(isIn(['connect', 'stop', 'switchServer']))),
      );
    });

    test(
      'the service snapshot confirms a switch after the command reply is lost',
      () async {
        await active();
        switchReply = () async {
          state = {...state, 'eventSeq': 14, 'sessionSeq': 14, 'node': id};
          throw PlatformException(code: 'channel');
        };
        expect(await engine.switchWhileConnected(id, 3, restore: true), isNull);
        expect(engine.current.nodeId, id);
        expect(calls, containsAllInOrder(['switchServer', 'state']));
        expect(calls, isNot(anyElement(isIn(['connect', 'stop']))));
      },
    );

    test(
      'an unconfirmed switch cannot claim the old profile was restored',
      () async {
        await active();
        final coordinator = ServerSwitch(engine);
        addTearDown(coordinator.dispose);
        switchReply = () async => throw PlatformException(code: 'channel');
        final saved = <int>[];
        VpnError? failure;
        final result = await coordinator.choose(
          id,
          supported: (_) async => true,
          save: (target) async => saved.add(target),
          confirm: () async => true,
          restore: () => true,
          onFailure: (error) => failure = error,
        );
        expect(result, SwitchResult.failed);
        expect(failure, VpnError.switchUnconfirmed);
        expect(saved, isEmpty);
        expect(calls, isNot(anyElement(isIn(['connect', 'stop']))));
      },
    );

    test(
      'a second tap while a standalone proxy stops still uses the proxy path',
      () async {
        await active(proxy: true);
        await db.settingsDao.put(AndroidProxy.modeKey, 'proxy');
        for (final name in ['previous', 'last']) {
          await db.serverNodesDao.insert(
            ServerNodesCompanion.insert(
              stableKey: name,
              name: name,
              protocol: 'socks',
              address: 'test.invalid',
              port: 1080,
              rawSource: 'socks://test.invalid:1080',
            ),
          );
        }
        final coordinator = ServerSwitch(engine);
        addTearDown(coordinator.dispose);
        final saved = <int>[];
        Future<SwitchResult> choose(int node) => coordinator.choose(
          node,
          supported: (_) async => true,
          save: (target) async => saved.add(target),
          confirm: () async => true,
          restore: () => true,
        );
        final first = choose(id);
        await didStop.future.timeout(const Duration(seconds: 3));
        final second = choose(id + 2);
        await serviceEvent({
          'phase': 'disconnected',
          'eventSeq': 13,
          'stopEpoch': 3,
        });
        expect(await first, SwitchResult.cancelled);
        final next = await connect.future.timeout(const Duration(seconds: 3));
        expect(next['mode'], 'proxy');
        expect(next['node'], id + 2);
        await serviceEvent({
          'phase': 'connected',
          'node': id + 2,
          'sessionSeq': 14,
          'eventSeq': 14,
          'proxyOnly': true,
          'stopEpoch': 3,
        });
        expect(await second, SwitchResult.selected);
        expect(saved, [id + 2]);
        expect(calls, isNot(contains('switchServer')));
        expect(calls.where((method) => method == 'stop'), hasLength(1));
      },
    );

    test('Android VPN switches in the original tunnel and commits only the confirmed snapshot', () async {
      await active();
      final coordinator = ServerSwitch(engine);
      addTearDown(coordinator.dispose);
      expect(coordinator.keepsTunnel, isTrue);
      final saved = <int>[];
      switchReply = () async => {
        'state': {
          ...state,
          'node': id,
          'eventSeq': 15,
          'sessionSeq': 15,
          'seconds': 25,
          'accumulatedSentBytes': 80,
          'accumulatedReceivedBytes': 97,
        },
      };
      final result = await coordinator.choose(
        id,
        supported: (_) async => true,
        save: (node) async => saved.add(node),
        confirm: () async {
          await db.settingsDao.put('vpn.blockAds', 'on');
          return true;
        },
        restore: () => false,
      );
      expect(result, SwitchResult.selected);
      expect(saved, [id]);
      expect(validation['sessionSeq'], 10);
      expect(validation['stopEpoch'], 3);
      expect(validation['config'], isNot(contains('geosite:category-ads-all')));
      expect(switched['sessionSeq'], 10);
      expect(switched['stopEpoch'], 3);
      expect(switched['previous'], id + 1);
      expect(switched['restore'], isFalse);
      expect(switched['node'], id);
      expect(switched['config'], contains('geosite:category-ads-all'));
      expect(engine.current.nodeId, id);
      expect(engine.current.seconds, 25);
      expect(engine.current.receivedBytes, 97);
      expect(engine.current.sentBytes, 80);
      expect(engine.current.hasRateSample, isFalse);
      expect(calls, isNot(anyElement(isIn(['connect', 'stop']))));
    });

    test(
      'a rejected switch keeps the previous server, no fallback to disconnect',
      () async {
        await active();
        final coordinator = ServerSwitch(engine);
        addTearDown(coordinator.dispose);
        final saved = <int>[];
        switchReply = () async => {
          'state': {...state, 'eventSeq': 16, 'sessionSeq': 16},
          'error': 'connectionFailed',
        };
        expect(
          await coordinator.choose(
            id,
            supported: (_) async => true,
            save: (node) async => saved.add(node),
            confirm: () async => true,
            restore: () => true,
          ),
          SwitchResult.restored,
        );
        expect(switched['restore'], isTrue);
        expect(saved, [id + 1]);
        expect(engine.current.phase, VpnPhase.connected);
        expect(calls, isNot(anyElement(isIn(['connect', 'stop']))));
      },
    );

    test(
      'VPN and standalone proxy cannot replace each other while connected',
      () async {
        await active();
        await db.settingsDao.put(AndroidProxy.modeKey, 'proxy');
        expect(await engine.validateSwitch(id), VpnError.networkConflict);
        expect(
          calls,
          isNot(anyElement(isIn(['switchServer', 'stop', 'connect']))),
        );
        await active(proxy: true);
        final coordinator = ServerSwitch(engine);
        addTearDown(coordinator.dispose);
        expect(coordinator.keepsTunnel, isFalse);
        expect(await engine.validateSwitch(id), isNull);
        await db.settingsDao.put(AndroidProxy.modeKey, 'vpn');
        expect(await engine.validateSwitch(id), VpnError.networkConflict);
      },
    );

    test(
      'an old session or a manual stop takes priority over a late switch reply',
      () async {
        await active();
        expect(
          await engine.switchWhileConnected(id, 2, restore: true),
          VpnError.selectionChanged,
        );
        expect(calls, isNot(contains('switchServer')));
        final reply = Completer<Object?>();
        final started = Completer<void>();
        switchReply = () {
          started.complete();
          return reply.future;
        };
        final pending = engine.switchWhileConnected(id, 3, restore: true);
        await started.future.timeout(const Duration(seconds: 3));
        engine.disconnect();
        reply.complete({
          'state': {...state, 'eventSeq': 14, 'node': id, 'sessionSeq': 14},
        });
        expect(await pending, VpnError.selectionChanged);
        expect(engine.current.phase, VpnPhase.disconnecting);
        expect(calls.where((action) => action == 'stop'), hasLength(1));
      },
    );

    for (final error in [VpnError.trafficBlocked, VpnError.cleanupFailed]) {
      test(
        'a held VPN after ${error.name} accepts explicit stop only',
        () async {
          await active();
          switchReply = () async => {
            'state': {
              ...state,
              'phase': 'connecting',
              'eventSeq': 16,
              'error': error.name,
            },
            'error': error.name,
          };
          expect(
            await engine.switchWhileConnected(id, 3, restore: true),
            error,
          );
          expect(engine.current.phase, VpnPhase.connecting);
          expect(engine.current.error, error);
          engine
            ..connect(id)
            ..disconnect();
          expect(calls, isNot(contains('connect')));
          expect(calls, contains('stop'));
          expect(stop['managed'], isNull);
        },
      );
    }

    test('automatic MTU and Android policy survive a server switch', () async {
      await db.settingsDao.put('android.mtu', 'auto');
      await db.settingsDao.put('android.memory', '60');
      await db.settingsDao.put('android.tcp', '256');
      await db.settingsDao.put('android.udp', '128');
      await db.settingsDao.put('android.excludeLan', 'on');
      await db.settingsDao.put('android.excludedRoutes', '192.0.2.1');
      await db.settingsDao.put('android.screenStop', 'on');
      expect(await engine.validateSwitch(id), isNull);
      expect(validation['config'], contains('"mtu":1412'));
      expect(validation['autoMtu'], isTrue);
      expect(validation['mtu'], 1412);
      expect(validation['memoryLimit'], 60);
      expect(validation['tcpLimit'], 256);
      expect(validation['udpLimit'], 128);
      expect(validation['excludeLan'], isTrue);
      expect(validation['excludedRoutes'], ['192.0.2.1/32']);
      expect(validation['screenStop'], isTrue);
      expect(validation['wake'], isFalse);
      engine.connectForSwitch(id, engine.stopEpoch);
      final args = await connect.future.timeout(const Duration(seconds: 3));
      for (final entry in validation.entries) {
        expect(args[entry.key], entry.value);
      }
      expect(calls.where((method) => method == 'autoMtu'), hasLength(2));
    });

    test('only selected packages and one start', () async {
      await db.settingsDao.put('android.mode', 'allow');
      await db.settingsDao.put('android.apps', 'app.one\napp.two');
      engine
        ..connect(id)
        ..connect(id);
      final args = await connect.future.timeout(const Duration(seconds: 3));
      expect(args['packages'], ['app.one', 'app.two']);
      expect(args['config'], contains('"protocol":"tun"'));
      expect(calls.where((c) => c == 'connect'), hasLength(1));
      engine.disconnect();
      expect(calls, contains('stop'));
      expect(stop['managed'], isNull);
    });
    test('Android preflight checks the actual configuration and app policy before switch', () async {
      await db.settingsDao.put('android.mode', 'deny');
      await db.settingsDao.put('android.apps', 'app.one\napp.two');
      await db.settingsDao.put('android.mtu', '1420');
      await db.settingsDao.put('vpn.blockAds', 'on');
      expect(await engine.validateSwitch(id), isNull);
      expect(calls, isNot(contains('connect')));
      expect(validation['config'], contains('geosite:category-ads-all'));
      expect(validation['packages'], ['app.one', 'app.two']);
      expect(validation['mode'], 'deny');
      expect(validation['mtu'], 1420);
      engine.connectForSwitch(id, engine.stopEpoch);
      final args = await connect.future.timeout(const Duration(seconds: 3));
      for (final entry in validation.entries) {
        expect(args[entry.key], entry.value);
      }
      expect(args['stopEpoch'], 0);
      expect(args['profile'], isFalse);
      engine.disconnectForSwitch();
      expect(stop, {'managed': true});
    });
    test(
      'preflight reports package and native errors, stale epochs cannot start',
      () async {
        await db.settingsDao.put('android.mode', 'allow');
        expect(await engine.validateSwitch(id), VpnError.appMissing);
        expect(calls, isNot(contains('validate')));
        await db.settingsDao.put('android.mode', 'all');
        validationFailure = 'permissionDenied';
        expect(await engine.validateSwitch(id), VpnError.permissionDenied);
        validationFailure = 'otherVpn';
        expect(await engine.validateSwitch(id), VpnError.otherVpn);
        expect(calls, isNot(contains('connect')));
        await engine.dispose();
        state = {'phase': 'disconnected', 'stopEpoch': 8};
        engine = await AndroidVpnEngine.create(db);
        expect(engine.stopEpoch, 8);
        engine.connectForSwitch(id, 7);
        expect(engine.current.phase, VpnPhase.disconnected);
        expect(calls, isNot(contains('connect')));
      },
    );
    test('empty allow list never tunnels all apps', () async {
      await db.settingsDao.put('android.mode', 'allow');
      final failed = engine.changes.firstWhere(
        (s) => s.phase == VpnPhase.error,
      );
      engine.connect(id);
      expect((await failed).error, VpnError.appMissing);
      expect(calls, isNot(contains('connect')));
    });
    test(
      'recreated UI restores native session without starting again',
      () async {
        await engine.dispose();
        state = {
          'phase': 'connected',
          'node': id,
          'down': 42,
          'profile': true,
          'sentBytes': 21,
          'receivedBytes': 57,
          'accumulatedSentBytes': 12345,
          'accumulatedReceivedBytes': 9876543210,
        };
        engine = await AndroidVpnEngine.create(db);
        expect(engine.current.downloadKiB, 42);
        expect(engine.current.hasRateSample, isTrue);
        expect(engine.current.sentBytes, 12345);
        expect(engine.current.receivedBytes, 9876543210);
        expect(engine.profileRules, isTrue);
        engine.connect(id);
        expect(calls, isNot(contains('connect')));
      },
    );
    test('handover totals do not imply a new speed sample', () async {
      await engine.dispose();
      state = {
        'phase': 'connected',
        'node': id,
        'up': 0,
        'down': 0,
        'seconds': 18,
        'accumulatedSentBytes': 2000,
        'accumulatedReceivedBytes': 9000,
      };
      engine = await AndroidVpnEngine.create(db);
      expect(engine.current.hasRateSample, isFalse);
      expect(engine.current.sentBytes, 2000);
      expect(engine.current.receivedBytes, 9000);
      expect(calls, isNot(contains('connect')));
    });
    test(
      'older service exposes raw byte counters without requesting data',
      () async {
        await engine.dispose();
        state = {
          'phase': 'connected',
          'node': id,
          'sentBytes': 3,
          'receivedBytes': 0,
        };
        engine = await AndroidVpnEngine.create(db);
        expect(engine.current.sentBytes, 3);
        expect(engine.current.receivedBytes, 0);
        expect(calls, isNot(contains('connect')));
      },
    );
    test(
      'revocation survives reopening without an implicit connection',
      () async {
        await engine.dispose();
        state = {
          'eventSeq': 10,
          'phase': 'error',
          'error': 'permissionRevoked',
          'stopEpoch': 3,
        };
        calls.clear();
        engine = await AndroidVpnEngine.create(db);
        expect(engine.current.phase, VpnPhase.error);
        expect(engine.current.error, VpnError.permissionRevoked);
        expect(engine.stopEpoch, 3);
        expect(calls, isNot(contains('connect')));
      },
    );
    test('a failed native cleanup remains visible across commands and stale snapshots', () async {
      await engine.dispose();
      state = {
        'eventSeq': 1,
        'phase': 'error',
        'error': 'cleanupFailed',
        'stopEpoch': 3,
      };
      engine = await AndroidVpnEngine.create(db);
      calls.clear();
      expect(await engine.validateSwitch(id), VpnError.cleanupFailed);
      engine
        ..connect(id)
        ..disconnect()
        ..connectForSwitch(id, 3);
      await messenger.handlePlatformMessage(
        'pvpnass/events',
        const StandardMethodCodec().encodeSuccessEnvelope({
          'eventSeq': 2,
          'phase': 'disconnected',
          'stopEpoch': 4,
        }),
        (_) {},
      );
      await Future<void>.delayed(Duration.zero);
      expect(engine.current.phase, VpnPhase.error);
      expect(engine.current.error, VpnError.cleanupFailed);
      expect(calls, isNot(anyElement(isIn(['connect', 'stop', 'validate']))));
    });
    test(
      'out-of-order service events cannot replace a newer snapshot',
      () async {
        await engine.dispose();
        state = {
          'eventSeq': 10,
          'phase': 'connected',
          'node': id,
          'stopEpoch': 3,
        };
        engine = await AndroidVpnEngine.create(db);
        Future<void> emit(Map<String, Object?> event) async {
          await messenger.handlePlatformMessage(
            'pvpnass/events',
            const StandardMethodCodec().encodeSuccessEnvelope(event),
            (_) {},
          );
          await Future<void>.delayed(Duration.zero);
        }

        await emit({
          'eventSeq': 9,
          'phase': 'error',
          'node': id + 1,
          'stopEpoch': 3,
        });
        expect(engine.current.phase, VpnPhase.connected);
        await emit({
          'eventSeq': 11,
          'phase': 'connected',
          'node': id + 2,
          'stopEpoch': 3,
        });
        expect(engine.current.nodeId, id + 2);
        await emit({'eventSeq': 11, 'phase': 'disconnected', 'stopEpoch': 3});
        await emit({'phase': 'disconnected'});
        expect(engine.current.nodeId, id + 2);
        await emit({'eventSeq': 12, 'phase': 'disconnected', 'stopEpoch': 4});
        await emit({
          'eventSeq': 13,
          'phase': 'connected',
          'node': id,
          'stopEpoch': 3,
        });
        expect(engine.current.phase, VpnPhase.disconnected);
        expect(engine.stopEpoch, 4);
      },
    );
    test(
      'a rejected JSON does not mark the previous link as using provider rules',
      () async {
        await engine.dispose();
        state = {
          'phase': 'error',
          'node': id + 1,
          'error': 'unsupportedProfile',
          'profile': true,
        };
        engine = await AndroidVpnEngine.create(db);
        expect(engine.current.error, VpnError.unsupportedProfile);
        expect(engine.profileRules, isNull);
      },
    );
    test('measurement uses mock reply and updates cache', () async {
      final row = (await db.serverNodesDao.byId(id))!;
      expect(await engine.measure(row), 17);
      expect((await db.serverNodesDao.byId(id))!.lastDelayMs, 17);
    });
  });
}
