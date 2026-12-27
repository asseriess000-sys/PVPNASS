import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:pvpnass/data/settings/provider_defaults.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/data/subscription/subscription_client.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';
import 'package:pvpnass/features/import/qr_image.dart';
import 'package:pvpnass/features/settings/selectors.dart';
import 'package:pvpnass/features/subscriptions/provider_details.dart';
import 'package:pvpnass/features/subscriptions/provider_options_screen.dart';
import 'package:pvpnass/features/subscriptions/provider_share.dart';
import 'package:pvpnass/features/subscriptions/subscription_summary.dart';
import 'package:pvpnass/features/subscriptions/subscriptions_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

const _url = 'https://source.invalid/json?example=fixture';
const _announcement =
    'This is a very long announcement which should exceed two lines on the home screen and still be fully readable after pinning the summary.';

class _Store extends InMemorySecureStore {
  int reads = 0;
  @override
  Future<String?> read(String key) {
    reads++;
    return super.read(key);
  }
}

class _Sharing extends SubscriptionShare {
  bool supported = true;
  bool fails = false;
  String? sent;
  String? copied;
  Uint8List? bytes;

  @override
  bool get available => supported;

  @override
  Future<void> share(String link) async {
    if (fails) throw StateError('unavailable');
    sent = link;
  }

  @override
  Future<Uint8List> qr(String link) async => bytes = drawQrImage(link);

  @override
  Future<void> copy(String link) async => copied = link;
}

enum _View { options, details, share, summary, contacts, banner }

void main() {
  late AppDatabase db;
  late SubscriptionRepository repo;
  late SubscriptionRow source;
  late _Store secrets;
  late _Sharing sharing;
  final opened = <Uri>[];

  setUp(() async {
    opened.clear();
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    secrets = _Store();
    sharing = _Sharing();
    repo = SubscriptionRepository(
      db: db,
      secrets: secrets,
      client: SubscriptionClient(
        appVersion: '1.0.8',
        identity: () async => fail('No requests allowed'),
      ),
    );
    final id = await db.subscriptionsDao.insert(
      SubscriptionsCompanion.insert(
        name: 'Example provider',
        urlSecretKey: 'source.fixture',
        announce: const Value(_announcement),
      ),
    );
    source = (await db.subscriptionsDao.byId(id))!;
    await secrets.write(source.urlSecretKey, _url);
    await db.settingsDao.put('ui.motion', 'off');
    await db.settingsDao.put('ui.season', 'off');
    await db.settingsDao.put('ui.glass', 'high');
    await db.settingsDao.put('subs.interval', '6');
    await db.settingsDao.put('subs.notify', 'on');
  });

  Future<Map<String, String>> saved() async => ProviderOptions.decode(
    await db.settingsDao.get(ProviderOptions.key(source.id)),
  );

  Future<AppLocalizations> mount(
    WidgetTester t, {
    _View view = _View.options,
    bool matte = false,
    bool mobile = true,
    bool narrow = true,
    double? scale,
  }) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = narrow ? const Size(320, 568) : const Size(700, 1100);
    addTearDown(t.view.reset);
    final locale = Locale(matte ? 'en' : 'ru');
    final l = await AppLocalizations.delegate.load(locale);
    final style = {...auraStyle, 'card': matte ? 'matte' : 'liquid'};
    final theme = matte ? AppTheme.light(style) : AppTheme.dark(style);
    final sources = await db.subscriptionsDao.all();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          subscriptionRepositoryProvider.overrideWithValue(repo),
          studioProvider.overrideWithValue(style),
        ],
        child: MaterialApp(
          locale: locale,
          theme: theme.copyWith(
            platform: mobile ? TargetPlatform.android : TargetPlatform.windows,
          ),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, body) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale ?? (narrow ? 1.6 : 1)),
            ),
            child: body!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: view == _View.contacts
                  ? SingleChildScrollView(
                      child: ProviderDetails(
                        source: source,
                        repository: repo,
                        run: (action) => action(),
                        open: (_, uri) async => opened.add(uri),
                      ),
                    )
                  : view == _View.banner
                  ? ProviderBannerTile(
                      source,
                      open: (_, uri) async => opened.add(uri),
                    )
                  : view == _View.summary
                  ? SingleChildScrollView(
                      child: SubscriptionSummary(source, home: true),
                    )
                  : TextButton(
                      key: const Key('start'),
                      onPressed: () async {
                        switch (view) {
                          case _View.options:
                            await openProviderOptions(context, source);
                          case _View.details:
                            await showSubscriptionAction(
                              context,
                              sources,
                              removing: false,
                              selected: source.id,
                            );
                          case _View.share:
                            await shareSubscription(
                              context,
                              source,
                              repo,
                              sharing: sharing,
                            );
                          case _View.summary:
                          case _View.contacts:
                          case _View.banner:
                            return;
                        }
                      },
                      child: Text(l.providerOptionsTitle),
                    ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    if (view != _View.summary &&
        view != _View.contacts &&
        view != _View.banner) {
      await t.tap(find.byKey(const Key('start')));
      await t.pumpAndSettle();
    }
    return l;
  }

  Future<void> reveal(WidgetTester t, Finder target) async {
    if (target.evaluate().isEmpty) {
      await t.scrollUntilVisible(
        target,
        210,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await t.ensureVisible(target);
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, Finder target) async {
    await reveal(t, target);
    await t.tap(target);
    await t.pumpAndSettle();
  }

  Future<void> key(WidgetTester t, String name) =>
      tap(t, find.byKey(Key(name)));
  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(Duration.zero);
  }

  Future<void> attach(ProviderExtras extras) async {
    await secrets.write(
      ProviderExtras.key(source.urlSecretKey),
      extras.encode()!,
    );
    await db.subscriptionsDao.patch(
      source.id,
      SubscriptionsCompanion(routingHint: Value(extras.hint)),
    );
    source = (await db.subscriptionsDao.byId(source.id))!;
  }

  for (final matte in [false, true]) {
    testWidgets(
      'Android provider can opt into HTTP estimates or keep the global choice, matte=$matte',
      (t) async {
        final l = await mount(t, matte: matte);
        try {
          await tap(t, find.text(l.pingSettings));
          await key(t, 'provider-option-ping.method');
          await key(t, 'provider-ping.method-httpEstimate');
          expect((await saved())['ping.method'], 'httpEstimate');
          expect(await db.settingsDao.get('ping.method'), isNull);
          expect(find.text(l.pingEstimateHint), findsOneWidget);
          expect(
            find.byKey(const Key('provider-option-ping.service')),
            findsOneWidget,
          );
          await key(t, 'provider-option-ping.method');
          await key(t, 'provider-ping.method-');
          expect((await saved()).containsKey('ping.method'), isFalse);
        } finally {
          await close(t);
        }
      },
    );

    testWidgets(
      'contact review hides private parts, rejects stale and background actions, matte=$matte',
      (t) async {
        const contact = 'http://help.invalid:8080/hidden?example=opaque';
        await db.subscriptionsDao.patch(
          source.id,
          const SubscriptionsCompanion(supportUrl: Value(contact)),
        );
        source = (await db.subscriptionsDao.byId(source.id))!;
        final l = await mount(t, view: _View.summary, matte: matte, scale: 2);
        Future<void> start() => confirmProviderLink(
          t.element(find.byType(SubscriptionSummary)),
          source,
          Uri.parse(contact),
          open: (_, uri) async => opened.add(uri),
        );
        try {
          var waiting = start();
          await t.pumpAndSettle();
          expect(find.text('http://help.invalid:8080'), findsOneWidget);
          expect(find.text(l.providerHttpWarning), findsOneWidget);
          expect(find.textContaining('opaque'), findsNothing);
          expect(find.textContaining('hidden'), findsNothing);
          expect(opened, isEmpty);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await key(t, 'provider-link-open');
          await waiting;
          expect(opened, isEmpty);
          waiting = start();
          await t.pumpAndSettle();
          await key(t, 'provider-link-open');
          await waiting;
          expect(opened, [Uri.parse(contact)]);
          waiting = start();
          await t.pumpAndSettle();
          await db.subscriptionsDao.patch(
            source.id,
            const SubscriptionsCompanion(
              supportUrl: Value('https://new.invalid'),
            ),
          );
          await key(t, 'provider-link-open');
          await waiting;
          expect(opened, [Uri.parse(contact)]);
          expect(find.text(l.providerDetailsChanged), findsOneWidget);
          expect(secrets.reads, 0);
        } finally {
          await close(t);
        }
      },
    );

    testWidgets('Android provider suggestions require review, matte=$matte', (
      t,
    ) async {
      final id = source.id;
      final advice = ProviderDefaults.fromHeaders('name', '24')!;
      final sortKey = ServerSort.forSubscription(id);
      await db.settingsDao.put(ProviderDefaults.key(id), advice.encode());
      await db.settingsDao.put(ServerSort.key, '0');
      final l = await mount(t, matte: matte, scale: 1.8);
      try {
        await key(t, 'provider-suggest-order');
        expect(
          find.text(l.providerProposalReview(l.sortOrder, l.sortName)),
          findsOneWidget,
        );
        await key(t, 'provider-suggest-cancel');
        expect(await db.settingsDao.get(sortKey), isNull);
        await key(t, 'provider-suggest-order');
        await key(t, 'provider-suggest-confirm');
        expect(await db.settingsDao.get(sortKey), '1');
        expect(await db.settingsDao.get(ServerSort.key), '0');
        expect(await saved(), isEmpty);
        await key(t, 'provider-suggest-period');
        expect(
          find.text(
            l.providerProposalReview(l.intervalHours(6), l.intervalHours(24)),
          ),
          findsOneWidget,
        );
        await key(t, 'provider-suggest-confirm');
        expect(await saved(), {'subs.interval': '24'});
        expect(await db.settingsDao.get('subs.interval'), '6');
        expect(opened, isEmpty);
      } finally {
        await close(t);
      }
    });

    testWidgets('Android history consent, paging and clearing, matte=$matte', (
      t,
    ) async {
      repo = SubscriptionRepository(
        db: db,
        secrets: secrets,
        client: SubscriptionClient(
          appVersion: '1.0.9',
          osName: 'Android',
          identity: () async => fail('No requests allowed'),
        ),
      );
      final archive = ProviderExtras.key(source.urlSecretKey);
      final l = await mount(t, matte: matte, scale: 1.8);
      try {
        expect(secrets.reads, 0);
        await key(t, 'provider-history');
        expect(find.text(l.providerHistoryHint), findsOneWidget);
        expect(await secrets.contains(archive), isFalse);
        await key(t, 'provider-history-confirm');
        expect(find.text(l.providerHistoryEmpty), findsOneWidget);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await t.pumpAndSettle();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        expect(find.text(l.providerHistoryEmpty), findsNothing);
        final messages = ProviderHistory.empty.add(
          ['Latest message', 'Previous message'],
          _url,
          DateTime.utc(2026, 12, 27),
        );
        await secrets.write(archive, messages.attach(null)!);
        await key(t, 'provider-history');
        final content = find.byKey(const Key('provider-history-message'));
        expect(find.text('Latest message'), findsOneWidget);
        await reveal(t, content);
        await t.fling(content, const Offset(-120, 0), 550);
        await t.pumpAndSettle();
        expect(find.text('Previous message'), findsOneWidget);
        await key(t, 'provider-history-prev');
        expect(find.text('Latest message'), findsOneWidget);
        await key(t, 'provider-history-next');
        expect(find.text('Previous message'), findsOneWidget);
        await key(t, 'provider-history-off');
        expect(find.text(l.providerHistoryRemove), findsOneWidget);
        expect(await secrets.contains(archive), isTrue);
        await key(t, 'provider-history-confirm');
        expect(find.text(l.providerHistoryHint), findsOneWidget);
        expect(await secrets.contains(archive), isFalse);
        expect(opened, isEmpty);
      } finally {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await close(t);
      }
    });

    testWidgets(
      'banner waits for review, rechecks the action and suppresses stale links, matte=$matte',
      (t) async {
        const text = 'Routine maintenance';
        const url = 'https://news.invalid/notice';
        final extra = ProviderExtras.parse(
          notice: ProviderNotice.parse(text: text, button: 'Details', url: url),
        );
        await attach(extra);
        final id = ProviderInbox.key(source.id);
        await db.settingsDao.put(
          id,
          ProviderInbox.updated(null, extra, dated: false)!,
        );
        final l = await mount(t, view: _View.banner, matte: matte, scale: 2);
        try {
          expect(secrets.reads, 0);
          expect(find.text(l.providerBannerNew), findsOneWidget);
          expect(find.text(text), findsNothing);
          await key(t, 'provider-banner');
          expect(find.text(text), findsOneWidget);
          expect(find.text(url), findsOneWidget);
          expect(opened, isEmpty);
          await key(t, 'provider-banner-close');
          expect(opened, isEmpty);
          expect(find.text(l.providerBannerOpen), findsOneWidget);
          expect(
            ProviderInbox.visible(
              await db.settingsDao.get(id),
              nearExpiry: false,
            )?.unread,
            isFalse,
          );
          await key(t, 'provider-banner');
          await key(t, 'provider-banner-open');
          expect(opened, [Uri.parse(url)]);
          await key(t, 'provider-banner');
          final newer = ProviderExtras.parse(
            notice: ProviderNotice.parse(
              text: 'Different message',
              url: 'https://news.invalid/changed',
            ),
          );
          await attach(newer);
          await db.settingsDao.put(
            id,
            ProviderInbox.updated(null, newer, dated: false)!,
          );
          await key(t, 'provider-banner-open');
          expect(opened, [Uri.parse(url)]);
          expect(
            ProviderInbox.visible(
              await db.settingsDao.get(id),
              nearExpiry: false,
            )?.unread,
            isTrue,
          );
          expect(t.takeException(), isNull);
        } finally {
          await close(t);
        }
      },
    );

    testWidgets(
      'subscription card opens a local routing preview and awaits consent, matte=$matte',
      (t) async {
        final config = base64Url.encode(
          utf8.encode(
            jsonEncode({
              'Name': 'Group',
              'ProxySites': ['full:media.test'],
              'Geoipurl': 'https://geo.invalid/list',
            }),
          ),
        );
        await attach(
          ProviderExtras.parse(
            routing: [
              if (matte) 'happ://routing/add/$config',
              'incy://routing/onadd/$config',
            ],
          ),
        );
        final l = await mount(t, view: _View.details, matte: matte, scale: 2);
        try {
          expect(secrets.reads, 0);
          expect(find.byKey(const Key('provider-rules')), findsOneWidget);
          await key(t, 'provider-rules');
          if (matte) await key(t, 'provider-rules-1');
          expect(find.byType(RoutingImportScreen), findsOneWidget);
          expect(find.text(l.routingImportOnAdd), findsOneWidget);
          expect(find.textContaining('geo.invalid'), findsNothing);
          expect(find.textContaining(config), findsNothing);
          expect(await db.settingsDao.get(SiteSelector.key), isNull);
          await key(t, 'routing-store');
          expect(find.byType(SurfaceAlert), findsOneWidget);
          expect(await db.settingsDao.get(SelectorProfiles.key), isNull);
          await tap(
            t,
            find.descendant(
              of: find.byType(SurfaceAlert),
              matching: find.byType(FilledButton),
            ),
          );
          expect(find.byType(RoutingImportScreen), findsNothing);
          final saved = await db.settingsDao.get(SelectorProfiles.key);
          expect(saved, contains('Group'));
          expect(saved, isNot(contains('geo.invalid')));
          expect(await db.settingsDao.get(SiteSelector.key), isNull);
          expect(t.takeException(), isNull);
        } finally {
          await close(t);
        }
      },
    );

    testWidgets(
      'contact buttons require an explicit choice and mail contains no user data, matte=$matte',
      (t) async {
        const email = 'help+mobile@example.invalid';
        const news = 'https://news.example.invalid/releases';
        await attach(
          ProviderExtras.parse(
            email: email,
            description: 'Information',
            announcement: news,
          ),
        );
        final l = await mount(t, view: _View.contacts, matte: matte, scale: 2);
        try {
          expect(secrets.reads, 0);
          await key(t, 'provider-details');
          expect(find.text(l.providerDetailsInfo), findsWidgets);
          expect(find.text('Information'), findsOneWidget);
          expect(find.text(email), findsOneWidget);
          expect(find.text('news.example.invalid'), findsOneWidget);
          expect(find.textContaining('/releases'), findsNothing);
          expect(find.textContaining('source.invalid'), findsNothing);
          expect(opened, isEmpty);
          await key(t, 'provider-email');
          expect(opened.single.scheme, 'mailto');
          expect(opened.single.path, email);
          expect(opened.single.hasQuery, isFalse);
          expect(opened.single.hasFragment, isFalse);
          await key(t, 'provider-details');
          expect(opened, hasLength(1));
          await key(t, 'provider-announcement');
          expect(opened.last, Uri.parse(news));
          await key(t, 'provider-details');
          await repo.remove(source.id);
          await key(t, 'provider-email');
          expect(opened, hasLength(2));
          expect(t.takeException(), isNull);
        } finally {
          await close(t);
        }
      },
    );
  }

  for (final matte in [false, true]) {
    testWidgets(
      'review one saved profile, pause and unlink on narrow display, matte=$matte',
      (t) async {
        await SelectorProfiles.put(
          db,
          'Fixture',
          [
            SiteSelector.parse(
              'Primary',
              null,
              'route.example.invalid',
              action: SelectorAction.primary,
            ),
          ],
          previous: null,
          policy: (direct: true, strategy: RouteResolution.ifNoMatch),
        );
        final l = await mount(t, matte: matte);
        try {
          await tap(t, find.text(l.providerOptionsRemote));
          await key(t, 'provider-option-vpn.routingProfile');
          expect(find.byType(SurfaceChoices), findsOneWidget);
          await key(t, 'provider-route-Fixture');
          expect(find.byType(SurfaceAlert), findsOneWidget);
          expect(find.text(l.routingImportBypass), findsOneWidget);
          expect(await saved(), isEmpty);
          await tap(t, find.text(l.routingImportGroup(1, 'Primary', 1)));
          expect(find.byType(SelectableText), findsOneWidget);
          await key(t, 'provider-route-confirm');
          expect(await saved(), {
            ProviderOptions.profile: 'Fixture',
            SelectorPolicies.enabledKey: 'on',
          });
          await key(t, 'provider-vpn.customRouting-off');
          expect((await saved())[SelectorPolicies.enabledKey], 'off');
          expect((await saved())[ProviderOptions.profile], 'Fixture');
          await key(t, 'provider-option-vpn.routingProfile');
          await key(t, 'provider-route-');
          expect(find.text(l.providerOptionsProfileLeave), findsOneWidget);
          await key(t, 'provider-confirm');
          expect(await saved(), isEmpty);
          expect(secrets.reads, 0);
          expect(t.takeException(), isNull);
        } finally {
          await close(t);
        }
      },
    );

    testWidgets(
      'personal values, inheritance and reset on a narrow phone, matte=$matte',
      (t) async {
        final l = await mount(t, matte: matte);
        try {
          expect(find.byType(Frost), findsWidgets);
          expect(find.byType(Card), findsNothing);
          await reveal(
            t,
            find.byKey(const Key('provider-option-subs.interval')),
          );
          expect(
            find.text(l.providerOptionsInherited(l.intervalHours(6))),
            findsOneWidget,
          );
          await key(t, 'provider-option-subs.interval');
          expect(find.byType(SurfaceChoices), findsOneWidget);
          await key(t, 'provider-subs.interval-30m');
          expect(await saved(), {'subs.interval': '30m'});
          await key(t, 'provider-subs.notify-off');
          expect((await saved())['subs.notify'], 'off');
          await key(t, 'provider-subs.notify-');
          expect((await saved())['subs.notify'], isNull);
          await t.dragUntilVisible(
            find.byKey(const Key('provider-reset')),
            find.byType(ListView),
            const Offset(0, 200),
          );
          await key(t, 'provider-reset');
          expect(find.text(l.providerOptionsResetHint), findsOneWidget);
          expect((await saved())['subs.interval'], '30m');
          await key(t, 'provider-confirm');
          expect(
            await db.settingsDao.get(ProviderOptions.key(source.id)),
            isNull,
          );
          await db.settingsDao.put('subs.interval', '23');
          await t.pumpAndSettle();
          await reveal(
            t,
            find.byKey(const Key('provider-option-subs.interval')),
          );
          expect(
            find.text(l.providerOptionsInherited(l.intervalHours(23))),
            findsOneWidget,
          );
          expect(await db.settingsDao.get('subs.notify'), 'on');
          expect(t.takeException(), isNull);
        } finally {
          await close(t);
        }
      },
    );

    testWidgets(
      'choose and reorder subscriptions, open settings in their card, matte=$matte',
      (t) async {
        final second = await db.subscriptionsDao.insert(
          SubscriptionsCompanion.insert(
            name: 'Example provider',
            urlSecretKey: 'second.fixture',
          ),
        );
        await db.settingsDao.put(
          ProviderOptions.key(second),
          '{"subs.interval":"30m"}',
        );
        final l = await mount(t, view: _View.details, matte: matte);
        try {
          await key(t, 'provider-order-$second');
          await key(t, 'provider-move-first');
          expect((await db.subscriptionsDao.all()).first.id, second);
          await key(t, 'subscription-choice-$second');
          expect(find.text(l.providerOptionsHalfSchedule), findsOneWidget);
          expect(find.byKey(const Key('subscription-share')), findsOneWidget);
          await key(t, 'subscription-options');
          expect(find.byType(ProviderOptionsScreen), findsOneWidget);
          await reveal(
            t,
            find.byKey(const Key('provider-option-subs.interval')),
          );
          expect(
            find.text(l.providerOptionsLocal(l.providerOptionsHalf)),
            findsOneWidget,
          );
          expect(secrets.reads, 0);
          expect(t.takeException(), isNull);
        } finally {
          await close(t);
        }
      },
    );
  }

  testWidgets(
    'custom interval, timeout, DNS validation and explicit auto-connect',
    (t) async {
      final l = await mount(t, mobile: false, narrow: false);
      Future<void> custom(String field, String bad, String valid) async {
        await key(t, 'provider-option-$field');
        await key(t, 'provider-$field-custom');
        await t.enterText(find.byType(TextFormField), bad);
        await tap(t, find.text(l.saveAction));
        expect(find.text(l.invalidSetting), findsOneWidget);
        await t.enterText(find.byType(TextFormField), valid);
        await tap(t, find.text(l.saveAction));
        expect((await saved())[field], valid);
      }

      try {
        await custom('subs.interval', '731', '730');
        await custom('subs.timeout', '4', '57');
        await tap(t, find.text(l.connectionSettings));
        await key(t, 'provider-vpn.autoConnect-on');
        expect(find.text(l.providerOptionsStartConfirm), findsOneWidget);
        expect((await saved())['vpn.autoConnect'], isNull);
        await key(t, 'provider-confirm');
        expect((await saved())['vpn.autoConnect'], 'on');
        await tap(t, find.text(l.pingSettings));
        expect(find.text(l.providerTestStart), findsNothing);
        expect(find.text(l.providerTestRefresh), findsNothing);
        await custom(
          'ping.service',
          'https://lan.local',
          'https://check.invalid/status',
        );
        await tap(t, find.text(l.providerOptionsRemote));
        await custom(
          'dns.remote',
          'https://example.invalid:0',
          'https://dns.invalid/dns-query\n192.0.2.1',
        );
        expect(t.takeException(), isNull);
      } finally {
        await close(t);
      }
    },
  );

  testWidgets(
    'mobile-only checks and visibility options are available on a narrow phone',
    (t) async {
      final l = await mount(t);
      try {
        await tap(t, find.text(l.pingSettings));
        await key(t, 'provider-option-ping.display');
        await key(t, 'provider-ping.display-check');
        expect(find.text(l.pingV2CheckHint), findsOneWidget);
        await key(t, 'provider-ping.showTime-on');
        expect((await saved())['ping.showTime'], 'on');
        await key(t, 'provider-ping.showTime-');
        expect((await saved()).containsKey('ping.showTime'), isFalse);
        await key(t, 'provider-subs.pingStart-on');
        await key(t, 'provider-subs.pingRefresh-off');
        await tap(t, find.text(l.appearance));
        await key(t, 'provider-ui.hiddenHome-on');
        await key(t, 'provider-ui.keepExpanded-on');
        await key(t, 'provider-ui.compactPower-off');
        expect(await saved(), {
          'ping.display': 'check',
          'subs.pingStart': 'on',
          'subs.pingRefresh': 'off',
          'ui.hiddenHome': 'on',
          'ui.keepExpanded': 'on',
          'ui.compactPower': 'off',
        });
        expect(t.takeException(), isNull);
      } finally {
        await close(t);
      }
    },
  );

  testWidgets('a current announcement has priority over the expiry reminder', (
    t,
  ) async {
    const text = 'Renew your subscription soon';
    await db.settingsDao.put(SubscriptionHeaders.expiryKey(source.id), text);
    await db.subscriptionsDao.patch(
      source.id,
      SubscriptionsCompanion(
        expiresAt: Value(DateTime.now().add(const Duration(days: 1))),
        neverExpires: const Value(false),
      ),
    );
    source = (await db.subscriptionsDao.byId(source.id))!;
    await mount(t, view: _View.summary, matte: true);
    try {
      expect(find.text(_announcement), findsOneWidget);
      expect(find.text(text), findsNothing);
      await close(t);
      source = source.copyWith(announce: const Value(null));
      await mount(t, view: _View.summary);
      expect(find.text(text), findsOneWidget);
      expect(secrets.reads, 0);
    } finally {
      await close(t);
    }
  });

  testWidgets('local expansion preference follows the home announcement', (
    t,
  ) async {
    await db.settingsDao.put('ui.keepExpanded', 'on');
    await mount(t, view: _View.summary);
    try {
      expect(t.widget<Text>(find.text(_announcement)).maxLines, isNull);
      await db.settingsDao.put(
        ProviderOptions.key(source.id),
        '{"ui.keepExpanded":"off"}',
      );
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.text(_announcement)).maxLines, 2);
    } finally {
      await close(t);
    }
  });

  testWidgets(
    'corrupt preferences can be cleared and deleted subscriptions become unavailable',
    (t) async {
      await db.settingsDao.put(ProviderOptions.key(source.id), 'broken');
      final l = await mount(t);
      try {
        expect(find.text(l.providerOptionsDamaged), findsOneWidget);
        await key(t, 'provider-reset');
        await key(t, 'provider-confirm');
        expect(await saved(), isEmpty);
        await repo.remove(source.id);
        await t.pumpAndSettle();
        expect(find.text(l.subGone), findsOneWidget);
      } finally {
        await close(t);
      }
    },
  );

  test('unknown Windows versions cannot use mail fallback and unsafe links are rejected', () {
    expect(
      SubscriptionShare.supportedWindows('Windows 10 (Build 17762)'),
      isFalse,
    );
    expect(SubscriptionShare.supportedWindows('unknown'), isFalse);
    expect(
      SubscriptionShare.supportedWindows('Windows 10 (Build 17763)'),
      isTrue,
    );
    expect(
      SubscriptionShare.supportedWindows('Windows 11 (Build 26100)'),
      isTrue,
    );
    expect(SubscriptionShare.valid(_url), isTrue);
    for (final link in [
      null,
      '',
      'pvpnass://routing/off',
      'https://user@example.invalid/x',
      'https://example.invalid:0/',
      'https://example.invalid\r\nx',
      'https://example.invalid/ space',
    ]) {
      expect(SubscriptionShare.valid(link), isFalse);
    }
  });

  for (final matte in [false, true]) {
    testWidgets(
      'local link view closes on background and copies only on command, matte=$matte',
      (t) async {
        const channel = MethodChannel('pvpnass/private-display');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        final requested = <bool>[];
        messenger.setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'protect');
          requested.add(call.arguments as bool);
          return true;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        final l = await mount(t, view: _View.share, matte: matte, scale: 2);
        try {
          expect(secrets.reads, 0);
          expect(requested, isEmpty);
          await key(t, 'provider-share-view');
          expect(requested, [true]);
          expect(find.text(_url), findsOneWidget);
          expect(find.text(l.privateDisplayUnavailable), findsNothing);
          expect(sharing.copied, isNull);
          expect(sharing.sent, isNull);
          await key(t, 'provider-link-copy');
          expect(sharing.copied, _url);
          expect(find.text(l.copiedNotice), findsOneWidget);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          await t.pumpAndSettle();
          expect(find.text(_url), findsNothing);
          expect(requested, [true, false]);
          expect(t.takeException(), isNull);
        } finally {
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await close(t);
        }
      },
    );
  }

  testWidgets(
    'one-time access to the private URL expires and cannot copy a deleted source',
    (t) async {
      await db.settingsDao.put(SubscriptionHeaders.hideUrlKey(source.id), 'on');
      final l = await mount(t, view: _View.share, matte: true);
      try {
        expect(find.byKey(const Key('provider-share-view')), findsNothing);
        await key(t, 'provider-private-once');
        expect(secrets.reads, 0);
        await key(t, 'provider-share-view');
        expect(find.text(l.privateDisplayUnavailable), findsOneWidget);
        expect(find.text(_url), findsOneWidget);
        await t.pump(const Duration(minutes: 1));
        await t.pumpAndSettle();
        expect(find.text(_url), findsNothing);
        await key(t, 'start');
        expect(find.text(l.providerPrivateTitle), findsOneWidget);
        await key(t, 'provider-private-once');
        await key(t, 'provider-share-view');
        await repo.remove(source.id);
        await key(t, 'provider-link-copy');
        expect(sharing.copied, isNull);
        expect(sharing.sent, isNull);
        expect(find.text(l.providerLinkCopyFailed), findsOneWidget);
        await key(t, 'provider-link-close');
        expect(find.text(_url), findsNothing);
      } finally {
        await close(t);
      }
    },
  );

  testWidgets('hidden URL needs fresh consent and selecting an action', (
    t,
  ) async {
    await db.settingsDao.put(SubscriptionHeaders.hideUrlKey(source.id), 'on');
    final l = await mount(t, view: _View.share);
    try {
      expect(find.text(l.providerPrivateTitle), findsOneWidget);
      expect(find.textContaining('source.invalid'), findsNothing);
      expect(find.byKey(const Key('provider-share-send')), findsNothing);
      expect(find.byKey(const Key('provider-share-qr')), findsNothing);
      await key(t, 'provider-private-cancel');
      expect(secrets.reads, 0);
      expect(sharing.sent, isNull);
      await key(t, 'start');
      await key(t, 'provider-private-once');
      expect(secrets.reads, 0);
      await key(t, 'provider-share-send');
      expect(secrets.reads, 1);
      expect(sharing.sent, _url);
      await key(t, 'start');
      expect(find.text(l.providerPrivateTitle), findsOneWidget);
      await key(t, 'provider-private-cancel');
      expect(secrets.reads, 1);
    } finally {
      await close(t);
    }
  });

  testWidgets('new hide-url policy also protects already-open QR menus', (
    t,
  ) async {
    final l = await mount(t, view: _View.share, matte: true);
    try {
      await db.settingsDao.put(SubscriptionHeaders.hideUrlKey(source.id), 'on');
      await key(t, 'provider-share-qr');
      expect(sharing.bytes, isNull);
      expect(secrets.reads, 0);
      expect(find.text(l.providerOptionsShareNoUrl), findsOneWidget);
      await key(t, 'start');
      await key(t, 'provider-private-once');
      await key(t, 'provider-share-qr');
      expect(readQrImage(sharing.bytes!), _url);
      expect(find.byKey(const Key('provider-share-code')), findsOneWidget);
      expect(secrets.reads, 1);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await t.pumpAndSettle();
      expect(sharing.bytes!.every((b) => b == 0), isTrue);
    } finally {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await close(t);
    }
  });

  testWidgets('cancel and stale dialogs never read or forward the link', (
    t,
  ) async {
    final l = await mount(t, view: _View.share);
    try {
      expect(find.text(l.providerOptionsSharePrivacy), findsOneWidget);
      expect(find.textContaining('source.invalid'), findsNothing);
      expect(secrets.reads, 0);
      await key(t, 'provider-share-cancel');
      expect(secrets.reads, 0);
      await key(t, 'start');
      await repo.remove(source.id);
      await key(t, 'provider-share-send');
      expect(sharing.sent, isNull);
      expect(secrets.reads, 0);
      expect(find.text(l.providerOptionsShareNoUrl), findsOneWidget);
    } finally {
      await close(t);
    }
  });

  testWidgets(
    'explicit sharing uses only the chosen subscription URL, with no error details',
    (t) async {
      final l = await mount(t, view: _View.share, matte: true);
      try {
        await key(t, 'provider-share-send');
        expect(sharing.sent, _url);
        expect(secrets.reads, 1);
        expect(sharing.bytes, isNull);
        sharing.fails = true;
        await key(t, 'start');
        await key(t, 'provider-share-send');
        expect(find.text(l.providerOptionsShareFailed), findsOneWidget);
        expect(find.textContaining('source.invalid'), findsNothing);
      } finally {
        await close(t);
      }
    },
  );

  testWidgets(
    'offline QR round-trip and hiding on background, without a system share target',
    (t) async {
      sharing.supported = false;
      await mount(t, view: _View.share);
      try {
        expect(find.byKey(const Key('provider-share-send')), findsNothing);
        await key(t, 'provider-share-qr');
        expect(sharing.sent, isNull);
        expect(readQrImage(sharing.bytes!), _url);
        expect(find.byKey(const Key('provider-share-code')), findsOneWidget);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await t.pumpAndSettle();
        expect(find.byKey(const Key('provider-share-code')), findsNothing);
        expect(sharing.bytes!.every((b) => b == 0), isTrue);
      } finally {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await close(t);
      }
    },
  );
}
