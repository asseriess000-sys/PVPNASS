// Run separately with flutter test --no-pub tool/benchmark_subscriptions_test.dart -r expanded.
// One warm-up, then five measurements in microseconds on an in-memory database.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';

import '../test/support/test_server.dart';

void main() {
  test('Measure subscription import and refresh locally', () async {
    for (final size in [25, 2500]) {
      final input = List.generate(
        size,
        (i) => 'socks://example$i.invalid:1080#Node$i',
      ).join('\n');
      final s = await TestServer.start((r) => respond(r, input));
      addTearDown(s.close);
      final times = <String, List<int>>{'parse': [], 'add': [], 'refresh': []};
      for (var i = 0; i < 6; i++) {
        final db = AppDatabase(NativeDatabase.memory());
        try {
          final client = SubscriptionClient(
            appVersion: 'benchmark',
            identity: () async => const DeviceIdentity(
              hwid: 'dev',
              os: 'Windows',
              osVersion: '11',
              model: 'test',
            ),
          );
          final repo = SubscriptionRepository(
            db: db,
            client: client,
            secrets: InMemorySecureStore(),
          );
          final w = Stopwatch()..start();
          final nodes = SubscriptionParser.parse(input).nodes;
          if (i > 0) times['parse']!.add(w.elapsedMicroseconds);
          expect(nodes.length, size);
          w.reset();
          final result = await repo.add(s.url());
          if (i > 0) times['add']!.add(w.elapsedMicroseconds);
          w.reset();
          await repo.refresh(result.subscriptionId);
          if (i > 0) times['refresh']!.add(w.elapsedMicroseconds);
        } finally {
          await db.close();
        }
      }
      stdout.writeln('BENCH $size $times');
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}
