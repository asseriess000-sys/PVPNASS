import 'package:pvpnass/domain/settings/home_actions.dart';

/// Редактор и резервная копия проверяют одни и те же параметры.
/// Во внешнем файле нет произвольных команд, ссылок или путей к файлам.
abstract final class StudioFields {
  static const images = {'wallpaper', 'off', 'busy', 'on'};
  static const fields = {
    'background',
    'accent',
    'onColor',
    'statusColor',
    'clock',
    'card',
    'layout',
    'radius',
    'dynamic',
    'depth',
    'black',
    'scheme',
    'power',
    'buttonSize',
    'logo',
    'status',
    'timer',
    'hint',
    'subscription',
    'traffic',
    'blur',
    'transparency',
    'dimming',
    'photoMotion',
    'photoX',
    'photoY',
    'photoZoom',
    'gradientFrom',
    'gradientTo',
    'gradientAngle',
    'gradientStrength',
    'buttonMotion',
    'buttonArtSize',
    'buttonFrame',
    'buttonBadge',
    'shortcuts',
    'quickItems',
    'folders',
  };

  static const backgrounds = {
    'alps',
    'holiday',
    'terminal',
    'esports',
    'carbon',
    'carbonGold',
    'aurora',
    'kyoto',
    'pixels',
    'fireflies',
    'polar',
    'tawny',
    'kitten',
    'dolphins',
    'gradient',
    'mesh',
    'cosmos',
    'sakura',
    'tide',
    'mountain',
    'lake',
    'sunset',
    'snow',
    'matrix',
    'forest',
    'river',
    'pines',
    'winter',
    'neon',
    'tokyo',
    'paris',
    'city',
    'dubai',
    'earth',
    'lofi',
    'cyber',
    'night',
    'stars',
    'retro',
    'rain',
    'ocean',
    'fuji',
    'woods',
    'lava',
    'sky',
    'cotton',
    'portal',
    'waves',
    'orbit',
    'glow',
    'flat',
    'photo',
    'blend',
  };
  static const powerStyles = {
    'classic',
    'glass',
    'minimal',
    'aura',
    'solid',
    'beams',
    'gem',
    'grin',
    'bud',
    'sprite',
    'bot',
    'astronaut',
    'fox',
    'owl',
    'dog',
    'eyes',
    'dolphin',
    'duck',
    'panda',
    'cat',
    'ghost',
    'heart',
    'bolt',
    'shield',
    'lever',
    'torch',
  };

  static final _color = RegExp(r'^[a-fA-F0-9]{6}$');
  static final _percent = RegExp(r'^(?:100|[1-9]?[0-9])$');

  // Список ключей синхронизирован с редактором тем отдельным тестом.
  static bool valid(String key, String value) => switch (key) {
    'quickItems' => HomeAction.valid(value),
    'accent' ||
    'onColor' ||
    'statusColor' ||
    'gradientFrom' ||
    'gradientTo' => _color.hasMatch(value),
    'transparency' ||
    'dimming' ||
    'buttonArtSize' ||
    'gradientAngle' ||
    'gradientStrength' ||
    'photoX' ||
    'photoY' ||
    'photoZoom' => _percent.hasMatch(value),
    'background' => backgrounds.contains(value),
    'power' => powerStyles.contains(value),
    'clock' => const {'normal', 'tech', 'thin'}.contains(value),
    'card' => const {
      'classic',
      'liquid',
      'outline',
      'minimal',
      'matte',
    }.contains(value),
    'layout' => value == 'aura' || value == 'panels',
    'radius' => const {'sharp', 'regular', 'round'}.contains(value),
    'scheme' => value == 'day' || value == 'night',
    'buttonSize' => const {'small', 'normal', 'large'}.contains(value),
    'buttonFrame' => const {'theme', 'free', 'circle', 'tile'}.contains(value),
    'buttonBadge' ||
    'photoMotion' ||
    'buttonMotion' ||
    'shortcuts' ||
    'folders' ||
    'dynamic' ||
    'depth' ||
    'black' ||
    'logo' ||
    'status' ||
    'timer' ||
    'hint' ||
    'subscription' ||
    'traffic' ||
    'blur' => value == 'on' || value == 'off',
    _ => false,
  };
}
