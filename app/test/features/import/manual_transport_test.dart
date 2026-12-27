import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/import/manual_transport.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/features/import/manual_profile.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

String _profile(bool udp) => jsonEncode({
  'remarks': 'local',
  'outbounds': [
    {
      'tag': 'proxy',
      'protocol': 'trojan',
      'settings': {
        'address': 'unit.invalid',
        'port': 443,
        'password': 'synthetic-data',
      },
      'streamSettings': {
        'network': udp ? 'kcp' : 'raw',
        'security': 'tls',
        'finalmask': {
          (udp ? 'udp' : 'tcp'): [
            if (udp)
              {
                'type': 'noise',
                'settings': {
                  'noise': [
                    {'rand': 1, 'delay': 0},
                  ],
                  'reset': 2,
                },
              }
            else
              {
                'type': 'fragment',
                'settings': {
                  'packets': 'tlshello',
                  'length': 1,
                  'delay': 0,
                  'maxSplit': 1,
                },
              },
          ],
        },
      },
    },
    {'tag': 'blocked', 'protocol': 'blackhole'},
  ],
  'routing': {
    'rules': [
      {'network': 'tcp,udp', 'outboundTag': 'blocked'},
    ],
  },
});

void main() {
  for (final udp in [false, true]) {
    testWidgets('only a manual JSON gets the transport editor, UDP $udp', (
      t,
    ) async {
      final raw = _profile(udp);
      final node =
          (ImportService.analyze(raw) as ImportNodes).parsed.nodes.single.node
              as XrayJsonNode;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 568);
      addTearDown(t.view.reset);
      final locale = Locale(udp ? 'ru' : 'en');
      final l = await AppLocalizations.delegate.load(locale);
      final style = {...auraStyle, 'card': udp ? 'matte' : 'liquid'};
      ServerNode? saved;
      ManualTransportChange? accepted;
      var copy = true;
      var local = true;
      await t.pumpWidget(
        ProviderScope(
          overrides: [studioProvider.overrideWithValue(style)],
          child: MaterialApp(
            locale: locale,
            theme: udp ? AppTheme.light(style) : AppTheme.dark(style),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, body) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.6)),
              child: body!,
            ),
            home: Builder(
              builder: (ctx) => Scaffold(
                body: TextButton(
                  key: const Key('start'),
                  onPressed: () async {
                    saved = await showManualServer(
                      ctx,
                      initial: node,
                      source: raw,
                      copy: copy,
                      onTransportConfirmed: local
                          ? (change) => accepted = change
                          : null,
                    );
                  },
                  child: const Text('Start'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      Finder findKey(String key) => find.byKey(Key(key));
      Future<void> tap(String key) async {
        final target = findKey(key);
        expect(target, findsOneWidget, reason: key);
        await t.ensureVisible(target);
        await t.pumpAndSettle();
        await t.tap(target);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }

      final field = udp ? 'transport-reset' : 'transport-maxSplit';
      Future<void> enter(String text) async {
        await t.ensureVisible(findKey(field));
        await t.pumpAndSettle();
        await t.enterText(findKey(field), text);
        await t.pumpAndSettle();
      }

      await tap('start');
      expect(findKey('manual-transport'), findsNothing);
      await tap('manual-cancel');
      local = false;
      copy = false;
      await tap('start');
      expect(findKey('manual-transport'), findsNothing);
      await tap('manual-cancel');
      local = true;
      await tap('start');
      await tap('manual-transport');
      expect(find.textContaining('synthetic-data'), findsNothing);
      await tap('transport-target-0');
      expect(
        t.widget<TextField>(findKey(field)).controller!.text,
        udp ? '2' : '1',
      );
      expect(findKey('manual-source-text'), findsNothing);
      await tap('transport-check');
      expect(find.text(l.manualTransportUnchanged), findsOneWidget);
      await enter('5-1');
      await tap('transport-check');
      expect(find.text(l.manualTransportInvalid), findsOneWidget);
      await tap('transport-cancel');
      expect(saved, isNull);
      expect(accepted, isNull);
      await tap('manual-transport');
      await tap('transport-target-0');
      expect(
        t.widget<TextField>(findKey(field)).controller!.text,
        udp ? '2' : '1',
      );
      await enter('3-4');
      await tap('transport-check');
      expect(find.textContaining('3-4'), findsOneWidget);
      expect(find.textContaining('synthetic-data'), findsNothing);
      expect(accepted, isNull);
      await tap('manual-back');
      expect(accepted, isNull);
      await tap('manual-transport');
      await tap('transport-target-0');
      await enter('3-4');
      await tap('transport-check');
      await tap('manual-confirm');
      expect(accepted, isNotNull);
      expect(
        (saved! as XrayJsonNode).config['routing'],
        node.config['routing'],
      );
      expect(
        saved!.rawSource,
        raw.replaceFirst(
          udp ? '"reset":2' : '"maxSplit":1',
          udp ? '"reset":"3-4"' : '"maxSplit":"3-4"',
        ),
      );
      expect(node.rawSource, raw);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(Duration.zero);
    });
  }
}
