import 'dart:async';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';

class ReplacementSecrets extends InMemorySecureStore {
  String? refuseDelete;
  bool blockWrite = false;
  @override
  Future<void> write(String key, String value) async {
    await super.write(key, value);
    if (blockWrite) throw StateError('Storage unavailable');
  }

  @override
  Future<void> delete(String key) async {
    if (key == refuseDelete) throw StateError('Storage unavailable');
    await super.delete(key);
  }
}

class ReplacementFixture implements HttpClientAdapter {
  static const old = 'https://previous.invalid/json?sample=original';
  static const fresh = 'https://changed.invalid/json?sample=alternate';
  static const kept = 'socks://first.invalid:1080#Primary';
  static const gone = 'socks://second.invalid:1080#Other';
  static const incoming = 'socks://third.invalid:1080#Third';
  final db = AppDatabase(NativeDatabase.memory());
  final secrets = ReplacementSecrets();
  late final SubscriptionRepository repo;
  late final SubscriptionRow source;
  final requests = <RequestOptions>[];
  final events = <int>[];
  final headers = <String, List<String>>{};
  bool idle = true;
  int status = 200;
  int invalidations = 0;
  String body = '$kept\n$gone';
  Future<void> Function()? pending;
  Future<void> Function()? invalidating;
  DateTime now = DateTime(2026, 12, 21, 15);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    await pending?.call();
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        'content-type': ['text/plain'],
        ...headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}

  Future<void> setup({bool hwid = true}) async {
    repo = SubscriptionRepository(
      db: db,
      secrets: secrets,
      clock: () => now,
      onRefreshed: events.add,
      invalidateProfile: () async {
        invalidations++;
        await invalidating?.call();
      },
      client: SubscriptionClient(
        appVersion: '1.0.8',
        identity: () async => const DeviceIdentity(
          hwid: 'fixturehwid',
          os: 'Demo',
          osVersion: '1',
          model: 'Mock',
        ),
        directAdapter: (_) => this,
        sleep: (_) async {},
      ),
    );
    if (!hwid) await db.settingsDao.put('subs.hwid', 'off');
    final id = (await repo.add(old, name: 'My provider')).subscriptionId;
    source = (await db.subscriptionsDao.byId(id))!;
    requests.clear();
    events.clear();
    headers.clear();
    body = '$kept\n$incoming';
    now = now.add(const Duration(hours: 1));
  }

  Future<List<ServerNodeRow>> servers() =>
      db.serverNodesDao.bySubscription(source.id);
  SubscriptionAddressChange start([String url = fresh]) =>
      repo.startAddressChange(source, url, idle: () => idle);
}
