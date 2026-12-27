import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/sharing/android_pair.dart';
import 'package:pvpnass/data/sharing/pair_invite.dart';
import 'package:pvpnass/features/import/qr_image.dart';
import 'package:pvpnass/features/sharing/pair_dialog.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

const _link = 'https://example.invalid/import';
const _server = 'socks://fixture.invalid:1080#Office';
PairInvite _invite(PairKind kind) => PairInvite.create(
  PairNetwork.parse(const {
    'ip': '192.168.10.11',
    'prefix': 24,
    'id': 4,
    'tv': true,
  }),
  55010,
  now: DateTime.now(),
  kind: kind,
);

class _Client implements PairReceiver, PairSender {
  _Client([PairKind kind = PairKind.subscription]) : invite = _invite(kind);
  @override
  final PairInvite invite;
  @override
  PairProblem? issue;
  final done = Completer<String?>();
  @override
  Future<String?> get result => done.future;
  bool closed = false;
  bool sent = false;
  @override
  void close() {
    closed = true;
    if (!done.isCompleted) done.complete();
    invite.dispose();
  }

  @override
  Future<void> send(String link) async {
    expect(link, invite.kind == PairKind.server ? _server : _link);
    sent = true;
  }
}

void main() {
  for (final tv in [true, false]) {
    testWidgets('pair code, close and explicit confirmation tv=$tv', (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = tv ? const Size(960, 540) : const Size(320, 568);
      addTearDown(t.view.reset);
      const channel = MethodChannel('pvpnass/private-display');
      final messenger = t.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(channel, (_) async => true);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final style = {...auraStyle, if (tv) 'card': 'matte'};
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            studioProvider.overrideWithValue(style),
            optionProvider('ui.glass')
                .overrideWith((_) => Stream.value('high')),
          ],
          child: MaterialApp(
            locale: Locale(tv ? 'en' : 'ru'),
            theme: tv ? AppTheme.light(style) : AppTheme.dark(style),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(tv ? 1 : 2)),
              child: child!,
            ),
            home: const Scaffold(),
          ),
        ),
      );
      await t.pumpAndSettle();
      final ctx = t.element(find.byType(Scaffold));
      Future<void> press(String id) async {
        final target = find.byKey(Key(id));
        expect(target, findsOneWidget, reason: id);
        await t.ensureVisible(target);
        await t.pumpAndSettle();
        await t.tap(target);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }

      final first = _Client();
      var requests = 0;
      final received = receiveFromPhone(
        ctx,
        open: (cancelled) async {
          expect(cancelled(), isFalse);
          requests++;
          return first;
        },
        render: (text) async => drawQrImage(text),
      );
      await t.pumpAndSettle();
      expect(requests, 0);
      expect(find.byKey(const Key('pair-server-mode')), findsNothing);
      await press('pair-open');
      expect(requests, 1);
      expect(find.byKey(const Key('pair-qr')), findsOneWidget);
      if (tv) {
        first.done.complete(_link);
      } else {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      }
      await t.pumpAndSettle();
      expect(await received, tv ? _link : null);
      expect(first.closed, isTrue);
      for (final allow in [false, true]) {
        final other = _Client();
        var loads = 0;
        final result = confirmPairTransfer(ctx, other.invite, other, () async {
          loads++;
          return _link;
        });
        await t.pumpAndSettle();
        expect(loads, 0);
        await press(allow ? 'pair-confirm' : 'pair-cancel');
        expect(await result, allow ? true : null);
        expect(other.closed, isTrue);
        expect(other.sent, allow);
        expect(loads, allow ? 1 : 0);
      }
      final receiver = _Client(PairKind.server);
      final receivedNode = receiveFromPhone(
        ctx,
        open: (_) async => fail('unexpected subscription mode'),
        openServer: (cancelled) async {
          expect(cancelled(), isFalse);
          requests++;
          return receiver;
        },
        render: (text) async => drawQrImage(text),
      );
      await t.pumpAndSettle();
      await press('pair-server-mode');
      expect(requests, 1);
      await press('pair-open');
      expect(requests, 2);
      expect(find.byKey(const Key('pair-qr')), findsOneWidget);
      receiver.done.complete(_server);
      await t.pumpAndSettle();
      expect(await receivedNode, _server);
      expect(receiver.closed, isTrue);
      for (final allow in [false, true]) {
        final sender = _Client(PairKind.server);
        var loads = 0;
        final result = confirmPairTransfer(
          ctx,
          sender.invite,
          sender,
          () async {
            loads++;
            return _server;
          },
        );
        await t.pumpAndSettle();
        expect(loads, 0);
        expect(find.textContaining('fixture.invalid'), findsNothing);
        await press(allow ? 'pair-confirm' : 'pair-cancel');
        expect(await result, allow ? true : null);
        expect(sender.closed, isTrue);
        expect(sender.sent, allow);
        expect(loads, allow ? 1 : 0);
      }
      messenger.setMockMethodCallHandler(channel, (_) async => false);
      final blocked = receiveFromPhone(
        ctx,
        open: (_) async => fail('unprotected subscription receiver'),
        openServer: (_) async => fail('unprotected server receiver'),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('pair-open')), findsNothing);
      expect(find.byKey(const Key('pair-server-mode')), findsNothing);
      await press('pair-cancel');
      expect(await blocked, isNull);
      final blockedSender = _Client(PairKind.server);
      final denied = confirmPairTransfer(
        ctx,
        blockedSender.invite,
        blockedSender,
        () async => fail('unprotected source read'),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('pair-confirm')), findsNothing);
      await press('pair-cancel');
      expect(await denied, isNull);
      expect(blockedSender.sent, isFalse);
      expect(blockedSender.closed, isTrue);
    });
  }
}
