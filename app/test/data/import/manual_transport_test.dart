import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/import/manual_transport.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

// Два имеющихся выхода, ни одно правило не выбирает их. Дополнительные
// числа, экранирование и пробелы нельзя менять при правке пары значений.
const _raw = r'''
{
  "remarks":"own \"length\":1",
  "future": {"length": 1,"delay":0, "data": [1.000e+000,9007199254740993]},
  "outbounds":[
    {"protocol":"trojan","tag":"proxy",
     "settings":{"address":"unit.invalid","port":443,"password":"synthetic"},
     "streamSettings":{"network":"raw","security":"tls",
       "finalmask":{"tcp":[{"type":"fragment","settings":{
         "packets":"tlshello","\u006cength" : "1","delay": 0,"maxSplit":1}}]}}},
    {"protocol":"trojan","tag":"other",
     "settings":{"address":"unit.invalid","port":443,"password":"synthetic"},
     "streamSettings":{"network":"kcp","security":"tls",
       "finalmask":{"udp":[{"type":"noise","settings":{
         "noise":[{"rand":1,"delay":"0"}],"reset":"2-3"}}]}}},
    {"tag":"blocked","protocol":"blackhole"}
  ],
  "routing":{"rules":[{"type":"field","network":"tcp,udp","outboundTag":"blocked"}]}
}''';

const ManualTransportField _length = ManualTransportField.length;
const ManualTransportField _delay = ManualTransportField.delay;
const ManualTransportField _split = ManualTransportField.maxSplit;
const ManualTransportField _reset = ManualTransportField.reset;

void main() {
  test(
    'only selected tokens change, including escaped keys and nested values',
    () {
      final draft = ManualTransport.read(_raw);
      expect(draft.targets, hasLength(2));
      expect(draft.skipped, isFalse);
      final first = draft.targets.first;
      expect(first.outbound, 1);
      expect(first.udp, isFalse);
      expect(first.values, {_length: '1', _delay: '0', _split: '1'});
      final tcp = draft.change(first, {
        _length: '2-3',
        _delay: '1',
        _split: '2',
      });
      final updated = _raw
          .replaceFirst(r'"\u006cength" : "1"', r'"\u006cength" : "2-3"')
          .replaceFirst('"delay": 0', '"delay": 1')
          .replaceFirst('"maxSplit":1', '"maxSplit":2');
      expect(tcp.node.rawSource, updated);
      final next = ManualTransport.read(updated);
      final second = next.targets.last;
      expect(second.outbound, 2);
      expect(second.udp, isTrue);
      expect(second.values, {_delay: '0', _reset: '2-3'});
      final udp = next.change(second, {_delay: '1-2', _reset: '4'});
      expect(
        udp.node.rawSource,
        updated
            .replaceFirst('"delay":"0"', '"delay":"1-2"')
            .replaceFirst('"reset":"2-3"', '"reset":"4"'),
      );
      expect(udp.node.config['routing'], tcp.node.config['routing']);
      expect(first.values[_length], '1');
      expect(draft.change(first, {_delay: '1'}).edits, {_delay: '1'});
      expect(
        () => draft.change(second, {_delay: '1'}),
        throwsA(ManualTransportProblem.invalid),
      );
      expect(
        () => draft.change(first, {_reset: '1'}),
        throwsA(ManualTransportProblem.invalid),
      );
    },
  );

  test('absent options stay absent unless a value was explicitly set', () {
    final raw = _raw
        .replaceFirst(',"delay": 0,"maxSplit":1', '')
        .replaceFirst(',"delay":"0"', '')
        .replaceFirst(',"reset":"2-3"', '');
    final draft = ManualTransport.read(raw);
    final tcp = draft.targets.first;
    final udp = draft.targets.last;
    expect(tcp.values, {_length: '1', _delay: '', _split: ''});
    expect(udp.values, {_delay: ''});
    expect(
      () => draft.change(tcp, tcp.values),
      throwsA(ManualTransportProblem.unchanged),
    );
    expect(
      draft.change(tcp, {_length: '2'}).node.rawSource,
      raw.replaceFirst(r'"\u006cength" : "1"', r'"\u006cength" : "2"'),
    );
    final both = draft.change(tcp, {_delay: '0', _split: '2-3'});
    final applied = ManualTransport.read(both.node.rawSource);
    expect(applied.targets.first.values, {
      _length: '1',
      _delay: '0',
      _split: '2-3',
    });
    expect(
      draft.change(udp, {_delay: '1'}).node.rawSource,
      raw.replaceFirst('"rand":1', '"rand":1,"delay":1'),
    );
    expect(
      () => draft.change(udp, {_reset: '1'}),
      throwsA(ManualTransportProblem.invalid),
    );
  });

  test('invalid and ambiguous input cannot become an edited draft', () {
    final draft = ManualTransport.read(_raw);
    for (final (field, good, bad) in [
      (_length, ['1', '1-16384'], ['0', '16385']),
      (_delay, ['0', '0-1000'], ['1001', '-1']),
      (_split, ['1', '1-256'], ['0', '257']),
      (_reset, ['1', '1-86400'], ['0', '86401']),
    ]) {
      for (final value in good) {
        expect(field.valid(value), isTrue);
      }
      for (final value in [
        '',
        ...bad,
        '1.2',
        '2-1',
        '1-2-3',
        '1e2',
        '01',
        ' 1',
        '+1',
        '1\n',
      ]) {
        expect(field.valid(value), isFalse, reason: field.name);
        expect(
          () => draft.change(
            field == _reset ? draft.targets.last : draft.targets.first,
            {field: value},
          ),
          throwsA(ManualTransportProblem.invalid),
        );
      }
    }
    for (final text in [
      '[]',
      '{}',
      'not json',
      _raw.substring(1),
      _raw.replaceFirst('"delay": 0', '"delay": 0, "delay": 1'),
      _raw.replaceFirst('"maxSplit":1', '"maxSplit":1, "MAXSPLIT":1'),
      _raw.replaceFirst('"outboundTag":"blocked"', '"outboundTag":"missing"'),
    ]) {
      expect(
        () => ManualTransport.read(text),
        throwsA(ManualTransportProblem.invalid),
      );
    }
  });

  test('unsupported forms are not normalized, enabled or reinterpreted', () {
    for (final raw in [
      _raw.replaceFirst('"maxSplit":1', '"maxSplit":1,"lengths":[1]'),
      _raw.replaceFirst('"maxSplit":1', '"maxSplit":1,"delays":[1]'),
      _raw.replaceFirst('"maxSplit":1', '"maxSplit":0'),
      _raw.replaceFirst('"packets":"tlshello"', '"packets":"1"'),
      _raw.replaceFirst('"security":"tls"', '"security":"none"'),
      _raw.replaceFirst('"rand":1', '"rand":1,"randRange":"0-256"'),
      _raw.replaceFirst('"rand":1', '"packet":[]'),
      _raw.replaceFirst('"rand":1', '"rand":0'),
      _raw.replaceFirst('"rand":1', '"rand":1},{"rand":1'),
      _raw.replaceFirst('"network":"kcp"', '"network":"raw"'),
    ]) {
      final draft = ManualTransport.read(raw);
      expect(draft.targets, hasLength(1));
      expect(draft.skipped, isTrue);
    }
    const empty =
        '{"outbounds":[{"protocol":"socks","settings":{"address":"unit.invalid","port":1080}}]}';
    expect(ManualTransport.read(empty).targets, isEmpty);
    final noReset = ManualTransport.read(
      _raw.replaceFirst('"reset":"2-3"', '"reset":0'),
    );
    expect(noReset.targets.last.values.containsKey(_reset), isFalse);
  });

  test('a second mask cannot be selected by mistake, even if it is unsupported', () {
    for (final fields in ['"length":1', '"lengths":[1]', '"length":0']) {
      final draft = ManualTransport.read(
        _raw.replaceFirst(
          '"tcp":[',
          '"tcp":[{"type":"fragment","settings":{"packets":"tlshello",$fields}},',
        ),
      );
      expect(draft.skipped, isTrue);
      expect(draft.targets.single.outbound, 2);
      expect(draft.targets.single.udp, isTrue);
    }
  });

  group('manual row safety', () {
    late AppDatabase db;
    late SubscriptionRepository repo;
    late ServerNodeRow row;
    final draft = ManualTransport.read(_raw);
    final change = draft.change(draft.targets.first, {_length: '2'});
    var allowed = true;
    setUp(() async {
      allowed = true;
      db = AppDatabase(NativeDatabase.memory());
      repo = SubscriptionRepository(
        db: db,
        secrets: InMemorySecureStore(),
        client: SubscriptionClient(
          appVersion: 'test',
          identity: () async => fail('no network'),
        ),
        canReplaceNodes: (_) async => allowed,
      );
      final entry =
          (ImportService.analyze(_raw) as ImportNodes).parsed.nodes.single;
      final id = await db.serverNodesDao.insert(
        NodeRows.toRow(entry).copyWith(
          name: const Value('renamed'),
          isFavorite: const Value(true),
          tags: const Value('["local"]'),
        ),
      );
      row = (await db.serverNodesDao.byId(id))!;
    });
    tearDown(() => db.close());

    test(
      'only explicit save updates this row and does not lose its name or tags',
      () async {
        expect((await db.serverNodesDao.byId(row.id))!.rawSource, _raw);
        expect(await change.save(db, repo, row), isTrue);
        final saved = (await db.serverNodesDao.byId(row.id))!;
        expect(saved.rawSource, change.node.rawSource);
        expect(saved.isFavorite, isTrue);
        expect(saved.name, row.name);
        expect(saved.tags, row.tags);
        expect(
          (NodeRows.toNode(saved)! as XrayJsonNode).config['routing'],
          change.node.config['routing'],
        );
        await expectLater(
          change.save(db, repo, row),
          throwsA(ManualTransportProblem.changed),
        );
      },
    );

    test(
      'a collision preserves both existing profiles and their order',
      () async {
        final ids = await repo.addManualNodes([change.node]);
        expect(ids, hasLength(1));
        final before = await db.serverNodesDao.bySubscription(null);
        expect(before, hasLength(2));
        expect(await change.save(db, repo, row), isFalse);
        expect(await db.serverNodesDao.bySubscription(null), before);
      },
    );

    test('no changes to a provider, its routes or an active target', () async {
      final id = await db.subscriptionsDao.insert(
        SubscriptionsCompanion.insert(
          name: 'profile',
          urlSecretKey: 'synthetic',
        ),
      );
      for (final other in [
        row.copyWith(subscriptionId: Value(id)),
        row.copyWith(providerJson: const Value(_raw)),
      ]) {
        await expectLater(
          change.save(db, repo, other),
          throwsA(ManualTransportProblem.changed),
        );
      }
      allowed = false;
      await expectLater(change.save(db, repo, row), throwsA(anything));
      allowed = true;
      final opts = ProviderOptions.encode({
        ProviderOptions.profile: 'unresolved-binding',
      });
      await db.settingsDao.put(ProviderOptions.key(id), opts);
      await expectLater(
        change.save(db, repo, row),
        throwsA(ManualTransportProblem.bound),
      );
      expect(await db.settingsDao.get(ProviderOptions.key(id)), opts);
      expect(await db.serverNodesDao.byId(row.id), row);
    });

    test('a late active check rolls the complete transaction back', () async {
      var checks = 0;
      final lateGuard = SubscriptionRepository(
        db: db,
        secrets: InMemorySecureStore(),
        client: SubscriptionClient(
          appVersion: 'test',
          identity: () async => fail('no network'),
        ),
        canReplaceNodes: (_) async => ++checks < 2,
      );
      await expectLater(change.save(db, lateGuard, row), throwsA(anything));
      expect(checks, 2);
      expect(await db.serverNodesDao.byId(row.id), row);
    });
  });
}
