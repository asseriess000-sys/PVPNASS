import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/network_type.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/network_filter.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';

class _Phone implements AndroidVpnEngine {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('unexpected VPN call');
}

ServerNodeRow _row(
  String name, {
  int? subscription = 1,
  String tags = '[]',
  String kind = 'server',
}) => ServerNodeRow(
  id: 7,
  name: name,
  subscriptionId: subscription,
  stableKey: 'fixture',
  kind: kind,
  protocol: 'socks',
  network: 'only Mobile',
  address: 'fixture.invalid',
  port: 1080,
  rawSource: 'private fixture',
  tags: tags,
  sortOrder: 0,
  isFavorite: false,
);

SubscriptionRow _quota({
  int? up = 30,
  int? down = 70,
  int? total = 100,
  DateTime? refill,
  DateTime? update,
}) => SubscriptionRow(
  id: 1,
  name: 'fixture',
  nameIsCustom: false,
  urlSecretKey: 'fixture',
  neverExpires: false,
  createdAt: DateTime.utc(2025),
  sortOrder: 0,
  hwidEnabled: true,
  uploadBytes: up,
  downloadBytes: down,
  totalBytes: total,
  refillAt: refill,
  lastUpdatedAt: update,
);

void main() {
  const wifi = NetworkType(NetworkKind.wifi, metered: false);
  const cellular = NetworkType(NetworkKind.cellular, metered: true);
  test('cached labels follow row replacements and physical handover', () {
    final list = List.generate(
      1200,
      (i) => _row(
        'server $i',
        tags: jsonEncode([if (i.isEven) 'only WiFi' else 'only Mobile']),
      ),
    );
    final wireless = NetworkFilter(byNetwork: true, network: wifi);
    final mobile = NetworkFilter(byNetwork: true, network: cellular);
    for (var i = 0; i < 5; i++) {
      expect(list.where(wireless.hides), hasLength(600));
      expect(list.where(mobile.hides), hasLength(600));
    }
    final row = list.first;
    expect(wireless.hides(row), isFalse);
    expect(wireless.hides(row.copyWith(tags: '["only Mobile"]')), isTrue);
    expect(mobile.hides(row), isTrue);
  });
  test(
    'the native channel returns only a network class and optional metering',
    () {
      expect(
        NetworkType.decode(const {'kind': 'wifi', 'metered': false}),
        wifi,
      );
      expect(
        NetworkType.decode(const {'kind': 'cellular', 'metered': true}),
        cellular,
      );
      expect(
        NetworkType.decode(const {'kind': 'ethernet', 'metered': 'yes'}),
        const NetworkType(NetworkKind.ethernet),
      );
      for (final broken in [
        null,
        1,
        <String, Object?>{},
        {'kind': 'vpn', 'metered': true},
        {'kind': 'unknown'},
      ]) {
        expect(NetworkType.decode(broken), NetworkType.unknown);
      }
    },
  );

  test('explicit labels in names and tags, no guesses from transport or network cost', () {
    final home = NetworkFilter(byNetwork: true, network: wifi);
    final sim = NetworkFilter(byNetwork: true, network: cellular);
    for (final label in [
      'only WiFi',
      '🇺🇸 [ONLY WI-FI]',
      'only_wi‑fi',
      'only  wifi',
    ]) {
      expect(home.hides(_row(label)), isFalse);
      expect(sim.hides(_row(label)), isTrue);
      expect(sim.hides(_row('plain', tags: jsonEncode([label]))), isTrue);
    }
    for (final label in [
      'only Mobile',
      '[ONLY-MOBILE]',
      'only_mobile',
      '⚙ only  mobile',
    ]) {
      expect(home.hides(_row(label)), isTrue);
      expect(sim.hides(_row(label)), isFalse);
    }
    for (final label in [
      'mobile',
      'Wi-Fi',
      'only mobilex',
      'notonly wifi',
      'безonly mobile',
      'only wifi + ONLY MOBILE',
    ]) {
      expect(home.hides(_row(label)), isFalse);
      expect(sim.hides(_row(label)), isFalse);
    }
    expect(home.hides(_row('only Mobile', tags: '["only-wifi"]')), isFalse);
    expect(home.hides(_row('plain', tags: 'broken')), isFalse);
    expect(home.hides(_row('only Mobile', kind: 'notice')), isFalse);
    expect(home.hides(_row('only Mobile', kind: 'section')), isFalse);
    expect(NetworkFilter(byNetwork: true).hides(_row('only Mobile')), isFalse);
    expect(NetworkFilter(network: wifi).hides(_row('only Mobile')), isFalse);
    final wired = NetworkFilter(
      byNetwork: true,
      network: const NetworkType(NetworkKind.ethernet),
    );
    expect(wired.hides(_row('only Mobile')), isTrue);
    expect(wired.hides(_row('only WiFi')), isFalse);
    expect(wired.hides(_row('only Wi-Fi')), isFalse);
    expect(wired.hides(_row('node', tags: '["only Wi-Fi"]')), isFalse);
    expect(wired.hides(_row('node', tags: '["only Mobile"]')), isTrue);
    expect(wired.hides(_row('normal')), isFalse);
    final charged = NetworkFilter(
      byNetwork: true,
      network: const NetworkType(NetworkKind.ethernet, metered: true),
    );
    expect(charged.hides(_row('only Wi-Fi')), isFalse);
    expect(charged.hides(_row('only Mobile')), isTrue);
    final meteredWifi = NetworkFilter(
      byNetwork: true,
      network: const NetworkType(NetworkKind.wifi, metered: true),
    );
    expect(meteredWifi.hides(_row('only WiFi')), isFalse);
  });

  test('limited subscriptions use both counters, preserve unknowns and respect refill dates', () {
    final now = DateTime.utc(2026, 1, 3);
    final earlier = DateTime.utc(2026, 1, 2);
    bool hides(SubscriptionRow sub) => NetworkFilter(
      byQuota: true,
      subscriptions: [sub],
      now: now,
    ).hides(_row('node'));
    for (final sub in [
      _quota(total: null),
      _quota(total: 0),
      _quota(total: -1),
      _quota(up: null),
      _quota(down: -5),
      _quota(down: 69),
      _quota(refill: earlier),
      _quota(refill: now, update: earlier),
    ]) {
      expect(hides(sub), isFalse);
    }
    for (final sub in [
      _quota(),
      _quota(up: 31),
      _quota(refill: earlier, update: now),
      _quota(total: (1 << 63) - 1, up: (1 << 63) - 2, down: 20),
    ]) {
      expect(hides(sub), isTrue);
    }
    final all = NetworkFilter(byQuota: true, subscriptions: [_quota()]);
    expect(all.hides(_row('manual', subscription: null)), isFalse);
    expect(all.hides(_row('other', subscription: 2)), isFalse);
    final disabled = NetworkFilter(
      byQuota: true,
      byNetwork: true,
      network: wifi,
      subscriptions: [_quota()],
      exempt: {1},
    );
    expect(disabled.hides(_row('only Mobile')), isFalse);
  });

  for (final compact in [true, false]) {
    testWidgets(
      'filter follows network changes and pauses without changing selection, compact=$compact',
      (t) async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        await db.settingsDao.put('ui.motion', 'off');
        await db.settingsDao.put('vpn.selectedNodeId', '7');
        final network = StreamController<NetworkType>.broadcast();
        addTearDown(network.close);
        final locale = Locale(compact ? 'ru' : 'en');
        final l = await AppLocalizations.delegate.load(locale);
        t.view
          ..devicePixelRatio = 1
          ..physicalSize = compact
              ? const Size(320, 568)
              : const Size(440, 880);
        addTearDown(t.view.reset);
        if (compact) {
          t.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        }
        var show = false;
        final row = _row('only Mobile');
        Future<void> tap(Finder target) async {
          await t.ensureVisible(target);
          await t.pumpAndSettle();
          await t.tap(target);
          await t.pumpAndSettle();
        }

        try {
          await t.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                vpnEngineProvider.overrideWithValue(_Phone()),
                networkTypeProvider.overrideWith((ref) => network.stream),
              ],
              child: MaterialApp(
                locale: locale,
                theme: compact ? AppTheme.dark() : AppTheme.light(),
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: StatefulBuilder(
                    builder: (context, change) => Consumer(
                      builder: (context, ref, child) {
                        final filter = NetworkFilter.watch(ref, [
                          _quota(total: 0),
                        ], android: true);
                        return ListView(
                          children: [
                            TextButton(
                              onPressed: () => showNetworkFilter(context),
                              child: Text(l.networkFilterLabel),
                            ),
                            NetworkFilterNotice(
                              filter: filter,
                              current: row,
                              hiddenCount: filter.hides(row) ? 1 : 0,
                              showingAll: show,
                              onToggle: () => change(() => show = !show),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(network.hasListener, isFalse);
          await tap(find.text(l.networkFilterLabel));
          network.add(wifi);
          await t.pumpAndSettle();
          expect(
            find.text('${l.networkFilterWifi} · ${l.networkFilterUnmetered}'),
            findsOneWidget,
          );
          await tap(find.byKey(const Key(NetworkFilter.networkKey)));
          await tap(find.byKey(const Key(NetworkFilter.quotaKey)));
          await tap(find.byKey(const Key('network-filter-save')));
          network.add(wifi);
          await t.pumpAndSettle();
          expect(await db.settingsDao.get(NetworkFilter.networkKey), 'on');
          expect(await db.settingsDao.get(NetworkFilter.quotaKey), 'on');
          expect(find.text(l.networkFilterMobileWarning), findsOneWidget);
          expect(find.text(l.networkFilterHidden(1)), findsOneWidget);
          await tap(find.text(l.networkFilterShowAll));
          expect(find.text(l.networkFilterPaused), findsOneWidget);
          await tap(find.text(l.networkFilterResume));
          network.add(cellular);
          await t.pumpAndSettle();
          expect(find.text(l.networkFilterMobileWarning), findsNothing);
          network.add(wifi);
          await t.pumpAndSettle();
          expect(find.text(l.networkFilterMobileWarning), findsOneWidget);
          await db.settingsDao.put(SubscriptionHeaders.filterKey(1), 'on');
          await t.pumpAndSettle();
          expect(find.text(l.networkFilterMobileWarning), findsNothing);
          await db.settingsDao.remove(SubscriptionHeaders.filterKey(1));
          await t.pumpAndSettle();
          expect(find.text(l.networkFilterMobileWarning), findsOneWidget);
          expect(await db.settingsDao.get('vpn.selectedNodeId'), '7');
          expect(find.textContaining('private fixture'), findsNothing);
        } finally {
          await t.pumpWidget(const SizedBox.shrink());
          await t.pumpAndSettle();
        }
        expect(network.hasListener, isFalse);
      },
    );
  }
}
