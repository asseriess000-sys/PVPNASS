import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/themes/telegram_stickers.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/home/sticker_picker.dart';
import 'package:pvpnass/features/home/theme_studio.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

/// В общей очереди ссылок остаётся только один запрос на получение стикера.
/// До освобождения окна выбора последний файл хранится на стороне Android,
/// где он заменяется новой отправкой и удаляется по таймеру или при onStop.
class StickerInbox {
  StickerInbox({
    required this.context,
    required this.enqueue,
    required this.load,
    required this.unlocked,
  });

  final BuildContext context;
  final void Function(Future<void> Function()) enqueue;
  final Future<void> Function() load;
  final bool Function() unlocked;
  static const _channel = MethodChannel('pvpnass/sticker-share');
  bool _active = false;
  bool _scheduled = false;

  void open() {
    _active = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'ready') _schedule();
    });
    _schedule(); // При холодном старте ready мог прийти раньше подписки.
  }

  void close() {
    _active = false;
    _channel.setMethodCallHandler(null);
  }

  void _schedule() {
    if (!_active || _scheduled) return;
    _scheduled = true;
    enqueue(_receive);
  }

  Future<void> _receive() async {
    try {
      final StickerTarget target;
      try {
        if (!_active || !context.mounted) return;
        target = ProviderScope.containerOf(
          context,
          listen: false,
        ).read(stickerTargetProvider);
        if (!unlocked()) await load();
        await WidgetsBinding.instance.endOfFrame;
        while (_active && target.picking != null) {
          await target.picking;
        }
      } finally {
        _scheduled = false;
      }
      if (!_active || !context.mounted) return;
      final item = await _channel.invokeMapMethod<String, Object?>('take');
      if (!_active || !context.mounted || !unlocked() || item == null) return;
      final mime = item['mime'];
      String? url;
      Uint8List? bytes;
      if (mime == 'text/plain') {
        final value = item['url'];
        if (value is! String ||
            !value.startsWith('https://t.me/') ||
            StickerSetName.parse(value) == null) {
          return;
        }
        url = value;
      } else if (const {
        'image/png',
        'image/webp',
        'application/x-tgsticker',
        'video/webm',
      }.contains(mime)) {
        final data = item['bytes'];
        if (data is! Uint8List ||
            data.length > PublicStickerGateway.stickerLimit ||
            data.isEmpty) {
          return;
        }
        bytes = data;
      } else {
        return;
      }
      // За время вызова канала пользователь мог открыть выбор вручную.
      while (_active && target.picking != null) {
        await target.picking;
      }
      if (!_active || !context.mounted || !unlocked()) return;
      final chosen = await chooseStickers(context, url: url, bytes: bytes);
      if (!_active || !context.mounted || !unlocked() || chosen == null) return;
      final apply = target.apply;
      if (apply != null) {
        apply(chosen);
      } else {
        Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => ThemeStudio(stickers: chosen)),
        );
        // Редактор регистрирует apply в initState. Дожидаемся его создания,
        // чтобы следующая отправка дополнила тот же несохранённый черновик.
        await WidgetsBinding.instance.endOfFrame;
      }
    } on PlatformException {
      // Ошибка получения файла не должна мешать запуску приложения.
    } on MissingPluginException {
      // У старой Android-сборки может отсутствовать этот канал.
    } on Object {
      if (_active && context.mounted && unlocked()) {
        notice(
          context,
          AppLocalizations.of(context).themeImageError,
          kind: NoticeKind.error,
        );
      }
    }
  }
}
