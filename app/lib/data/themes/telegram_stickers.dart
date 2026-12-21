import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Для загрузки извлекается только публичное имя. Адрес, текст сообщения,
/// параметры ссылки и содержимое буфера обмена не пересылаются.
abstract final class StickerSetName {
  static final _name = RegExp(r'^[A-Za-z0-9_]{1,64}$');
  static final _link = RegExp(
    r'^(?:(?:https://)?(?:t\.me|telegram\.me)/(?:addstickers|addemoji)/|tg://(?:addstickers|addemoji)\?set=)([a-z0-9_]{1,64})/?$',
    caseSensitive: false,
  );

  static String? parse(String value) {
    if (value.length > 256) return null;
    final text = value.trim();
    if (_name.hasMatch(text)) return text;
    return _link.firstMatch(text)?.group(1);
  }
}

enum StickerKind { image, vector, video }

enum StickerError implements Exception {
  invalid,
  missing,
  network,
  tooLarge,
  busy,
  cancelled,
}

final class TelegramSticker {
  const TelegramSticker({
    required this.id,
    required this.thumbnail,
    required this.kind,
  });
  final String id;
  final String? thumbnail;
  final StickerKind kind;
  static final _id = RegExp(r'^[a-zA-Z0-9_-]{1,256}$');
  static bool validId(Object? v) => v is String && _id.hasMatch(v);
}

class TelegramSet {
  const TelegramSet({
    required this.name,
    required this.title,
    required this.items,
  });
  factory TelegramSet.decode(String requested, Uint8List bytes) {
    if (bytes.length > PublicStickerGateway.metadataLimit) {
      throw StickerError.tooLarge;
    }
    try {
      final Object? raw = jsonDecode(utf8.decode(bytes));
      if (raw
          case {
            'name': final String name,
            'stickers': final List<Object?> items,
          }
          when name.toLowerCase() == requested.toLowerCase() &&
              StickerSetName.parse(name) == name) {
        if (items.length > 1000) throw StickerError.tooLarge;
        final unique = <String>{};
        final entries = <TelegramSticker>[];
        for (final v in items) {
          if (v is! Map<String, Object?>) continue;
          final id = v['fileId'];
          final thumb = v['thumbnailFileId'];
          if (id is! String ||
              !TelegramSticker.validId(id) ||
              !unique.add(id)) {
            continue;
          }
          final size = v['fileSize'];
          if (size is num &&
              (size < 0 || size > PublicStickerGateway.stickerLimit)) {
            continue;
          }
          entries.add(
            TelegramSticker(
              id: id,
              thumbnail: thumb is String && TelegramSticker.validId(thumb)
                  ? thumb
                  : null,
              kind: v['isVideo'] == true
                  ? StickerKind.video
                  : v['isAnimated'] == true
                  ? StickerKind.vector
                  : StickerKind.image,
            ),
          );
        }
        if (entries.isEmpty) throw StickerError.missing;
        final title = raw['title'];
        return TelegramSet(
          name: name,
          title:
              title is String &&
                  title.length <= 100 &&
                  title.trim().isNotEmpty &&
                  !RegExp(r'[\x00-\x1f\u202a-\u202e\u2066-\u2069]')
                      .hasMatch(title)
              ? title.trim()
              : name,
          items: List.unmodifiable(entries),
        );
      }
    } on StickerError {
      rethrow;
    } on Object {
      throw StickerError.invalid;
    }
    throw StickerError.invalid;
  }

  final String name;
  final String title;
  final List<TelegramSticker> items;
}

abstract interface class StickerGateway {
  Future<TelegramSet> load(String name);
  Future<Uint8List> file(String id, {bool thumbnail = false});
  void close();
}

typedef StickerFetch = Future<Uint8List> Function(Uri uri, int limit);

/// Без Telegram-сессии, cookies, пользовательских заголовков и перенаправлений.
/// Запросы выполняются только после команды пользователя в окне импорта.
final class PublicStickerGateway implements StickerGateway {
  PublicStickerGateway({StickerFetch? fetch}) : _fetchOverride = fetch;
  static const host = 'stickerapi.sbs';
  static const int metadataLimit = 1024 * 1024;
  static const int stickerLimit = 2 * 1024 * 1024;
  static const int previewLimit = 160 * 1024;
  final StickerFetch? _fetchOverride;
  HttpClient? _client;
  bool _closed = false;

  @override
  Future<TelegramSet> load(String name) async {
    if (StickerSetName.parse(name) != name) throw StickerError.invalid;
    final bytes = await _fetch(
      Uri.https(host, '/api/telegram/stickers/$name'),
      metadataLimit,
    );
    return TelegramSet.decode(name, bytes);
  }

  @override
  Future<Uint8List> file(String id, {bool thumbnail = false}) async {
    if (!TelegramSticker.validId(id)) throw StickerError.invalid;
    return await _fetch(
      Uri.https(host, '/api/telegram/file/$id/download'),
      thumbnail ? previewLimit : stickerLimit,
    );
  }

  Future<Uint8List> _fetch(Uri uri, int limit) async {
    if (_closed) throw StickerError.cancelled;
    try {
      final bytes = await (_fetchOverride ?? _download)(uri, limit);
      if (_closed) throw StickerError.cancelled;
      if (bytes.isEmpty) throw StickerError.invalid;
      if (bytes.length > limit) throw StickerError.tooLarge;
      return bytes;
    } on StickerError {
      rethrow;
    } on Object {
      throw _closed ? StickerError.cancelled : StickerError.network;
    }
  }

  Future<Uint8List> _download(Uri uri, int limit) async {
    final client = _client ??= HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      ..idleTimeout = const Duration(seconds: 6)
      ..maxConnectionsPerHost = 5
      ..userAgent = null;
    final request = await client
        .getUrl(uri)
        .timeout(const Duration(seconds: 10));
    request.followRedirects = false;
    try {
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode == 404) throw StickerError.missing;
      if (response.statusCode == 429) throw StickerError.busy;
      if (response.statusCode != 200) throw StickerError.network;
      if (response.contentLength > limit) throw StickerError.tooLarge;
      return await readBounded(
        response,
        limit,
      ).timeout(const Duration(seconds: 20));
    } on Object {
      request.abort();
      rethrow;
    }
  }

  static Future<Uint8List> readBounded(
    Stream<List<int>> stream,
    int limit,
  ) async {
    final bytes = BytesBuilder(copy: false);
    await for (final part in stream) {
      if (bytes.length + part.length > limit) throw StickerError.tooLarge;
      bytes.add(part);
    }
    return bytes.takeBytes();
  }

  @override
  void close() {
    _closed = true;
    _client?.close(force: true);
  }
}
