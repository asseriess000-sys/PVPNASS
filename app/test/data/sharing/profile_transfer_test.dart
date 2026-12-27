import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/backup/backup_cipher.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/sharing/profile_transfer.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

const _source = 'https://one.invalid/sub/main-credential?token=pass-101';
const _other = 'https://two.invalid/items/spare-credential';
const _key = 'pvpnass.sub.demo.url';
const _password = 'sample password for tests';
const _link = 'socks://first.invalid:1200#Original';
const _second = 'trojan://demo@second.invalid:443#Visible';
String _profile([Map<String, Object?> extras = const {}]) => jsonEncode({
  'remarks': 'Profile',
  'dns': {
    'servers': ['https://dns.invalid/dns-query'],
  },
  'outbounds': [
    {
      'tag': 'proxy',
      'protocol': 'socks',
      'settings': {
        'servers': [
          {'address': 'first.invalid', 'port': 1200},
        ],
      },
    },
    {'tag': 'blocked', 'protocol': 'blackhole'},
  ],
  'routing': {
    'rules': [
      {
        'domain': ['full:private.invalid'],
        'outboundTag': 'blocked',
      },
      {'network': 'tcp,udp', 'outboundTag': 'proxy'},
    ],
  },
  ...extras,
});

class _Store extends InMemorySecureStore {
  int reads = 0;
  @override
  Future<String?> read(String key) async {
    reads++;
    return await super.read(key);
  }
}

void main() {
  late AppDatabase db;
  late _Store store;
  late SubscriptionRow sub;
  late int first;

  Future<ProfileTransfer> prepare() => ProfileTransfer.prepare(db, store, sub);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    store = _Store();
    await store.write(_key, _source);
    await store.write(
      FallbackUrl.key(_key),
      ConfirmedFallback.prepare(_source, _other)!.stored,
    );
    final id = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(
        name: 'subscription-title $_source',
        urlSecretKey: _key,
        webPageUrl: const Value(_source),
        supportUrl: const Value(_other),
        userAgentOverride: const Value('custom-device'),
        announce: const Value('announcement-secret'),
      ),
    );
    sub = (await db.subscriptionsDao.byId(id))!;
    await db.settingsDao.put(SubscriptionHeaders.hideUrlKey(id), 'on');
    first = await db.serverNodesDao.insert(
      NodeRows.toRow(
        SubscriptionParser.parse(_link).nodes.single,
        subscriptionId: id,
      ).copyWith(
        providerJson: Value(_profile()),
        name: const Value('renamed $_source'),
        tags: const Value('["private-tag"]'),
      ),
    );
    await db.serverNodesDao.insert(
      NodeRows.toRow(
        SubscriptionParser.parse(_second).nodes.single,
        subscriptionId: id,
      ),
    );
    await db.serverNodesDao.insert(
      NodeRows.toRow(
        SubscriptionParser.parse('socks://third.invalid:1200#Unrelated')
            .nodes
            .single,
      ),
    );
  });
  tearDown(() => db.close());

  test('open Remnawave fixtures retain supported server profiles', () async {
    final fixture = await File('../fixtures/subscription/remnawave-links.txt')
        .readAsString();
    final entries = SubscriptionParser.parse(fixture).nodes
        .where((entry) => entry.node.isSupported)
        .toList();
    expect(entries.length, greaterThan(1));
    await db.serverNodesDao.replaceForSubscription(sub.id, [
      for (final entry in entries)
        NodeRows.toRow(entry, subscriptionId: sub.id),
    ]);
    final transfer = await prepare();
    final file = await transfer.encrypt(_password);
    final parsed = (await ProfileTransfer.open(file, _password)).parsed;
    expect(parsed.nodes.length + parsed.duplicatesRemoved, entries.length);
    expect(
      parsed.nodes.map((e) => e.node.rawSource),
      everyElement(isIn(entries.map((e) => e.node.rawSource))),
    );
  });

  test(
    'private file has only effective nodes and preserves every route',
    () async {
      final transfer = await prepare();
      expect(transfer.count, 2);
      expect(transfer.profiles, 1);
      expect(store.reads, 0);
      final bytes = await transfer.encrypt(_password);
      expect(ProfileTransfer.matches(bytes), isTrue);
      expect(
        () => BackupCipher.checkHeader(bytes),
        throwsA(BackupIssue.invalid),
      );
      final clear = await BackupCipher.open(
        Uint8List.sublistView(bytes, 8),
        _password,
      );
      final text = utf8.decode(clear);
      for (final value in [
        'one.invalid',
        'two.invalid',
        'main-credential',
        'spare-credential',
        'pass-101',
        'subscription-title',
        'announcement-secret',
        'custom-device',
        'private-tag',
        'Original',
        'Unrelated',
        _key,
      ]) {
        expect(text.contains(value), isFalse, reason: value);
      }
      final result = await ProfileTransfer.open(bytes, _password);
      final nodes = result.parsed.nodes;
      expect(nodes.map((n) => n.node.rawSource), [_profile(), _second]);
      expect(
        (nodes.first.node as XrayJsonNode).config['routing'],
        (jsonDecode(_profile()) as Map<String, Object?>)['routing'],
      );
      expect(await db.serverNodesDao.bySubscription(null), hasLength(1));
      final local = SubscriptionRepository(
        db: db,
        secrets: store,
        client: SubscriptionClient(
          appVersion: 'test',
          identity: () async => fail('No requests allowed'),
        ),
      );
      final added = await local.addManualNodes([
        for (final entry in nodes) entry.node,
      ]);
      expect(added, hasLength(2));
      final after = await db.serverNodesDao.bySubscription(null);
      expect(after, hasLength(3));
      final copy = NodeRows.toNode(
        after.firstWhere((r) => r.id == added.first),
      );
      expect(copy, nodes.first.node);
      expect(
        await local.addManualNodes([for (final entry in nodes) entry.node]),
        isEmpty,
      );
      expect(await db.subscriptionsDao.all(), [sub]);
      expect(
        await db.settingsDao.get(SubscriptionHeaders.hideUrlKey(sub.id)),
        'on',
      );
      expect(await store.read(_key), _source);
      final altered = Uint8List.fromList(bytes);
      altered[altered.length - 1] ^= 1;
      await expectLater(
        ProfileTransfer.open(altered, _password),
        throwsA(BackupIssue.locked),
      );
      await expectLater(
        ProfileTransfer.open(bytes, 'wrong password'),
        throwsA(BackupIssue.locked),
      );
    },
  );

  test(
    'a valid encrypted backup or command is not an importable set',
    () async {
      for (final foreign in [
        {
          'subscriptions': [_source],
        },
        {
          'format': 'pvpnass.nodes/1',
          'nodes': [_source],
        },
        {
          'format': 'pvpnass.nodes/1',
          'nodes': [_link, '$_link\n$_second'],
        },
        {
          'format': 'pvpnass.nodes/1',
          'nodes': [_link],
          'settings': {'auto': true},
        },
      ]) {
        final inner = await BackupCipher.seal(
          utf8.encode(jsonEncode(foreign)),
          _password,
        );
        final file = Uint8List.fromList([
          ...ascii.encode('PVNODES'),
          1,
          ...inner,
        ]);
        await expectLater(
          ProfileTransfer.open(file, _password),
          throwsA(BackupIssue.invalid),
        );
      }
    },
  );

  test('no stale, missing or replaced source is written', () async {
    final original = await prepare();
    await db.serverNodesDao.insert(
      NodeRows.toRow(
        SubscriptionParser.parse('socks://new.invalid:1111').nodes.single,
        subscriptionId: sub.id,
      ),
    );
    await expectLater(
      original.encrypt(_password),
      throwsA(BackupIssue.changed),
    );
    final latest = await prepare();
    await store.delete(_key);
    await expectLater(
      latest.encrypt(_password),
      throwsA(BackupIssue.missingSecret),
    );
    await expectLater(
      ProfileTransfer.prepare(
        db,
        store,
        sub.copyWith(urlSecretKey: 'pvpnass.sub.stale.url'),
      ),
      throwsA(BackupIssue.changed),
    );
  });

  test('reject an embedded address, credentials or sensitive HTTP headers', () async {
    final escaped = Uri.encodeComponent(Uri.encodeComponent(_source));
    for (final raw in [
      _profile({'remarks': _source}),
      _profile({'remarks': 'Visit $escaped'}),
      _profile({'serverDescription': base64Encode(utf8.encode(_source))}),
      _profile({'serverDescription': 'main-credential'}),
      _profile({'name': 'other spare-credential'}),
      _profile({
        'response': {
          'headers': {'Authorization': 'Bearer demo'},
        },
      }),
      _profile({
        'response': {
          'headers': {'Cookie': 'sid=x'},
        },
      }),
      _profile({
        'headers': {'X-HWID': 'device'},
      }),
      _profile({
        'subscriptions': [_other],
      }),
      _profile({'remarks': 'pass-101'}),
      _profile({
        'inbounds': [
          {
            'protocol': 'socks',
            'settings': {
              'accounts': [
                {'user': 'other', 'pass': 'hidden'},
              ],
            },
          },
        ],
      }),
      _profile({'remarks': 'https://third.invalid?next=$escaped'}),
      _profile({'remarks': 'https://panel.invalid/secret'}),
      _profile({'remarks': 'base64:${base64Url.encode(utf8.encode(_other))}'}),
      _profile({'remarks': 'https://one.invalid/dns-query'}),
      _profile({'remarks': 'bad'})
          .replaceFirst('"bad"', r'"h\u0074tps:\/\/third.invalid\/token"'),
    ]) {
      await (db.update(db.serverNodes)..where((n) => n.id.equals(first))).write(
        ServerNodesCompanion(providerJson: Value(raw)),
      );
      final transfer = await prepare();
      await expectLater(
        transfer.encrypt(_password),
        throwsA(BackupIssue.invalid),
      );
    }
    for (final raw in [
      '$_link-$escaped',
      'socks://first.invalid:1200?token=pass-101',
      'trojan://demo@first.invalid:443?path=%2Fsub%2Fmain-credential',
      'trojan://demo@first.invalid:443?extra=${Uri.encodeComponent('{"headers":{"Authorization":"Bearer abc"}}')}',
      'socks://first.invalid:1200#${base64.encode(utf8.encode(_other))}',
      _source,
      '$_link\n$_source',
    ]) {
      await (db.update(db.serverNodes)..where((n) => n.id.equals(first))).write(
        ServerNodesCompanion(
          providerJson: const Value(null),
          rawSource: Value(raw),
        ),
      );
      final transfer = await prepare();
      await expectLater(
        transfer.encrypt(_password),
        throwsA(BackupIssue.invalid),
      );
    }
  });
}
