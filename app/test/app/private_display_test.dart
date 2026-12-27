import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';

void main() {
  const channel = MethodChannel('pvpnass/private-display');
  final calls = <bool>[];
  late Future<bool> Function(bool) respond;
  late TestDefaultBinaryMessenger messenger;

  setUp(() {
    calls.clear();
    respond = (_) async => true;
    messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(channel, (call) async {
            expect(call.method, 'protect');
            expect(call.arguments, isA<bool>());
            final value = call.arguments as bool;
            calls.add(value);
            return await respond(value);
          });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Widget sample() {
    Future<void> open(BuildContext context, int depth) async {
      await showPrivateDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (PrivateDisplay.unavailable(ctx)) const Text('warning'),
              Text('content $depth'),
              TextButton(
                key: Key('deeper-$depth'),
                onPressed: () => open(ctx, depth + 1),
                child: const Text('Next'),
              ),
              TextButton(
                key: Key('close-$depth'),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      );
    }

    return MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (ctx) => TextButton(
            key: const Key('start'),
            onPressed: () => open(ctx, 1),
            child: const Text('Open'),
          ),
        ),
      ),
    );
  }

  Future<void> tap(WidgetTester t, String key) async {
    await t.tap(find.byKey(Key(key)));
    await t.pumpAndSettle();
  }

  testWidgets(
    'one private interval includes nested routes and exit animations',
    (t) async {
      await t.pumpWidget(sample());
      expect(calls, isEmpty);
      await tap(t, 'start');
      expect(calls, [true]);
      expect(find.text('warning'), findsNothing);
      await tap(t, 'deeper-1');
      expect(find.text('content 2'), findsOneWidget);
      expect(calls, [true]);
      await tap(t, 'close-2');
      expect(calls, [true]);
      await t.tap(find.byKey(const Key('close-1')));
      await t.pump();
      expect(calls, [true]);
      await t.pumpAndSettle();
      expect(calls, [true, false]);
      await tap(t, 'start');
      await tap(t, 'close-1');
      expect(calls, [true, false, true, false]);
    },
  );

  testWidgets('no protected content is drawn before the native response', (
    t,
  ) async {
    final ack = Completer<bool>();
    respond = (enabled) async => !enabled || await ack.future;
    await t.pumpWidget(sample());
    await t.tap(find.byKey(const Key('start')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    expect(calls, [true]);
    expect(find.text('content 1'), findsNothing);
    ack.complete(true);
    await t.pumpAndSettle();
    expect(find.text('content 1'), findsOneWidget);
    await tap(t, 'close-1');
    expect(calls, [true, false]);
  });

  testWidgets(
    'explicit refusal warns once and the next protected window retries',
    (t) async {
      respond = (_) async => false;
      await t.pumpWidget(sample());
      await tap(t, 'start');
      expect(find.text('warning'), findsOneWidget);
      expect(find.text('content 1'), findsOneWidget);
      await tap(t, 'close-1');
      expect(calls, [true, false]);
      respond = (_) async => true;
      await tap(t, 'start');
      expect(find.text('warning'), findsNothing);
      await tap(t, 'close-1');
      expect(calls, [true, false, true, false]);
    },
  );

  testWidgets(
    'time-out and platform failure keep the explicit action available',
    (t) async {
      final ack = Completer<bool>();
      respond = (enabled) async => !enabled || await ack.future;
      await t.pumpWidget(sample());
      await tap(t, 'start');
      expect(find.text('warning'), findsOneWidget);
      expect(find.text('content 1'), findsOneWidget);
      ack.complete(true);
      await tap(t, 'close-1');
      expect(calls, [true, false]);
      respond = (enabled) async {
        if (enabled) throw PlatformException(code: 'unsupported');
        return true;
      };
      await tap(t, 'start');
      expect(find.text('warning'), findsOneWidget);
      await tap(t, 'close-1');
      expect(calls, [true, false, true, false]);
    },
  );

  testWidgets('a pending dialog can close without leaving protection active', (
    t,
  ) async {
    final ack = Completer<bool>();
    respond = (enabled) async => !enabled || await ack.future;
    await t.pumpWidget(sample());
    await t.tap(find.byKey(const Key('start')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 210));
    expect(calls, [true]);
    await t.pumpWidget(const SizedBox.shrink());
    ack.complete(true);
    await t.pumpAndSettle();
    expect(calls, [true, false]);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'only revealed fields are protected and a failed release retries once',
    (t) async {
      var failed = false;
      respond = (enabled) async {
        if (!enabled && !failed) {
          failed = true;
          return false;
        }
        return true;
      };
      Future<void> render(bool active) async {
        await t.pumpWidget(
          MaterialApp(
            home: PrivateDisplay(
              active: active,
              child: Text(active ? 'visible' : 'masked'),
            ),
          ),
        );
        await t.pumpAndSettle();
      }

      await render(false);
      expect(calls, isEmpty);
      await render(true);
      expect(find.text('visible'), findsOneWidget);
      expect(calls, [true]);
      await render(false);
      expect(find.text('visible'), findsNothing);
      expect(calls, [true, false, false]);
    },
  );
}
