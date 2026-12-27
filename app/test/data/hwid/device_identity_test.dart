import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/secure/secure_store.dart';

class FakeSource implements DeviceInfoSource {
  FakeSource({this.id, this.modelName});
  final String? id;
  final String? modelName;
  int calls = 0;

  @override
  Future<String?> machineId() async {
    calls++;
    return id;
  }

  @override
  Future<String?> model() async => modelName;

  @override
  String get osName => 'Windows';

  @override
  String get osVersion => '10.0.26200';
}

void main() {
  group('HwidService', () {
    test('из системного ID: стабильно, формат панели, не сам ID', () async {
      const guid = '3F2504E0-4F89-11D3-9A0C-0305E82C3301';
      final a = await HwidService(
        FakeSource(id: guid),
        InMemorySecureStore(),
      ).identity();
      final b = await HwidService(
        FakeSource(id: guid.toLowerCase()),
        InMemorySecureStore(),
      ).identity();
      expect(a.hwid, b.hwid, reason: 'регистр ID не влияет');
      expect(a.hwid, hasLength(32));
      expect(HwidService.isValidHwid(a.hwid), isTrue);
      expect(a.hwid, isNot(contains('3f2504e0')));
      expect(HwidService.hashMachineId('other'), isNot(a.hwid));
    });

    test(
      'без системного ID: случайный, сохраняется и переиспользуется',
      () async {
        final store = InMemorySecureStore();
        final first = await HwidService(
          FakeSource(),
          store,
          random: Random(1),
        ).identity();
        final second = await HwidService(
          FakeSource(),
          store,
          random: Random(2),
        ).identity();
        expect(HwidService.isValidHwid(first.hwid), isTrue);
        expect(second.hwid, first.hwid);
        expect(await store.read(HwidService.fallbackKey), first.hwid);
      },
    );

    test('испорченное сохранённое значение заменяется', () async {
      final store = InMemorySecureStore();
      await store.write(HwidService.fallbackKey, 'bad value!');
      final id = await HwidService(FakeSource(), store).identity();
      expect(HwidService.isValidHwid(id.hwid), isTrue);
    });

    test('модель: только ASCII, до 64 символов, запасное значение', () async {
      final fancy = await HwidService(
        FakeSource(id: 'x', modelName: '  Xiaomi\tRedmiBook™ 15  ${'x' * 100}'),
        InMemorySecureStore(),
      ).identity();
      expect(fancy.model, startsWith('Xiaomi RedmiBook 15 '));
      expect(fancy.model.length, lessThanOrEqualTo(64));
      final none = await HwidService(
        FakeSource(id: 'x'),
        InMemorySecureStore(),
      ).identity();
      expect(none.model, 'Windows device');
      expect(none.headers.keys, [
        'x-hwid',
        'x-device-os',
        'x-ver-os',
        'x-device-model',
      ]);
    });

    test('результат кэшируется', () async {
      final source = FakeSource(id: 'x');
      final s = HwidService(source, InMemorySecureStore());
      await s.identity();
      await s.identity();
      expect(source.calls, 1);
    });

    test('проверка формата панели', () {
      expect(HwidService.isValidHwid('short'), isFalse);
      expect(HwidService.isValidHwid('a' * 65), isFalse);
      expect(HwidService.isValidHwid('synthetic-test-id-000000000001'), isTrue);
      expect(HwidService.isValidHwid('with space 1234'), isFalse);
    });
  });

  group('Windows', () {
    test('версия ОС из строки Platform', () {
      expect(
        WindowsDeviceInfoSource.parseWindowsVersion(
          '"Windows 11 Pro" 10.0 (Build 26200)',
        ),
        '10.0.26200',
      );
      expect(
        WindowsDeviceInfoSource.parseWindowsVersion('10.0.19045'),
        '10.0.19045',
      );
      expect(WindowsDeviceInfoSource.parseWindowsVersion('???'), '0');
    });

    test('реестр этого ПК читается (только чтение)', () async {
      const source = WindowsDeviceInfoSource();
      final id = await source.machineId();
      expect(id, matches(RegExp(r'^[0-9a-fA-F-]{36}$')));
      // Значения не печатаем — это идентификатор ПК владельца.
      final identity = await HwidService(
        source,
        InMemorySecureStore(),
      ).identity();
      expect(HwidService.isValidHwid(identity.hwid), isTrue);
      expect(identity.os, 'Windows');
    }, skip: Platform.isWindows ? false : 'только на Windows');
  });
}
