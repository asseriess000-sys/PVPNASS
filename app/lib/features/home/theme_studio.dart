import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';
import 'package:pvpnass/ui/widgets/power_sticker.dart';
import 'package:pvpnass/ui/widgets/scene_painter.dart';

class ThemeStudio extends ConsumerStatefulWidget {
  const ThemeStudio({super.key});
  @override
  ConsumerState<ThemeStudio> createState() => _ThemeStudioState();
}

class _ThemeStudioState extends ConsumerState<ThemeStudio> {
  late Map<String, String> draft;
  String phase = 'off';
  bool busy = false;
  int tab = 0;
  String query = '';
  bool onlyFavorites = false;
  late bool dayPreview;
  bool firstLoad = true;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (firstLoad) {
      dayPreview = Theme.of(context).brightness == Brightness.light;
      firstLoad = false;
    }
  }

  @override
  void initState() {
    super.initState();
    draft = {...ref.read(studioProvider)};
  }

  Future<void> persist(
    String key,
    Map<String, String> value, {
    bool close = false,
  }) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await ref
          .read(appDatabaseProvider)
          .settingsDao
          .put(key, jsonEncode(value));
      if (mounted &&
          close &&
          value.containsKey('scheme') &&
          ref.read(appPreferencesProvider).theme != ThemePreference.scheduled) {
        await ref
            .read(appPreferencesProvider.notifier)
            .setTheme(
              value['scheme'] == 'day'
                  ? ThemePreference.light
                  : ThemePreference.dark,
            );
      }
      if (mounted && close) Navigator.pop(context);
    } on Object {
      if (mounted) {
        notice(
          context,
          AppLocalizations.of(context).storageFailed,
          kind: NoticeKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> package({required bool exporting}) async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    setState(() => busy = true);
    try {
      if (exporting) {
        final bytes = await ThemePackage.encode(draft);
        final path = await FilePicker.saveFile(
          fileName: 'PVPNASS-theme.json',
          bytes: bytes,
        );
        if (path != null && mounted) {
          notice(context, l.fileSaved, kind: NoticeKind.success);
        }
      } else {
        final choice = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['json'],
        );
        final path = choice?.files.single.path;
        if (path == null || !mounted) return;
        final source = File(path);
        if (await source.length() > ThemePackage.maxBytes) {
          throw const FormatException();
        }
        final imported = await ThemePackage.decode(await source.readAsBytes());
        if (mounted) {
          setState(() {
            draft = imported;
            dayPreview =
                imported['scheme'] == 'day' ||
                !imported.containsKey('scheme') &&
                    Theme.of(context).brightness == Brightness.light;
            phase = 'off';
          });
        }
      }
    } on Object {
      if (mounted) {
        notice(
          context,
          exporting ? l.storageFailed : l.themePackError,
          kind: NoticeKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pick(String key) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['png', 'jpg', 'jpeg', 'webp'],
      );
      final path = result?.files.single.path;
      if (path == null || !mounted) return;
      final wallpaper = key == 'wallpaper';
      final id = await savePicture(File(path), wallpaper: wallpaper);
      if (mounted) {
        setState(() {
          draft[key] = id;
          if (wallpaper) {
            draft['background'] = 'photo';
          } else {
            phase = key;
          }
        });
      }
    } on Object {
      if (mounted) {
        notice(
          context,
          AppLocalizations.of(context).themeImageError,
          kind: NoticeKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final saved = studioValues(ref.watch(optionProvider(savedThemesKey)).value);
    final preview = !dayPreview ? AppTheme.dark(draft) : AppTheme.light(draft);
    final labels = [
      l.themeRed,
      l.themeBlue,
      l.themeMint,
      l.themeGold,
      l.themePurple,
      l.themeRose,
    ];
    final accent = accentOf(draft);
    final alphaLabel = "${draft['transparency'] ?? 78}%";
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 9),
      child: Text(text, style: theme.textTheme.titleSmall),
    );
    Widget choices(String key, String initial, Map<String, String> options) =>
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final item in options.entries)
              ChoiceChip(
                label: Text(item.value),
                selected: (draft[key] ?? initial) == item.key,
                onSelected: (_) => setState(() => draft[key] = item.key),
              ),
          ],
        );
    Widget upload(String key, String title) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: SizedBox.square(
        dimension: 34,
        child: draft[key] == null
            ? const Icon(Icons.add_photo_alternate_outlined)
            : StudioPicture(
                draft[key]!,
                fallback: const Icon(Icons.broken_image_outlined),
              ),
      ),
      title: Text(title),
      onTap: busy ? null : () => pick(key),
      trailing: draft[key] == null
          ? null
          : IconButton(
              icon: Icon(Icons.close, semanticLabel: l.resetValue),
              onPressed: () => setState(() {
                draft.remove(key);
                if (key == 'wallpaper' && draft['background'] == 'photo') {
                  draft.remove('background');
                }
              }),
            ),
    );
    final scenes = sceneCatalog(l);
    final backgrounds = {
      'waves': l.themeWaves,
      'orbit': l.themeOrbit,
      'glow': l.themeGlow,
      for (final e in scenes.entries) e.key: e.value.name,
      'flat': l.themeFlat,
      if (draft['wallpaper'] != null) 'photo': l.themePhoto,
    };
    final buttons = {
      'classic': l.themeClassic,
      'glass': l.studioGlass,
      'minimal': l.studioMinimal,
      'aura': l.auraStyle,
      'solid': l.studioSolid,
      'owl': l.scOwl,
      'dog': l.scDog,
      'eyes': l.scEyes,
      'dolphin': l.scDolphin,
      'duck': l.studioDuck,
      'panda': l.studioPanda,
      'cat': l.studioCat,
      'ghost': l.studioGhost,
      'heart': l.studioHeart,
      'bolt': l.themeBolt,
      'shield': l.themeShield,
      'lever': l.studioSwitch,
      'torch': l.studioTorch,
    };
    final favorites = studioValues(
      ref.watch(optionProvider('ui.themeFavorites')).value,
    );
    final motion =
        ref.watch(optionProvider('ui.motion')).value != 'off' &&
        !MediaQuery.disableAnimationsOf(context) &&
        ref.watch(optionProvider('ui.glass')).value != 'low';
    final tabs = [
      l.studioGallery,
      l.studioPalette,
      l.studioStyle,
      l.studioButtons,
      l.studioScreen,
      l.studioMine,
    ];
    final presets = <String, (String, Map<String, String>)>{
      for (final (i, color) in studioColors.indexed)
        'preset-$i': (
          labels[i],
          {
            'accent': colorCode(color),
            'background': ['waves', 'orbit', 'glow'][i % 3],
            'power': ['classic', 'shield', 'bolt'][i % 3],
            if (i == 4) ...auraStyle,
            if (i == 0) 'layout': 'panels',
          },
        ),
      for (final (id, name, bg, hex, power, light) in [
        ('glass', l.scGlass, 'mesh', '56A7FE', 'glass', false),
        ('cloud', l.scCloud, 'mesh', '6AA5DE', 'glass', true),
        ('teal', l.scTeal, 'mesh', '23D9C0', 'aura', false),
        ('silk', l.scSilk, 'waves', 'E74480', 'aura', false),
        ('gold', l.scGold, 'waves', 'FFBE35', 'aura', false),
        ('sapphire', l.scSapphire, 'waves', '2894FF', 'glass', false),
        ('emerald', l.scEmerald, 'cosmos', '21CE89', 'glass', false),
        ('alps', l.scAlps, 'mountain', '889EFF', 'glass', false),
        ('dawn', l.scDawn, 'sunset', 'ED7C7C', 'glass', true),
        ('frost', l.scFrost, 'snow', '86CDFF', 'glass', true),
        ('holiday', l.scHoliday, 'winter', '5EE8AB', 'solid', false),
        ('esports', l.scEsports, 'mesh', 'A13AFF', 'aura', false),
        ('titan', l.scTitan, 'flat', 'C5CCDF', 'solid', false),
        ('terminal', l.scTerminal, 'matrix', '56DCD1', 'minimal', false),
        ('obsidian', l.scObsidian, 'gradient', 'A4B5CB', 'minimal', false),
        ('business', l.scBusiness, 'flat', '56709F', 'solid', true),
        ('cat', l.scKitten, 'cosmos', 'FFB866', 'cat', false),
        ('dog', l.scDog, 'forest', 'F6C058', 'dog', false),
        ('owl', l.scOwl, 'night', 'F6B03A', 'owl', false),
        ('eyes', l.scEyes, 'flat', 'CCEB65', 'eyes', false),
        ('duck', l.studioDuck, 'lava', 'FFD933', 'duck', false),
        ('panda', l.studioPanda, 'glow', 'F57C90', 'panda', true),
        ('ghost', l.studioGhost, 'stars', '87D0FF', 'ghost', false),
        ('peach', l.studioCat, 'cotton', 'FD9954', 'cat', true),
        ('dolphin', l.scDolphin, 'ocean', '1AC5EC', 'dolphin', false),
      ])
        'pack-$id': (
          name,
          {
            ...auraStyle,
            'background': bg,
            'power': power,
            'accent': hex,
            'scheme': light ? 'day' : 'night',
            if (stickerStyles.contains(power)) 'dynamic': 'on',
            if (id == 'business') 'radius': 'sharp',
            if (id == 'terminal') 'clock': 'tech',
          },
        ),
      for (final s in scenes.entries)
        'scene-${s.key}': (
          s.value.name,
          {
            ...auraStyle,
            'accent': colorCode(Color(s.value.glow)),
            'scheme': 'night',
            'background': s.key,
            'power': switch (s.value.family) {
              'matrix' => 'minimal',
              'lake' => 'glass',
              'sakura' => 'heart',
              'forest' => 'solid',
              'grid' => 'bolt',
              _ => 'aura',
            },
          },
        ),
    };
    Widget colorRow(String key, String title) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heading(title),
        Wrap(
          children: [
            IconButton(
              onPressed: () => setState(() => draft.remove(key)),
              icon: Icon(
                Icons.auto_awesome,
                color: preview.colorScheme.secondary,
                semanticLabel: l.resetValue,
              ),
            ),
            for (final c in [
              const Color(0xff31d687),
              const Color(0xff21dafa),
              Colors.white,
              ...studioColors,
            ])
              IconButton(
                onPressed: () => setState(() => draft[key] = colorCode(c)),
                icon: Icon(
                  draft[key] == colorCode(c)
                      ? Icons.check_circle
                      : Icons.circle,
                  color: c,
                  size: 32,
                  semanticLabel: colorCode(c),
                ),
              ),
          ],
        ),
      ],
    );
    Widget tile(
      String key,
      String name,
      Map<String, String> spec, {
      bool icon = false,
      bool preset = false,
    }) {
      final selected = preset
          ? draft['accent'] == spec['accent'] &&
                draft['background'] == spec['background']
          : icon
          ? draft['power'] == key
          : draft['background'] == key;
      final light =
          spec['scheme'] == 'day' ||
          !spec.containsKey('scheme') && theme.brightness == Brightness.light;
      final tileTheme = !light ? AppTheme.dark(spec) : AppTheme.light(spec);
      return Material(
        key: ValueKey(key),
        clipBehavior: Clip.antiAlias,
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: .5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected
                ? theme.colorScheme.secondary
                : theme.colorScheme.outlineVariant,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: InkWell(
          onTap: () => setState(() {
            if (preset) {
              draft = {...spec};
              dayPreview = light;
            } else if (icon) {
              draft
                ..remove('off')
                ..remove('busy')
                ..remove('on')
                ..['power'] = key;
            } else {
              draft['background'] = key;
            }
          }),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: preset ? 96 : 68,
                child: Theme(
                  data: tileTheme,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (!icon) StudioBackground(style: spec),
                      if (icon || preset)
                        Center(
                          child: IgnorePointer(
                            child: SizedBox.square(
                              dimension: preset
                                  ? (spec['dynamic'] == 'on' ? 62 : 42)
                                  : 50,
                              child: FittedBox(
                                child: PowerEffect(
                                  preview: {...spec, 'dynamic': 'off'},
                                  phase: VpnPhase.disconnected,
                                  label: name,
                                  onPressed: () {},
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (preset)
                        Align(
                          alignment: Alignment.topRight,
                          child: IconButton(
                            tooltip: l.studioFav,
                            onPressed: () async {
                              final values = {...favorites};
                              if (values.remove(key) == null) {
                                values[key] = 'on';
                              }
                              await persist('ui.themeFavorites', values);
                            },
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black45,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.square(32),
                              padding: const EdgeInsets.all(4),
                            ),
                            icon: Icon(
                              favorites.containsKey(key)
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              size: 19,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(5, 5, 5, 9),
                child: Text(
                  name,
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget grid(List<Widget> items, {bool large = false}) => LayoutBuilder(
      builder: (_, box) {
        final n = (box.maxWidth / (large ? 147 : 98)).floor().clamp(
          1,
          large ? 3 : 5,
        );
        final w = (box.maxWidth - (n - 1) * 8) / n;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final item in items) SizedBox(width: w, child: item)],
        );
      },
    );
    final cards = [
      for (final e in presets.entries)
        if ((!onlyFavorites || favorites.containsKey(e.key)) &&
            e.value.$1.toLowerCase().contains(query))
          tile(e.key, e.value.$1, e.value.$2, preset: true),
    ];
    final content = <Widget>[
      if (tab == 0) ...[
        heading(l.themePreset),
        TextField(
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: theme.colorScheme.surface.withValues(alpha: .28),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(26),
              borderSide: BorderSide(
                color: theme.colorScheme.onSurface.withValues(alpha: .2),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(26),
              borderSide: BorderSide(color: theme.colorScheme.secondary),
            ),
            hintText: l.studioSearch,
          ),
          onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              shape: const StadiumBorder(),
              label: Text(l.allGroups),
              selected: !onlyFavorites,
              onSelected: (_) => setState(() => onlyFavorites = false),
            ),
            ChoiceChip(
              shape: const StadiumBorder(),
              label: Text(l.studioFav),
              selected: onlyFavorites,
              onSelected: (_) => setState(() => onlyFavorites = true),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (cards.isEmpty) Text(l.noResults) else grid(cards, large: true),
      ],
      if (tab == 4) ...[
        heading(l.auraMode),
        choices('layout', 'aura', {
          'aura': l.auraStyle,
          'panels': l.flatLayout,
        }),
        if (draft['layout'] != 'panels')
          for (final option in {
            'logo': l.displayLogo,
            'timer': l.displayTimer,
            'status': l.studioHidden,
            'hint': l.displayInfo,
            'subscription': l.displaySub,
            'traffic': l.displayTraffic,
          }.entries)
            SwitchListTile(
              title: Text(option.value),
              value: draft[option.key] != 'off',
              onChanged: (v) =>
                  setState(() => draft[option.key] = v ? 'on' : 'off'),
            ),
        heading(l.settingsTheme),
        Wrap(
          spacing: 8,
          children: [
            for (final v in [true, false])
              ChoiceChip(
                label: Text(v ? l.themeLight : l.themeDark),
                selected: v == dayPreview,
                onSelected: (_) => setState(() {
                  dayPreview = v;
                  draft['scheme'] = v ? 'day' : 'night';
                }),
              ),
          ],
        ),
        heading(l.studioTimer),
        choices('clock', 'normal', {
          'normal': l.listRegular,
          'tech': l.studioDigital,
          'thin': l.studioThin,
        }),
      ],
      if (tab == 1) ...[
        heading(l.themeAccent),
        Wrap(
          spacing: 6,
          children: [
            for (final (i, c) in studioColors.indexed)
              IconButton(
                onPressed: () => setState(() => draft['accent'] = colorCode(c)),
                icon: Icon(
                  accent == c ? Icons.check_circle : Icons.circle,
                  color: c,
                  size: 32,
                  semanticLabel: labels[i],
                ),
              ),
            IconButton(
              icon: Icon(Icons.colorize, semanticLabel: l.themeCustom),
              onPressed: () async {
                final input = await editText(
                  context,
                  l.themeCustom,
                  '#${colorCode(accent)}',
                  valid: (v) => RegExp(r'^#?[a-fA-F0-9]{6}$').hasMatch(v),
                );
                if (input != null && mounted) {
                  setState(
                    () => draft['accent'] = input
                        .replaceAll('#', '')
                        .toUpperCase(),
                  );
                }
              },
            ),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.themeBlack),
          value: draft['black'] == 'on',
          onChanged: (v) => setState(() => draft['black'] = v ? 'on' : 'off'),
        ),
        colorRow('onColor', l.studioSignal),
        colorRow('statusColor', l.studioStatus),
      ],
      if (tab == 2) ...[
        heading(l.studioPanel),
        choices('card', 'liquid', {
          'classic': l.themeClassic,
          'liquid': l.studioGlass,
          'outline': l.studioBorder,
          'minimal': l.studioMinimal,
        }),
        if ((draft['card'] ?? 'liquid') == 'liquid') ...[
          heading(l.studioOpacity),
          Slider(
            min: 0,
            max: 100,
            divisions: 100,
            value: double.tryParse(draft['transparency'] ?? '') ?? 78,
            label: alphaLabel,
            onChanged: (v) =>
                setState(() => draft['transparency'] = v.round().toString()),
          ),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.studioBlur),
          value: draft['blur'] == 'off',
          onChanged: (v) => setState(() => draft['blur'] = v ? 'off' : 'on'),
        ),
        heading(l.studioRounding),
        choices('radius', 'round', {
          'sharp': l.studioSquare,
          'regular': l.listRegular,
          'round': l.studioRound,
        }),
        heading(l.themeBackground),
        upload('wallpaper', l.themeWallpaper),
        grid([
          for (final e in backgrounds.entries)
            tile(e.key, e.value, {...draft, 'background': e.key}),
        ]),
      ],
      if (tab == 3) ...[
        if (stickerStyles.contains(draft['power']))
          SwitchListTile(
            title: Text(l.studioDynamic),
            value: draft['dynamic'] == 'on',
            onChanged: (v) =>
                setState(() => draft['dynamic'] = v ? 'on' : 'off'),
          ),
        heading(l.studioButtonSize),
        choices('buttonSize', 'normal', {
          'small': l.listCompact,
          'normal': l.listRegular,
          'large': l.listLarge,
        }),
        heading(l.themePower),
        grid([
          for (final e in buttons.entries)
            tile(e.key, e.value, {
              'accent': colorCode(accent),
              'power': e.key,
            }, icon: true),
        ]),
        heading(l.studioCustom),
        for (final item in {
          'off': l.statusOff,
          'busy': l.statusBusy,
          'on': l.statusOn,
        }.entries)
          upload(item.key, item.value),
      ],
      if (tab == 5) ...[
        const SizedBox(height: 12),
        Text(l.themePackInfo),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.file_open_outlined),
              label: Text(l.themePackIn),
              onPressed: busy ? null : () => package(exporting: false),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.save_alt_outlined),
              label: Text(l.themePackOut),
              onPressed: busy ? null : () => package(exporting: true),
            ),
          ],
        ),
        heading(l.themeSaved),
        for (final entry in saved.entries)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(entry.key),
            leading: Icon(
              Icons.palette_rounded,
              color: accentOf(studioValues(entry.value)),
            ),
            onTap: () => setState(() {
              draft = studioValues(entry.value);
              dayPreview =
                  draft['scheme'] == 'day' ||
                  !draft.containsKey('scheme') &&
                      theme.brightness == Brightness.light;
            }),
            trailing: IconButton(
              icon: Icon(Icons.delete_outline, semanticLabel: l.deleteAction),
              onPressed: () async {
                if (await confirmRemoval(context, entry.key) && mounted) {
                  await persist(savedThemesKey, {...saved}..remove(entry.key));
                }
              },
            ),
          ),
        OutlinedButton.icon(
          onPressed: busy
              ? null
              : () async {
                  final name = await editText(
                    context,
                    l.themeName,
                    '',
                    valid: (v) =>
                        v.isNotEmpty && v.length <= 40 && !saved.containsKey(v),
                  );
                  if (name != null && mounted) {
                    await persist(savedThemesKey, {
                      ...saved,
                      name: jsonEncode(draft),
                    });
                  }
                },
          icon: const Icon(Icons.bookmark_add_outlined),
          label: Text(l.themeSave),
        ),
      ],
    ];
    final previewLabel = switch (phase) {
      'on' => l.statusOn,
      'busy' => l.statusBusy,
      _ => l.statusOff,
    };
    final stage = switch (phase) {
      'on' => VpnPhase.connected,
      'busy' => VpnPhase.connecting,
      _ => VpnPhase.disconnected,
    };
    void advance() => setState(
      () => phase = switch (phase) {
        'off' => 'busy',
        'busy' => 'on',
        _ => 'off',
      },
    );
    final sample = Semantics(
      label: l.themePreview,
      child: Theme(
        data: preview,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(studioRadius(draft, 18)),
          child: SizedBox(
            height: 112 + MediaQuery.textScalerOf(context).scale(52),
            child: Stack(
              fit: StackFit.expand,
              children: [
                StudioBackground(style: draft, animated: motion),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (draft['timer'] != 'off')
                        Text(
                          '00:00:00',
                          style: clockStyle(
                            draft,
                            preview.textTheme.titleMedium!,
                            16,
                          ),
                        ),
                      const SizedBox(height: 4),
                      SizedBox.square(
                        dimension: 64 * buttonSize(draft),
                        child: FittedBox(
                          child: PowerEffect(
                            phase: stage,
                            preview: draft,
                            label: l.studioPhase,
                            onPressed: advance,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (draft['status'] != 'off')
                        Text(
                          previewLabel,
                          style: preview.textTheme.bodySmall?.copyWith(
                            color: phase == 'on'
                                ? studioColor(
                                    draft,
                                    'statusColor',
                                    studioColor(
                                      draft,
                                      'onColor',
                                      preview.colorScheme.secondary,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      const SizedBox(height: 5),
                      Container(
                        width: 190,
                        height: 15,
                        decoration: BoxDecoration(
                          color: panelColor(
                            draft,
                            preview.colorScheme.surface,
                            .58,
                          ),
                          borderRadius: BorderRadius.circular(
                            studioRadius(draft, 22) / 3,
                          ),
                          border: Border.all(
                            color: preview.colorScheme.onSurface.withValues(
                              alpha: .28,
                            ),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          height: 3,
                          width: 55,
                          color: preview.colorScheme.secondary.withValues(
                            alpha: .64,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 2,
                  right: 3,
                  child: IconButton(
                    icon: Icon(
                      dayPreview
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      size: 20,
                    ),
                    tooltip: dayPreview ? l.studioNight : l.studioDay,
                    onPressed: () => setState(() => dayPreview = !dayPreview),
                  ),
                ),
                Positioned(
                  top: 2,
                  left: 3,
                  child: IconButton(
                    icon: const Icon(Icons.fullscreen_rounded),
                    tooltip: l.studioView,
                    onPressed: () async {
                      await showDialog<void>(
                        context: context,
                        builder: (ctx) => StatefulBuilder(
                          builder: (ctx, refresh) => Dialog.fullscreen(
                            child: Theme(
                              data: preview,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  StudioBackground(
                                    style: draft,
                                    animated: motion,
                                  ),
                                  Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (draft['timer'] != 'off')
                                          Text(
                                            '00:00:00',
                                            style: clockStyle(
                                              draft,
                                              preview.textTheme.headlineMedium!,
                                              32,
                                            ),
                                          ),
                                        const SizedBox(height: 32),
                                        SizedBox.square(
                                          dimension: 156 * buttonSize(draft),
                                          child: FittedBox(
                                            child: PowerEffect(
                                              preview: draft,
                                              phase: switch (phase) {
                                                'on' => VpnPhase.connected,
                                                'busy' => VpnPhase.connecting,
                                                _ => VpnPhase.disconnected,
                                              },
                                              onPressed: () {
                                                advance();
                                                refresh(() {});
                                              },
                                              label: l.studioPhase,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          l.themePreview,
                                          style: preview.textTheme.bodyMedium,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SafeArea(
                                    child: Align(
                                      alignment: Alignment.topRight,
                                      child: CloseButton(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final tall =
        MediaQuery.sizeOf(context).height > 600 &&
        MediaQuery.textScalerOf(context).scale(14) <= 18;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        titleSpacing: 4,
        scrolledUnderElevation: 0,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(l.themeStudio, maxLines: 1),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.restart_alt, semanticLabel: l.resetValue),
            onPressed: () => setState(() {
              draft = {...auraStyle};
              dayPreview = theme.brightness == Brightness.light;
              phase = 'off';
            }),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 10),
            child: FilledButton(
              style: FilledButton.styleFrom(shape: const StadiumBorder()),
              onPressed: busy
                  ? null
                  : () => persist(studioKey, draft, close: true),
              child: Text(l.saveAction),
            ),
          ),
        ],
      ),
      body: GlowBackground(
        child: Material(
          color: theme.scaffoldBackgroundColor.withValues(alpha: .58),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  children: [
                    if (tall)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                        child: sample,
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                      child: Frost(
                        radius: 28,
                        child: TabEdge(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            primary: false,
                            padding: const EdgeInsetsDirectional.only(
                              start: 3,
                              end: 28,
                            ),
                            child: Row(
                              children: [
                                for (final (i, name) in tabs.indexed)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    child: ChoiceChip(
                                      key: ValueKey('theme-tab-$i'),
                                      shape: const StadiumBorder(),
                                      side: BorderSide.none,
                                      backgroundColor: Colors.transparent,
                                      selectedColor: theme.colorScheme.secondary
                                          .withValues(alpha: .24),
                                      labelStyle: TextStyle(
                                        color: tab == i
                                            ? theme.colorScheme.secondary
                                            : theme.colorScheme.onSurface,
                                        fontWeight: tab == i
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                      showCheckmark: false,
                                      selected: tab == i,
                                      label: Text(name),
                                      onSelected: (_) => setState(() {
                                        tab = i;
                                        query = '';
                                      }),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (busy) const LinearProgressIndicator(),
                    Expanded(
                      child: Reveal(
                        key: ValueKey(tab),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                          children: [if (!tall) sample, ...content],
                        ),
                      ),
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
}
