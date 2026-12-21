import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Ошибки без содержимого файла, пароля и внутренних исключений парсеров.
enum BackupIssue implements Exception {
  invalid,
  unsupported,
  tooLarge,
  locked,
  empty,
  missingSecret,
  changed,
  active,
  storage,
}

/// Формат 1. Параметры Argon2id заданы версией приложения, а не файлом.
/// Даже поддельный заголовок не может запросить произвольный объём памяти.
abstract final class BackupCipher {
  static const int maxBytes = 32 * 1024 * 1024;
  static const minPassword = 12;
  static const maxPassword = 256;
  static const _prefix = [80, 86, 80, 78, 65, 83, 83]; // PVPNASS
  static const _version = 1;
  static const _saltBytes = 16;
  static const int _headerBytes = 8 + _saltBytes;
  static const _nonceBytes = 12;
  static const _macBytes = 16;
  static const int _overhead = _headerBytes + _nonceBytes + _macBytes;
  static int fileSize(int clearLength) => clearLength + _overhead;
  static final _cipher = AesGcm.with256bits();

  static bool validPassword(String password) =>
      password.length <= maxPassword * 2 &&
      password.trim().runes.length >= minPassword &&
      password.runes.length <= maxPassword;

  static void checkHeader(Uint8List file) {
    if (file.length > maxBytes) throw BackupIssue.tooLarge;
    if (file.length <= _overhead) throw BackupIssue.invalid;
    for (var i = 0; i < _prefix.length; i++) {
      if (file[i] != _prefix[i]) throw BackupIssue.invalid;
    }
    if (file[_prefix.length] != _version) throw BackupIssue.unsupported;
  }

  static Future<SecretKey> _key(String password, Uint8List salt) async {
    if (!validPassword(password)) throw BackupIssue.locked;
    final bytes = utf8.encode(password);
    final input = SecretKey(bytes);
    try {
      return await Argon2id(
        memory: 19 * 1024,
        iterations: 2,
        parallelism: 1,
        hashLength: 32,
      ).deriveKey(secretKey: input, nonce: salt);
    } finally {
      input.destroy();
      bytes.fillRange(0, bytes.length, 0);
    }
  }

  /// Кодирование и шифрование вызываются в одном рабочем изоляте.
  static Future<Uint8List> seal(Uint8List plain, String password) async {
    if (plain.length + _overhead > maxBytes) throw BackupIssue.tooLarge;
    if (plain.isEmpty) throw BackupIssue.invalid;
    final random = Random.secure();
    final salt = Uint8List.fromList(
      List.generate(_saltBytes, (_) => random.nextInt(256)),
    );
    final header = Uint8List.fromList([..._prefix, _version, ...salt]);
    final key = await _key(password, salt);
    try {
      final box = await _cipher.encrypt(
        plain,
        secretKey: key,
        nonce: _cipher.newNonce(),
        aad: header,
      );
      return (BytesBuilder(copy: false)
            ..add(header)
            ..add(box.nonce)
            ..add(box.cipherText)
            ..add(box.mac.bytes))
          .takeBytes();
    } finally {
      key.destroy();
    }
  }

  static Future<List<int>> open(Uint8List file, String password) async {
    checkHeader(file);
    final header = Uint8List.sublistView(file, 0, _headerBytes);
    final key = await _key(password, Uint8List.sublistView(header, 8));
    try {
      final box = SecretBox.fromConcatenation(
        Uint8List.sublistView(file, _headerBytes),
        nonceLength: _nonceBytes,
        macLength: _macBytes,
        copy: false,
      );
      return await _cipher.decrypt(box, secretKey: key, aad: header);
    } on SecretBoxAuthenticationError {
      throw BackupIssue.locked;
    } finally {
      key.destroy();
    }
  }
}
