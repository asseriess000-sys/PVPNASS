import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/features/settings/selectors.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';

class _Files extends SelectorFiles {
  const _Files(this.bytes);
  final List<int> bytes;

  @override
  Future<List<SelectorDraft>?> pick() async => SelectorDraft.decode(bytes);
}

void main() {
  final sample = [
    SiteSelector.parse(
      'https://private.invalid/token',
      976142,
      'full:demo.test 192.0.2.0/24',
      enabled: false,
    ),
    SiteSelector.parse(
      'Other',
      null,
      'blocked.test',
      action: SelectorAction.block,
    ),
    SiteSelector.parse(
      'Local',
      null,
      'geoip:private',
      action: SelectorAction.direct,
    ),
    SiteSelector.parse(
      'Main',
      null,
      'example.org',
      action: SelectorAction.primary,
    ),
  ];

  test(
    'portable rules omit free text and all server IDs and require new bindings',
    () {
      final bytes = SelectorDraft.encode(sample);
      final text = utf8.decode(bytes);
      for (final secret in [
        '976142',
        'token',
        'https://',
        'private.invalid',
        'Main',
        'target',
      ]) {
        expect(text, isNot(contains(secret)));
      }
      final rules = SelectorDraft.decode(bytes);
      expect(rules.map((e) => e.action), sample.map((e) => e.action));
      expect(rules.map((e) => e.entries), sample.map((e) => e.entries));
      expect(rules.first.target, isNull);
      expect(rules.first.enabled, isFalse);
      expect(() => rules.first.bind('Imported', null), throwsFormatException);
      expect(rules.first.bind('Imported', 2).target, 2);
      expect(rules[1].bind('Second', null).action, SelectorAction.block);
      expect(() => rules[1].bind('Second', 3), throwsFormatException);
    },
  );

  test(
    'reject malformed, duplicate and foreign fields and enforce streamed size',
    () async {
      final text = utf8.decode(SelectorDraft.encode(sample));
      for (final bad in [
        text.replaceFirst('"version":1', '"version":2'),
        text.replaceFirst('"action":', '"target":1,"action":'),
        text.replaceFirst('"action":', '"action":"direct","action":'),
        text.replaceFirst('"server"', '"unknown"'),
        text.replaceFirst('blocked.test', 'https://user.invalid/token'),
        text.replaceFirst('false', '1'),
        text.replaceFirst('pvpnass.selectors', 'pvpnass.settings'),
        '{"format":"pvpnass.selectors","version":1,"groups":[]}',
      ]) {
        expect(
          () => SelectorDraft.decode(utf8.encode(bad)),
          throwsFormatException,
        );
      }
      expect(() => SelectorDraft.decode([255, 254]), throwsFormatException);
      expect(
        () => SelectorDraft.encode(List.filled(25, sample.first)),
        throwsFormatException,
      );
      await expectLater(
        SelectorFiles.read(
          Stream.fromIterable([
            Uint8List(SelectorDraft.maxBytes),
            [1],
          ]),
        ),
        throwsFormatException,
      );
      final rules = await SelectorFiles.read(
        Stream.fromIterable([
          utf8.encode(text.substring(0, 4)),
          utf8.encode(text.substring(4)),
        ]),
      );
      expect(rules.length, sample.length);
    },
  );

  test('local snapshots stay independent and stale replacements leave active groups untouched', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final raw = SiteSelector.encode(sample);
    await db.settingsDao.put(SiteSelector.key, raw);
    Future<Map<String, String>> saved() async =>
        SelectorProfiles.read(await db.settingsDao.get(SelectorProfiles.key));
    await SelectorProfiles.put(db, 'Work', sample, previous: null);
    await SelectorProfiles.put(
      db,
      'Home',
      sample.skip(1).toList(),
      previous: null,
    );
    expect((await saved()).keys, ['Work', 'Home']);
    expect((await saved())['Work'], raw);
    await expectLater(
      SelectorProfiles.put(db, 'Work', [sample[2]], previous: null),
      throwsFormatException,
    );
    await SelectorProfiles.put(db, 'Work', [sample[2]], previous: raw);
    await SelectorProfiles.put(
      db,
      'Work',
      null,
      previous: (await saved())['Work'],
    );
    expect((await saved()).keys, ['Home']);
    await expectLater(
      SelectorProfiles.apply(db, sample, raw, {}),
      throwsFormatException,
    );
    await expectLater(
      SelectorProfiles.apply(db, [sample[1]], null, {}),
      throwsFormatException,
    );
    expect(await db.settingsDao.get(SiteSelector.key), raw);
    await SelectorProfiles.apply(db, [sample[1]], raw, {});
    expect(
      await db.settingsDao.get(SiteSelector.key),
      SiteSelector.encode([sample[1]]),
    );
  });

  testWidgets(
    'review requires a server selection, then confirmation before replacing',
    (t) async {
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(540, 1024);
      addTearDown(t.view.reset);
      final db = AppDatabase(NativeDatabase.memory());
      try {
        final previous = SiteSelector.encode([sample[2]]);
        await db.settingsDao.put(SiteSelector.key, previous);
        await db.settingsDao.put('ui.motion', 'off');
        final id = await db.serverNodesDao.insert(
          ServerNodesCompanion.insert(
            stableKey: 'fixture',
            name: 'South',
            protocol: 'socks',
            address: 'demo.test',
            port: 1080,
            rawSource: 'socks://demo.test:1080',
          ),
        );
        final server = (await db.serverNodesDao.byId(id))!;
        const locale = Locale('en');
        final l = await AppLocalizations.delegate.load(locale);
        await t.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              locale: locale,
              theme: AppTheme.dark(),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SelectorProfilesPage(
                          current: previous,
                          servers: {id: server},
                          providerRules: true,
                          files: _Files(
                            SelectorDraft.encode(sample.take(2).toList()),
                          ),
                        ),
                      ),
                    ),
                    child: Text(l.selProfiles),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        Future<void> tap(Finder f) async {
          await t.ensureVisible(f);
          await t.pumpAndSettle();
          await t.tap(f);
          await t.pumpAndSettle();
        }

        await tap(find.text(l.selProfiles));
        await tap(find.text(l.selSaveSet));
        expect(find.byType(LinearProgressIndicator), findsNothing);
        await t.enterText(find.byType(TextFormField), 'Work');
        await tap(find.text(l.saveAction));
        expect(find.text('Work'), findsOneWidget);
        await tap(find.text(l.prefsImport));
        expect(find.text(l.selDormant), findsOneWidget);
        final apply = find.byKey(const Key('apply-selector-profile'));
        expect(t.widget<FilledButton>(apply).onPressed, isNull);
        await tap(find.byKey(const ValueKey('binding-0')));
        await tap(
          find.ancestor(
            of: find.text('South'),
            matching: find.byType(CheckedPopupMenuItem<int>),
          ),
        );
        await tap(apply);
        expect(find.text(l.selReplace), findsOneWidget);
        await tap(
          find.text(
            MaterialLocalizations.of(t.element(find.text(l.selReplace)))
                .cancelButtonLabel,
          ),
        );
        expect(await db.settingsDao.get(SiteSelector.key), previous);
        await tap(apply);
        await tap(find.text(l.selApply).last);
        final result = SiteSelector.decode(
          await db.settingsDao.get(SiteSelector.key),
        );
        expect(result.first.target, id);
        expect(result.first.enabled, isFalse);
        expect(result.last.action, SelectorAction.block);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(Duration.zero);
        await db.close();
      }
    },
  );
}
