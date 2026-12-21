import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

const releaseRepo = 'asseriess000-sys/PVPNASS';

/// Для опубликованных бет номер сборки приложения и номер тега различаются.
/// Суффикс канала задаём отдельно от числовой версии Windows и Android.
String installedRelease(String version, String build) {
  final base = version.split('+').first;
  final number = (int.tryParse(build) ?? 0) % 1000;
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
  return version;
}

String? get platformAsset => switch (Abi.current()) {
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
  static ReleaseVersion? parse(String value) {
    final m = RegExp(
      r'^v?((\d+)\.(\d+)\.(\d+)(?:-(beta|rc)\.(\d+))?(?:\+(\d+))?)(?:-android|-windows)?$',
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
  });
  final String notes;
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
  final installed = ReleaseVersion.parse(current)!;
  ReleaseAsset? best;
  var missing = false;
  for (final item in items.whereType<Map<String, dynamic>>()) {
    final tag = item['tag_name'];
    if (tag is! String ||
        item['draft'] != false ||
        (!preview && item['prerelease'] == true)) {
      continue;
    }
    if (tag.endsWith('-android') && !platform.startsWith('android') ||
        tag.endsWith('-windows') && !platform.startsWith('windows')) {
      continue;
    }
    final version = ReleaseVersion.parse(tag);
    if (version == null ||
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
      final expected = Uri.https(
        'github.com',
        '/$releaseRepo/releases/download/$tag/$name',
      );
      if (digest is! String ||
          !RegExp(r'^sha256:[0-9a-fA-F]{64}$').hasMatch(digest) ||
          a['browser_download_url'] != expected.toString()) {
        missing = true;
        continue;
      }
      final body = item['body'];
      best = ReleaseAsset(
        version,
        name,
        digest.substring(7),
        expected,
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
    HttpHeaders headers,
    DateTime now,
  ) {
    if (status != 429 && status != 403) return null;
    final seconds = int.tryParse(headers.value('retry-after') ?? '');
    final remaining = headers.value('x-ratelimit-remaining');
    if (status == 403 && remaining != '0' && seconds == null) return null;
    final reset = int.tryParse(headers.value('x-ratelimit-reset') ?? '');
    final wait =
        seconds ??
        (reset == null ? 60 : reset - now.millisecondsSinceEpoch ~/ 1000);
    return ReleaseRateLimit(now.add(Duration(seconds: wait.clamp(1, 86400))));
  }
}

Future<List<Object?>> fetchReleases(String version) async {
  final client = HttpClient()
    ..userAgent = 'PVPNASS/$version (${Platform.operatingSystem})'
    ..connectionTimeout = const Duration(seconds: 6);
  Future<List<Object?>> fetch() async {
    final request = await client.getUrl(
      Uri.https('api.github.com', '/repos/$releaseRepo/releases', {
        'per_page': '50',
      }),
    );
    request.followRedirects = false;
    request.headers.set('Accept', 'application/vnd.github+json');
    final response = await request.close();
    final limit = ReleaseRateLimit.parse(
      response.statusCode,
      response.headers,
      DateTime.now(),
    );
    if (limit != null) throw limit;
    if (response.statusCode != 200) throw const HttpException('release');
    final bytes = <int>[];
    await for (final chunk in response) {
      if (bytes.length + chunk.length > 4 * 1024 * 1024) {
        throw const HttpException('size');
      }
      bytes.addAll(chunk);
    }
    return jsonDecode(utf8.decode(bytes)) as List<Object?>;
  }

  try {
    return await fetch().timeout(const Duration(seconds: 12));
  } finally {
    client.close(force: true);
  }
}
