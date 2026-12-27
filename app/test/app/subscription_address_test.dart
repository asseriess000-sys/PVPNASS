import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/vpn/fake_vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/subscriptions/subscriptions_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

import '../support/subscription_replacement.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ReplacementFixture fx;
  late FakeVpnEngine engine;
  final protected = <bool>[];
  const channel = MethodChannel('pvpnass/private-display');
  final bridge =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  var available = true;
  setUp(() async {
    fx = ReplacementFixture();
    addTearDown(fx.db.close);
    await fx.setup();
    engine = FakeVpnEngine();
    await fx.db.settingsDao.put('ui.motion', 'off');
    await fx.db.settingsDao.put('ui.season', 'off');
    protected.clear();
    available = true;
    bridge.setMockMethodCallHandler(channel, (call) async {
      protected.add(call.arguments as bool);
      return available;
    });
    addTearDown(() => bridge.setMockMethodCallHandler(channel, null));
  });

  Finder by(String key) => find.byKey(Key(key));
  Future<void> tap(WidgetTester t, String key) async {
    final item = by(key);
    await t.ensureVisible(item);
    await t.pumpAndSettle();
    await t.tap(item);
    if (key == 'replace-check') {
      // Тело подставного ответа — обычный поток Dart. Дадим ему завершиться
      // вне синтетических часов Flutter, прежде чем ждать конца анимации.
      for (var turn = 0; turn < 4; turn++) {
        await t.pump(const Duration(milliseconds: 20));
        await t.runAsync(() => Future<void>.delayed(Duration.zero));
      }
    }
    await t.pumpAndSettle();
  }

  Future<AppLocalizations> open(
    WidgetTester t, {
    bool matte = false,
    bool wide = false,
  }) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = wide ? const Size(720, 1260) : const Size(320, 568);
    addTearDown(t.view.reset);
    final locale = Locale(matte ? 'en' : 'ru');
    final l = await AppLocalizations.delegate.load(locale);
    final style = {...auraStyle, 'card': matte ? 'matte' : 'liquid'};
    final theme = matte ? AppTheme.light(style) : AppTheme.dark(style);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(fx.db),
          subscriptionRepositoryProvider.overrideWithValue(fx.repo),
          vpnEngineProvider.overrideWithValue(engine),
          studioProvider.overrideWithValue(style),
        ],
        child: MaterialApp(
          locale: locale,
          theme: theme.copyWith(
            platform: matte ? TargetPlatform.windows : TargetPlatform.android,
          ),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, body) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(wide ? 1 : 2)),
            child: body!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                key: const Key('card'),
                onPressed: () async {
                  await showSubscriptionAction(context, [
                    fx.source,
                  ], removing: false);
                },
                child: Text(l.subDetails),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, 'card');
    await tap(t, 'subscription-replace');
    return l;
  }

  void scenario(String name, Future<void> Function(WidgetTester) run) {
    testWidgets(name, (t) async {
      try {
        await run(t);
        expect(t.takeException(), isNull);
      } finally {
        engine.dispose();
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(Duration.zero);
      }
    });
  }

  for (final matte in [false, true]) {
    scenario(
      'protected replacement, keyboard at 320 x 568 with 200% text, matte=$matte',
      (t) async {
        final l = await open(t, matte: matte);
        expect(find.byType(SurfaceAlert), findsOneWidget);
        expect(find.byType(Frost), findsWidgets);
        expect(protected, [true]);
        expect(fx.requests, isEmpty);
        expect(find.textContaining('previous.invalid'), findsNothing);
        final input = by('replace-url');
        final field = t.widget<TextField>(input);
        expect(field.controller!.text, isEmpty);
        expect(field.enableSuggestions, isFalse);
        expect(field.enableIMEPersonalizedLearning, isFalse);
        expect(field.obscureText, isTrue);
        await t.ensureVisible(input);
        await t.enterText(input, 'http://other.invalid/demo');
        t.view.viewInsets = const FakeViewPadding(bottom: 246);
        await t.pumpAndSettle();
        expect(find.text(l.replaceInvalid), findsOneWidget);
        expect(t.widget<FilledButton>(by('replace-check')).onPressed, isNull);
        await t.enterText(input, ReplacementFixture.fresh);
        await t.pumpAndSettle();
        expect(find.text(l.replaceHost('changed.invalid')), findsOneWidget);
        expect(find.text(l.replaceHwid), findsOneWidget);
        expect(fx.requests, isEmpty);
        t.view.resetViewInsets();
        await t.pumpAndSettle();
        await tap(t, 'replace-check');
        expect(fx.requests, hasLength(1));
        expect(find.text(l.replaceSummary(1, 1, 1)), findsOneWidget);
        expect(find.textContaining('sample='), findsNothing);
        expect(await fx.repo.urlOf(fx.source.id), ReplacementFixture.old);
        await tap(t, 'replace-apply');
        expect(protected, [true, false]);
        expect(fx.requests, hasLength(1));
        expect(await fx.repo.urlOf(fx.source.id), ReplacementFixture.fresh);
        expect(by('subscription-details'), findsNothing);
        expect(find.text(l.replaceDone), findsOneWidget);
        expect(find.text(l.subGone), findsNothing);
      },
    );
  }

  scenario('system protection warning and cancellation after preview', (
    t,
  ) async {
    available = false;
    final l = await open(t, wide: true);
    expect(find.text(l.privateDisplayUnavailable), findsOneWidget);
    await t.enterText(by('replace-url'), ReplacementFixture.fresh);
    await t.pumpAndSettle();
    await tap(t, 'replace-check');
    await tap(t, 'replace-cancel');
    expect(await fx.repo.urlOf(fx.source.id), ReplacementFixture.old);
    expect(by('subscription-details'), findsOneWidget);
    expect(protected, [true, false]);
    fx.start().cancel();
  });

  scenario('fake VPN start cancels the preview and blocks new requests', (
    t,
  ) async {
    final l = await open(t, wide: true);
    await t.enterText(by('replace-url'), ReplacementFixture.fresh);
    await t.pumpAndSettle();
    await tap(t, 'replace-check');
    engine.connect(1);
    await t.pumpAndSettle();
    expect(find.text(l.replaceIdle), findsOneWidget);
    expect(by('replace-apply'), findsNothing);
    expect(by('replace-check'), findsNothing);
    engine.disconnect();
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(by('replace-apply'), findsNothing);
    expect(find.text(l.replaceInterrupted), findsOneWidget);
    expect(await fx.repo.urlOf(fx.source.id), ReplacementFixture.old);
    expect(fx.requests, hasLength(1));
  });

  scenario(
    'back during loading releases the source without accepting a late response',
    (t) async {
      await open(t, wide: true);
      final pending = Completer<void>();
      fx.pending = () => pending.future;
      await t.enterText(by('replace-url'), ReplacementFixture.fresh);
      await t.pumpAndSettle();
      await t.tap(by('replace-check'));
      await t.pump(const Duration(milliseconds: 20));
      await t.pump(const Duration(milliseconds: 20));
      expect(fx.requests, hasLength(1));
      await t.binding.handlePopRoute();
      await t.pump();
      pending.complete();
      await t.pumpAndSettle();
      expect(await fx.repo.urlOf(fx.source.id), ReplacementFixture.old);
      expect(by('replace-apply'), findsNothing);
      expect(protected, [true, false]);
      fx.start().cancel();
    },
  );
}
