import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/features/settings/android_vpn_protection.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

void main() {
  for (final language in ['ru', 'en']) {
    testWidgets(
      'Android VPN protection is read-only and refreshed ($language)',
      (tester) async {
        final calls = <String>[];
        var opens = 0;
        Map<String, bool>? reply;
        final messenger = tester.binding.defaultBinaryMessenger
          ..setMockMethodCallHandler(AndroidVpnEngine.channel, (call) async {
            calls.add(call.method);
            return reply;
          });
        addTearDown(
          () => messenger.setMockMethodCallHandler(
            AndroidVpnEngine.channel,
            null,
          ),
        );
        final l = await AppLocalizations.delegate.load(Locale(language));
        Future<void> show({required bool connected}) async {
          await tester.pumpWidget(
            MaterialApp(
              locale: Locale(language),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SizedBox(
                  width: 320,
                  child: AndroidVpnProtectionTile(
                    connected: connected,
                    onTap: () => opens++,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        Future<void> resume() async {
          (tester.state<State<AndroidVpnProtectionTile>>(
            find.byType(AndroidVpnProtectionTile),
          ) as WidgetsBindingObserver).didChangeAppLifecycleState(
            AppLifecycleState.resumed,
          );
          await tester.pumpAndSettle();
        }

        await show(connected: false);
        expect(find.text(l.androidProtectionUnknown), findsOneWidget);
        expect(calls, isEmpty);
        await tester.tap(find.text(l.sysVpn));
        expect(opens, 1);
        await show(connected: true);
        expect(find.text(l.androidProtectionUnknown), findsOneWidget);
        reply = {'alwaysOn': false, 'lockdown': false};
        await resume();
        expect(find.text(l.androidProtectionOff), findsOneWidget);
        reply = {'alwaysOn': true, 'lockdown': false};
        await resume();
        expect(find.text(l.androidProtectionAlways), findsOneWidget);
        reply = {'alwaysOn': true, 'lockdown': true};
        await resume();
        expect(find.textContaining(l.androidProtectionLocked), findsOneWidget);
        expect(find.textContaining(l.androidProtectionWarning), findsOneWidget);
        await show(connected: false);
        expect(find.text(l.androidProtectionUnknown), findsOneWidget);
        expect(find.textContaining(l.androidProtectionLocked), findsNothing);
        reply = {'lockdown': true};
        await show(connected: true);
        expect(find.text(l.androidProtectionUnknown), findsOneWidget);
        expect(calls, List<String>.filled(5, 'vpnProtection'));
        expect(opens, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
