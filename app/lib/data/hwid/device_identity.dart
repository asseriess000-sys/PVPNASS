import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:pvpnass/data/secure/secure_store.dart';
import 'package:win32_registry/win32_registry.dart';

/// Кто мы для панели: идентификатор и описание устройства (D17, план 2.10).
/// Уходит в заголовках `x-hwid`, `x-device-os`, `x-ver-os`, `x-device-model`.
class DeviceIdentity {
  const DeviceIdentity({
    required this.hwid,
    required this.os,
    required this.osVersion,
    required this.model,
  });

  final String hwid;

  /// `Windows` / `Android`.
  final String os;

  /// `10.0.26200` / `15`.
  final String osVersion;

  /// Модель устройства — чтобы человек узнал его в списке устройств панели.
  final String model;

  Map<String, String> get headers => {
    'x-hwid': hwid,
    'x-device-os': os,
    'x-ver-os': osVersion,
    'x-device-model': model,
  };
}

/// Откуда берём сведения об устройстве (разные на разных ОС; в тестах — подделка).
abstract interface class DeviceInfoSource {
  /// Постоянный системный ID устройства или null, если недоступен.
  Future<String?> machineId();

  /// Производитель и модель (`Xiaomi RedmiBook 15`) или null.
  Future<String?> model();

  String get osName;
  String get osVersion;
}

/// Генератор HWID.
///
/// Требования (проверены по документации Remnawave 2026-11-19):
///  - стабильный: переустановка приложения не должна занимать новый слот
///    устройства на панели → берём системный ID (на Windows — MachineGuid);
///  - не сырой ID железа (§6.7): отправляем SHA-256 от «соли приложения +
///    ID», из него исходный ID не восстановить;
///  - формат панели: `^[a-zA-Z0-9=-]{10,64}$`, иначе панель МОЛЧА игнорирует
///    заголовок и отдаёт заглушку → 32 шестнадцатеричных символа подходят.
///
/// Если системного ID нет — создаём случайный один раз и храним в SecureStore.
class HwidService {
  HwidService(this._source, this._store, {Random? random})
    : _random = random ?? Random.secure();

  final DeviceInfoSource _source;
  final SecureStore _store;
  final Random _random;
  DeviceIdentity? _cached;

  static const fallbackKey = 'pvpnass.hwid.fallback';
  static const _salt = 'online.pvpnass.client/hwid/v1';
  static final _panelFormat = RegExp(r'^[a-zA-Z0-9=-]{10,64}$');

  /// Проходит ли строка проверку панели Remnawave (иначе заголовок игнорируется).
  static bool isValidHwid(String value) => _panelFormat.hasMatch(value);

  /// HWID из системного ID: одинаковый для одного и того же ID.
  static String hashMachineId(String machineId) => sha256
      .convert(utf8.encode('$_salt|${machineId.trim().toLowerCase()}'))
      .toString()
      .substring(0, 32);

  Future<DeviceIdentity> identity() async => _cached ??= DeviceIdentity(
    hwid: await _hwid(),
    os: _source.osName,
    osVersion: _headerSafe(_source.osVersion, fallback: '0'),
    model: _headerSafe(
      await _source.model() ?? '',
      fallback: '${_source.osName} device',
    ),
  );

  Future<String> _hwid() async {
    final id = await _source.machineId();
    if (id != null && id.trim().isNotEmpty) return hashMachineId(id);
    final stored = await _store.read(fallbackKey);
    if (stored != null && isValidHwid(stored)) return stored;
    final generated = List.generate(
      16,
      (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await _store.write(fallbackKey, generated);
    return generated;
  }

  /// Заголовки HTTP — только ASCII: убираем остальное, режем длину.
  static String _headerSafe(String value, {required String fallback}) {
    // Сначала любые пробельные символы (табуляция, перевод строки) → пробел,
    // потом выбрасываем не-ASCII, иначе слова склеятся.
    final ascii = value
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[^\x20-\x7E]'), '')
        .replaceAll(RegExp(' +'), ' ')
        .trim();
    final v = ascii.length > 64 ? ascii.substring(0, 64).trim() : ascii;
    return v.isEmpty ? fallback : v;
  }
}

/// Windows: MachineGuid и модель ПК из реестра (только ЧТЕНИЕ, без прав админа).
///
/// Через FFI (win32_registry), а не `reg.exe`: запуск консольной программы
/// из оконного приложения на миг показывает чёрное окно.
class WindowsDeviceInfoSource implements DeviceInfoSource {
  const WindowsDeviceInfoSource();

  @override
  Future<String?> machineId() async =>
      _read(r'SOFTWARE\Microsoft\Cryptography', 'MachineGuid');

  @override
  Future<String?> model() async {
    const bios = r'HARDWARE\DESCRIPTION\System\BIOS';
    final vendor = _read(bios, 'SystemManufacturer') ?? '';
    final product = _read(bios, 'SystemProductName') ?? '';
    // Самосборные ПК пишут сюда заглушки производителя платы.
    bool junk(String s) =>
        s.isEmpty ||
        s.toLowerCase().contains('o.e.m') ||
        s.toLowerCase().contains('system product name');
    if (junk(product)) return junk(vendor) ? null : '$vendor PC';
    return product.toLowerCase().startsWith(vendor.toLowerCase()) ||
            junk(vendor)
        ? product
        : '$vendor $product';
  }

  @override
  String get osName => 'Windows';

  /// `"Windows 11 Pro" 10.0 (Build 26200)` → `10.0.26200`.
  @override
  String get osVersion => parseWindowsVersion(Platform.operatingSystemVersion);

  static String parseWindowsVersion(String raw) {
    final m = RegExp(r'(\d+\.\d+)\D*\(Build (\d+)').firstMatch(raw);
    if (m != null) return '${m.group(1)}.${m.group(2)}';
    return RegExp(r'\d+(\.\d+)*').firstMatch(raw)?.group(0) ?? '0';
  }

  static String? _read(String path, String value) {
    RegistryKey? key;
    try {
      key = Registry.openPath(RegistryHive.localMachine, path: path);
      final v = key.getStringValue(value)?.trim();
      return v == null || v.isEmpty ? null : v;
    } on Object {
      // Нет ключа/прав — не беда: у HwidService есть запасной вариант.
      return null;
    } finally {
      key?.close();
    }
  }
}

class AndroidDeviceInfoSource implements DeviceInfoSource {
  const AndroidDeviceInfoSource(this.device);
  final Map<String, String> device;
  @override
  Future<String?> machineId() async => device['id'];
  @override
  Future<String?> model() async => device['model'];
  @override
  String get osName => 'Android';
  @override
  String get osVersion => device['version'] ?? '0';
}

/// Если у платформы нет нативной части,
/// HwidService создаст и сохранит случайный.
class GenericDeviceInfoSource implements DeviceInfoSource {
  const GenericDeviceInfoSource();

  @override
  Future<String?> machineId() async => null;

  @override
  Future<String?> model() async => null;

  @override
  String get osName => osNameFor(Platform.operatingSystem);

  /// `android` → `Android` и т.п. (так панели показывают ОС в списке устройств).
  static String osNameFor(String operatingSystem) => switch (operatingSystem) {
    'android' => 'Android',
    'ios' => 'iOS',
    'linux' => 'Linux',
    'macos' => 'macOS',
    'windows' => 'Windows',
    final other => other,
  };

  @override
  String get osVersion => Platform.operatingSystemVersion;
}
