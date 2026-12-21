import 'package:pvpnass/data/parsers/text_codecs.dart';

/// Ссылка, разрезанная на части: `scheme://userinfo@host:port/path?query#name`.
///
/// Свой разборщик, а не `Uri.parse`: тот строгий (падает на «голых» `%`,
/// пробелах, эмодзи) и превращает `+` в пробел в параметрах. А ещё
/// в userinfo бывает base64 со `/` внутри — стандартный разбор принял бы
/// его за начало пути.
class LinkUri {
  LinkUri._({
    required this.scheme,
    required this.rawUserInfo,
    required this.host,
    required this.rawPort,
    required this.path,
    required this.query,
    required this.name,
  });

  /// Разобрать ссылку. Возвращает null, если нет `://`.
  static LinkUri? tryParse(String link) {
    final sep = link.indexOf('://');
    if (sep <= 0) return null;
    final scheme = link.substring(0, sep).toLowerCase();
    var rest = link.substring(sep + 3);

    // 1. Имя после '#'.
    String? name;
    final hash = rest.indexOf('#');
    if (hash >= 0) {
      name = TextCodecs.percentDecode(rest.substring(hash + 1));
      rest = rest.substring(0, hash);
    }

    // 2. userinfo — до ПОСЛЕДНЕЙ '@' (в пароле может оказаться '@').
    // В path, host и заголовках транспорта тоже бывает буквальный @.
    // Сначала отделяем query, чтобы он не заменил адрес назначения.
    final queryAt = rest.indexOf('?');
    final at = rest.lastIndexOf('@', queryAt < 0 ? rest.length : queryAt);
    final rawUserInfo = at >= 0 ? rest.substring(0, at) : null;
    final afterUser = at + 1;

    // 3. Параметры после '?', путь — после первого '/' за userinfo.
    var queryString = '';
    final q = queryAt;
    if (q >= 0) {
      queryString = rest.substring(q + 1);
      rest = rest.substring(0, q);
    }
    var path = '';
    final slash = rest.indexOf('/', afterUser);
    if (slash >= 0) {
      path = rest.substring(slash);
      rest = rest.substring(0, slash);
    }
    final hostPort = rest.substring(afterUser);

    // 4. Хост и порт. IPv6 — в квадратных скобках: [2001:db8::1]:443.
    String host;
    String? rawPort;
    if (hostPort.startsWith('[')) {
      final close = hostPort.indexOf(']');
      if (close < 0) return null;
      host = hostPort.substring(1, close);
      final tail = hostPort.substring(close + 1);
      if (tail.isNotEmpty && !tail.startsWith(':')) return null;
      if (tail.startsWith(':')) rawPort = tail.substring(1);
    } else {
      final colon = hostPort.indexOf(':');
      // Несколько ':' без скобок — IPv6 без порта; порт не угадываем.
      if (colon >= 0 && hostPort.indexOf(':', colon + 1) < 0) {
        host = hostPort.substring(0, colon);
        rawPort = hostPort.substring(colon + 1);
      } else {
        host = hostPort;
      }
    }

    return LinkUri._(
      scheme: scheme,
      rawUserInfo: rawUserInfo,
      host: TextCodecs.percentDecode(host).trim(),
      rawPort: rawPort?.trim(),
      path: TextCodecs.percentDecode(path),
      query: QueryParams.parse(queryString),
      name: name,
    );
  }

  final String scheme;

  /// userinfo как есть (НЕ раскодирован: иногда это base64).
  final String? rawUserInfo;
  final String host;

  /// Порт строкой: у Hysteria2 бывает `443,20000-30000`.
  final String? rawPort;
  final String path;
  final QueryParams query;
  final String? name;

  String? get userInfo =>
      rawUserInfo == null ? null : TextCodecs.percentDecode(rawUserInfo!);

  /// Порт числом, если он корректен (1…65535).
  int? get port => parsePort(rawPort);

  static int? parsePort(String? raw) {
    final p = int.tryParse(raw ?? '');
    return p != null && p > 0 && p < 65536 ? p : null;
  }
}

/// Параметры ссылки. Ищем без учёта регистра (`allowInsecure` и
/// `allowinsecure` встречаются оба), запоминаем, что прочитали —
/// всё непрочитанное уходит в «неизвестные параметры» и не теряется.
class QueryParams {
  QueryParams._(this._pairs);

  factory QueryParams.parse(String query) {
    final pairs = <MapEntry<String, String>>[];
    for (final part in query.split('&')) {
      if (part.isEmpty) continue;
      final eq = part.indexOf('=');
      final key = TextCodecs.percentDecode(
        eq < 0 ? part : part.substring(0, eq),
      );
      final value = eq < 0
          ? ''
          : TextCodecs.percentDecode(part.substring(eq + 1));
      if (key.isNotEmpty) pairs.add(MapEntry(key, value));
    }
    return QueryParams._(pairs);
  }

  final List<MapEntry<String, String>> _pairs;
  final Set<String> _consumed = {};

  /// Для структурированных параметров важны и повторы, и пустые значения.
  /// Выбор первой непустой строки скрыл бы неоднозначный набор заголовков.
  List<String> takeAll(String key) {
    final lower = key.toLowerCase();
    _consumed.add(lower);
    return [
      for (final item in _pairs)
        if (item.key.toLowerCase() == lower) item.value,
    ];
  }

  /// Значение параметра (первое непустое из синонимов) или null.
  String? get(String key, [List<String> aliases = const []]) {
    for (final k in [key, ...aliases]) {
      final lower = k.toLowerCase();
      for (final p in _pairs) {
        if (p.key.toLowerCase() == lower) {
          _consumed.add(lower);
          final v = p.value.trim();
          if (v.isNotEmpty) return v;
        }
      }
    }
    return null;
  }

  bool flag(String key, [List<String> aliases = const []]) {
    final v = get(key, aliases)?.toLowerCase();
    return v == '1' || v == 'true' || v == 'yes';
  }

  int? integer(String key) => int.tryParse(get(key) ?? '');

  List<String> list(String key) => (get(key) ?? '')
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  /// Параметры, которые никто не прочитал (сохраняем как «неизвестные»).
  Map<String, String> get unconsumed => {
    for (final p in _pairs)
      if (!_consumed.contains(p.key.toLowerCase())) p.key: p.value,
  };
}
