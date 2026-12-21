import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/studio_catalog.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/landscape.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';
import 'package:pvpnass/ui/widgets/power_sticker.dart';

class ThemeStudio extends ConsumerStatefulWidget {
  const ThemeStudio({super.key});
  @override
  ConsumerState<ThemeStudio> createState() => _ThemeStudioState();
}

class _SizeSelector extends StatelessWidget {
  const _SizeSelector({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: c.surface.withValues(alpha: .44),
        border: Border.all(color: c.onSurface.withValues(alpha: .21)),
      ),
      child: LayoutBuilder(
        builder: (ctx, box) {
          final stacked =
              box.maxWidth < MediaQuery.textScalerOf(ctx).scale(270);
          Widget item(String id, String text) {
            final selected = value == id;
            final button = Semantics(
              button: true,
              selected: selected,
              child: InkWell(
                key: ValueKey('button-size-$id'),
                customBorder: const StadiumBorder(),
                onTap: () => onChanged(id),
                child: Container(
                  alignment: Alignment.center,
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  decoration: ShapeDecoration(
                    color: selected
                        ? c.secondary.withValues(alpha: .16)
                        : Colors.transparent,
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: selected ? c.secondary : Colors.transparent,
                      ),
                    ),
                  ),
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: selected ? c.onSurface : c.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            );
            return stacked ? button : Expanded(child: button);
          }

          final buttons = [
            item('small', l.listCompact),
            item('normal', l.listRegular),
            item('large', l.listLarge),
          ];
          return stacked ? Column(children: buttons) : Row(children: buttons);
        },
      ),
    );
  }
}

class _ThemeStudioState extends ConsumerState<ThemeStudio> {
  static const _favoritesCategory = 'favorite';

  late Map<String, String> draft;
  String phase = 'off';
  bool busy = false;
  int tab = 0;
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String query = '';
  String category = 'all';
  final _tileThemes = <String, ThemeData>{};
  late StudioCatalog _catalog;
  late bool dayPreview;
  bool firstLoad = true;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _catalog = StudioCatalog(AppLocalizations.of(context));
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
    final labels = _catalog.labels;
    final accent = accentOf(draft);
    final auraLayout = draft['layout'] != 'panels';
    final showTimer = !auraLayout || draft['timer'] != 'off';
    final showStatus = !auraLayout || draft['status'] != 'off';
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
    final scenes = _catalog.scenes;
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
      'beams': l.studioBeams,
      'gem': l.studioGem,
      'grin': l.studioGrin,
      'bud': l.studioBud,
      'sprite': l.studioSprite,
      'bot': l.studioBot,
      'astronaut': l.studioOrbit,
      'fox': l.studioFox,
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
        ref.watch(glassQualityProvider) != GlassQuality.low;
    final tabs = [
      l.studioGallery,
      l.studioPalette,
      l.studioStyle,
      l.studioButtons,
      l.studioScreen,
      l.studioMine,
    ];
    final presets = _catalog.presets;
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
                draft['power'] == spec['power'] &&
                draft['background'] == spec['background']
          : icon
          ? draft['power'] == key
          : draft['background'] == key;
      final light =
          spec['scheme'] == 'day' ||
          !spec.containsKey('scheme') && theme.brightness == Brightness.light;
      final tileTheme = preset
          ? _tileThemes.putIfAbsent(
              '$key-$light',
              () => light ? AppTheme.light(spec) : AppTheme.dark(spec),
            )
          : preview;
      return Material(
        key: ValueKey(key),
        clipBehavior: Clip.antiAlias,
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: .5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(icon ? 24 : 20),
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
                height: preset
                    ? 96
                    : icon
                    ? 90
                    : 68,
                child: Theme(
                  data: tileTheme,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (!icon) StudioBackground(style: spec, thumbnail: true),
                      if (preset)
                        Positioned(
                          left: 9,
                          right: 9,
                          bottom: 7,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: tileTheme.colorScheme.surface.withValues(
                                alpha: .77,
                              ),
                              borderRadius: BorderRadius.circular(
                                studioRadius(spec, 22) * .35,
                              ),
                              border: Border.all(
                                color: tileTheme.colorScheme.onSurface
                                    .withValues(alpha: .14),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 5,
                                    color: tileTheme.colorScheme.secondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Container(
                                    height: 2,
                                    width: 22,
                                    color: tileTheme.colorScheme.onSurface
                                        .withValues(alpha: .48),
                                  ),
                                  const Spacer(),
                                  Icon(
                                    Icons.favorite_rounded,
                                    size: 7,
                                    color: tileTheme.colorScheme.secondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (icon || preset)
                        Center(
                          child: IgnorePointer(
                            child: SizedBox.square(
                              dimension: preset
                                  ? (spec['dynamic'] == 'on' ? 62 : 42)
                                  : 54,
                              child: FittedBox(
                                child: PowerEffect(
                                  preview: {...spec, 'dynamic': 'off'},
                                  thumbnail: true,
                                  phase: icon
                                      ? VpnPhase.connected
                                      : VpnPhase.disconnected,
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

    Widget grid(List<Widget> items) => LayoutBuilder(
      builder: (_, box) {
        final n = (box.maxWidth / 98).floor().clamp(1, 5);
        final w = (box.maxWidth - (n - 1) * 8) / n;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final item in items) SizedBox(width: w, child: item)],
        );
      },
    );
    bool matches(String id, String name, Map<String, String> spec) {
      final background = spec['background'];
      final art =
          landscapeAssets.containsKey(background) ||
          const {
            'sakura',
            'tide',
            'lake',
            'sunset',
            'mountain',
            'alps',
            'holiday',
            'night',
            'ocean',
            'forest',
            'sky',
            'aurora',
            'kyoto',
            'pines',
            'fireflies',
          }.contains(background);
      final character = stickerStyles.contains(spec['power']);
      final visible = switch (category) {
        _favoritesCategory => favorites.containsKey(id),
        'art' => art && !character,
        'character' => character,
        'color' => !art && !character,
        _ => true,
      };
      return visible &&
          [
            name,
            backgrounds[background],
            buttons[spec['power']],
          ].whereType<String>().any((v) => v.toLowerCase().contains(query));
    }

    final cards = [
      if (tab == 0)
        for (final e in presets.entries)
          if (matches(e.key, e.value.$1, e.value.$2)) e,
    ];
    // У каждой строки собственная граница перерисовки в ListView.
    // За пределами видимой области и кэша картинки не декодируются.
    final columns =
        ((MediaQuery.sizeOf(context).width.clamp(0, 620) - 36) /
                MediaQuery.textScalerOf(context).scale(147))
            .floor()
            .clamp(1, 3);
    Widget galleryRow(int start) => Builder(
      builder: (_) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var j = 0; j < columns; j++) ...[
              if (j != 0) const SizedBox(width: 8),
              Expanded(
                child: start + j >= cards.length
                    ? const SizedBox.shrink()
                    : tile(
                        cards[start + j].key,
                        cards[start + j].value.$1,
                        cards[start + j].value.$2,
                        preset: true,
                      ),
              ),
            ],
          ],
        ),
      ),
    );
    final content = <Widget>[
      if (tab == 0) ...[
        heading(l.themePreset),
        TextField(
          key: const Key('studio-search'),
          controller: _search,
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
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .clearButtonTooltip,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(() {
                      _search.clear();
                      query = '';
                    }),
                  ),
          ),
          onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final e in {
              'all': l.allGroups,
              _favoritesCategory: l.studioFav,
              'art': l.studioScenery,
              'character': l.studioPals,
              'color': l.studioLighting,
            }.entries)
              ChoiceChip(
                key: ValueKey('collection-${e.key}'),
                showCheckmark: false,
                shape: const StadiumBorder(),
                label: Text(e.value),
                selected: category == e.key,
                onSelected: (_) => setState(() => category = e.key),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (cards.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
            child: Text(
              category == _favoritesCategory && query.isEmpty
                  ? l.studioFavEmpty
                  : l.studioNoMatches,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          )
        else
          for (var start = 0; start < cards.length; start += columns)
            galleryRow(start),
      ],
      if (tab == 4) ...[
        heading(l.auraMode),
        choices('layout', 'aura', {
          'aura': l.auraStyle,
          'panels': l.flatLayout,
        }),
        if (auraLayout)
          for (final option in {
            'logo': l.displayLogo,
            'timer': l.displayTimer,
            'status': l.studioHidden,
            'hint': l.displayInfo,
            'subscription': l.displaySub,
            if (draft['subscription'] != 'off') 'traffic': l.displayTraffic,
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
        if (showTimer) ...[
          heading(l.studioTimer),
          choices('clock', 'normal', {
            'normal': l.listRegular,
            'tech': l.studioDigital,
            'thin': l.studioThin,
          }),
        ],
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
        if (!dayPreview)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.themeBlack),
            value: draft['black'] == 'on',
            onChanged: (v) => setState(() => draft['black'] = v ? 'on' : 'off'),
          ),
        colorRow('onColor', l.studioSignal),
        if (auraLayout && showStatus) colorRow('statusColor', l.studioStatus),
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
          // Прячем только неактивные настройки, сохраняя значения в черновике.
          if (draft['blur'] != 'off' || draft['transparency'] == '0') ...[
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
          if (draft['transparency'] != '0')
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.studioBlur),
              value: draft['blur'] == 'off',
              onChanged: (v) =>
                  setState(() => draft['blur'] = v ? 'off' : 'on'),
            ),
        ],
        heading(l.studioRounding),
        choices('radius', 'round', {
          'sharp': l.studioSquare,
          'regular': l.listRegular,
          'round': l.studioRound,
        }),
        heading(l.themeBackground),
        if (landscapeAssets.containsKey(draft['background']))
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.studioDepth),
            subtitle: Text(l.studioDepthHint),
            value: draft['depth'] != 'off',
            onChanged: (v) => setState(() => draft['depth'] = v ? 'on' : 'off'),
          ),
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
        _SizeSelector(
          value: draft['buttonSize'] ?? 'normal',
          onChanged: (v) => setState(() => draft['buttonSize'] = v),
        ),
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
    final states = [
      ('off', l.previewOff, l.statusOff),
      ('busy', l.previewBusy, l.statusBusy),
      ('on', l.previewOn, l.statusOn),
    ];
    final buttonPreview = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Expanded(
          child: Center(
            child: SizedBox.square(
              dimension: 122 * buttonSize(draft),
              child: FittedBox(
                child: PowerEffect(
                  phase: stage,
                  preview: draft,
                  label: l.studioPhase,
                  onPressed: advance,
                ),
              ),
            ),
          ),
        ),
        Container(
          constraints: const BoxConstraints(maxWidth: 236),
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          padding: const EdgeInsets.all(3),
          decoration: ShapeDecoration(
            color: preview.scaffoldBackgroundColor.withValues(alpha: .8),
            shape: StadiumBorder(
              side: BorderSide(
                color: preview.colorScheme.onSurface.withValues(alpha: .23),
              ),
            ),
          ),
          child: Row(
            children: [
              for (final (id, short, text) in states)
                Expanded(
                  child: Semantics(
                    selected: phase == id,
                    button: true,
                    child: InkWell(
                      key: ValueKey('preview-$id'),
                      customBorder: const StadiumBorder(),
                      onTap: () => setState(() => phase = id),
                      child: AnimatedContainer(
                        duration: motion
                            ? const Duration(milliseconds: 220)
                            : Duration.zero,
                        constraints: const BoxConstraints(minHeight: 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 6,
                        ),
                        decoration: ShapeDecoration(
                          shape: const StadiumBorder(),
                          color: phase == id
                              ? preview.colorScheme.secondary
                              : Colors.transparent,
                        ),
                        alignment: Alignment.center,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            short,
                            semanticsLabel: text,
                            style: preview.textTheme.labelLarge?.copyWith(
                              color: phase == id
                                  ? preview.colorScheme.onSecondary
                                  : preview.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    final sample = Semantics(
      label: l.themePreview,
      child: Theme(
        data: preview,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(studioRadius(draft, 26)),
          child: SizedBox(
            height:
                (tab == 3 ? 174 : 112) +
                MediaQuery.textScalerOf(context).scale(52),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedSwitcher(
                  duration: motion
                      ? const Duration(milliseconds: 330)
                      : Duration.zero,
                  switchInCurve: Curves.easeOutCubic,
                  layoutBuilder: (current, previous) => Stack(
                    fit: StackFit.expand,
                    children: [...previous, ?current],
                  ),
                  child: StudioBackground(
                    key: ValueKey((draft['background'], dayPreview)),
                    style: Map.of(draft),
                    animated: motion,
                  ),
                ),
                if (tab == 3)
                  buttonPreview
                else
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (showTimer)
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
                        if (showStatus)
                          Text(
                            previewLabel,
                            style: preview.textTheme.bodySmall?.copyWith(
                              color: auraLayout && phase == 'on'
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
                                    child: SingleChildScrollView(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (showTimer)
                                            Text(
                                              '00:00:00',
                                              style: clockStyle(
                                                draft,
                                                preview
                                                    .textTheme
                                                    .headlineMedium!,
                                                32,
                                              ),
                                            ),
                                          const SizedBox(height: 32),
                                          SizedBox.square(
                                            dimension: 153 * buttonSize(draft),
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
        MediaQuery.sizeOf(context).height -
                MediaQuery.viewInsetsOf(context).bottom >
            600 &&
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
                                for (final i in [0, 3, 5, 4, 1, 2])
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    child: ChoiceChip(
                                      key: ValueKey('theme-tab-$i'),
                                      shape: const StadiumBorder(),
                                      side: BorderSide.none,
                                      color: WidgetStateProperty.resolveWith(
                                        (states) =>
                                            states.contains(
                                              WidgetState.selected,
                                            )
                                            ? theme.colorScheme.secondary
                                                  .withValues(alpha: .19)
                                            : Colors.transparent,
                                      ),
                                      labelStyle: TextStyle(
                                        color: tab == i
                                            ? theme.colorScheme.onSurface
                                            : theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                        fontWeight: tab == i
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                      showCheckmark: false,
                                      selected: tab == i,
                                      label: Text(tabs[i]),
                                      onSelected: (_) => setState(() {
                                        tab = i;
                                        query = '';
                                        _search.clear();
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
