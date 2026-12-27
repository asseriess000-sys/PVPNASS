/// Ограничения Xray 26.11.9 (infra/conf/transport_method.go).
/// Применяются к URI до сохранения и к настройкам из полного JSON.
abstract final class TransportParameters {
  // Xray 26.11.9, infra/conf/transport_security.go. Значение в формате
  // OpenSSL может содержать двоеточия. Запятые разделяют несколько
  // допустимых сертификатов. Исходная строка остаётся без изменений.
  static final _sha256 = RegExp(r'^[0-9a-fA-F]{64}$');

  static void validateTls({Object? pin, Object? names}) {
    void check(Object? value, bool Function(String) valid) {
      if (value == null || value == '') return;
      if (value is! String || RegExp(r'[\x00-\x1f\x7f]').hasMatch(value)) {
        throw const FormatException();
      }
      var found = false;
      for (final item in value.split(',')) {
        final part = item.trim();
        if (part.isEmpty) continue;
        if (!valid(part)) throw const FormatException();
        found = true;
      }
      if (!found) throw const FormatException();
    }

    check(pin, (item) => _sha256.hasMatch(item.replaceAll(':', '')));
    check(names, (item) => !RegExp(r'[\s/@\\?#]').hasMatch(item));
  }

  static Map<String, int> kcp(Map<String, String> extra) {
    final result = <String, int>{};
    for (final entry in extra.entries) {
      final key = entry.key.toLowerCase();
      if (key != 'mtu' && key != 'tti') continue;
      final n = int.tryParse(entry.value);
      if (result.containsKey(key) || n == null || '$n' != entry.value) {
        throw const FormatException();
      }
      result[key] = n;
    }
    validateKcp(result);
    return result;
  }

  static void validateKcp(Map<String, Object?> settings) {
    final mtu = settings['mtu'];
    final tti = settings['tti'];
    if (mtu != null && (mtu is! int || mtu < 21 || mtu > 65507) ||
        tti != null && (tti is! int || tti < 10 || tti > 1000)) {
      throw const FormatException();
    }
  }

  static final _length = RegExp(r'^([1-9]\d{0,2})(?:-([1-9]\d{0,2}))?$');

  /// Интервал количества фрагментов или символов session ID.
  static (int, int)? count(String value) {
    final range = _length.firstMatch(value);
    if (range == null) return null;
    final min = int.parse(range[1]!);
    final max = int.parse(range[2] ?? range[1]!);
    return min > max || max > 256 ? null : (min, max);
  }

  static void validateSession(Map<String, Object?> settings) {
    final table = settings['sessionIDTable'];
    final length = settings['sessionIDLength'];
    if (table == null && length == null) return;
    if (table is! String ||
        table.isEmpty ||
        table.length > 256 ||
        RegExp(r'[^\x21-\x7e]').hasMatch(table) ||
        length is! int && length is! String) {
      throw const FormatException();
    }
    final range = count('$length');
    if (range == null) throw const FormatException();
    final (min, max) = range;
    final size = switch (table) {
      'ALPHABET' || 'alphabet' => 26,
      'Alphabet' => 52,
      'BASE36' || 'base36' => 36,
      'Base62' => 62,
      'HEX' || 'hex' => 16,
      'number' => 10,
      _ => table.length,
    };

    // roomSize в Xray складывает степени размера алфавита. Как только
    // длина уже даёт 2^31 вариантов, большие степени больше не нужны.
    var term = 1;
    var total = 0;
    for (var n = 1; n <= max; n++) {
      term *= size;
      if (term >= 1 << 31) return;
      if (n >= min) {
        total += term;
        if (total >= 1 << 31) return;
      }
    }
    throw const FormatException();
  }
}
