import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

class _Quality extends QualityController {
  @override
  GlassQuality build() => GlassQuality.balanced;
}

void main() {
  for (final (platform, locale, screen, scale) in [
    (TargetPlatform.android, 'ru', const Size(320, 480), 2.0),
    (TargetPlatform.android, 'en', const Size(390, 844), 1.0),
    (TargetPlatform.linux, 'ru', const Size(1024, 800), 1.0),
    (TargetPlatform.windows, 'en', const Size(580, 430), 2.0),
  ]) {
    testWidgets('help is a separate, reversible action $platform $locale', (
      t,
    ) async {
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = screen;
      addTearDown(t.view.reset);
      final l = await AppLocalizations.delegate.load(Locale(locale));
      final title = l.useProfileRules;
      final hint = l.helpJsonAnswer;
      final label = locale == 'ru' ? 'Справка о «$title»' : 'Help with $title';
      var writes = 0;
      final phone = platform == TargetPlatform.android;
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            glassQualityProvider.overrideWith(_Quality.new),
            studioProvider.overrideWithValue(auraStyle),
          ],
          child: MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: (phone ? AppTheme.dark() : AppTheme.light()).copyWith(
              platform: platform,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: true,
                textScaler: TextScaler.linear(scale),
              ),
              child: child!,
            ),
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomRight,
                child: SizedBox(
                  width: 420,
                  child: OptionHelp(
                    title: title,
                    message: hint,
                    child: SwitchListTile(
                      value: true,
                      onChanged: (_) => writes++,
                      title: Text(title),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      try {
        await t.pumpAndSettle();
        final trigger = find.bySemanticsLabel(label);
        final help = find.byType(OptionHelpButton);
        final close = find.byKey(const Key('option-help-close'));
        expect(trigger, findsOneWidget);
        expect(t.getSize(help).shortestSide, greaterThanOrEqualTo(48));
        expect(find.text(hint), findsNothing);
        for (final escape in [false, true]) {
          if (escape) {
            final button = t.widget<IconButton>(
              find.descendant(of: help, matching: find.byType(IconButton)),
            );
            button.focusNode!.requestFocus();
            await t.pumpAndSettle();
            await t.sendKeyEvent(LogicalKeyboardKey.enter);
          } else {
            await t.tap(help);
          }
          await t.pumpAndSettle();
          expect(writes, 0);
          expect(find.text(hint), findsOneWidget);
          expect(close.hitTestable(), findsOneWidget);
          final body = find.byKey(const Key('option-help-surface'));
          final area = t.getRect(body);
          expect(area.left, greaterThanOrEqualTo(0));
          expect(area.right, lessThanOrEqualTo(screen.width));
          expect(area.top, greaterThanOrEqualTo(0));
          expect(area.bottom, lessThanOrEqualTo(screen.height));
          if (phone) {
            expect(area.bottom, closeTo(screen.height, 16));
          } else {
            expect(area.width, lessThanOrEqualTo(360));
            expect(area.right, closeTo(screen.width, 20));
          }
          if (escape) {
            await t.sendKeyEvent(LogicalKeyboardKey.escape);
          } else {
            await t.tap(close);
          }
          await t.pumpAndSettle();
          expect(find.text(hint), findsNothing);
          expect(writes, 0);
          expect(t.takeException(), isNull);
          expect(
            t
                .widget<IconButton>(
                  find.descendant(of: help, matching: find.byType(IconButton)),
                )
                .focusNode!
                .hasFocus,
            isTrue,
          );
        }
        if (phone) {
          // A field can leave the keyboard visible while the sheet opens.
          const inset = 180.0;
          t.view.viewInsets = const FakeViewPadding(bottom: inset);
          await t.pumpAndSettle();
          await t.tap(help);
          await t.pumpAndSettle();
          final sheet = find.byKey(const Key('option-help-surface'));
          expect(
            t.getRect(sheet).bottom,
            lessThanOrEqualTo(screen.height - inset),
          );
          expect(close.hitTestable(), findsOneWidget);
          await t.flingFrom(t.getCenter(close), Offset(0, screen.height), 1800);
          await t.pumpAndSettle();
          expect(sheet, findsNothing);
          expect(writes, 0);
          t.view.resetViewInsets();
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }
        await t.tap(find.byType(Switch));
        await t.pumpAndSettle();
        expect(writes, 1);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump();
      }
    });
  }
}
