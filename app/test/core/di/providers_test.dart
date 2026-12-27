import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/data/secure/secure_store.dart';

class _Source implements DeviceInfoSource {
  @override
  Future<String?> machineId() async => 'fixture-machine';

  @override
  Future<String?> model() async => 'Fixture PC';

  @override
  String get osName => 'Windows';

  @override
  String get osVersion => '10.0.26200';
}

// Провайдеры Этапа 2 собираются из подставленных зависимостей — так их
// будут получать экраны Этапа 3.
void main() {
  test('репозиторий подписок и HWID достаются из провайдеров', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        secureStoreProvider.overrideWithValue(InMemorySecureStore()),
        appVersionProvider.overrideWithValue('9.9.9'),
        deviceInfoSourceProvider.overrideWithValue(_Source()),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(subscriptionRepositoryProvider), isNotNull);
    final client = container.read(subscriptionClientProvider);
    expect(client.appVersion, '9.9.9');
    expect(client.osName, 'Windows');
    final id = await container.read(hwidServiceProvider).identity();
    expect(id.hwid, HwidService.hashMachineId('fixture-machine'));
  });
}
