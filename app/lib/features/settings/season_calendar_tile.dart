import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/domain/settings/season_calendar.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/seasonal/season_emblem.dart';
import 'package:pvpnass/ui/seasonal/season_preferences.dart';
import 'package:pvpnass/ui/seasonal/seasonal_sky.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

extension SeasonNames on DecorScene {
  String label(AppLocalizations l) => switch (this) {
    DecorScene.winter => l.decorWinter,
    DecorScene.spring => l.decorSpring,
    DecorScene.summer => l.decorSummer,
    DecorScene.autumn => l.decorAutumn,
    DecorScene.newYear => l.decorNewYear,
    DecorScene.christmas => l.decorChristmas,
    DecorScene.oldNewYear => l.decorOldNewYear,
    DecorScene.hearts => l.decorHearts,
    DecorScene.defender => l.decorDefender,
    DecorScene.maslenitsa => l.decorMaslenitsa,
    DecorScene.tulips => l.decorTulips,
    DecorScene.space => l.decorSpace,
    DecorScene.easter => l.decorEaster,
    DecorScene.mayDay => l.decorMayDay,
    DecorScene.victory => l.decorVictory,
    DecorScene.childhood => l.decorChildhood,
    DecorScene.russia => l.decorRussia,
    DecorScene.family => l.decorFamily,
    DecorScene.school => l.decorSchool,
    DecorScene.unity => l.decorUnity,
    DecorScene.mother => l.decorMother,
    DecorScene.father => l.decorFather,
    DecorScene.youth => l.decorYouth,
    DecorScene.student => l.decorStudent,
  };
  String when(AppLocalizations l, int year) {
    final format = DateFormat.MMMMd(l.localeName);
    final pascha = SeasonCalendar.easter(year);
    return switch (this) {
      DecorScene.winter => l.decorWinterDate,
      DecorScene.spring => l.decorSpringDate,
      DecorScene.summer => l.decorSummerDate,
      DecorScene.autumn => l.decorAutumnDate,
      DecorScene.newYear => l.decorNewYearDate,
      DecorScene.christmas => l.decorChristmasDate,
      DecorScene.oldNewYear => l.decorOldNewYearDate,
      DecorScene.hearts => l.decorHeartsDate,
      DecorScene.defender => l.decorDefenderDate,
      DecorScene.tulips => l.decorTulipsDate,
      DecorScene.space => l.decorSpaceDate,
      DecorScene.mayDay => l.decorMayDayDate,
      DecorScene.victory => l.decorVictoryDate,
      DecorScene.childhood => l.decorChildhoodDate,
      DecorScene.russia => l.decorRussiaDate,
      DecorScene.family => l.decorFamilyDate,
      DecorScene.school => l.decorSchoolDate,
      DecorScene.unity => l.decorUnityDate,
      DecorScene.maslenitsa =>
        [55, 49]
            .map((days) => format.format(pascha.subtract(Duration(days: days))))
            .join(' – '),
      DecorScene.easter => format.format(pascha),
      DecorScene.mother => format.format(SeasonCalendar.mothersDay(year)),
      DecorScene.father => format.format(SeasonCalendar.fathersDay(year)),
      DecorScene.youth => format.format(SeasonCalendar.youthDay(year)),
      DecorScene.student => l.decorStudentDate,
    };
  }
}

class SeasonCalendarTile extends ConsumerWidget {
  const SeasonCalendarTile({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scene = ref.watch(seasonalLookProvider).scene;
    final mode = ref.watch(optionProvider(SeasonCalendar.modeKey)).value;
    final auto = DecorScene.parse(mode) == null;
    return OptionHelp(
      title: l.decorTitle,
      message: l.tipSeason,
      child: ListTile(
        key: const Key('season-open'),
        leading: scene == null
            ? const GlassGlyph(Icons.auto_awesome_outlined)
            : SizedBox.square(
                dimension: 40,
                child: CustomPaint(
                  painter: SeasonEmblemPainter(
                    scene,
                    theme.colorScheme.secondary,
                    dark: theme.brightness == Brightness.dark,
                  ),
                ),
              ),
        title: Text(l.decorTitle),
        subtitle: Text(
          scene == null
              ? l.decorNone
              : [
                  if (auto) l.decorAuto else l.decorManual,
                  scene.label(l),
                ].join(' · '),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () async {
          try {
            final values = await ref
                .read(appDatabaseProvider)
                .settingsDao
                .all();
            if (!context.mounted) return;
            final saved = await Navigator.push<bool>(
              context,
              MaterialPageRoute(builder: (_) => SeasonEditor(values: values)),
            );
            if (saved == true && context.mounted) {
              notice(context, l.decorSaved, kind: NoticeKind.success);
            }
          } on Object {
            if (context.mounted) {
              notice(context, l.storageFailed, kind: NoticeKind.error);
            }
          }
        },
      ),
    );
  }
}

class SeasonEditor extends ConsumerStatefulWidget {
  const SeasonEditor({required this.values, super.key});
  final Map<String, String> values;
  @override
  ConsumerState<SeasonEditor> createState() => _SeasonEditorState();
}

class _SeasonEditorState extends ConsumerState<SeasonEditor> {
  late String mode = widget.values[SeasonCalendar.modeKey] ?? 'auto';
  late DecorLevel level = DecorLevel.parse(
    widget.values[SeasonCalendar.levelKey],
  );
  late bool motion = widget.values[SeasonCalendar.motionKey] != 'off';
  late Set<DecorScene> skip = SeasonCalendar.skipped(
    widget.values[SeasonCalendar.skipKey],
  );
  late DecorScene chosen =
      DecorScene.parse(mode) ??
      SeasonCalendar.resolve(ref.read(calendarDateProvider), skip: skip)!;
  bool saving = false;
  Future<void> save() async {
    if (saving) return;
    setState(() => saving = true);
    try {
      final db = ref.read(appDatabaseProvider);
      await db.transaction(() async {
        final dao = db.settingsDao;
        await dao.put(SeasonCalendar.modeKey, mode);
        await dao.put(SeasonCalendar.levelKey, level.name);
        await dao.put(SeasonCalendar.motionKey, motion ? 'on' : 'off');
        if (skip.isEmpty) {
          await dao.remove(SeasonCalendar.skipKey);
        } else {
          await dao.put(
            SeasonCalendar.skipKey,
            DecorScene.values.where(skip.contains).map((e) => e.name).join(','),
          );
        }
      });
      if (mounted) Navigator.pop(context, true);
    } on Object {
      if (!mounted) return;
      setState(() => saving = false);
      notice(
        context,
        AppLocalizations.of(context).storageFailed,
        kind: NoticeKind.error,
      );
    }
  }

  Future<void> selectHolidays(int year) async {
    final l = AppLocalizations.of(context);
    final holidays = DecorScene.values.where((e) => e.holiday);
    final draft = {...skip};
    final result = await showDialog<Set<DecorScene>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, change) => SurfaceAlert(
          title: Text(l.decorCustomize),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.decorSkipHint),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  TextButton(
                    onPressed: () => change(draft.clear),
                    child: Text(l.decorAll),
                  ),
                  TextButton(
                    onPressed: () => change(() => draft.addAll(holidays)),
                    child: Text(l.decorOnlySeasons),
                  ),
                ],
              ),
              for (final item in holidays)
                CheckboxListTile(
                  key: ValueKey('calendar-${item.name}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.label(l)),
                  subtitle: Text(item.when(l, year)),
                  value: !draft.contains(item),
                  onChanged: (enabled) => change(() {
                    if (enabled == true) {
                      draft.remove(item);
                    } else {
                      draft.add(item);
                    }
                  }),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
            ),
            FilledButton(
              key: const Key('season-accept-skip'),
              onPressed: () => Navigator.pop(ctx, draft),
              child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
            ),
          ],
        ),
      ),
    );
    if (result != null && mounted) setState(() => skip = result);
  }

  @override
  Widget build(BuildContext context) {
    final date = ref.watch(calendarDateProvider);
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scene = SeasonCalendar.resolve(date, mode: mode, skip: skip);
    final active = scene != null;
    final automatic = active && DecorScene.parse(mode) == null;
    final holidays = DecorScene.values.where((e) => e.holiday).length;
    final canMove =
        ref.watch(glassQualityProvider) != GlassQuality.low &&
        ref.watch(motionAllowedProvider) &&
        !MediaQuery.disableAnimationsOf(context);
    final explanation = !active
        ? l.decorOffNote
        : automatic
        ? l.decorNote
        : l.decorPinned;
    Future<void> openGallery() async {
      final result = await Navigator.push<DecorScene>(
        context,
        MaterialPageRoute(
          builder: (_) => _Gallery(selected: scene, year: date.year),
        ),
      );
      if (result != null && mounted) {
        setState(() {
          chosen = result;
          mode = result.name;
        });
      }
    }

    Widget chip(String title, String id, bool selected, VoidCallback pick) =>
        ChoiceChip(
          key: ValueKey('season-$id'),
          labelPadding: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          label: Text(
            title,
            softWrap: true,
            overflow: TextOverflow.visible,
            maxLines: 8,
          ),
          showCheckmark: false,
          selected: selected,
          onSelected: (_) => pick(),
        );
    return Scaffold(
      body: GlowBackground(
        decorations: false,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: GlassHeader(
                      l.decorTitle,
                      onBack: () => Navigator.maybePop(context),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      children: [
                        Frost(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _Display(
                                scene: scene,
                                animated: motion && canMove,
                                level: level,
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  6,
                                  16,
                                  0,
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      scene?.label(l) ?? l.decorNone,
                                      style: theme.textTheme.titleLarge,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 4),
                                    if (scene != null)
                                      Text(
                                        automatic
                                            ? l.decorTeam(
                                                DateFormat.MMMMd(l.localeName)
                                                    .format(date),
                                              )
                                            : scene.when(l, date.year),
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        OptionHelpButton(
                                          title: l.decorTitle,
                                          message: l.tipSeason,
                                        ),
                                        chip(
                                          l.decorAuto,
                                          'auto',
                                          automatic,
                                          () => setState(() => mode = 'auto'),
                                        ),
                                        chip(
                                          l.decorManual,
                                          'manual',
                                          active && !automatic,
                                          () async {
                                            if (active && !automatic) {
                                              await openGallery();
                                            } else {
                                              setState(
                                                () => mode = chosen.name,
                                              );
                                            }
                                          },
                                        ),
                                        chip(
                                          l.decorOff,
                                          'off',
                                          !active,
                                          () => setState(() => mode = 'off'),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      explanation,
                                      style: theme.textTheme.bodySmall,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 10),
                                    OutlinedButton.icon(
                                      key: const Key('season-gallery'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            theme.colorScheme.onSurface,
                                        backgroundColor: theme
                                            .colorScheme
                                            .secondary
                                            .withValues(alpha: .11),
                                        side: BorderSide(
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: .25),
                                        ),
                                      ),
                                      onPressed: openGallery,
                                      icon: const Icon(
                                        Icons.grid_view_rounded,
                                        size: 19,
                                      ),
                                      label: Text(
                                        l.decorCustomizing,
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (automatic) ...[
                          const SizedBox(height: 12),
                          Frost(
                            child: OptionHelp(
                              title: l.decorCustomize,
                              message: l.decorSkipHint,
                              child: ListTile(
                                key: const Key('season-customize'),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 5,
                                ),
                                leading: const GlassGlyph(
                                  Icons.event_available_outlined,
                                ),
                                title: Text(l.decorCustomize),
                                subtitle: Text(
                                  l.decorCount(
                                    holidays - skip.length,
                                    holidays,
                                  ),
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                ),
                                onTap: () => selectHolidays(date.year),
                              ),
                            ),
                          ),
                        ],
                        if (active) ...[
                          const SizedBox(height: 12),
                          Frost(
                            padding: const EdgeInsets.only(top: 8, bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ListTile(
                                  title: OptionHelpLabel(
                                    title: l.decorLevel,
                                    message: l.tipSeasonLevel,
                                  ),
                                  subtitle: Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      for (final (item, title) in [
                                        (DecorLevel.quiet, l.decorQuiet),
                                        (DecorLevel.normal, l.decorNormal),
                                        (DecorLevel.rich, l.decorRich),
                                      ])
                                        chip(
                                          title,
                                          item.name,
                                          item == level,
                                          () => setState(() => level = item),
                                        ),
                                    ],
                                  ),
                                ),
                                OptionHelp(
                                  title: l.decorMoving,
                                  message: l.tipSeasonMotion,
                                  child: GlassSwitch(
                                    title: Text(l.decorMoving),
                                    value: motion,
                                    onChanged: (value) =>
                                        setState(() => motion = value),
                                  ),
                                ),
                                if (motion && !canMove)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    child: Text(
                                      l.decorPaused,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('season-save'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 49),
                        ),
                        onPressed: saving ? null : save,
                        icon: const Icon(Icons.check_rounded),
                        label: Text(l.decorSave),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Display extends StatelessWidget {
  const _Display({
    required this.scene,
    required this.level,
    required this.animated,
  });
  final DecorScene? scene;
  final DecorLevel level;
  final bool animated;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.secondary;
    final dark = theme.brightness == Brightness.dark;
    final item = scene;
    return SizedBox(
      height: item == null ? 95 : 154,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: .78,
                    colors: [
                      accent.withValues(alpha: dark ? 0.28 : .18),
                      accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            if (item != null) ...[
              Positioned.fill(
                child: SeasonalSky(
                  key: ValueKey(item),
                  scene: item,
                  level: level,
                  animated: animated,
                  preview: true,
                ),
              ),
              Positioned(
                top: 23,
                child: SizedBox.square(
                  dimension: 122,
                  child: CustomPaint(
                    painter: SeasonEmblemPainter(item, accent, dark: dark),
                  ),
                ),
              ),
            ] else
              Icon(
                Icons.auto_awesome_outlined,
                size: 40,
                color: theme.colorScheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({required this.selected, required this.year});
  final DecorScene? selected;
  final int year;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final accent = colors.secondary;
    Widget option(DecorScene scene) {
      final active = scene == selected;
      return Semantics(
        selected: active,
        button: true,
        child: PressFeedback(
          child: Frost(
            radius: 22,
            flat: true,
            highlight: active,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: ValueKey('look-${scene.name}'),
                borderRadius: BorderRadius.circular(22),
                onTap: () => Navigator.pop(context, scene),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 14),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 94,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    radius: .62,
                                    colors: [
                                      accent.withValues(
                                        alpha: dark ? 0.18 : .12,
                                      ),
                                      accent.withValues(alpha: 0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox.square(
                              dimension: 79,
                              child: CustomPaint(
                                painter: SeasonEmblemPainter(
                                  scene,
                                  accent,
                                  dark: dark,
                                ),
                              ),
                            ),
                            if (active)
                              Positioned(
                                right: 2,
                                top: 2,
                                child: Icon(
                                  Icons.check_circle_rounded,
                                  color: accent,
                                  size: 21,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        scene.label(l),
                        style: theme.textTheme.titleSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        scene.when(l, year),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget grid(bool holidays) => LayoutBuilder(
      builder: (context, box) {
        final factor = MediaQuery.textScalerOf(context).scale(14) / 14;
        final cols = (box.maxWidth / (144 * factor.clamp(1, 1.8)))
            .floor()
            .clamp(1, 4);
        final items = DecorScene.values
            .where((e) => e.holiday == holidays)
            .toList();
        return Column(
          children: [
            for (var start = 0; start < items.length; start += cols)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < cols; i++) ...[
                        if (i != 0) const SizedBox(width: 10),
                        Expanded(
                          child: start + i < items.length
                              ? option(items[start + i])
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
    return Scaffold(
      body: GlowBackground(
        decorations: false,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: GlassHeader(
                      l.decorViewing,
                      onBack: () => Navigator.maybePop(context),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                      children: [
                        Text(l.decorBrowse, style: theme.textTheme.bodyMedium),
                        for (final holiday in [false, true]) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 18, bottom: 10),
                            child: Text(
                              holiday ? l.decorHolidays : l.decorSeasons,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          grid(holiday),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
