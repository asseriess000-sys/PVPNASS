import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:pvpnass/data/updates/release_transport.dart';

const int releaseByteLimit = 128 * 1024 * 1024;
const releaseRepo = 'asseriess000-sys/PVPNASS';

/// Для опубликованных бет номер сборки приложения и номер тега различаются.
/// Суффикс канала задаём отдельно от числовой версии Windows и Android.
String installedRelease(String version, String build) {
  final base = version.split('+').first;
  final number = (int.tryParse(build) ?? 0) % 1000;
  if (base == '1.0.9' && number == 18) return '1.0.9-beta.1';
  if (base == '1.0.9' && number == 19) return '1.0.9-beta.2';
  if (base == '1.0.8' && number == 17) return base;
  if (base == '1.0.7' && number == 16) return base;
  if (base == '1.0.6' && number == 15) return base;
  if (base == '1.0.5' && number == 13) return base;
  if (base == '1.0.4' && number == 12) return base;
  if (base == '1.0.3' && number == 11) return base;
  if (base == '1.0.2' && number == 10) return base;
  if (base == '1.0.1' && number == 9) return base;
  if (base == '1.0.0' && number == 5) return '1.0.0-rc.1';
  if (base == '1.0.0' && number == 6) return '1.0.0-rc.2';
  if (base == '1.0.0' && number == 7) return '1.0.0-rc.3';
  if (base == '1.0.0' && number == 8) return base;
  if (base == '0.1.0' && number <= 4) {
    if (number == 4) return '0.1.0-beta.3';
    return number == 3 ? '0.1.0-beta.2' : '0.1.0-beta.1';
  }
  return base;
}

String? get platformAsset => switch (Abi.current()) {
  Abi.linuxX64 => 'linux-x64.deb',
  Abi.windowsX64 => 'windows-x64-setup.exe',
  Abi.androidArm64 => 'android-arm64-v8a.apk',
  Abi.androidArm => 'android-armeabi-v7a.apk',
  Abi.androidX64 => 'android-x86_64.apk',
  _ => null,
};

class ReleaseVersion implements Comparable<ReleaseVersion> {
  const ReleaseVersion(this.name, this._order, this.preview);
  final String name;
  final List<int> _order;
  final bool preview;

  // В тегах APK нет номера сборки +N. При чтении pubspec и сравнении
  // установленной версии его по-прежнему понимает общий parse.
  static final _apkTag = RegExp(
    r'^v(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)'
    r'(?:-(?:beta|rc)\.[1-9]\d*)?(?:-android)?$',
  );
  static ReleaseVersion? androidTag(String tag) =>
      _apkTag.hasMatch(tag) ? parse(tag) : null;

  static ReleaseVersion? parse(String value) {
    final m = RegExp(
      r'^v?((\d+)\.(\d+)\.(\d+)(?:-(beta|rc)\.(\d+))?(?:\+(\d+))?)(?:-android|-windows|-linux)?$',
    ).firstMatch(value);
    if (m == null) return null;
    // Как и у планировщика Android, пропускаем некорректный тег,
    // сохраняя возможность проверить остальные записи GitHub.
    final numbers = <int>[];
    for (final index in const [2, 3, 4, 6, 7]) {
      final n = int.tryParse(m[index] ?? '0');
      if (n == null || n > 0x7fffffff) return null;
      numbers.add(n);
    }
    return ReleaseVersion(m[1]!, [
      ...numbers.take(3),
      switch (m[5]) {
        'beta' => 0,
        'rc' => 1,
        _ => 2,
      },
      ...numbers.skip(3),
    ], m[5] != null);
  }

  @override
  int compareTo(ReleaseVersion other) {
    for (var i = 0; i < _order.length; i++) {
      final result = _order[i].compareTo(other._order[i]);
      if (result != 0) return result;
    }
    return 0;
  }
}

class ReleaseAsset {
  const ReleaseAsset(
    this.version,
    this.file,
    this.digest,
    this.url, {
    this.notes = '',
    this.size,
    this.previewEnabled = false,
  });
  final String notes;
  final int? size;
  final bool previewEnabled;
  bool samePackage(ReleaseAsset other) =>
      version.name == other.version.name &&
      file == other.file &&
      url == other.url &&
      size == other.size &&
      previewEnabled == other.previewEnabled &&
      digest == other.digest;
  final ReleaseVersion version;
  final String file;
  final String digest;
  final Uri url;
}

ReleaseAsset? selectRelease(
  List<Object?> items, {
  required String current,
  required String platform,
  required bool preview,
}) {
  final installed = ReleaseVersion.parse(current);
  if (installed == null) throw const FormatException('installed');
  ReleaseAsset? best;
  var missing = false;
  for (final item in items.whereType<Map<String, dynamic>>()) {
    final tag = item['tag_name'];
    if (tag is! String ||
        item['draft'] != false ||
        !tag.startsWith('v') ||
        item['prerelease'] is! bool ||
        item.containsKey('published_at') &&
            DateTime.tryParse(item['published_at']?.toString() ?? '') == null) {
      continue;
    }
    if (tag.endsWith('-android') && !platform.startsWith('android') ||
        tag.endsWith('-windows') && !platform.startsWith('windows-') ||
        tag.endsWith('-linux') && !platform.startsWith('linux-')) {
      continue;
    }
    final version = platform.startsWith('android-')
        ? ReleaseVersion.androidTag(tag)
        : ReleaseVersion.parse(tag);
    if (version == null ||
        item['prerelease'] != version.preview ||
        (version.preview && !preview) ||
        version.compareTo(installed) <= 0 ||
        best != null && version.compareTo(best.version) < 0) {
      continue;
    }
    // У одной версии бывают общий тег и отдельный тег Android. Точный
    // пакет устройства имеет приоритет при любом порядке записей.
    final same = best != null && version.compareTo(best.version) == 0;
    if (same && best.file.endsWith('-$platform')) continue;
    final assets = item['assets'];
    if (assets is! List<Object?>) continue;
    for (final a in assets.whereType<Map<String, dynamic>>()) {
      final name = a['name'];
      final stem = 'PVPNASS-${version.name}-';
      if (name is! String || !name.startsWith(stem)) continue;
      final suffix = name.substring(stem.length);
      if (!suffix.startsWith(platform.split('-').first)) continue;
      if (same && suffix != platform) continue;
      if (suffix != platform &&
          !(platform.startsWith('android') &&
              suffix == 'android-universal.apk')) {
        missing = true;
        continue;
      }
      final digest = a['digest'];
      final size = a['size'];
      final uploaded = a['state'];
      final expected = Uri.https(
        'github.com',
        '/$releaseRepo/releases/download/$tag/$name',
      );
      if (a.containsKey('state') && uploaded != 'uploaded' ||
          a.containsKey('size') &&
              (size is! int || size <= 0 || size > releaseByteLimit) ||
          digest is! String ||
          !RegExp(r'^sha256:[0-9a-fA-F]{64}$').hasMatch(digest) ||
          a['browser_download_url'] != expected.toString()) {
        missing = true;
        continue;
      }
      final body = item['body'];
      best = ReleaseAsset(
        version,
        name,
        digest.substring(7).toLowerCase(),
        expected,
        size: size as int?,
        previewEnabled: preview,
        notes: body is String && body.length <= 65536 ? body : '',
      );
      if (suffix == platform) break;
    }
  }
  if (best == null && missing) throw const FormatException('asset');
  return best;
}

class ReleaseRateLimit implements Exception {
  const ReleaseRateLimit(this.retryAt);
  final DateTime retryAt;

  static ReleaseRateLimit? parse(
    int status,
    Map<String, String> headers,
    DateTime now,
  ) {
    if (status != 429 && status != 403) return null;
    final seconds = int.tryParse(headers['retry-after'] ?? '');
    final remaining = headers['x-ratelimit-remaining'];
    if (status == 403 && remaining != '0' && seconds == null) return null;
    final reset = int.tryParse(headers['x-ratelimit-reset'] ?? '');
    final wait =
        seconds ??
        (reset == null ? 60 : reset - now.millisecondsSinceEpoch ~/ 1000);
    return ReleaseRateLimit(now.add(Duration(seconds: wait.clamp(1, 86400))));
  }
}

typedef _CachedPage = ({
  String etag,
  List<Object?> items,
  bool next,
  int bytes,
});

/// У каждого номера страницы свой ETag. Следующую ссылку строим сами,
/// поэтому сторонний URL в Link не получает запросов. При сбое любой
/// страницы отказываемся от выбора по неполной ленте.
class ReleaseFeed {
  ReleaseFeed({ReleaseTransport Function(String)? transport})
    : _transport = transport ?? ReleaseTransport.new;

  final ReleaseTransport Function(String) _transport;
  final _pages = <int, _CachedPage>{};
  static const _maxPages = 8;
  static const int _maxTotal = 16 * 1024 * 1024;
  static final _next = RegExp(r'rel\s*=\s*"?next\b', caseSensitive: false);

  Future<List<Object?>> fetch(String version) async {
    final client = _transport(version);
    try {
      return await _fetch(client).timeout(const Duration(seconds: 45));
    } finally {
      client.close();
    }
  }

  Future<List<Object?>> _fetch(ReleaseTransport client) async {
    final result = <Object?>[];
    final cache = <int, _CachedPage>{};
    var total = 0;
    for (var index = 1; index <= _maxPages; index++) {
      final uri = Uri.https('api.github.com', '/repos/$releaseRepo/releases', {
        'per_page': '100',
        'page': '$index',
      });
      final previous = _pages[index];
      final response = await client.open(uri, etag: previous?.etag);
      final headers = response.headers;
      final limit = ReleaseRateLimit.parse(
        response.status,
        headers,
        DateTime.now(),
      );
      if (limit != null) throw limit;
      final link = headers['link'];
      late final _CachedPage page;
      if (response.status == 304 && previous != null) {
        // Содержимое не менялось, но могла появиться следующая страница.
        // Из Link берём только отношение, адрес строим из номера страницы.
        page = (
          etag: headers['etag'] ?? previous.etag,
          items: previous.items,
          bytes: previous.bytes,
          next: link == null ? previous.next : _next.hasMatch(link),
        );
      } else {
        if (response.status != 200) throw const HttpException('release');
        final bytes = BytesBuilder(copy: false);
        await for (final chunk in response.body.timeout(
          const Duration(seconds: 20),
        )) {
          if (bytes.length + chunk.length > 4 * 1024 * 1024 ||
              bytes.length + chunk.length + total > _maxTotal) {
            throw const HttpException('size');
          }
          bytes.add(chunk);
        }
        final size = bytes.length;
        if (response.length != null && response.length != size) {
          throw const FormatException('length');
        }
        final content = jsonDecode(utf8.decode(bytes.takeBytes()));
        if (content is! List<Object?> || content.length > 100) {
          throw const FormatException('feed');
        }
        // GitHub предоставляет state и size. Не используем недописанные
        // вложения и не заменяем отсутствующую длину догадкой из имени.
        for (final item in content.whereType<Map<String, dynamic>>()) {
          if (item['published_at'] == null) item['draft'] = true;
          final assets = item['assets'];
          if (assets is List<Object?>) {
            for (final a in assets.whereType<Map<String, dynamic>>()) {
              if (a['state'] != 'uploaded' || a['size'] is! int) {
                a['state'] = 'invalid';
              }
            }
          }
        }
        page = (
          etag: headers['etag'] ?? '',
          items: content,
          bytes: size,
          next: _next.hasMatch(link ?? ''),
        );
      }
      total += page.bytes;
      if (total > _maxTotal) throw const HttpException('size');
      if (page.etag.isNotEmpty &&
          page.etag.length <= 2048 &&
          !page.etag.contains(RegExp(r'[\r\n\x00]'))) {
        cache[index] = page;
      }
      result.addAll(page.items);
      if (!page.next) {
        _pages
          ..clear()
          ..addAll(cache);
        return result;
      }
    }
    throw const HttpException('pages');
  }
}

final _defaultFeed = ReleaseFeed();
Future<List<Object?>> fetchReleases(String version) =>
    _defaultFeed.fetch(version);
