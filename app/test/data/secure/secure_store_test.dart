import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/secure/secure_store.dart';

// Один и тот же набор проверок прогоняем на обеих реализациях:
// так тестовая (в памяти) гарантированно ведёт себя как настоящая.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final implementations = <String, SecureStore Function()>{
    'InMemorySecureStore': InMemorySecureStore.new,
    'PlatformSecureStore': () {
      // Плагин в юнит-тестах подменяется встроенной заглушкой пакета;
      // настоящее шифрование Windows проверяет integration_test/.
      FlutterSecureStorage.setMockInitialValues({});
      return PlatformSecureStore();
    },
  };

  for (final entry in implementations.entries) {
    group(entry.key, () {
      late SecureStore store;
      setUp(() => store = entry.value());

      test('запись, чтение, удаление', () async {
        final key = SecretKeys.subscriptionUrl('abc');
        expect(await store.read(key), isNull);
        expect(await store.contains(key), isFalse);

        await store.write(key, 'https://sub.example.com/token');
        expect(await store.read(key), 'https://sub.example.com/token');
        expect(await store.contains(key), isTrue);

        await store.delete(key);
        expect(await store.read(key), isNull);
      });

      test('перезапись значения', () async {
        await store.write('k', 'v1');
        await store.write('k', 'v2');
        expect(await store.read('k'), 'v2');
      });

      test('поиск ключей по префиксу', () async {
        await store.write(SecretKeys.subscriptionUrl('1'), 'a');
        await store.write(SecretKeys.subscriptionUrl('2'), 'b');
        await store.write('other.key', 'c');
        expect(await store.keys(prefix: SecretKeys.subscriptionPrefix), {
          'pvpnass.sub.1.url',
          'pvpnass.sub.2.url',
        });
      });

      test(
        'пустой ключ — ошибка, а значение не попадает в текст ошибки',
        () async {
          await expectLater(
            store.write('  ', 'SECRET'),
            throwsA(
              isA<ArgumentError>().having(
                (e) => e.toString(),
                'текст',
                isNot(contains('SECRET')),
              ),
            ),
          );
        },
      );
    });
  }

  test('ключ подписки имеет единый формат', () {
    expect(SecretKeys.subscriptionUrl('x1'), 'pvpnass.sub.x1.url');
  });
}
