import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/themes/android_document.dart';
import 'package:pvpnass/data/themes/draft_pictures.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/day_compare.dart';
import 'package:pvpnass/features/home/home_actions.dart';
import 'package:pvpnass/features/home/sticker_picker.dart';
import 'package:pvpnass/features/home/studio_carousel.dart';
import 'package:pvpnass/features/home/studio_catalog.dart';
import 'package:pvpnass/features/home/studio_color.dart';
import 'package:pvpnass/features/home/studio_library.dart';
import 'package:pvpnass/features/home/studio_photo.dart';
import 'package:pvpnass/features/home/studio_preview.dart';
import 'package:pvpnass/features/home/studio_tabs.dart';
import 'package:pvpnass/features/settings/backup_files.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/seasonal/seasonal_sky.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/appearance_cycle.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/choice_strip.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/landscape.dart';
import 'package:pvpnass/ui/widgets/power_effect.dart';
import 'package:pvpnass/ui/widgets/power_sticker.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class ThemeStudio extends ConsumerStatefulWidget {
  const ThemeStudio({this.stickers, super.key});
  final Map<String, String>? stickers;
  @override
  ConsumerState<ThemeStudio> createState() => _ThemeStudioState();
}

class _SizeSelector extends StatelessWidget {
  const _SizeSelector({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ChoiceStrip<String>(
      options: {
        'small': l.listCompact,
        'normal': l.listRegular,
        'large': l.listLarge,
      },
      selected: value,
      onChanged: onChanged,
      controlKey: (id) => ValueKey('button-size-$id'),
    );
  }
}

class _ThemeStudioState extends ConsumerState<ThemeStudio> {
  static const _favoritesCategory = 'favorite';

  late Map<String, String> draft;
  String phase = 'off';
  bool busy = false;
  int tab = 0;
  String _buttonFilter = 'all';
  bool _compactPreview = false;
  bool _fullscreen = false;
  bool _paired = false;
  Map<String, String> _other = {};
  String? _editing;
  String? _editingOther;
  late String _base;
  late String? _basePair;
  bool _leaving = false;
  bool _asking = false;
  bool get _changed =>
      _editing != null ||
      (_paired && _editingOther != null) ||
      (!_paired && _base != jsonEncode(draft)) ||
      _basePair != _cycle();
  bool _requestedScheme = false;
  String? _cycle() {
    if (!_paired) return null;
    String half(Map<String, String> style, String scheme) =>
        jsonEncode(explicitStudioStyle({...style, 'scheme': scheme}));
    return jsonEncode({
      'day': half(dayPreview ? draft : _other, 'day'),
      'night': half(dayPreview ? _other : draft, 'night'),
    });
  }

  void _switchDay(bool day, {bool choose = false}) {
    setState(() {
      if (_paired && dayPreview != day) {
        final before = draft;
        draft = _other;
        _other = before;
        final name = _editing;
        _editing = _editingOther;
        _editingOther = name;
      }
      dayPreview = day;
      if (choose) _requestedScheme = true;
      if (choose || _paired) draft['scheme'] = day ? 'day' : 'night';
    });
  }

  void _select(Map<String, String> value, {String? editAs}) {
    setState(() {
      draft = {...value};
      _requestedScheme = value.containsKey('scheme');
      _editing = editAs;
      // У одной записи библиотеки может быть только один редактируемый
      // оригинал. Второй вариант остаётся копией с собственными правками.
      if (editAs != null && editAs == _editingOther) _editingOther = null;
      if (_paired) {
        draft['scheme'] = dayPreview ? 'day' : 'night';
      } else {
        dayPreview =
            draft['scheme'] == 'day' ||
            !draft.containsKey('scheme') &&
                Theme.of(context).brightness == Brightness.light;
      }
      phase = 'off';
    });
    if (editAs != null) _switch(1);
  }

  Future<void> _leave() async {
    if (busy || _asking || _leaving) return;
    _asking = true;
    try {
      final l = AppLocalizations.of(context);
      if (_changed &&
          await showDialog<bool>(
                context: context,
                builder: (ctx) => SurfaceAlert(
                  title: Text(l.studioConfirmBack),
                  content: Text(l.studioMyHint),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(l.studioDiscard),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(l.studioKeepEditing),
                    ),
                  ],
                ),
              ) !=
              true) {
        return;
      }
      if (mounted) {
        _leaving = true;
        Navigator.pop(context);
      }
    } finally {
      _asking = false;
    }
  }

  late final StickerTarget _target;
  final _documents = AndroidThemePicker();
  late final DraftPictures _media;
  final _list = ScrollController();

  void _switch(int index) {
    setState(() {
      tab = index;
      query = '';
      _search.clear();
    });
    if (_list.hasClients) _list.jumpTo(0);
  }

  void _useStickers(Map<String, String> picked) {
    if (!mounted || picked.isEmpty) return;
    setState(() {
      draft.addAll(picked);
      phase = picked.keys.first;
    });
    _switch(3);
  }

  Future<void> _telegram() async {
    final chosen = await chooseStickers(context, phase: phase);
    if (mounted && chosen != null) _useStickers(chosen);
  }

  final _search = TextEditingController();
  @override
  void dispose() {
    if (_target.apply == _useStickers) _target.apply = null;
    _documents.cancel();
    _media.release(this);
    _list.dispose();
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
      final pair = studioValues(_basePair);
      if (pair.containsKey('day') && pair.containsKey('night')) {
        dayPreview = ref.read(activeDayProvider);
        _other = currentStudioPreset(
          studioValues(pair[dayPreview ? 'night' : 'day']),
        );
        _paired = _other.isNotEmpty;
        _basePair = _cycle();
      }
      firstLoad = false;
    }
  }

  @override
  void initState() {
    super.initState();
    draft = {
      ...ref.read(
        ref.read(appearanceValueProvider('ui.dynamicAccent')) == 'on' ||
                ref.read(reduceTransparencyProvider)
            ? savedStudioProvider
            : studioProvider,
      ),
    };
    _target = ref.read(stickerTargetProvider)..apply = _useStickers;
    _media = ref.read(draftPicturesProvider);
    _base = jsonEncode(draft);
    _basePair = ref.read(appearanceValueProvider(studioCycleKey));
    if (widget.stickers case final picked? when picked.isNotEmpty) {
      draft.addAll(picked);
      phase = picked.keys.first;
      tab = 3;
    }
  }

  Future<void> persist(
    String key,
    Map<String, String> value, {
    bool close = false,
    VoidCallback? saved,
  }) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final cycle = close ? _cycle() : null;
      final name = _editing;
      final paired = _paired;
      final mode = ref.read(appPreferencesProvider).theme;
      // Палитра может рекомендовать день или ночь. Автоматический режим
      // устройства и расписание остаются выбором пользователя.
      final writeMode =
          close &&
          !paired &&
          _requestedScheme &&
          value.containsKey('scheme') &&
          (mode == ThemePreference.light || mode == ThemePreference.dark);
      final second = paired ? _editingOther : null;
      final other = paired
          ? Map.of(explicitStudioStyle(_other))
          : const <String, String>{};
      final snapshot = Map.of(close ? explicitStudioStyle(value) : value);
      const storage = ThemeBackupPictures();
      await _media.save(
        themes: [
          if (close) snapshot,
          if (close && paired) other,
          if (key == savedButtonsKey || key == savedThemesKey)
            ...snapshot.values.map(studioValues),
        ],
        create: storage.store,
        discard: storage.discard,
        persist: () => db.transaction(() async {
          final dao = db.settingsDao;
          await dao.put(key, jsonEncode(snapshot));
          if (close) {
            if (writeMode) {
              await dao.put(
                'ui.theme',
                (snapshot['scheme'] == 'day'
                        ? ThemePreference.light
                        : ThemePreference.dark)
                    .name,
              );
            }
            if (cycle != null) {
              await dao.put(studioCycleKey, cycle);
            } else {
              await dao.remove(studioCycleKey);
            }
            if (name != null || second != null) {
              final saved = studioValues(await dao.get(savedThemesKey));
              await dao.put(
                savedThemesKey,
                jsonEncode({
                  ...saved,
                  ?second: jsonEncode(other),
                  ?name: jsonEncode(snapshot),
                }),
              );
            }
          }
        }),
      );
      if (mounted) saved?.call();
      if (mounted && writeMode) {
        await ref.read(appPreferencesProvider.notifier).reloadFromStorage();
      }
      if (mounted && close) {
        _leaving = true;
        Navigator.pop(context);
      }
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
        final bytes = await ThemePackage.encode(
          _paired ? {...draft, 'scheme': dayPreview ? 'day' : 'night'} : draft,
          other: _paired
              ? {..._other, 'scheme': dayPreview ? 'night' : 'day'}
              : null,
          media: _media,
        );
        final path = await FilePicker.saveFile(
          fileName: 'PVPNASS-theme.json',
          bytes: bytes,
        );
        if (path != null && mounted) {
          notice(context, l.fileSaved, kind: NoticeKind.success);
        }
      } else {
        final bytes = await _documents.theme();
        if (bytes == null || !mounted) return;
        final imported = await ThemePackage.read(bytes, media: _media);
        if (!mounted) return;
        if (imported.length == 1) {
          _select(imported.first);
        } else {
          setState(() {
            draft = imported.first;
            _other = imported.last;
            _paired = true;
            dayPreview = draft['scheme'] == 'day';
            _editing = null;
            _editingOther = null;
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
      final bytes = await _documents.picture();
      if (bytes == null || !mounted) return;
      final wallpaper = key == 'wallpaper';
      final id = await saveStudioBytes(
        bytes,
        wallpaper: wallpaper,
        draft: _media,
      );
      if (mounted) {
        setState(() {
          draft[key] = id;
          if (wallpaper) {
            draft
              ..remove('photoX')
              ..remove('photoY')
              ..remove('photoZoom')
              ..['background'] = 'photo';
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
    _media.retain(this, [draft, _other]);
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final saved = studioValues(ref.watch(optionProvider(savedThemesKey)).value);
    final buttonsSaved = studioValues(
      ref.watch(optionProvider(savedButtonsKey)).value,
    );
    Future<void> startProject() async {
      final name = await nameArtwork(context, {
        ...saved,
        ?_editingOther: '',
      }, button: false);
      if (name == null || !mounted) return;
      setState(() => _editing = name);
      _switch(1);
    }

    Future<void> saveNamed({required bool button}) async {
      final library = button ? buttonsSaved : saved;
      final name = await nameArtwork(context, {
        ...library,
        if (!button) ...{?_editing: '', ?_editingOther: ''},
      }, button: button);
      if (name == null || !mounted) return;
      await persist(button ? savedButtonsKey : savedThemesKey, {
        ...library,
        name: jsonEncode(button ? buttonOf(draft) : draft),
      });
    }

    Widget saveArt({required bool button}) => OutlinedButton.icon(
      key: Key(button ? 'studio-save-button' : 'studio-save-theme'),
      onPressed: busy ? null : () => saveNamed(button: button),
      icon: const Icon(Icons.bookmark_add_outlined),
      label: Text(button ? l.studioButtonSave : l.themeSave),
    );
    Widget project() => OutlinedButton.icon(
      key: const Key('studio-new-theme'),
      onPressed: busy ? null : startProject,
      icon: const Icon(Icons.add_rounded),
      label: Text(l.studioNew),
    );
    Widget percentage(String key, String title, int start, {int min = 0}) {
      final v = (int.tryParse(draft[key] ?? '') ?? start).clamp(min, 100);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OptionHelp(
            title: title,
            message: switch (key) {
              'gradientStrength' => l.appearanceGradientHelp,
              'buttonArtSize' => l.appearanceFrameHelp,
              _ => l.appearancePictureHelp,
            },
            child: Text(
              '$title · $v%', // i18n-ignore percent
              style: theme.textTheme.titleSmall,
            ),
          ),
          Slider(
            key: ValueKey('studio-slider-$key'),
            min: min.toDouble(),
            max: 100,
            divisions: 100 - min,
            value: v.toDouble(),
            label: '$v%', // i18n-ignore percent
            onChanged: (value) =>
                setState(() => draft[key] = value.round().toString()),
          ),
        ],
      );
    }

    final preview = !dayPreview ? AppTheme.dark(draft) : AppTheme.light(draft);
    final animationHelp = theme.platform == TargetPlatform.android
        ? l.appearanceAnimationHelpAndroid
        : l.appearanceAnimationHelp;
    final labels = _catalog.labels;
    final accent = accentOf(draft);
    final auraLayout = draft['layout'] != 'panels';
    final showTimer = !auraLayout || draft['timer'] != 'off';
    final showStatus = !auraLayout || draft['status'] != 'off';
    final alphaLabel = "${draft['transparency'] ?? 78}%";
    Widget heading(String text, [String? help]) {
      final label = Semantics(
        header: true,
        child: Text(text, style: theme.textTheme.titleMedium),
      );
      if (help != null) {
        return OptionHelp(title: text, message: help, child: label);
      }
      return Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: label,
      );
    }

    Widget toggle({
      required String title,
      required String help,
      required bool value,
      required ValueChanged<bool> onChanged,
      Widget? subtitle,
      Key? key,
      EdgeInsetsGeometry? contentPadding,
    }) => OptionHelp(
      title: title,
      message: help,
      child: SwitchListTile(
        key: key,
        title: Text(title),
        subtitle: subtitle,
        contentPadding: contentPadding ?? EdgeInsets.zero,
        value: value,
        onChanged: busy ? null : onChanged,
      ),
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
      'blend': l.studioCustomGradient,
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
        ref.watch(motionAllowedProvider) &&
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
    bool matchesPreset(Map<String, String> spec) =>
        draft['accent'] == spec['accent'] &&
        draft['power'] == spec['power'] &&
        draft['background'] == spec['background'] &&
        (theme.platform != TargetPlatform.android ||
            auraLayout == (spec['layout'] != 'panels'));
    void choosePreset(Map<String, String> spec) {
      if (busy) return;
      final mode = ref.read(appPreferencesProvider).theme;
      setState(() {
        draft = {...spec};
        _requestedScheme = spec.containsKey('scheme');
        if (_paired) {
          draft['scheme'] = dayPreview ? 'day' : 'night';
        } else if (mode == ThemePreference.system ||
            mode == ThemePreference.scheduled) {
          dayPreview = ref.read(activeDayProvider);
        } else {
          dayPreview =
              spec['scheme'] == 'day' ||
              !spec.containsKey('scheme') &&
                  theme.brightness == Brightness.light;
        }
      });
    }

    Future<void> setColor(String field, String label, Color initial) async {
      final chosen = await chooseStudioColor(
        context,
        initial: initial,
        title: label,
      );
      if (chosen != null && mounted) {
        setState(() => draft[field] = colorCode(chosen));
      }
    }

    Widget colorPicker(String field, String label, Color initial) => IconButton(
      key: Key('studio-color-$field'),
      tooltip: l.studioColorPick,
      icon: const Icon(Icons.colorize),
      onPressed: busy ? null : () => setColor(field, label, initial),
    );
    Widget colorRow(String key, String title) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heading(title, l.appearanceColorHelp),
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
            colorPicker(
              key,
              title,
              studioColor(
                draft,
                key,
                studioColor(draft, 'onColor', PvColors.signal),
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
          ? matchesPreset(spec)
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
          onTap: preset
              ? () => choosePreset(spec)
              : () => setState(() {
                  if (icon) {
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
    final size = MediaQuery.sizeOf(context);
    final height = size.height - MediaQuery.viewInsetsOf(context).bottom;
    final wide = size.width >= 960 && height >= 500;
    final available = wide
        ? size.width.clamp(0, 1080) * .56
        : size.width.clamp(0, 620);
    final columns =
        ((available - 36) / MediaQuery.textScalerOf(context).scale(147))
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
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              project(),
              FilledButton.tonalIcon(
                key: const Key('studio-quick-buttons'),
                onPressed: () => _switch(3),
                icon: const Icon(Icons.touch_app_rounded),
                label: Text(l.studioButtons),
              ),
            ],
          ),
        ),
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
        heading(l.auraMode, l.appearanceLayoutHelp),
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
            toggle(
              title: option.value,
              help: l.appearanceHomeHelp,
              value: draft[option.key] != 'off',
              onChanged: (v) =>
                  setState(() => draft[option.key] = v ? 'on' : 'off'),
            ),
        if (auraLayout)
          ShortcutEditor(
            style: draft,
            change: (key, value) => setState(() => draft[key] = value),
          ),
        heading(l.settingsTheme, l.appearanceBrightnessHelp),
        Wrap(
          spacing: 8,
          children: [
            for (final v in [true, false])
              ChoiceChip(
                label: Text(v ? l.themeLight : l.themeDark),
                selected: v == dayPreview,
                onSelected: (_) => _switchDay(v, choose: true),
              ),
          ],
        ),
        toggle(
          key: const Key('studio-separate'),
          help: l.appearancePairHelp,
          contentPadding: EdgeInsets.zero,
          title: l.studioPair,
          subtitle: Text(l.studioPairHint),
          value: _paired,
          onChanged: (v) => setState(() {
            _paired = v;
            if (v && _other.isEmpty) {
              _other = {...draft, 'scheme': dayPreview ? 'night' : 'day'};
            }
          }),
        ),
        if (_paired) ...[
          Text(l.studioPairActive(dayPreview ? l.studioDay : l.studioNight)),
          TextButton.icon(
            onPressed: () => setState(
              () => _other = {...draft, 'scheme': dayPreview ? 'night' : 'day'},
            ),
            icon: const Icon(Icons.copy_all_rounded),
            label: Text(l.studioPairMirror),
          ),
        ],
        heading(l.studioCompare, l.studioCompareHelp),
        DayCompare(
          day: !_paired || dayPreview ? draft : _other,
          night: !_paired || !dayPreview ? draft : _other,
        ),
        const SizedBox(height: 8),
        Text(l.studioCompareHelp, style: theme.textTheme.bodySmall),
        if (showTimer) ...[
          heading(l.studioTimer, l.appearanceTimerHelp),
          choices('clock', 'normal', {
            'normal': l.listRegular,
            'tech': l.studioDigital,
            'thin': l.studioThin,
          }),
        ],
      ],
      if (tab == 1) ...[
        heading(l.themeAccent, l.appearanceAccentHelp),
        if (ref.watch(appearanceValueProvider('ui.dynamicAccent')) == 'on')
          Text(l.appearanceAccentOverride, style: theme.textTheme.bodySmall),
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
              key: const Key('studio-color-accent'),
              tooltip: l.themeCustom,
              icon: const Icon(Icons.colorize),
              onPressed: busy
                  ? null
                  : () => setColor('accent', l.themeAccent, accent),
            ),
          ],
        ),
        if (!dayPreview)
          toggle(
            contentPadding: EdgeInsets.zero,
            title: l.themeBlack,
            help: l.appearanceBlackHelp,
            value: draft['black'] == 'on',
            onChanged: (v) => setState(() => draft['black'] = v ? 'on' : 'off'),
          ),
        colorRow('onColor', l.studioSignal),
        if (auraLayout && showStatus) colorRow('statusColor', l.studioStatus),
      ],
      if (tab == 2) ...[
        heading(l.studioPanel, l.appearanceCardsHelp),
        choices('card', 'liquid', {
          'classic': l.themeClassic,
          'liquid': l.studioGlass,
          'matte': l.studioMatte,
          'outline': l.studioBorder,
          'minimal': l.studioMinimal,
        }),
        if ((draft['card'] ?? 'liquid') == 'liquid') ...[
          if (ref.watch(reduceTransparencyProvider) ||
              ref.watch(glassQualityProvider) == GlassQuality.low)
            Text(l.appearanceOpacityOverride, style: theme.textTheme.bodySmall),
          // Прячем только неактивные настройки, сохраняя значения в черновике.
          if (draft['blur'] != 'off' || draft['transparency'] == '0') ...[
            heading(l.studioOpacity, l.appearanceGlassHelp),
            Slider(
              min: 0,
              max: 100,
              divisions: 100,
              value: studioPercent(draft, 'transparency', 78).toDouble(),
              label: alphaLabel,
              onChanged: (v) =>
                  setState(() => draft['transparency'] = v.round().toString()),
            ),
          ],
          if (draft['transparency'] != '0')
            toggle(
              contentPadding: EdgeInsets.zero,
              title: l.studioBlur,
              help: l.appearanceBlurHelp,
              value: draft['blur'] == 'off',
              onChanged: (v) =>
                  setState(() => draft['blur'] = v ? 'off' : 'on'),
            ),
        ],
        heading(l.studioRounding, l.appearanceRadiusHelp),
        choices('radius', 'round', {
          'sharp': l.studioSquare,
          'regular': l.listRegular,
          'round': l.studioRound,
        }),
        heading(l.themeBackground, l.appearanceImageHelp),
        if (draft['background'] == 'blend') ...[
          for (final (key, title, value) in [
            ('gradientFrom', l.studioGradientFrom, gradientStart(draft)),
            ('gradientTo', l.studioGradientTo, gradientEnd(draft)),
          ])
            ListTile(
              key: Key('studio-color-$key'),
              contentPadding: EdgeInsets.zero,
              title: Text(title),
              subtitle: Text('#${colorCode(value)}'), // i18n-ignore HEX
              leading: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: value,
                  border: Border.all(color: theme.colorScheme.outline),
                ),
              ),
              trailing: const Icon(Icons.colorize),
              onTap: busy ? null : () => setColor(key, title, value),
            ),
          TextButton.icon(
            key: const Key('studio-gradient-swap'),
            onPressed: () => setState(() {
              final start = colorCode(gradientStart(draft));
              draft['gradientFrom'] = colorCode(gradientEnd(draft));
              draft['gradientTo'] = start;
            }),
            icon: const Icon(Icons.swap_vert_rounded),
            label: Text(l.studioGradientSwap),
          ),
          OptionHelp(
            title: l.studioGradientRotate,
            message: l.appearanceGradientHelp,
            child: Text(
              '${l.studioGradientRotate} · ${(studioPercent(draft, 'gradientAngle', 14) * 3.6).round()}°', // i18n-ignore degrees
              style: theme.textTheme.titleSmall,
            ),
          ),
          Slider(
            key: const Key('studio-gradient-angle'),
            max: 100,
            divisions: 100,
            value: studioPercent(draft, 'gradientAngle', 14).toDouble(),
            onChanged: (v) =>
                setState(() => draft['gradientAngle'] = v.round().toString()),
          ),
          percentage('gradientStrength', l.studioGradientBlend, 78),
        ] else
          OutlinedButton.icon(
            key: const Key('studio-gradient-start'),
            onPressed: () => setState(() => draft['background'] = 'blend'),
            icon: const Icon(Icons.gradient_rounded),
            label: Text(l.studioCustomGradient),
          ),
        if (landscapeAssets.containsKey(draft['background']))
          toggle(
            contentPadding: EdgeInsets.zero,
            title: l.studioDepth,
            help: animationHelp,
            subtitle: Text(
              motion ? l.studioDepthHint : l.appearanceMotionOverride,
            ),
            value: draft['depth'] != 'off',
            onChanged: (v) => setState(() => draft['depth'] = v ? 'on' : 'off'),
          ),
        upload('wallpaper', l.themeWallpaper),
        if (draft['background'] == 'photo') ...[
          OutlinedButton.icon(
            key: const Key('studio-photo-position'),
            onPressed: busy
                ? null
                : () async {
                    final v = await choosePhotoPosition(
                      context,
                      draft,
                      preview,
                    );
                    if (v != null && mounted) setState(() => draft.addAll(v));
                  },
            icon: const Icon(Icons.crop_rounded),
            label: Text(l.studioPhotoPosition),
          ),
          percentage('dimming', l.studioDimming, dayPreview ? 78 : 64),
          toggle(
            contentPadding: EdgeInsets.zero,
            title: l.studioPhotoMotion,
            help: animationHelp,
            subtitle: motion ? null : Text(l.appearanceMotionOverride),
            value: draft['photoMotion'] != 'off',
            onChanged: (v) =>
                setState(() => draft['photoMotion'] = v ? 'on' : 'off'),
          ),
        ],
        Text(l.studioMediaHelp, style: theme.textTheme.bodySmall),
        grid([
          for (final e in backgrounds.entries)
            tile(e.key, e.value, {...draft, 'background': e.key}),
        ]),
      ],
      if (tab == 3) ...[
        ListTile(
          key: const Key('studio-telegram'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.send_rounded),
          title: Text(l.studioTelegram),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: busy ? null : _telegram,
        ),
        if (buttonsSaved.isNotEmpty)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.studioMyButtons),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _switch(5),
          ),
        if (stickerStyles.contains(draft['power']))
          toggle(
            title: l.studioDynamic,
            help: l.appearanceDynamicHelp,
            value: draft['dynamic'] == 'on',
            onChanged: (v) =>
                setState(() => draft['dynamic'] = v ? 'on' : 'off'),
          ),
        heading(l.studioButtonSize, l.appearancePowerHelp),
        _SizeSelector(
          value: draft['buttonSize'] ?? 'normal',
          onChanged: (v) => setState(() => draft['buttonSize'] = v),
        ),
        if (const ['off', 'busy', 'on'].any(draft.containsKey)) ...[
          heading(l.studioFrame, l.appearanceFrameHelp),
          choices('buttonFrame', 'theme', {
            'theme': l.studioFrameTheme,
            'free': l.studioFrameFree,
            'circle': l.studioFrameCircle,
            'tile': l.studioFrameTile,
          }),
          percentage('buttonArtSize', l.studioArtScale, 65, min: 30),
          toggle(
            contentPadding: EdgeInsets.zero,
            title: l.studioButtonMotion,
            help: animationHelp,
            subtitle: motion ? null : Text(l.appearanceMotionOverride),
            value: draft['buttonMotion'] != 'off',
            onChanged: (v) =>
                setState(() => draft['buttonMotion'] = v ? 'on' : 'off'),
          ),
        ],
        toggle(
          key: const Key('studio-button-badge'),
          help: l.appearanceBadgeHelp,
          contentPadding: EdgeInsets.zero,
          title: l.studioButtonBadge,
          value: draft['buttonBadge'] != 'off',
          onChanged: (v) =>
              setState(() => draft['buttonBadge'] = v ? 'on' : 'off'),
        ),
        saveArt(button: true),
        heading(l.themePower, l.appearancePowerHelp),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final item in {
              'all': l.studioAllButtons,
              'effects': l.studioButtonEffects,
              'faces': l.studioButtonFaces,
              'mine': l.studioCustom,
            }.entries)
              ChoiceChip(
                key: ValueKey('power-filter-${item.key}'),
                label: Text(item.value),
                selected: _buttonFilter == item.key,
                onSelected: (_) => setState(() => _buttonFilter = item.key),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (_buttonFilter != 'mine')
          grid([
            for (final e in buttons.entries)
              if (_buttonFilter == 'all' ||
                  (_buttonFilter == 'faces') == stickerStyles.contains(e.key))
                tile(e.key, e.value, {
                  'accent': colorCode(accent),
                  'power': e.key,
                }, icon: true),
          ]),
        heading(l.studioCustom),
        Text(l.studioButtonHint, style: theme.textTheme.bodySmall),
        for (final item in {
          'off': l.statusOff,
          'busy': l.statusBusy,
          'on': l.statusOn,
        }.entries)
          upload(item.key, item.value),
        Text(l.studioMediaHelp, style: theme.textTheme.bodySmall),
      ],
      if (tab == 5) ...[
        const SizedBox(height: 10),
        Text(l.studioMyHint, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [project(), saveArt(button: false)],
        ),
        heading(l.themeSaved),
        if (saved.isEmpty)
          Text(l.studioNewHint, style: theme.textTheme.bodySmall),
        for (final name in saved.keys)
          StudioLibraryEntry(
            name: name,
            library: saved,
            reserved: {?_editing, ?_editingOther},
            button: false,
            style: draft,
            update: (items) async {
              final added = items.keys.where((id) => !saved.containsKey(id));
              final renamed = added.length == 1 ? added.first : null;
              await persist(
                savedThemesKey,
                items,
                saved: () {
                  if (items.containsKey(name)) return;
                  setState(() {
                    if (_editing == name) _editing = renamed;
                    if (_editingOther == name) _editingOther = renamed;
                  });
                },
              );
            },
            select: _select,
          ),
        heading(l.studioMyButtons),
        Text(l.studioButtonReuse, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            saveArt(button: true),
            FilledButton.tonalIcon(
              key: const Key('studio-mine-telegram'),
              onPressed: busy ? null : _telegram,
              icon: const Icon(Icons.send_rounded),
              label: Text(l.studioTelegram),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (buttonsSaved.isEmpty)
          Text(l.studioButtonEmpty, style: theme.textTheme.bodySmall),
        for (final name in buttonsSaved.keys)
          StudioLibraryEntry(
            name: name,
            library: buttonsSaved,
            button: true,
            style: draft,
            update: (items) => persist(savedButtonsKey, items),
            select: (item, {editAs}) {
              setState(() {
                draft = applyButton(draft, item);
                phase = 'off';
              });
              _switch(3);
            },
          ),
        const SizedBox(height: 20),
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
    Widget samplePower(double size) => SeasonPower(
      style: draft,
      phase: stage,
      child: SizedBox.square(
        dimension: size * buttonSize(draft),
        child: FittedBox(
          child: PowerEffect(
            phase: stage,
            preview: draft,
            label: l.studioPhase,
            onPressed: advance,
          ),
        ),
      ),
    );
    final buttonPreview = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Expanded(child: Center(child: samplePower(wide ? 166 : 122))),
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
    final previewCard = Semantics(
      label: l.themePreview,
      child: Theme(
        data: preview,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(studioRadius(draft, 26)),
          child: SizedBox(
            height:
                (tab == 3
                    ? 174
                    : 137 +
                          (auraLayout && draft['shortcuts'] == 'on' ? 29 : 0)) +
                MediaQuery.textScalerOf(context).scale(52) +
                (wide ? 124 : 0),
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
                            phase ==
                                    'on' // i18n-ignore timer example
                                ? '00:12:34'
                                : '00:00:00',
                            style: clockStyle(
                              draft,
                              preview.textTheme.titleMedium!,
                              16,
                            ),
                          ),
                        const SizedBox(height: 4),
                        samplePower(wide ? 136 : 64),
                        const SizedBox(height: 6),
                        if (showStatus)
                          Text(
                            previewLabel,
                            style: preview.textTheme.bodySmall?.copyWith(
                              color: auraLayout && phase == 'on'
                                  ? studioStatusColor(
                                      draft,
                                      preview.colorScheme,
                                    )
                                  : null,
                            ),
                          ),
                        const SizedBox(height: 5),
                        if (auraLayout && draft['shortcuts'] == 'on') ...[
                          ActionShelf(
                            style: draft,
                            commands: const {},
                            preview: true,
                          ),
                          const SizedBox(height: 5),
                        ],
                        StudioServerPreview(style: draft, small: true),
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
                    onPressed: () => _switchDay(!dayPreview),
                  ),
                ),
                Positioned(
                  top: 2,
                  left: 3,
                  child: IconButton(
                    icon: const Icon(Icons.fullscreen_rounded),
                    tooltip: l.studioView,
                    onPressed: () async {
                      setState(() => _fullscreen = true);
                      try {
                        await showDialog<void>(
                          context: context,
                          builder: (ctx) => Theme(
                            data: preview,
                            child: StudioHomePreview(
                              style: Map.of(draft),
                              animated: motion,
                              phase: phase,
                              change: (v) {
                                if (mounted) setState(() => phase = v);
                              },
                            ),
                          ),
                        );
                      } finally {
                        if (mounted) setState(() => _fullscreen = false);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final selectedPreset = tab == 0
        ? presets.values.where((v) => matchesPreset(v.$2)).firstOrNull
        : null;
    final sample = tab != 0
        ? previewCard
        : StudioCarousel(
            name: selectedPreset?.$1 ?? _editing ?? l.appearanceThemeDraft,
            description: l.appearanceThemeLabels(
              backgrounds[draft['background']] ?? l.themeWaves,
              buttons[draft['power']] ?? l.themeClassic,
            ),
            motion: motion,
            onStep:
                busy ||
                    cards.isEmpty ||
                    (cards.length == 1 && matchesPreset(cards.single.value.$2))
                ? null
                : (delta) {
                    final current = cards.indexWhere(
                      (e) => matchesPreset(e.value.$2),
                    );
                    final next = current < 0
                        ? (delta < 0 ? cards.length - 1 : 0)
                        : (current + delta) % cards.length;
                    choosePreset(cards[next].value.$2);
                  },
            child: previewCard,
          );
    final tall =
        !wide &&
        height > (tab == 0 ? 710 : 600) &&
        MediaQuery.textScalerOf(context).scale(14) <= 18;
    return PopScope(
      canPop: (!_changed && !busy) || _leaving,
      onPopInvokedWithResult: (popped, _) async {
        if (!popped) await _leave();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () async {
            if (query.isNotEmpty) {
              _search.clear();
              setState(() => query = '');
              FocusScope.of(context).unfocus();
            } else {
              await _leave();
            }
          },
        },
        child: TickerMode(
          enabled: !_fullscreen,
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: theme.scaffoldBackgroundColor,
              titleSpacing: 4,
              scrolledUnderElevation: 0,
              title: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _editing == null
                      ? l.themeStudio
                      : l.studioNameNotice(_editing!),
                  maxLines: 1,
                ),
              ),
              actions: [
                IconButton(
                  icon: Icon(Icons.restart_alt, semanticLabel: l.resetValue),
                  onPressed: () => setState(() {
                    draft = {...auraStyle};
                    _requestedScheme = false;
                    if (!_paired) {
                      dayPreview = theme.brightness == Brightness.light;
                    } else {
                      draft['scheme'] = dayPreview ? 'day' : 'night';
                    }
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
                      constraints: BoxConstraints(maxWidth: wide ? 1080 : 620),
                      child: Row(
                        children: [
                          if (wide)
                            Expanded(
                              flex: 44,
                              child: SingleChildScrollView(
                                primary: false,
                                padding: const EdgeInsets.all(18),
                                child: sample,
                              ),
                            ),
                          Expanded(
                            key: const Key('studio-options'),
                            flex: 56,
                            child: Column(
                              children: [
                                if (tall && !_compactPreview)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      18,
                                      12,
                                      18,
                                      0,
                                    ),
                                    child: sample,
                                  ),
                                if (tall)
                                  TextButton.icon(
                                    key: const Key('studio-collapse'),
                                    onPressed: () => setState(
                                      () => _compactPreview = !_compactPreview,
                                    ),
                                    style: TextButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                      foregroundColor:
                                          theme.colorScheme.onSurfaceVariant,
                                    ),
                                    icon: Icon(
                                      _compactPreview
                                          ? Icons.keyboard_arrow_down_rounded
                                          : Icons.keyboard_arrow_up_rounded,
                                    ),
                                    label: Text(
                                      _compactPreview
                                          ? l.studioExpandPreview
                                          : l.studioShrinkPreview,
                                    ),
                                  ),
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    16,
                                    tall ? 0 : 10,
                                    16,
                                    10,
                                  ),
                                  child: StudioTabs(
                                    selected: tab,
                                    labels: tabs,
                                    select: _switch,
                                  ),
                                ),
                                if (busy) const LinearProgressIndicator(),
                                Expanded(
                                  child: Reveal(
                                    key: ValueKey(tab),
                                    child: ListView(
                                      controller: _list,
                                      padding: const EdgeInsets.fromLTRB(
                                        18,
                                        0,
                                        18,
                                        28,
                                      ),
                                      children: [
                                        if (!tall && !wide) sample,
                                        ...content,
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
