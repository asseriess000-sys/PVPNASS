import 'dart:async';
import 'dart:collection';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/themes/telegram_stickers.dart';
import 'package:pvpnass/ui/theme/motion_picture.dart';

/// Не отправляем запросы для промотанных элементов. Для сетки загружаются
/// только миниатюры, до трёх одновременно и без запуска анимации.
class StickerPreviews {
  StickerPreviews(this.source);
  final StickerGateway source;
  static const _capacity = 48;
  static const _queueLimit = 192;
  final _pending = Queue<_PreviewTask>();
  final _tasks = <String, _PreviewTask>{};
  final _cache = <String, ui.Image>{};
  var _active = 0;
  bool _closed = false;

  /// Получатель владеет собственной ссылкой на кадр и освобождает её в dispose.
  Future<ui.Image?> request(String id, bool Function() visible) {
    if (_closed || !visible()) return Future.value();
    final cached = _cache.remove(id);
    if (cached != null) {
      _cache[id] = cached;
      return Future.value(cached.clone());
    }
    final existing = _tasks[id];
    if (existing != null) return existing.subscribe(visible);
    if (_pending.length >= _queueLimit) {
      _pending.removeWhere((task) {
        if (task.wanted) return false;
        _tasks.remove(task.id);
        task.complete(null);
        return true;
      });
      if (_pending.length >= _queueLimit) return Future.value();
    }
    final task = _tasks[id] = _PreviewTask(id);
    final reply = task.subscribe(visible);
    _pending.add(task);
    _start();
    return reply;
  }

  void _start() {
    while (!_closed && _pending.isNotEmpty && _active < 3) {
      final task = _pending.removeFirst();
      if (!task.wanted) {
        _tasks.remove(task.id);
        task.complete(null);
        continue;
      }
      _active++;
      unawaited(_run(task));
    }
  }

  Future<void> _run(_PreviewTask task) async {
    ui.Image? image;
    try {
      final raw = await source.file(task.id, thumbnail: true);
      if (_closed ||
          !task.wanted ||
          raw.length > PublicStickerGateway.previewLimit) {
        return;
      }
      final decoded = await StudioMedia.thumbnail(raw);
      if (_closed || !task.wanted) {
        decoded.dispose();
        return;
      }
      image = _cache[task.id] = decoded;
      if (_cache.length > _capacity) {
        _cache.remove(_cache.keys.first)?.dispose();
      }
    } on Object {
      // Отдельный сбой миниатюры не должен закрыть набор.
    } finally {
      _tasks.remove(task.id);
      task.complete(image);
      _active--;
      _start();
    }
  }

  void close() {
    if (_closed) return;
    _closed = true;
    for (final task in _tasks.values) {
      task.complete(null);
    }
    _tasks.clear();
    _pending.clear();
    for (final image in _cache.values) {
      image.dispose();
    }
    _cache.clear();
  }
}

class _PreviewTask {
  _PreviewTask(this.id);
  final String id;
  final _clients = <(bool Function(), Completer<ui.Image?>)>[];

  bool get wanted => _clients.any((client) => client.$1());

  Future<ui.Image?> subscribe(bool Function() visible) {
    _clients.removeWhere((client) {
      if (client.$1()) return false;
      client.$2.complete();
      return true;
    });
    final result = Completer<ui.Image?>();
    _clients.add((visible, result));
    return result.future;
  }

  void complete(ui.Image? value) {
    for (final (visible, done) in _clients) {
      done.complete(value != null && visible() ? value.clone() : null);
    }
    _clients.clear();
  }
}

class StickerThumbnail extends StatefulWidget {
  const StickerThumbnail({required this.item, required this.pool, super.key});
  final TelegramSticker item;
  final StickerPreviews pool;
  @override
  State<StickerThumbnail> createState() => _StickerThumbnailState();
}

class _StickerThumbnailState extends State<StickerThumbnail> {
  ui.Image? _image;
  bool _waiting = false;
  int _revision = 0;

  void _load() {
    final revision = ++_revision;
    _image?.dispose();
    _image = null;
    final id = widget.item.thumbnail;
    _waiting = id != null;
    if (id == null) return;
    bool visible() => mounted && revision == _revision;
    unawaited(
      widget.pool.request(id, visible).then((image) {
        if (!visible()) {
          image?.dispose();
          return;
        }
        setState(() {
          _waiting = false;
          _image = image;
        });
      }),
    );
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(StickerThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.thumbnail != widget.item.thumbnail ||
        oldWidget.pool != widget.pool) {
      _load();
    }
  }

  @override
  void dispose() {
    _revision++;
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_waiting) {
      return Center(
        child: Icon(Icons.more_horiz, color: Theme.of(context).disabledColor),
      );
    }
    if (_image case final image?) {
      return RawImage(image: image, fit: BoxFit.contain);
    }
    return const Center(child: Icon(Icons.emoji_emotions_outlined));
  }
}
