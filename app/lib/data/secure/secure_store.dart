import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Хранилище секретов (план 1.8, §6.7): ссылки подписок с токенами и т.п.
///
/// Где физически лежит: Android — шифрование ключом из Android Keystore,
/// Windows — шифрование DPAPI (расшифровать может только этот пользователь
/// Windows на этом ПК). В обычной базе данных хранится лишь ключ секрета.
///
/// Почему интерфейс, а не прямой вызов плагина: в тестах подставляем
/// [InMemorySecureStore], а остальной код не знает, где лежат секреты.
abstract interface class SecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<bool> contains(String key);

  /// Ключи секретов с префиксом — например, чтобы найти «осиротевшие» секреты.
  Future<Set<String>> keys({String prefix = ''});
}

/// Имена ключей в одном месте — чтобы не было опечаток вида `sub.1.url` / `sub1.url`.
abstract final class SecretKeys {
  static const _prefix = 'pvpnass.';
  static const subscriptionPrefix = '${_prefix}sub.';

  /// Ключ для URL подписки. Используем случайный id (не номер строки в БД),
  /// чтобы секрет можно было создать ДО вставки подписки в базу.
  static String subscriptionUrl(String id) => '$subscriptionPrefix$id.url';
}

/// Реализация на flutter_secure_storage.
class PlatformSecureStore implements SecureStore {
  PlatformSecureStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  // Методы помечены async не случайно: тогда ошибка проверки ключа
  // приходит через Future (как у InMemorySecureStore), а не вылетает
  // синхронно мимо try/catch вокруг await.
  @override
  Future<String?> read(String key) async =>
      await _storage.read(key: _check(key));

  @override
  Future<void> write(String key, String value) async {
    await _storage.write(key: _check(key), value: value);
  }

  @override
  Future<void> delete(String key) async {
    await _storage.delete(key: _check(key));
  }

  @override
  Future<bool> contains(String key) async =>
      await _storage.containsKey(key: _check(key));

  @override
  Future<Set<String>> keys({String prefix = ''}) async =>
      (await _storage.readAll()).keys
          .where((k) => k.startsWith(prefix))
          .toSet();
}

/// Реализация в памяти — для тестов. Ничего не шифрует, на диск не пишет.
class InMemorySecureStore implements SecureStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[_check(key)];

  @override
  Future<void> write(String key, String value) async =>
      _data[_check(key)] = value;

  @override
  Future<void> delete(String key) async => _data.remove(_check(key));

  @override
  Future<bool> contains(String key) async => _data.containsKey(_check(key));

  @override
  Future<Set<String>> keys({String prefix = ''}) async =>
      _data.keys.where((k) => k.startsWith(prefix)).toSet();
}

/// Пустой ключ почти наверняка ошибка в коде — падаем сразу, а не молча
/// пишем секрет «в никуда». Значение секрета в текст ошибки не попадает.
String _check(String key) {
  if (key.trim().isEmpty) {
    throw ArgumentError.value(key, 'key', 'ключ секрета не может быть пустым');
  }
  return key;
}
