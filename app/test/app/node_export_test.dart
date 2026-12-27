import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/sharing/pair_server.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';
import 'package:pvpnass/features/import/qr_image.dart';
import 'package:pvpnass/features/sharing/node_export.dart';
import 'package:pvpnass/features/subscriptions/provider_share.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';

const _server = 'socks://fixture.invalid:1080#Office';

class _Local extends SubscriptionShare {
  int copies = 0;
  int shares = 0;
  int qrs = 0;
  final exported = <String>[];
  void Function()? drawing;
  Uint8List? bytes;
  @override
  bool get available => true;
  @override
  Future<void> copy(String link) async {
    exported.add(link);
    copies++;
  }

  @override
  Future<void> share(String link) async {
    exported.add(link);
    shares++;
  }

  @override
  Future<Uint8List> qr(String link) async {
    exported.add(link);
    qrs++;
    drawing?.call();
    return bytes = drawQrImage(link);
  }
}

void main() {
  testWidgets('node export waits for consent, rechecks source and hides QR', (
    t,
  ) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    const guard = MethodChannel('pvpnass/private-display');
    final messenger = t.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(guard, (_) async => true);
    addTearDown(() => messenger.setMockMethodCallHandler(guard, null));
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final entry = PairServer.preview(_server)!.parsed.nodes.single;
    final id = await db.serverNodesDao.insert(NodeRows.toRow(entry));
    final row = (await db.serverNodesDao.byId(id))!;
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          studioProvider.overrideWithValue(auraStyle),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          theme: AppTheme.light(auraStyle),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(),
        ),
      ),
    );
    await t.pumpAndSettle();
    final ctx = t.element(find.byType(Scaffold));
    final local = _Local();
    Future<void> press(String id) async {
      final item = find.byKey(Key('node-export-$id'));
      expect(item, findsOneWidget);
      await t.ensureVisible(item);
      await t.pumpAndSettle();
      await t.tap(item);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }

    Future<void> start(NodeExport mode) =>
        exportNode(ctx, db, row, mode, sharing: local);
    for (final mode in [NodeExport.copy, NodeExport.share, NodeExport.qr]) {
      final pending = start(mode);
      await t.pumpAndSettle();
      expect(find.textContaining('fixture.invalid'), findsNothing);
      await press('cancel');
      await pending;
    }
    expect((local.copies, local.shares, local.qrs), (0, 0, 0));
    for (final mode in [NodeExport.copy, NodeExport.share]) {
      final pending = start(mode);
      await t.pumpAndSettle();
      await press('confirm');
      await pending;
    }
    expect((local.copies, local.shares), (1, 1));
    final pending = start(NodeExport.qr);
    await t.pumpAndSettle();
    await press('confirm');
    expect(local.qrs, 1);
    expect(find.byKey(const Key('provider-share-code')), findsOneWidget);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    await pending;
    expect(find.byKey(const Key('provider-share-code')), findsNothing);
    expect(local.bytes, everyElement(0));
    local.drawing = () {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    };
    final interrupted = start(NodeExport.qr);
    await t.pumpAndSettle();
    await press('confirm');
    await interrupted;
    expect(find.byKey(const Key('provider-share-code')), findsNothing);
    expect(local.bytes, everyElement(0));
    final nested = showDialog<void>(
      context: ctx,
      builder: (context) => ExpiringNodeView(
        child: Center(
          child: FilledButton(
            key: const Key('node-export-preview'),
            onPressed: () => exportNode(
              context,
              db,
              row,
              NodeExport.copy,
              copyText: 'prepared',
              sharing: local,
            ),
            child: const Text('Preview'),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await press('preview');
    expect(find.byKey(const Key('node-export-confirm')), findsOneWidget);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await nested;
    expect(find.byKey(const Key('node-export-confirm')), findsNothing);
    expect(find.byKey(const Key('node-export-preview')), findsNothing);
    expect(local.copies, 1);
    final expired = start(NodeExport.share);
    await t.pumpAndSettle();
    await t.pump(const Duration(minutes: 2));
    await t.pumpAndSettle();
    await expired;
    expect(local.shares, 1);
    final stale = start(NodeExport.copy);
    await t.pumpAndSettle();
    await (db.update(db.serverNodes)..where((n) => n.id.equals(id))).write(
      const ServerNodesCompanion(
        rawSource: Value('socks://other.invalid:1080'),
      ),
    );
    await press('confirm');
    await stale;
    expect(local.copies, 1);
    expect(local.exported, [_server, _server, _server, _server]);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
  });
}
