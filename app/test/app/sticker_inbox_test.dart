import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/features/home/sticker_inbox.dart';
import 'package:pvpnass/features/home/sticker_picker.dart';
import 'package:pvpnass/features/home/theme_studio.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';

const _channel = MethodChannel('pvpnass/sticker-share');

class _Harness {
  _Harness(this.tester);
  final WidgetTester tester;
  final db = AppDatabase(NativeDatabase.memory());
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  Map<String, Object>? slot;
  int reads = 0;
  int queued = 0;
  int loads = 0;
  bool unlocked = true;
  Future<void> queue = Future.value();
  late final BuildContext context;
  late final StickerInbox inbox;

  Map<String, String> link(String name) => {
    'mime': 'text/plain',
    'url': 'https://t.me/addstickers/$name',
  };

  Future<void> start() async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(700, 1500);
    addTearDown(tester.view.reset);
    await db.settingsDao.put('ui.motion', 'off');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          studioProvider.overrideWithValue({...auraStyle, 'blur': 'off'}),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(auraStyle),
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SizedBox(key: ValueKey('shell')),
        ),
      ),
    );
    context = tester.element(find.byKey(const ValueKey('shell')));
    messenger.setMockMethodCallHandler(_channel, (call) async {
      if (call.method != 'take') throw MissingPluginException();
      reads++;
      final item = slot;
      slot = null;
      return item;
    });
    inbox = StickerInbox(
      context: context,
      unlocked: () => unlocked,
      enqueue: (job) {
        queued++;
        queue = queue.then((_) => job());
      },
      load: () async {
        loads++;
      },
    )..open();
    await frames();
  }

  Future<void> signal(Map<String, Object> item) async {
    slot = item;
    await messenger.handlePlatformMessage(
      _channel.name,
      _channel.codec.encodeMethodCall(const MethodCall('ready')),
      null,
    );
  }

  Future<void> frames() async {
    for (var n = 0; n < 7; n++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> pick([Map<String, String>? chosen]) async {
    final picker = tester.element(find.byType(StickerPicker));
    Navigator.pop(picker, chosen);
    await frames();
  }

  Future<void> close() async {
    inbox.close();
    messenger.setMockMethodCallHandler(_channel, null);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  }
}

void main() {
  testWidgets(
    'Cold SEND and a burst of new shares use one picker and keep the open draft',
    (tester) async {
      final h = _Harness(tester);
      h.slot = h.link('First');
      await h.start();
      try {
        final picker = find.byType(StickerPicker, skipOffstage: false);
        expect(h.reads, 1);
        expect(picker, findsOneWidget);
        expect(
          tester.widget<StickerPicker>(picker).initial,
          endsWith('/First'),
        );
        for (var i = 0; i < 100; i++) {
          await h.signal(h.link('Next_$i'));
        }
        await h.frames();
        expect(picker, findsOneWidget);
        expect(h.reads, 1);
        expect(h.queued, 2);
        await h.pick({'off': ''});
        expect(h.reads, 2);
        expect(
          tester.widget<StickerPicker>(picker).initial,
          endsWith('/Next_99'),
        );
        final studio = find.byType(ThemeStudio, skipOffstage: false);
        final state = tester.state(studio);
        await h.pick({'on': ''});
        expect(tester.state(studio), same(state));
        final draft = tester
            .widget<PowerEffect>(find.byType(PowerEffect).first)
            .preview!;
        expect(draft.keys, containsAll(['off', 'on']));
        expect(draft['blur'], 'off');
        await h.signal(h.link('Cancelled'));
        await h.frames();
        await h.pick();
        expect(tester.state(studio), same(state));
        expect(picker, findsNothing);
      } finally {
        await h.close();
      }
    },
  );

  testWidgets(
    'Manual picker delays the take and an expired or stale share does not reopen it',
    (tester) async {
      final h = _Harness(tester);
      await h.start();
      try {
        final manual = chooseStickers(h.context);
        await h.frames();
        expect(find.byType(StickerPicker), findsOneWidget);
        await h.signal(h.link('Waiting'));
        await h.frames();
        expect(h.reads, 1);
        expect(await chooseStickers(h.context), isNull);
        h.slot = null; // Android onStop or expiry
        await h.pick();
        expect(await manual, isNull);
        expect(h.reads, 2);
        expect(find.byType(StickerPicker), findsNothing);
        await h.signal(h.link('AfterClose'));
        h.inbox.close();
        await h.frames();
        expect(h.reads, 2);
        expect(find.byType(StickerPicker), findsNothing);
      } finally {
        await h.close();
      }
    },
  );

  testWidgets(
    'Onboarding, unrelated text, missing media and oversize transfers are ignored',
    (tester) async {
      final h = _Harness(tester)..unlocked = false;
      h.slot = h.link('Hidden');
      await h.start();
      try {
        expect(h.loads, 1);
        expect(h.slot, isNull);
        expect(find.byType(StickerPicker), findsNothing);
        h.unlocked = true;
        for (final item in <Map<String, Object>>[
          {'mime': 'text/plain', 'url': 'word'},
          {'mime': 'text/plain', 'url': 'https://t.me/addstickers/foo?bad=1'},
          {'mime': 'image/jpeg', 'bytes': Uint8List(20)},
          {'mime': 'image/png', 'bytes': Uint8List(0)},
          {'mime': 'video/webm', 'bytes': Uint8List(2 * 1024 * 1024 + 1)},
        ]) {
          await h.signal(item);
          await h.frames();
          expect(find.byType(StickerPicker), findsNothing);
        }
      } finally {
        await h.close();
      }
    },
  );
}
