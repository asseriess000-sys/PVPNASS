import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pvpnass/data/settings/geo_data.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/domain/config/routing_geo_catalog.g.dart';
import 'package:pvpnass/domain/config/site_selector.dart';

void main() {
  test(
    'legacy rules can be edited but unknown categories cannot be reimported',
    () {
      final old = SiteSelector.parse(
        'Old',
        null,
        'geoip:legacy-absent',
        action: SelectorAction.block,
      );
      expect(
        SiteSelector.decode(SiteSelector.encode([old])).single.missingCategory,
        isTrue,
      );
      expect(
        SiteSelector.unknownCategory('GeOsItE:google@cn, geoip:private'),
        isFalse,
      );
      expect(SiteSelector.unknownCategory('GeoSite:google@unknown'), isTrue);
      expect(
        SiteSelector.unknownCategory('EXAMPLE.invalid\ngeoip:../../fake'),
        isTrue,
      );
      expect(
        () => SelectorDraft.decode(SelectorDraft.encode([old])),
        throwsFormatException,
      );
    },
  );
  test(
    'pinned tag index handles modifiers, exact matches and geoip filters',
    () {
      expect(GeoData.find(''), hasLength(bundledRouteCounts.length));
      expect(GeoData.find(' GOOGLE@cn ').first, 'geosite:google@cn');
      expect(
        GeoData.find('geosite:geolocation-!cn').first,
        'geosite:geolocation-!cn',
      );
      expect(GeoData.find('ru', database: GeoDatabase.ip).first, 'geoip:ru');
      expect(GeoData.find('geoip:ru', database: GeoDatabase.site), isEmpty);
      expect(GeoData.find('ext:../untrusted.dat:ru'), isEmpty);
      expect(GeoData.find('https://untrusted.invalid/example'), isEmpty);
      expect(bundledRouteCounts['geosite:google@cn'], greaterThan(0));
      expect(bundledRouteCounts['geoip:private'], greaterThan(0));
      expect(bundledRouteCounts.values.every((n) => n > 0), isTrue);
      for (final tag in bundledRouteTags) {
        final result = SiteSelector.parseEntries(tag);
        expect([...result.$1, ...result.$2], [tag]);
      }
    },
  );

  final items = GeoData.items(android: true);
  Map<String, Object?> finished(GeoItem item) => {
    'file': item.database.file,
    'runtime': item.runtime,
    'state': 'complete',
    'bytes': item.database.bytes,
    'sha': item.database.sha,
  };
  Future<List<GeoReading>> decode(List<Object?> events) =>
      GeoData.android(Stream.fromIterable(events)).toList();
  test(
    'signed APK expectations cannot be replaced by a downloaded pair',
    () async {
      const tag = '20261225223848';
      const length = 2000000;
      final sha = 'a' * 64;
      Map<String, Object?> updated(GeoItem item) => {
        ...finished(item),
        'expectedSha': sha,
        'expectedBytes': length,
        'tag': tag,
        'sha': sha,
        'bytes': length,
      };
      final events = await decode([
        finished(items[0]),
        finished(items[1]),
        updated(items[2]),
        {...updated(items[3]), 'sha': '0' * 64},
      ]);
      expect(events[2].health, GeoHealth.valid);
      expect(events[2].expectedBytes, length);
      expect(events[2].expectedSha, sha);
      expect(events[2].tag, tag);
      expect(events[3].health, GeoHealth.mismatch);
      expect(
        (await decode([updated(items[0])])).first.health,
        GeoHealth.failed,
      );
      for (final fields in [
        {'tag': '../fake'},
        {'tag': '20260230000000'},
        {'expectedSha': ''},
        {'expectedBytes': -1},
        {'expectedBytes': 25165825},
        {'expectedSha': null},
      ]) {
        final result = await decode([
          finished(items[0]),
          finished(items[1]),
          {...updated(items[2]), ...fields},
        ]);
        expect(result[2].health, GeoHealth.failed);
      }
      final mixed = await decode([
        finished(items[0]),
        finished(items[1]),
        updated(items[2]),
        finished(items[3]),
      ]);
      expect(mixed.last.health, GeoHealth.failed);
    },
  );
  test(
    'checks both APK files and indicates when the runtime files are pending',
    () async {
      final events = await decode([
        {...finished(items[0]), 'state': 'reading', 'bytes': 1000, 'sha': null},
        finished(items[0]),
        finished(items[1]),
        for (final item in items.skip(2))
          {...finished(item), 'state': 'pending', 'bytes': 0, 'sha': null},
      ]);
      expect(events.map((e) => e.health), [
        GeoHealth.reading,
        GeoHealth.valid,
        GeoHealth.valid,
        GeoHealth.pending,
        GeoHealth.pending,
      ]);
      expect(events.first.fraction, greaterThan(0));
      expect(events.first.fraction, lessThan(1));
    },
  );
  test(
    'actual SHA and size are both required on the two Android copies',
    () async {
      final events = await decode([
        finished(items[0]),
        {...finished(items[1]), 'bytes': 1},
        {...finished(items[2]), 'sha': '0' * 64},
        finished(items[3]),
      ]);
      expect(events.map((e) => e.health), [
        GeoHealth.valid,
        GeoHealth.mismatch,
        GeoHealth.mismatch,
        GeoHealth.valid,
      ]);
    },
  );
  test(
    'broken, missing, reordered or malformed events never mark a file valid',
    () async {
      for (final bad in [
        null,
        {'file': '../../other.dat'},
        finished(items[2]),
        {...finished(items[0]), 'sha': 'invalid'},
        {...finished(items[0]), 'state': 'pending', 'bytes': 0},
        {...finished(items[0]), 'bytes': -1},
        {...finished(items[0]), 'bytes': 67108865},
      ]) {
        final results = await decode([bad]);
        expect(results.map((e) => e.health), everyElement(GeoHealth.failed));
      }
      final stream = GeoData.android(
        Stream.error(const FileSystemException('private path')),
      );
      final results = await stream.toList();
      expect(results, hasLength(items.length));
      expect(
        results.every((e) => e.sha == null && e.health == GeoHealth.failed),
        isTrue,
      );
      expect(
        (await decode([])).map((e) => e.health),
        everyElement(GeoHealth.failed),
      );
    },
  );
  test(
    'desktop worker compares bytes without opening paths from external input',
    () async {
      final root = await Directory.systemTemp.createTemp('pvpnass-geo-test-');
      final large = File(p.join(root.path, GeoDatabase.ip.file));
      final small = File(p.join(root.path, GeoDatabase.site.file));
      addTearDown(() async {
        if (large.existsSync()) await large.delete();
        if (small.existsSync()) await small.delete();
        await root.delete();
      });
      final missing = await GeoData.desktop(root).toList();
      expect(missing.where((e) => e.health == GeoHealth.failed), hasLength(2));
      await large.writeAsBytes(Uint8List(GeoDatabase.ip.bytes));
      await small.writeAsBytes([1, 2, 3]);
      final results = await GeoData.desktop(root).toList();
      final progress = results
          .where((e) => e.health == GeoHealth.reading)
          .map((e) => e.bytes);
      expect(progress, contains(256 * 1024));
      final invalid = results
          .where((e) => e.health == GeoHealth.mismatch)
          .toList();
      expect(invalid, hasLength(2));
      expect(invalid.first.bytes, geoipBytes);
      expect(invalid.first.sha, hasLength(64));
      expect(invalid.last.bytes, 3);
      expect(invalid.last.sha, isNull);
      expect(await large.length(), geoipBytes);
      expect(await small.readAsBytes(), [1, 2, 3]);
    },
  );

  const resources = String.fromEnvironment('PVPNASS_TEST_GEO_DIRECTORY');
  if (resources.isNotEmpty) {
    test('actual pinned geodata matches on desktop', () async {
      final events = await GeoData.desktop(Directory(resources)).toList();
      final checked = events
          .where((e) => e.health != GeoHealth.reading)
          .toList();
      expect(checked, hasLength(2));
      expect(checked.map((e) => e.health), everyElement(GeoHealth.valid));
      expect(checked.map((e) => e.bytes), [geoipBytes, geositeBytes]);
      expect(checked.map((e) => e.sha), [geoipSha256, geositeSha256]);
    });
  }
}
