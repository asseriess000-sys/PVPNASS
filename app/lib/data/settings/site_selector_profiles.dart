import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/site_selectors.dart';
import 'package:pvpnass/domain/config/site_selector.dart';

/// В файле нельзя указывать ID сервера. На другом устройстве такое же
/// число может принадлежать совершенно другому подключению.
final class SelectorDraft {
  const SelectorDraft._(
    this.name,
    this.entries,
    this.action,
    this.enabled,
    this.target,
  );

  factory SelectorDraft.local(SiteSelector rule) => SelectorDraft._(
    rule.name,
    rule.entries,
    rule.action,
    rule.enabled,
    rule.target,
  );

  final String? name;
  final String entries;
  final SelectorAction action;
  final bool enabled;
  final int? target;

  SiteSelector bind(String label, int? server) => SiteSelector.parse(
    name ?? label,
    server,
    entries,
    action: action,
    enabled: enabled,
  );

  static const int maxBytes = 1024 * 1024;
  static const _format = 'pvpnass.selectors';

  static Uint8List encode(List<SiteSelector> groups) {
    if (groups.isEmpty || groups.length > SiteSelector.maxGroups) {
      throw const FormatException();
    }
    // Названия — свободный текст, в них могут оказаться ссылки с токенами.
    final bytes = utf8.encode(
      jsonEncode({
        'format': _format,
        'version': 1,
        'groups': [
          for (final g in groups)
            {
              'action': g.action.name,
              'enabled': g.enabled,
              'entries': g.entries,
            },
        ],
      }),
    );
    if (bytes.length > maxBytes) throw const FormatException();
    return bytes;
  }

  static List<SelectorDraft> decode(List<int> bytes) {
    if (bytes.length > maxBytes) throw const FormatException();
    var fields = 0;
    final Object? data = jsonDecode(
      utf8.decode(bytes),
      reviver: (key, value) {
        // Не позволяем дубликату action незаметно переопределить маршрут.
        if (key is String) fields++;
        return value;
      },
    );
    if (data is! Map<String, Object?> ||
        data.length != 3 ||
        data['format'] != _format ||
        data['version'] is! int ||
        data['version'] != 1) {
      throw const FormatException();
    }
    final list = data['groups'];
    if (list is! List<Object?> ||
        list.isEmpty ||
        list.length > SiteSelector.maxGroups ||
        fields != 3 + list.length * 3) {
      throw const FormatException();
    }
    return list.map((item) {
      if (item case {
        'action': final String action,
        'enabled': final bool enabled,
        'entries': final String entries,
      }) {
        final type = SelectorAction.values
            .where((v) => v.name == action)
            .firstOrNull;
        if (type == null) throw const FormatException();
        final (domains, ips) = SiteSelector.parseEntries(entries);
        final normalized = [...domains, ...ips].join('\n');
        // Сохраняем full: для точных совпадений, domain: необязателен.
        final sites = normalized.replaceAll(
          RegExp('^domain:', multiLine: true),
          '',
        );
        if (sites.length > 32768) throw const FormatException();
        return SelectorDraft._(null, sites, type, enabled, null);
      }
      throw const FormatException();
    }).toList();
  }
}

class SelectorFiles {
  const SelectorFiles();

  Future<bool> export(List<SiteSelector> rules) async =>
      await FilePicker.saveFile(
        fileName: 'PVPNASS-routes.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: SelectorDraft.encode(rules),
      ) !=
      null;

  Future<List<SelectorDraft>?> pick() async {
    final choice = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (choice == null) return null;
    final file = choice.files.single;
    final path = file.path;
    if (path == null || file.size > SelectorDraft.maxBytes) {
      throw const FormatException();
    }
    return await read(File(path).openRead());
  }

  static Future<List<SelectorDraft>> read(Stream<List<int>> stream) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      if (bytes.length + chunk.length > SelectorDraft.maxBytes) {
        throw const FormatException();
      }
      bytes.add(chunk);
    }
    return SelectorDraft.decode(bytes.takeBytes());
  }
}

/// Снимки хранятся отдельно от действующих правил и не меняют подключение.
abstract final class SelectorProfiles {
  static const key = 'vpn.selectorProfiles';
  static const maxProfiles = 12;
  static const int maxBytes = 4 * 1024 * 1024;

  static bool validName(String name) =>
      name.trim().isNotEmpty &&
      name.length <= 64 &&
      !name.contains(RegExp(r'[\x00-\x1f]'));

  static Map<String, String> read(String? raw) {
    if (raw == null) return {};
    if (raw.length > maxBytes) throw const FormatException();
    final Object? data = jsonDecode(raw);
    if (data is! Map<String, Object?> ||
        data.length > maxProfiles ||
        data.entries.any((e) => !validName(e.key) || e.value is! String)) {
      throw const FormatException();
    }
    return Map<String, String>.from(data);
  }

  static Future<void> put(
    AppDatabase db,
    String name,
    List<SiteSelector>? rules, {
    required String? previous,
  }) => db.transaction(() async {
    final saved = read(await db.settingsDao.get(key));
    if (saved[name] != previous || !validName(name)) {
      throw const FormatException();
    }
    if (rules == null) {
      saved.remove(name);
    } else {
      if (rules.isEmpty || rules.length > SiteSelector.maxGroups) {
        throw const FormatException();
      }
      saved[name] = SiteSelector.encode(rules);
    }
    final encoded = jsonEncode(saved);
    if (saved.length > maxProfiles || utf8.encode(encoded).length > maxBytes) {
      throw const FormatException();
    }
    await db.settingsDao.put(key, encoded);
  });

  /// Пока открыт просмотр, подписка могла обновиться. Перепроверяем как
  /// текущие правила, так и все выбранные выходы перед единственной записью.
  static Future<void> apply(
    AppDatabase db,
    List<SiteSelector> rules,
    String? previous,
    Map<int, ServerNodeRow> servers,
  ) => db.transaction(() async {
    if (rules.isEmpty ||
        rules.length > SiteSelector.maxGroups ||
        await db.settingsDao.get(SiteSelector.key) != previous) {
      throw const FormatException();
    }
    for (final id in rules.map((g) => g.target).whereType<int>().toSet()) {
      final row = await db.serverNodesDao.byId(id);
      if (row == null ||
          row.rawSource != servers[id]?.rawSource ||
          selectorEndpoint(row) == null) {
        throw const FormatException();
      }
    }
    await db.settingsDao.put(SiteSelector.key, SiteSelector.encode(rules));
  });
}
