import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/widgets/power_sticker.dart';
import 'package:pvpnass/ui/widgets/scene_painter.dart';

/// Состав каталога зависит только от языка. Переключение образца или ввод
/// запроса не должны заново собирать карты всех тем.
class StudioCatalog {
  StudioCatalog(this._l);
  final AppLocalizations _l;
  late final Map<String, Scene> scenes = sceneCatalog(_l);
  late final List<String> labels = [
    _l.themeRed,
    _l.themeBlue,
    _l.themeMint,
    _l.themeGold,
    _l.themePurple,
    _l.themeRose,
  ];
  late final presets = <String, (String, Map<String, String>)>{
    for (final (i, color) in studioColors.indexed)
      'preset-$i': (
        labels[i],
        currentStudioPreset({
          'accent': colorCode(color),
          'background': ['waves', 'orbit', 'glow'][i % 3],
          'power': ['classic', 'shield', 'bolt'][i % 3],
          if (i == 4) ...auraStyle,
          if (i == 0) 'layout': 'panels',
        }),
      ),
    for (final (id, name, bg, hex, power, light) in [
      ('glass', _l.scGlass, 'mesh', '56A7FE', 'glass', false),
      ('cloud', _l.scCloud, 'mesh', '6AA5DE', 'glass', true),
      ('teal', _l.scTeal, 'mesh', '23D9C0', 'aura', false),
      ('silk', _l.scSilk, 'waves', 'E74480', 'aura', false),
      ('gold', _l.scGold, 'waves', 'FFBE35', 'aura', false),
      ('sapphire', _l.scSapphire, 'waves', '2894FF', 'glass', false),
      ('emerald', _l.scEmerald, 'cosmos', '21CE89', 'glass', false),
      ('alps', _l.scAlps, 'alps', '889EFF', 'glass', false),
      ('dawn', _l.scDawn, 'sunset', 'ED7C7C', 'glass', true),
      ('frost', _l.scFrost, 'snow', '86CDFF', 'glass', true),
      ('holiday', _l.scHoliday, 'holiday', '5EE8AB', 'solid', false),
      ('esports', _l.scEsports, 'esports', 'A13AFF', 'aura', false),
      ('titan', _l.scTitan, 'flat', 'C5CCDF', 'solid', false),
      ('terminal', _l.scTerminal, 'terminal', '56DCD1', 'minimal', false),
      ('obsidian', _l.scObsidian, 'gradient', 'A4B5CB', 'minimal', false),
      ('business', _l.scBusiness, 'flat', '56709F', 'solid', true),
      ('cat', _l.scKitten, 'kitten', 'FFB866', 'cat', false),
      ('dog', _l.scDog, 'forest', 'F6C058', 'dog', false),
      ('owl', _l.scTawny, 'tawny', 'F6B03A', 'owl', false),
      ('eyes', _l.scEyes, 'flat', 'CCEB65', 'eyes', false),
      ('duck', _l.studioDuck, 'lava', 'FFD933', 'duck', false),
      ('panda', _l.studioPanda, 'glow', 'F57C90', 'panda', true),
      ('ghost', _l.studioGhost, 'stars', '87D0FF', 'ghost', false),
      ('peach', _l.studioCat, 'cotton', 'FD9954', 'cat', true),
      ('dolphin', _l.scDolphin, 'dolphins', '1AC5EC', 'dolphin', false),
      ('bud', _l.studioBud, 'mesh', '45E593', 'bud', false),
      ('grin', _l.studioGrin, 'glow', 'FBA23B', 'grin', false),
      ('bot', _l.studioBot, 'retro', 'FF9967', 'bot', false),
      ('astronaut', _l.studioOrbit, 'earth', '99BBFF', 'astronaut', false),
      ('fox', _l.studioFox, 'pines', 'FFAE79', 'fox', false),
      ('gem', _l.studioGem, 'cosmos', '8E86FF', 'gem', false),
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
          if (const {'business', 'titan', 'terminal', 'obsidian'}.contains(id))
            'card': id == 'terminal' ? 'outline' : 'minimal',
          if (id == 'terminal') 'clock': 'tech',
        },
      ),
    for (final s in scenes.entries)
      if (!const {
        'tawny',
        'kitten',
        'dolphins',
        'alps',
        'holiday',
        'terminal',
        'esports',
      }.contains(s.key))
        'scene-${s.key}': (
          s.value.name,
          {
            ...auraStyle,
            'accent': colorCode(Color(s.value.glow)),
            'scheme': s.key == 'kyoto' ? 'day' : 'night',
            'background': s.key,
            if (s.value.family == 'carbon') 'clock': 'tech',
            'power': switch (s.value.family) {
              'carbon' => 'beams',
              'pixels' => 'sprite',
              'aurora' => 'gem',
              'snow' when s.key == 'polar' => 'owl',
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
}
