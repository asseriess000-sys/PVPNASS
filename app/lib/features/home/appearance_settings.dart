import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';

class AppearanceSettings extends ConsumerWidget {
  const AppearanceSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final prefs = ref.watch(appPreferencesProvider);
    final controller = ref.read(appPreferencesProvider.notifier);
    final labelStyle = Theme.of(context).textTheme.labelLarge;

    return Padding(
      padding: const EdgeInsets.all(PvSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.settingsLanguage, style: labelStyle),
          const SizedBox(height: PvSpace.sm),
          SegmentedButton<LanguagePreference>(
            key: const Key('language-selector'),
            direction:
                MediaQuery.textScalerOf(context).scale(14) > 18 ||
                    MediaQuery.sizeOf(context).width < 500
                ? Axis.vertical
                : Axis.horizontal,
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: LanguagePreference.system,
                label: Text(l10n.languageSystem),
              ),
              ButtonSegment(
                value: LanguagePreference.russian,
                label: Text(l10n.languageRussian),
              ),
              ButtonSegment(
                value: LanguagePreference.english,
                label: Text(l10n.languageEnglish),
              ),
            ],
            selected: {prefs.language},
            onSelectionChanged: (s) => controller.setLanguage(s.single),
          ),
          const SizedBox(height: PvSpace.md),
          Text(l10n.settingsTheme, style: labelStyle),
          const SizedBox(height: PvSpace.sm),
          SegmentedButton<ThemePreference>(
            key: const Key('theme-selector'),
            direction:
                MediaQuery.textScalerOf(context).scale(14) > 18 ||
                    MediaQuery.sizeOf(context).width < 500
                ? Axis.vertical
                : Axis.horizontal,
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: ThemePreference.dark,
                label: Text(l10n.themeDark),
              ),
              ButtonSegment(
                value: ThemePreference.light,
                label: Text(l10n.themeLight),
              ),
              ButtonSegment(
                value: ThemePreference.system,
                label: Text(l10n.themeSystem),
              ),
            ],
            selected: {prefs.theme},
            onSelectionChanged: (s) => controller.setTheme(s.single),
          ),
        ],
      ),
    );
  }
}
