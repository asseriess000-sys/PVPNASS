import 'dart:io';

import 'package:pvpnass/core/logging/secret_redactor.dart';

/// Копия для предварительного просмотра, буфера обмена и сохранения в файл.
/// Локальный журнал может содержать имя хоста, в отчёте оно не требуется.
List<String> prepareLogReport(List<String> rows) {
  final url = RegExp(r'(?:https?|file)://[^\s"<>]+', caseSensitive: false);
  final ipv4 = RegExp(r'\b(?:\d{1,3}\.){3}\d{1,3}\b');
  final ipv6 = RegExp(
    r'(?<![\w:])(?:[\da-fA-F]{0,4}:){2,7}[\da-fA-F]{0,4}(?![\w:])',
  );
  final mail = RegExp(
    r'[^\s<>@]{1,128}@[\p{L}\d_.-]{1,253}\.[\p{L}\d-]{2,63}',
    caseSensitive: false,
    unicode: true,
  );
  final host = RegExp(
    r'(?<![\p{L}\d_-])(?:[\p{L}\d][\p{L}\d_-]{0,62}\.){1,127}'
    r'(?:[\p{L}]{2,63}|xn--[a-z0-9-]+)(?![\p{L}\d_-])',
    caseSensitive: false,
    unicode: true,
  );
  String clean(String line) {
    final timeEnd = line.indexOf(' ');
    final skip =
        timeEnd > 0 && DateTime.tryParse(line.substring(0, timeEnd)) != null
        ? timeEnd
        : 0;
    var text = SecretRedactor.redact(line.substring(skip))
        .replaceAll(url, SecretRedactor.mask);
    if (text.contains('@')) text = text.replaceAll(mail, SecretRedactor.mask);
    return line.substring(0, skip) +
        text
            .replaceAll(host, SecretRedactor.mask)
            .replaceAll(ipv4, SecretRedactor.mask)
            .replaceAllMapped(
              ipv6,
              (m) => InternetAddress.tryParse(m[0]!) == null
                  ? m[0]!
                  : SecretRedactor.mask,
            );
  }

  return rows.map(clean).toList();
}
