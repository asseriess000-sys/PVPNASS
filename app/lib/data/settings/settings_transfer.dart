import 'dart:convert';
import 'dart:typed_data';

import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';

/// Файл переноса не является копией БД. Даже для разрешённого ключа
/// произвольный текст из хранилища не должен попасть в экспорт.
final class SettingsTransfer {
  SettingsTransfer._(Map<String, String> values)
    : values = Map.unmodifiable(values);

  factory SettingsTransfer.decode(List<int> bytes) {
    if (bytes.length > maxBytes) throw const FormatException();
    final seen = <String>{};
    final Object? data = jsonDecode(
      utf8.decode(bytes),
      reviver: (key, value) {
        // Формат плоский, повторов имён полей быть не должно.
        if (key is String && !seen.add(key)) throw const FormatException();
        return value;
      },
    );
    if (data is! Map<String, Object?> ||
        data.length != 3 ||
        data['format'] != _format ||
        data['version'] is! int ||
        data['version'] != _version) {
      throw const FormatException();
    }
    final settings = data['settings'];
    if (settings is! Map<String, Object?> || settings.isEmpty) {
      throw const FormatException();
    }
    final selected = <String, String>{};
    for (final entry in settings.entries) {
      final value = entry.value;
      if (value is! String || _allowed[entry.key]?.contains(value) != true) {
        throw const FormatException();
      }
      selected[entry.key] = value;
    }
    return SettingsTransfer._(selected);
  }

  static const maxBytes = 8192;
  static const _format = 'pvpnass.settings';
  static const _version = 1;
  static const _toggle = ['on', 'off'];
  // Первое значение — используемое приложением по умолчанию.
  static const _allowed = <String, List<String>>{
    'ui.font': [
      '100',
      '85',
      '90',
      '95',
      '105',
      '110',
      '115',
      '120',
      '125',
      '130',
    ],
    'ui.glass': ['auto', 'high', 'balanced', 'low'],
    'ui.motion': _toggle,
    'ui.swipeFolders': _toggle,
    'ui.haptics': _toggle,
    ProbeSettings.samples: ['3', '1', '5'],
    ProbeSettings.timeout: [
      '10',
      '1',
      '2',
      '3',
      '4',
      '5',
      '6',
      '7',
      '8',
      '9',
      '11',
      '12',
      '13',
      '14',
      '15',
      '16',
      '17',
      '18',
      '19',
      '20',
    ],
  };

  final Map<String, String> values;

  static Future<Uint8List> encode(AppDatabase db) => db.transaction(() async {
    final selected = <String, String>{};
    for (final entry in _allowed.entries) {
      final value = await db.settingsDao.get(entry.key);
      selected[entry.key] = value != null && entry.value.contains(value)
          ? value
          : entry.value.first;
    }
    return utf8.encode(
      jsonEncode({
        'format': _format,
        'version': _version,
        'settings': selected,
      }),
    );
  });

  /// Записываем именно то, что показали для подтверждения. Не открываем
  /// файл второй раз и не трогаем отсутствующие в нём настройки.
  Future<void> apply(AppDatabase db) => db.transaction(() async {
    final before = await ProbeSettings.read(db);
    for (final entry in values.entries) {
      if (await db.settingsDao.get(entry.key) != entry.value) {
        await db.settingsDao.put(entry.key, entry.value);
      }
    }
    if (before != await ProbeSettings.read(db)) {
      await db.serverNodesDao.clearDelays();
    }
  });
}
