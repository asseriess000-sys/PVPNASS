import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/files/android_documents.dart';
import 'package:pvpnass/data/settings/android_dns.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/domain/config/routing_geo_catalog.g.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';

part 'routing_update.dart';

enum RoutingImportIssue implements Exception {
  invalid,
  unsupported,
  tooLarge,
  empty,
  outdated,
  full,
  storage,
  geoUnavailable,
  incompatibleExport,
}

/// В результате нет исходной ссылки или адресов загрузки геобаз.
/// На Android разрешённые значения DNS можно проверить и отдельно
/// подтвердить при активации. До этого они входят в список пропусков.
final class RoutingImport {
  const RoutingImport._({
    required this.name,
    required this.activateRequested,
    required this.policy,
    required this.groups,
    required this.ignored,
    required this.androidDns,
    required this.hasGeo,
  });

  factory RoutingImport.parse(String source, {bool requestActivation = false}) {
    try {
      if (source.length > maxInput) throw RoutingImportIssue.tooLarge;
      final size = utf8.encode(source).length;
      if (size > maxInput) {
        throw RoutingImportIssue.tooLarge;
      }
      final text = source.replaceFirst(RegExp(r'^\uFEFF'), '').trim();
      final link = _link.firstMatch(text);
      var document = text;
      if (link != null) {
        // URL-safe и обычная Base64 допускают '/' в самом теле. Разбиение
        // пути по слешам с потерей части данных здесь недопустимо.
        final payload = Uri.decodeComponent(link[2]!);
        if (!RegExp(r'^[a-zA-Z0-9+/_-]+={0,2}$').hasMatch(payload)) {
          throw RoutingImportIssue.invalid;
        }
        final bytes = base64Decode(base64.normalize(payload));
        if (bytes.length > maxBytes) throw RoutingImportIssue.tooLarge;
        document = utf8.decode(bytes);
      }
      if (!document.trimLeft().startsWith('{')) {
        throw RoutingImportIssue.invalid;
      }
      if (link == null && size > maxBytes) {
        throw RoutingImportIssue.tooLarge;
      }
      var fields = 0;
      final Object? data = jsonDecode(
        document,
        reviver: (key, value) {
          if (key is String) fields++;
          return value;
        },
      );
      if (data is! Map<String, Object?>) throw RoutingImportIssue.invalid;
      final values = <String, Object?>{};
      final ignored = <String>[];
      var hostCount = 0;
      for (final entry in data.entries) {
        final key = entry.key.toLowerCase();
        if (values.containsKey(key)) throw RoutingImportIssue.invalid;
        final value = entry.value;
        values[key] = value;
        if (_skipped.contains(key)) {
          if (key == 'dnshosts') {
            if (value is! Map<String, Object?> ||
                value.length > 4096 ||
                value.values.any((v) => v is! String)) {
              throw RoutingImportIssue.invalid;
            }
            hostCount = value.length;
          } else if (value is! String && value is! bool && value is! int) {
            throw RoutingImportIssue.invalid;
          }
          ignored.add(entry.key);
        } else if (!_options.contains(key) && !_bucket.hasMatch(key)) {
          throw RoutingImportIssue.unsupported;
        }
      }
      // Обычный JSON-декодер оставляет последнее значение при дубле.
      // Дубликат GlobalProxy, RouteOrder и любого другого поля — отказ.
      if (fields != data.length + hostCount) throw RoutingImportIssue.invalid;
      if (values.containsKey('name') && values['name'] is! String) {
        throw RoutingImportIssue.invalid;
      }
      final name = values['name'] as String?;
      if (name != null &&
          (!SelectorProfiles.validName(name) ||
              _forbidden.hasMatch(name) ||
              name.contains('://'))) {
        throw RoutingImportIssue.invalid;
      }
      final direct = switch (values.containsKey('globalproxy')
          ? values['globalproxy']
          : true) {
        true || 'true' => false,
        false || 'false' => true,
        _ => throw RoutingImportIssue.invalid,
      };
      final strategy = switch (values.containsKey('domainstrategy')
          ? values['domainstrategy']
          : 'AsIs') {
        'AsIs' => RouteResolution.asIs,
        'IPIfNonMatch' => RouteResolution.ifNoMatch,
        'IPOnDemand' => RouteResolution.onDemand,
        _ => throw RoutingImportIssue.unsupported,
      };
      final order = switch (values.containsKey('routeorder')
          ? values['routeorder']
          : 'block-proxy-direct') {
        final String text => text.split('-'),
        final List<Object?> items => items.cast<String>(),
        _ => throw RoutingImportIssue.invalid,
      };
      final actions = order.map((e) => e.trim().toLowerCase()).toList();
      if (actions.length != 3 ||
          actions.toSet().length != 3 ||
          !actions.every(_actions.containsKey)) {
        throw RoutingImportIssue.unsupported;
      }

      final groups = <({SelectorAction action, String entries})>[];
      var geo = false;
      for (final group in actions) {
        final names = <String>{};
        for (final kind in ['sites', 'ip']) {
          final field = '$group$kind';
          if (!values.containsKey(field)) continue;
          final entries = values[field];
          if (entries is! List<Object?>) throw RoutingImportIssue.invalid;
          if (entries.length > SiteSelector.maxGroups * 256) {
            throw RoutingImportIssue.tooLarge;
          }
          for (final item in entries) {
            if (item is! String || item.length > 1024) {
              throw RoutingImportIssue.invalid;
            }
            final value = item.trim();
            if (value.isEmpty ||
                value.contains(RegExp(r'[\s,;]')) ||
                _forbidden.hasMatch(item)) {
              throw RoutingImportIssue.invalid;
            }
            final itemLower = value.toLowerCase();
            if (itemLower.startsWith('geosite:') ||
                itemLower.startsWith('geoip:')) {
              if (!bundledRouteTags.contains(itemLower)) {
                throw RoutingImportIssue.geoUnavailable;
              }
              geo = true;
            }
            final (domains, ips) = SiteSelector.parseEntries(value);
            final valuesOfKind = kind == 'sites' ? domains : ips;
            if (valuesOfKind.length != 1) throw RoutingImportIssue.unsupported;
            final normalized = valuesOfKind.single;
            names.add(SiteSelector.displayEntry(normalized));
          }
        }
        // Группы остаются смежными в исходном порядке при разбиении
        // длинного списка под ограничения редактора PVPNASS.
        final block = <String>[];
        var units = 0;
        void flush() {
          if (block.isEmpty) return;
          if (groups.length >= SiteSelector.maxGroups) {
            throw RoutingImportIssue.tooLarge;
          }
          groups.add((action: _actions[group]!, entries: block.join('\n')));
          block.clear();
          units = 0;
        }

        for (final name in names) {
          if (block.length == 256 || units + name.length > 32768) flush();
          units += name.length + 1;
          block.add(name);
        }
        flush();
      }
      if (groups.isEmpty) throw RoutingImportIssue.empty;
      return RoutingImport._(
        name: name?.trim(),
        activateRequested:
            requestActivation || link?[1]?.toLowerCase() == 'onadd',
        policy: (direct: direct, strategy: strategy),
        groups: List.unmodifiable(groups),
        ignored: List.unmodifiable(ignored),
        androidDns: AndroidDnsImport.read(values),
        hasGeo: geo,
      );
    } on RoutingImportIssue {
      rethrow;
    } on Object {
      throw RoutingImportIssue.invalid;
    }
  }

  final String? name;
  final bool activateRequested;
  final SelectorPolicy policy;
  final List<({SelectorAction action, String entries})> groups;
  final List<String> ignored;
  final AndroidDnsImport? androidDns;
  final bool hasGeo;

  static const int maxBytes = 1024 * 1024;
  static const int maxInput = 2 * maxBytes;
  static final _link = RegExp(
    r'^(?:(?:happ|incy|pvpnass)?://)?routing/(add|onadd)/(.+)$',
    caseSensitive: false,
  );
  static const Map<String, SelectorAction> _actions = {
    'block': SelectorAction.block,
    'proxy': SelectorAction.primary,
    'direct': SelectorAction.direct,
  };
  static const _skipped = {
    'remotednstype',
    'remotednsdomain',
    'remotednsip',
    'remotedns',
    'domesticdnstype',
    'domesticdnsdomain',
    'domesticdnsip',
    'domesticdns',
    'dnshosts',
    'fakedns',
    'geoipurl',
    'geositeurl',
    'usechunkfiles',
    'lastupdated',
    'lastupdateddate',
  };
  static const _options = {
    'name',
    'globalproxy',
    'domainstrategy',
    'routeorder',
  };
  static final _bucket = RegExp(r'^(direct|block|proxy)(sites|ip)$');
  static final _forbidden = RegExp(
    r'[\x00-\x1f\x7f\u202a-\u202e\u2066-\u2069]',
  );

  static Future<RoutingImport> parseAsync(
    String source, {
    bool requestActivation = false,
  }) async {
    if (source.length > maxInput) throw RoutingImportIssue.tooLarge;
    RoutingImport parse() =>
        RoutingImport.parse(source, requestActivation: requestActivation);
    if (source.length <= 32768) return parse();
    return await Isolate.run(parse);
  }

  List<SiteSelector> bind(String Function(SelectorAction, int) title) => [
    for (final (i, group) in groups.indexed)
      SiteSelector.parse(
        title(group.action, i + 1),
        null,
        group.entries,
        action: group.action,
      ),
  ];
}

enum RoutingClient {
  happ('Happ'),
  incy('INCY');

  RoutingClient(this.title);
  final String title;
}

/// В совместимом формате нет ID выходов, выключенных групп и произвольного
/// чередования действий. Вместо тихой потери правил отказываем в экспорте.
final class RoutingExport {
  const RoutingExport._(this.bytes);
  factory RoutingExport.create(
    List<SiteSelector> groups,
    SelectorPolicy policy,
    RoutingPreset preset,
  ) {
    if (groups.isEmpty || groups.length > SiteSelector.maxGroups) {
      throw RoutingImportIssue.incompatibleExport;
    }
    const actions = {
      SelectorAction.primary: 'Proxy',
      SelectorAction.block: 'Block',
      SelectorAction.direct: 'Direct',
    };
    final order = <String>{};
    final values = <String, Set<String>>{
      for (final tag in actions.values)
        for (final kind in ['Sites', 'Ip']) '$tag$kind': {},
    };
    for (final group in groups) {
      final tag = actions[group.action];
      if (!group.enabled ||
          tag == null ||
          (order.contains(tag) && order.last != tag)) {
        throw RoutingImportIssue.incompatibleExport;
      }
      order.add(tag);
      for (final item in [...group.domains, ...group.ips]) {
        if ((item.startsWith('geosite:') || item.startsWith('geoip:')) &&
            !bundledRouteTags.contains(item)) {
          throw RoutingImportIssue.geoUnavailable;
        }
      }
      values['${tag}Sites']!.addAll(group.domains);
      values['${tag}Ip']!.addAll(group.ips);
    }
    order.addAll(['Block', 'Proxy', 'Direct']);
    // У некоторых клиентов совпадение имени означает перезапись. Не выносим
    // свободный текст из названий. Каждый экспорт получает новое короткое имя.
    final random = Random.secure();
    final suffix = List.generate(
      6,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final bytes = utf8.encode(
      jsonEncode({
        'Name': 'PVPNASS $suffix',
        'GlobalProxy': policy.direct ? 'false' : 'true',
        'DomainStrategy': policy.strategy.xrayName(preset),
        'RouteOrder': order.join('-').toLowerCase(),
        for (final item in values.entries) item.key: item.value.toList(),
      }),
    );
    if (bytes.length > RoutingImport.maxBytes) {
      throw RoutingImportIssue.tooLarge;
    }
    return RoutingExport._(bytes);
  }
  final Uint8List bytes;

  // Длинная строка может не поместиться в системный буфер обмена Android.
  bool get canCopy => bytes.length <= 64 * 1024;
  String link(RoutingClient client) {
    if (!canCopy) throw RoutingImportIssue.tooLarge;
    return '${client.name}://routing/add/${base64Encode(bytes)}';
  }
}

class RoutingImportFiles {
  const RoutingImportFiles();
  Future<bool> export(RoutingExport profile) async =>
      await FilePicker.saveFile(
        fileName: 'PVPNASS-routing.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: profile.bytes,
      ) !=
      null;

  Future<String?> pick() async {
    if (Platform.isAndroid) {
      try {
        final bytes = await AndroidDocuments().pick(LocalDocumentKind.routing);
        return bytes == null ? null : utf8.decode(bytes);
      } on DocumentTooLarge {
        throw RoutingImportIssue.tooLarge;
      } on FormatException {
        throw RoutingImportIssue.invalid;
      }
    }
    final selection = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json', 'txt'],
    );
    if (selection == null) return null;
    final file = selection.files.single;
    if (file.size > RoutingImport.maxInput) throw RoutingImportIssue.tooLarge;
    final path = file.path;
    if (path == null) throw RoutingImportIssue.storage;
    return await read(File(path).openRead());
  }

  static Future<String> read(Stream<List<int>> stream) async {
    final buffer = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      if (buffer.length + chunk.length > RoutingImport.maxInput) {
        throw RoutingImportIssue.tooLarge;
      }
      buffer.add(chunk);
    }
    try {
      return utf8.decode(buffer.takeBytes());
    } on FormatException {
      throw RoutingImportIssue.invalid;
    }
  }
}

/// Результат предпросмотра включает содержимое и имя каждой будущей записи.
/// Новое имя не вытесняет прежние профили, в том числе при совпадении регистра.
final class RoutingPlan {
  RoutingPlan._(
    this.source,
    this.revision,
    this.name,
    this.groups,
    this.previousName,
    this.previous,
    this.canStore,
    this.canApply,
    this.update,
    this._dnsRevision,
  );

  final RoutingImport source;
  final SelectorRevision revision;
  final String name;
  final List<SiteSelector> groups;
  final String? previousName;
  final List<SiteSelector> previous;
  final bool canStore;
  final bool canApply;
  final RoutingUpdate? update;
  final String _dnsRevision;
  bool get hadImportedDns =>
      (jsonDecode(_dnsRevision) as List<Object?>).last != null;

  static String _available(String proposed, Set<String> used) {
    var candidate = proposed;
    for (var n = 2; used.contains(candidate.toLowerCase()); n++) {
      final suffix = ' ($n)';
      var base = proposed;
      while (base.length + suffix.length > 64) {
        base = String.fromCharCodes(base.runes.take(base.runes.length - 1));
      }
      candidate = '$base$suffix';
    }
    used.add(candidate.toLowerCase());
    return candidate;
  }

  static Future<RoutingPlan> preview(
    AppDatabase db,
    RoutingImport source, {
    required String defaultName,
    required String beforeName,
    required String Function(SelectorAction, int) label,
  }) => db.transaction(() async {
    final revision = await SelectorProfiles.revision(db);
    final saved = SelectorProfiles.read(revision.saved);
    final policies = SelectorPolicies.decode(revision.policies);
    if (!policies.keys.every(saved.containsKey)) throw const FormatException();
    final active = List<SiteSelector>.unmodifiable(
      SiteSelector.decode(revision.groups),
    );
    final used = saved.keys.map((name) => name.toLowerCase()).toSet();
    final name = _available(source.name ?? defaultName, used);
    final groups = List<SiteSelector>.unmodifiable(source.bind(label));
    final current = SiteSelector.encode(active);
    final imported = SiteSelector.encode(groups);
    final update = await RoutingUpdate._preview(
      db,
      source: source,
      saved: saved,
      policies: policies,
      imported: groups,
      active: active,
      policy: revision.active,
      beforeName: beforeName,
    );
    final preserve =
        active.isNotEmpty &&
        (current != imported || revision.active != source.policy) &&
        !saved.entries.any(
          (item) =>
              item.value == current &&
              (policies[item.key] ?? SelectorPolicies.fallback) ==
                  revision.active,
        );
    final previous = preserve ? _available(beforeName, used) : null;
    // Проверяем объём один раз, а не при каждой перерисовке экрана.
    bool fits() =>
        saved.length <= SelectorProfiles.maxProfiles &&
        utf8.encode(jsonEncode(saved)).length <= SelectorProfiles.maxBytes;
    saved[name] = imported;
    final canStore = fits();
    if (previous != null) saved[previous] = current;
    return RoutingPlan._(
      source,
      revision,
      name,
      groups,
      previous,
      active,
      canStore,
      canStore && (previous == null || fits()),
      update,
      AndroidDnsSettings.revision(await db.settingsDao.all()),
    );
  });

  Future<void> save(
    AppDatabase db, {
    required bool apply,
    required Future<void> Function() invalidateProfile,
    bool replace = false,
    bool? applyAndroidDns,
  }) async {
    if (applyAndroidDns == true && (!apply || source.androidDns == null)) {
      throw RoutingImportIssue.invalid;
    }
    final match = replace ? update : null;
    if (replace && match == null) throw RoutingImportIssue.outdated;
    final allowed = apply
        ? (match?.canApply ?? canApply)
        : (match?.canStore ?? canStore);
    if (!allowed) throw RoutingImportIssue.full;
    await db.transaction(() async {
      if (revision != await SelectorProfiles.revision(db)) {
        throw RoutingImportIssue.outdated;
      }
      if (apply &&
          applyAndroidDns != null &&
          _dnsRevision !=
              AndroidDnsSettings.revision(await db.settingsDao.all())) {
        throw RoutingImportIssue.outdated;
      }
      var invalidate = apply;
      if (match != null) {
        await match._verify(db);
        if (!match.unchanged) {
          await SelectorProfiles.put(
            db,
            match.name,
            match.replacement,
            previous: match._encoded,
            policy: source.policy,
            confirmed: match._assigned,
            invalidateProfile: () async {
              invalidate = true;
            },
          );
        }
      }
      final preserve = match == null ? previousName : match.previousName;
      if (apply && preserve != null) {
        await SelectorProfiles.put(
          db,
          preserve,
          previous,
          previous: null,
          policy: revision.active,
        );
      }
      if (match == null) {
        await SelectorProfiles.put(
          db,
          name,
          groups,
          previous: null,
          policy: source.policy,
        );
      }
      if (apply) {
        await SelectorProfiles.apply(
          db,
          match?.replacement ?? groups,
          revision.groups,
          const {},
          policy: source.policy,
        );
        if (applyAndroidDns == true) {
          final binding = source.androidDns!.bind(await db.settingsDao.all());
          await db.settingsDao.put(AndroidDnsSettings.imported, binding);
        } else if (applyAndroidDns == false) {
          await db.settingsDao.remove(AndroidDnsSettings.imported);
        }
      }
      if (invalidate) await invalidateProfile();
    });
  }
}
