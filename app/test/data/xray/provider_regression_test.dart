import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';

import '../../support/test_server.dart';

const _link = 'socks://192.0.2.9:1080#Sample';

// Один и тот же сервер и имя в двух подписках. У каждой свой порядок
// и назначения. Первая панель отдаёт ссылки и отдельный /json, вторая
// сразу присылает JSON с одним балансировщиком.
Map<String, Object?> _profile(String revision) {
  final targets = switch (revision) {
    'first' => ['edge', 'local', 'deny'],
    'changed' => ['deny', 'edge', 'local'],
    'other' => ['local', 'deny', 'pool'],
    _ => ['local', 'missing', 'deny'],
  };
  return {
    'remarks': 'Sample',
    'inbounds': [
      {
        'protocol': 'socks',
        'tag': 'first-port',
        'listen': '0.0.0.0',
        'port': 10101,
      },
      {
        'protocol': 'mixed',
        'tag': 'second-port',
        'listen': '0.0.0.0',
        'port': 10102,
      },
    ],
    'api': {
      'listen': '0.0.0.0:19400',
      'services': ['HandlerService'],
    },
    'dns': {
      'tag': 'internal-dns',
      'servers': [if (revision == 'other') '192.0.2.53' else '192.0.2.54'],
    },
    'outbounds': [
      {
        'protocol': 'socks',
        'tag': 'edge',
        'settings': {
          'servers': [
            {'address': '192.0.2.9', 'port': 1080},
          ],
        },
      },
      {'tag': 'local', 'protocol': 'freedom'},
      {'tag': 'deny', 'protocol': 'blackhole'},
    ],
    if (revision == 'other')
      'observatory': {
        'subjectSelector': ['ed'],
        'probeURL': 'https://observer.invalid/health',
        'probeInterval': '30s',
      },
    'routing': {
      'domainStrategy': 'AsIs',
      if (revision == 'other')
        'balancers': [
          {
            'tag': 'pool',
            'selector': ['ed'],
            'strategy': {'type': 'roundRobin'},
          },
        ],
      'rules': [
        {
          'inboundTag': ['internal-dns'],
          'outboundTag': 'edge',
        },
        for (final (i, domain) in [
          'alpha.invalid',
          'beta.invalid',
          'gamma.invalid',
        ].indexed)
          {
            'ruleTag': domain,
            'inboundTag': i.isEven ? 'first-port,second-port' : ['second-port'],
            'domain': ['full:$domain'],
            if (targets[i] == 'pool')
              'balancerTag': 'pool'
            else
              'outboundTag': targets[i],
          },
        {'network': 'tcp,udp', 'outboundTag': 'deny'},
      ],
    },
  };
}

// Flutter подменяет все HTTP-запросы ответом 400. В пределах этого теста
// разрешён только локальный сервер, внешний адрес даже не резолвим.
class _LoopbackOnly extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..connectionFactory = (uri, host, port) {
        if (uri.host != '127.0.0.1' || host != null) {
          throw const SocketException('expected loopback');
        }
        return Socket.startConnect(InternetAddress.loopbackIPv4, uri.port);
      }
      ..findProxy = (_) => 'DIRECT';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'two independent profiles reach the Android channel after failed refresh, replacement and reopening SQLite',
    () => HttpOverrides.runWithHttpOverrides(_exercise, _LoopbackOnly()),
  );
}

Future<void> _exercise() async {
  final folder = await Directory.systemTemp.createTemp('profile-test-');
  addTearDown(() => folder.delete(recursive: true));
  final file = File('${folder.path}/synthetic.db');
  var revision = 'first';
  final server = await TestServer.start((r) async {
    switch (r.uri.path) {
      case '/a':
        await respond(
          r,
          base64Url.encode(utf8.encode(_link)).replaceAll('=', ''),
        );
      case '/a/json':
        await respond(r, jsonEncode([_profile(revision)]));
      case '/b':
        await respond(r, jsonEncode(_profile('other')));
      default:
        await respond(r, '', status: 404);
    }
  });
  addTearDown(server.close);
  var db = AppDatabase(NativeDatabase(file));
  addTearDown(() => db.close());
  final secrets = InMemorySecureStore();
  SubscriptionRepository openRepo() => SubscriptionRepository(
    db: db,
    secrets: secrets,
    client: SubscriptionClient(
      appVersion: '1.0.8',
      osName: 'Android',
      identity: () async => const DeviceIdentity(
        hwid: 'synthetic-fixture',
        os: 'Android',
        osVersion: '15',
        model: 'test',
      ),
    ),
  );
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final sent = <Map<Object?, Object?>>[];
  late Completer<void> started;
  String? validated;
  messenger
    ..setMockMethodCallHandler(
      const MethodChannel('pvpnass/events'),
      (call) async => null,
    )
    ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
      switch (call.method) {
        case 'device':
          return <String, String>{};
        case 'state':
          return {'phase': 'disconnected', 'stopEpoch': 0, 'eventSeq': 0};
        case 'validate':
          validated = (call.arguments! as Map)['config'] as String?;
        case 'connect':
          sent.add(call.arguments! as Map<Object?, Object?>);
          started.complete();
        case 'stop':
        case 'retain':
        case 'cancel':
          break;
        default:
          fail('unexpected native call ${call.method}');
      }
      return null;
    });
  addTearDown(() {
    messenger
      ..setMockMethodCallHandler(AndroidVpnEngine.channel, null)
      ..setMockMethodCallHandler(const MethodChannel('pvpnass/events'), null);
  });

  Future<void> check(int id, String version) async {
    final rows = await db.serverNodesDao.bySubscription(id);
    final row = rows.single;
    final profile = NodeRows.toNode(row)! as XrayJsonNode;
    final source = _profile(version);
    expect(profile.config, source);
    if (version != 'other') {
      expect(row.rawSource, _link);
      expect(jsonDecode(row.providerJson!), source);
    }
    final android = await AndroidVpnEngine.create(db);
    try {
      started = Completer<void>();
      validated = null;
      expect(await android.validateSwitch(row.id), isNull);
      final count = sent.length;
      android.connect(row.id);
      await started.future.timeout(const Duration(seconds: 5));
      expect(sent, hasLength(count + 1));
      final args = sent.last;
      expect(args['profile'], isTrue);
      expect(args['node'], row.id);
      expect(args['config'], validated);
      final effective =
          jsonDecode(args['config']! as String) as Map<String, Object?>;
      expect(effective.containsKey('api'), isFalse);
      expect(
        (effective['inbounds']! as List).single,
        containsPair('tag', 'tun-in'),
      );
      expect(effective['dns'], source['dns']);
      expect(effective['observatory'], source['observatory']);
      final routing = effective['routing']! as Map;
      final before = source['routing']! as Map;
      expect(routing['balancers'], before['balancers']);
      final original = before['rules']! as List;
      final rules = routing['rules']! as List;
      expect(rules, hasLength(original.length + 1));
      expect(rules[1], original.first);
      expect(rules.last, original.last);
      for (var i = 1; i <= 3; i++) {
        expect(rules[i + 1], {
          ...original[i] as Map,
          'inboundTag': ['tun-in'],
        });
      }
      expect((effective['outbounds']! as List).take(3), source['outbounds']);
      expect(profile.config, source);
      expect(await db.serverNodesDao.byId(row.id), row);
      final expected = File('test/golden/routes/$version.json');
      if (Platform.environment['UPDATE_GOLDENS'] == '1') {
        await expected.parent.create(recursive: true);
        await expected.writeAsString(
          '${const JsonEncoder.withIndent("  ").convert(effective)}\n',
        );
      }
      expect(effective, jsonDecode(await expected.readAsString()));
    } finally {
      await android.dispose();
    }
  }

  var repo = openRepo();
  final a = (await repo.add(server.url('/a'))).subscriptionId;
  final b = (await repo.add(server.url('/b'))).subscriptionId;
  expect(server.requests.map((r) => r.uri.path), ['/a', '/a/json', '/b']);
  for (final r in server.requests) {
    expect(r.headers.value('user-agent'), 'PVPNASS/1.0.8 (Android)');
    expect(r.headers.value('accept'), '*/*');
    expect(r.headers.value('x-hwid'), 'synthetic-fixture');
  }
  await check(a, 'first');
  await check(b, 'other');
  revision = 'invalid';
  await expectLater(repo.refresh(a), throwsA(isA<SubscriptionFailure>()));
  await check(a, 'first');
  await check(b, 'other');
  revision = 'changed';
  await repo.refresh(a);
  await check(a, 'changed');
  await check(b, 'other');
  await db.close();
  db = AppDatabase(NativeDatabase(file));
  repo = openRepo();
  expect(await repo.findByUrl(server.url('/a')), a);
  expect(await repo.findByUrl(server.url('/b')), b);
  await check(a, 'changed');
  await check(b, 'other');
  await check(a, 'changed');
  expect(sent, hasLength(9));
}
