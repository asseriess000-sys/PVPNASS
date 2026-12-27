import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/settings/appearance_storage.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/theme_studio.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/choice_strip.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class AppearanceSettings extends ConsumerWidget {
  const AppearanceSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final prefs = ref.watch(appPreferencesProvider);
    final controller = ref.read(appPreferencesProvider.notifier);
    final theme = Theme.of(context);
    final reduced = ref.watch(reduceTransparencyProvider);
    Widget heading(String label, String help) => OptionHelp(
      title: label,
      message: help,
      child: Semantics(
        header: true,
        child: Text(label, style: theme.textTheme.titleMedium),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading(l.settingsLanguage, l.appearanceLanguageHelp),
          ChoiceStrip<LanguagePreference>(
            key: const Key('language-selector'),
            selected: prefs.language,
            options: {
              LanguagePreference.system: l.languageSystem,
              LanguagePreference.russian: l.languageRussian,
              LanguagePreference.english: l.languageEnglish,
            },
            onChanged: controller.setLanguage,
          ),
          const SizedBox(height: PvSpace.sm),
          heading(l.settingsTheme, l.appearanceBrightnessHelp),
          ChoiceStrip<ThemePreference>(
            key: const Key('theme-selector'),
            selected: prefs.theme,
            options: {
              ThemePreference.dark: l.themeDark,
              ThemePreference.light: l.themeLight,
              ThemePreference.system: l.themeSystem,
              ThemePreference.scheduled: l.themeDayCycle,
            },
            onChanged: controller.setTheme,
          ),
          if (prefs.theme == ThemePreference.scheduled) const _DayTimes(),
          const SizedBox(height: PvSpace.md),
          OptionHelp(
            title: l.themeStudio,
            message: l.appearanceStudioHelp,
            child: FilledButton.icon(
              key: const Key('open-studio'),
              style: FilledButton.styleFrom(
                shape: const StadiumBorder(),
                minimumSize: const Size(0, 48),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ThemeStudio()),
              ),
              icon: const Icon(Icons.palette_outlined),
              label: Text(l.themeStudio, textAlign: TextAlign.center),
            ),
          ),
          const SizedBox(height: PvSpace.sm),
          OptionHelp(
            title: l.reduceTransparency,
            message: l.opaqueSurfaceHelp,
            child: SwitchListTile(
              key: const Key('reduce-transparency'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.reduceTransparency),
              value: reduced,
              onChanged: (v) async {
                try {
                  await ref
                      .read(appDatabaseProvider)
                      .settingsDao
                      .put('ui.reduceTransparency', v ? 'on' : 'off');
                } on Object {
                  if (context.mounted) {
                    notice(context, l.storageFailed, kind: NoticeKind.error);
                  }
                }
              },
            ),
          ),
          const _ResetAppearance(),
        ],
      ),
    );
  }
}

class _ResetAppearance extends ConsumerStatefulWidget {
  const _ResetAppearance();
  @override
  ConsumerState<_ResetAppearance> createState() => _ResetAppearanceState();
}

class _ResetAppearanceState extends ConsumerState<_ResetAppearance> {
  bool _busy = false;

  Future<void> _confirm() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final accepted = await showDialog<bool>(
      context: context,
      animationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (ctx) => SurfaceAlert(
        title: Text(l.resetAppearance),
        content: Text(l.resetAppearanceConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('confirm-reset-appearance'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.resetAppearance),
          ),
        ],
      ),
    );
    if (!mounted || accepted != true || _busy) return;
    setState(() => _busy = true);
    final preferences = ref.read(appPreferencesProvider.notifier);
    try {
      await AppearanceStorage.reset(ref.read(appDatabaseProvider));
      await preferences.reloadFromStorage();
      if (mounted) notice(context, l.resetAppearanceDone);
    } on Object {
      if (mounted) notice(context, l.storageFailed, kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return OptionHelp(
      title: l.resetAppearance,
      message: l.resetAppearanceConfirm,
      child: TextButton.icon(
        key: const Key('reset-appearance'),
        onPressed: _busy ? null : _confirm,
        icon: const Icon(Icons.restart_alt_rounded),
        label: Text(l.resetAppearance, textAlign: TextAlign.center),
      ),
    );
  }
}

class _DayTimes extends ConsumerWidget {
  const _DayTimes();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    const key = 'ui.daySchedule';
    final schedule = readSchedule(ref.watch(appearanceValueProvider(key)));
    Widget clock(bool day) {
      final minute = day ? schedule.day : schedule.night;
      final time = TimeOfDay(hour: minute ~/ 60, minute: minute % 60);
      return OptionHelp(
        title: day ? l.dayStartAt : l.nightStartAt,
        message: l.appearanceScheduleHelp,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(day ? l.dayStartAt : l.nightStartAt),
          subtitle: Text(
            time.format(context),
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: Theme.of(context).colorScheme.secondary),
          ),
          onTap: () async {
            var selected = time;
            final choice = await showDialog<TimeOfDay>(
              context: context,
              builder: (ctx) => SurfaceAlert(
                title: Text(day ? l.dayStartAt : l.nightStartAt),
                content: SizedBox(
                  height: 190,
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.time,
                    use24hFormat:
                        MediaQuery.alwaysUse24HourFormatOf(ctx) ||
                        Localizations.localeOf(ctx).languageCode == 'ru',
                    initialDateTime: DateTime(
                      2026,
                      1,
                      1,
                      time.hour,
                      time.minute,
                    ),
                    onDateTimeChanged: (v) =>
                        selected = TimeOfDay.fromDateTime(v),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(
                      MaterialLocalizations.of(ctx).cancelButtonLabel,
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, selected),
                    child: Text(l.saveAction),
                  ),
                ],
              ),
            );
            if (choice == null || !context.mounted) return;
            final value = choice.hour * 60 + choice.minute;
            final from = day ? value : schedule.day;
            final to = day ? schedule.night : value;
            if (from == to) {
              notice(context, l.differentTime, kind: NoticeKind.error);
              return;
            }
            try {
              await ref
                  .read(appDatabaseProvider)
                  .settingsDao
                  .put(key, '$from,$to');
            } on Object {
              if (context.mounted) {
                notice(context, l.storageFailed, kind: NoticeKind.error);
              }
            }
          },
        ),
      );
    }

    return Column(children: [clock(true), clock(false)]);
  }
}

class FontScale extends StatefulWidget {
  const FontScale({required this.value, required this.save, super.key});
  final int value;
  final ValueChanged<int> save;
  @override
  State<FontScale> createState() => _FontScaleState();
}

class _FontScaleState extends State<FontScale> {
  int? preview;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final current = preview ?? widget.value;
    void commit(int size) {
      setState(() => preview = null);
      widget.save(size.clamp(85, 130));
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: Column(
        children: [
          OptionHelp(
            title: l.scalePercent(current),
            message: l.appearanceSizeHelp,
            child: Text(
              l.scalePercent(current),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Row(
            children: [
              IconButton(
                tooltip: l.smallerText,
                onPressed: current <= 85 ? null : () => commit(current - 5),
                icon: const Icon(Icons.remove_rounded),
              ),
              Expanded(
                child: Slider(
                  min: 85,
                  max: 130,
                  divisions: 9,
                  value: current.toDouble(),
                  semanticFormatterCallback: (v) => l.scalePercent(v.round()),
                  onChanged: (v) => setState(() => preview = v.round()),
                  onChangeEnd: (v) => commit(v.round()),
                ),
              ),
              IconButton(
                tooltip: l.largerText,
                onPressed: current >= 130 ? null : () => commit(current + 5),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          Text(
            l.sampleScale,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16 * current / widget.value),
          ),
        ],
      ),
    );
  }
}
