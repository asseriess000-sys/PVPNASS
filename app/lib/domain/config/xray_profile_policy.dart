import 'package:pvpnass/domain/config/transport_parameters.dart';

/// Проверки без запуска ядра. Сначала применяем к документу при импорте,
/// затем к фактическим выходам и правилам после адаптации под платформу.
/// Исключения не содержат имён узлов, ссылок или фрагментов профиля.
abstract final class XrayProfilePolicy {
  // Поля, которые можно переносить из чужого JSON в рабочую конфигурацию.
  // Входы, лог, права, окружение процесса и служебные API задаёт только
  // приложение. Полная исходная запись, включая неизвестные поля, остаётся
  // в базе. В разрешённых разделах неизвестные поля не вырезаем.
  static const providerFields = {
    'dns',
    'routing',
    'outbounds',
    'observatory',
    'burstObservatory',
    'fakedns',
    'fakeDns',
  };

  static const _outboundTypes = {
    'vless',
    'vmess',
    'trojan',
    'shadowsocks',
    'socks',
    'http',
    'hysteria',
    'masque',
    'wireguard',
    'freedom',
    'direct',
    'blackhole',
    'block',
    'dns',
    'loopback',
  };

  static const _networks = {
    'tcp',
    'raw',
    'kcp',
    'mkcp',
    'ws',
    'websocket',
    'httpupgrade',
    'grpc',
    'xhttp',
    'splithttp',
    'hysteria',
    'masque',
    'xdrive',
  };

  // encoding/json в Go узнаёт и ключи в другом регистре. Не разрешаем,
  // например, второй Protocol поверх уже проверенного protocol.
  static String _fold(String name) =>
      name.toLowerCase().replaceAll('ſ', 's').replaceAll('K', 'k');

  static final Set<String> _fields = {
    for (final key in providerFields) _fold(key),
  };

  // Эти обращения в генераторе регистрозависимы. Не принимаем форму,
  // которую проигнорировал бы Dart, но применил бы декодер ядра.
  static final Map<String, String> _canonical = {
    for (final field in const [
      'protocol',
      'settings',
      'tag',
      'streamSettings',
      'proxySettings',
      'network',
      'security',
      'method',
      'sockopt',
      'dialerProxy',
      'domainStrategy',
      'rules',
      'balancers',
      'selector',
      'fallbackTag',
      'inboundTag',
      'outboundTag',
      'balancerTag',
      'subjectSelector',
      'servers',
      'strategy',
      'type',
    ])
      _fold(field): field,
  };

  static final _controls = RegExp(r'[\x00-\x1f\x7f]');
  static final _outside = RegExp(
    r'(?:^|,)\s*!*(env:|ext(?:-ip|-domain|-site)?:|file://)',
    caseSensitive: false,
  );

  static Never _invalid() => throw const FormatException('unsupported profile');

  static Map<String, Object?> _object(Object? value) =>
      value is Map<String, Object?> ? value : _invalid();

  static Iterable<Map<String, Object?>> _objects(Object? value) {
    if (value == null) return const [];
    if (value is! List) _invalid();
    return value.map(_object);
  }

  static String _name(Object? value) {
    if (value is! String || value.trim().isEmpty || _controls.hasMatch(value)) {
      _invalid();
    }
    return value;
  }

  /// Xray StringList разделяет только строку целиком. В массиве запятая
  /// остаётся частью конкретного тега.
  static List<String> stringList(Object? value) {
    if (value is String) return value.split(',').map(_name).toList();
    if (value is! List || value.isEmpty) _invalid();
    return value.map(_name).toList();
  }

  /// Селекторы балансировщика и наблюдателя являются префиксами. Проверять
  /// только полное совпадение имён недостаточно: при selector=["p"] новый
  /// pvpnass-freedom мог стать обычным кандидатом наравне с proxy.
  static String internalOutputTag(
    Map<String, Object?> config,
    String base,
    Set<Object?> used,
  ) {
    final routing = config['routing'];
    final prefixes = <String>{
      if (routing != null)
        for (final pool in _objects(_object(routing)['balancers']))
          ...stringList(pool['selector']),
      for (final key in const ['observatory', 'burstObservatory'])
        if (config[key] case final Map<String, Object?> observer)
          if (observer['subjectSelector'] case final selectors?)
            ...stringList(selectors),
    };
    // Учитываем и суффикс, если провайдер уже использовал служебное имя.
    // Не пробуем бесконечно менять имя при всеохватных селекторах.
    for (final lead in [
      '',
      ...'abcdefghijklmnopqrstuvwxyz0123456789_-'.split(''),
    ]) {
      final start = lead.isEmpty ? base : '$lead-$base';
      var tag = start;
      var i = 0;
      while (used.contains(tag)) {
        tag = '$start-${++i}';
      }
      if (!prefixes.any(tag.startsWith)) {
        used.add(tag);
        return tag;
      }
    }
    _invalid();
  }

  /// У локальной схемы свои постоянные теги. Переименовываем только
  /// зависимости выбранного выхода, сохраняя цепочку dialerProxy даже
  /// внутри downloadSettings. Профиль проверен, циклы исключены.
  static List<Map<String, Object?>> localChain(
    Map<String, Object?> config,
    Map<String, Object?> primary,
    String primaryTag,
  ) {
    final byTag = {
      for (final out in _objects(config['outbounds']))
        if (out['tag'] case final String tag) tag: out,
    };
    final names = <String, String>{};
    final pending = [primary];
    String resolve(String tag) => names.putIfAbsent(tag, () {
      pending.add(byTag[tag] ?? _invalid());
      return 'via-${names.length + 1}';
    });
    Object? copy(Object? value) {
      if (value is List) return value.map(copy).toList();
      if (value is! Map<String, Object?>) return value;
      return <String, Object?>{
        for (final e in value.entries)
          e.key:
              _fold(e.key) == 'dialerproxy' && e.value != null && e.value != ''
              ? resolve(_name(e.value))
              : copy(e.value),
      };
    }

    return [
      for (var i = 0; i < pending.length; i++)
        {..._object(copy(pending[i])), 'tag': i == 0 ? primaryTag : 'via-$i'},
    ];
  }

  /// Ссылка не объявляет дополнительных выходов, поэтому ссылки
  /// dialerProxy в её вложенных объектах не могут быть разрешены.
  static void validateLinkOptions({
    Map<String, Object?>? xhttp,
    Map<String, Object?>? finalmask,
  }) {
    if (xhttp == null && finalmask == null) return;
    _inspect(<String, Object?>{
      'xhttpSettings': ?xhttp,
      'finalmask': ?finalmask,
    }, depth: 0);
  }

  static final _amnezia = RegExp(r'^(?:jc|jmin|jmax|[sh][1-4]|i[1-5])$');
  static bool isAmneziaOption(String key) => _amnezia.hasMatch(_fold(key));

  // Подстановки шаблона адреса выполняет панель. Скобки в пароле,
  // названии и других полях не меняют пригодность адреса назначения.
  static final _unsafeHost = RegExp(r'[\s/\\@?#{}]|%7[bBdD]');
  static void _endpoint(Object? address, Object? port) {
    if (_unsafeHost.hasMatch(_name(address)) ||
        port is! int ||
        port < 1 ||
        port > 65535) {
      _invalid();
    }
  }

  // Xray 26.11.9 принимает плоскую форму или один endpoint в vnext /
  // servers. Проверяем также запасные узлы, отсутствующие в заголовке
  // карточки. Иначе обновление могло испортить целую цепочку.
  static void _server(String protocol, Object? raw) {
    if (protocol == 'wireguard') {
      final settings = _object(raw);
      if (settings.keys.any(isAmneziaOption)) _invalid();
      final peers = _objects(settings['peers']);
      if (peers.isEmpty) _invalid();
      for (final peer in peers) {
        final endpoint = _name(peer['endpoint']);
        final sep = endpoint.lastIndexOf(':');
        if (sep < 1) _invalid();
        _endpoint(
          endpoint.substring(0, sep),
          int.tryParse(endpoint.substring(sep + 1), radix: 10),
        );
      }
      return;
    }
    if (!const {
      'vless',
      'vmess',
      'trojan',
      'socks',
      'http',
      'shadowsocks',
      'hysteria',
    }.contains(protocol)) {
      if (raw != null) _object(raw);
      return;
    }
    var target = _object(raw);
    if (target['address'] == null && protocol != 'hysteria') {
      final collection = protocol == 'vless' || protocol == 'vmess'
          ? 'vnext'
          : 'servers';
      final candidates = _objects(target[collection]);
      if (candidates.length != 1) _invalid();
      target = candidates.single;
    }
    _endpoint(target['address'], target['port']);
  }

  static void validate(Map<String, Object?> config) {
    final seen = <String>{};
    for (final entry in config.entries) {
      final key = _fold(entry.key);
      if (!_fields.contains(key)) continue;
      if (!seen.add(key) || !providerFields.contains(entry.key)) _invalid();
    }
    final outputs = _objects(config['outbounds']).toList();
    if (outputs.isEmpty) _invalid();
    final tags = <String>{};
    final paths = <String, Set<String>>{};
    final refs = <String>{};
    for (final out in outputs) {
      final protocol = _name(out['protocol']).toLowerCase();
      if (!_outboundTypes.contains(protocol)) _invalid();
      final tag = out['tag'] == null || out['tag'] == ''
          ? null
          : _name(out['tag']);
      if (tag != null && !tags.add(tag)) _invalid();
      final next = <String>{};
      _inspect(out, depth: 0, links: next);
      // В текущем Xray proxySettings удалён. Молча менять цепочку
      // на одиночный выход или на другой способ соединения нельзя.
      if (out['proxySettings'] != null) _invalid();
      _server(protocol, out['settings']);
      if (out['streamSettings'] case final stream?) _stream(_object(stream));
      refs.addAll(next);
      if (tag != null && next.isNotEmpty) paths[tag] = next;
    }
    if (!tags.containsAll(refs)) _invalid();
    final visiting = <String>{};
    final done = <String>{};
    void visit(String tag, int depth) {
      if (done.contains(tag)) return;
      if (depth > 64 || !visiting.add(tag)) _invalid();
      for (final next in paths[tag] ?? const <String>{}) {
        visit(next, depth + 1);
      }
      visiting.remove(tag);
      done.add(tag);
    }

    for (final tag in paths.keys) {
      visit(tag, 0);
    }
    for (final key in providerFields) {
      if (key == 'outbounds') continue;
      _inspect(config[key], depth: 0);
    }
    if (config['dns'] case final d?) {
      final dns = _object(d);
      final servers = dns['servers'];
      if (servers != null) {
        if (servers is! List) _invalid();
        for (final server in servers) {
          _name(server is String ? server : _object(server)['address']);
        }
      }
    }
    final ordered = tags.toList()..sort();
    var hasObserver = false;
    for (final key in const ['observatory', 'burstObservatory']) {
      if (config[key] case final value?) {
        final selector = _object(value)['subjectSelector'];
        if (selector != null &&
            (selector is! List || !_matches(ordered, stringList(selector)))) {
          _invalid();
        }
        if (selector != null) hasObserver = true;
      }
    }
    final route = config['routing'];
    if (route == null) return;
    final routing = _object(route);
    final pools = <String>{};
    for (final pool in _objects(routing['balancers'])) {
      final tag = _name(pool['tag']);
      if (!pools.add(tag) || !_matches(ordered, stringList(pool['selector']))) {
        _invalid();
      }
      final fallback = pool['fallbackTag'];
      if (fallback != null &&
          fallback != '' &&
          (!tags.contains(_name(fallback)) || !hasObserver)) {
        _invalid();
      }
      if (pool['strategy'] case final value?) {
        final type = _object(value)['type'];
        if (type == null || type == '') continue;
        // Xray запрашивает обязательный компонент Observatory как для
        // leastPing/leastLoad, так и при fallbackTag у random/roundRobin.
        final strategy = _name(type).toLowerCase();
        if (!const {
              'random',
              'leastload',
              'leastping',
              'roundrobin',
            }.contains(strategy) ||
            (strategy == 'leastload' || strategy == 'leastping') &&
                !hasObserver) {
          _invalid();
        }
      }
    }
    for (final rule in _objects(routing['rules'])) {
      final out = rule['outboundTag'];
      final pool = rule['balancerTag'];
      if ((out == null) == (pool == null) ||
          out != null && !tags.contains(_name(out)) ||
          pool != null && !pools.contains(_name(pool))) {
        _invalid();
      }
      for (final key in const [
        'inboundTag',
        'protocol',
        'domain',
        'domains',
        'ip',
        'user',
        'process',
      ]) {
        if (rule[key] case final value?) stringList(value);
      }
      if (rule['network'] case final network?) {
        if (!stringList(network)
            .every((n) => const {'tcp', 'udp'}.contains(n.toLowerCase()))) {
          _invalid();
        }
      }
    }
  }

  // У крупных подписок тысячи имён. Ищем начало диапазона по префиксу,
  // чтобы множество несовпавших селекторов не давало двойного перебора.
  static bool _matches(List<String> sorted, List<String> prefixes) {
    for (final prefix in prefixes) {
      var low = 0;
      var high = sorted.length;
      while (low < high) {
        final mid = (low + high) >>> 1;
        if (sorted[mid].compareTo(prefix) < 0) {
          low = mid + 1;
        } else {
          high = mid;
        }
      }
      if (low < sorted.length && sorted[low].startsWith(prefix)) return true;
    }
    return false;
  }

  static void _stream(Map<String, Object?> s) {
    final network = _name(s['method'] ?? s['network'] ?? 'raw').toLowerCase();
    final security = s['security'] == ''
        ? 'none'
        : _name(s['security'] ?? 'none').toLowerCase();
    if (!_networks.contains(network) ||
        !const {'none', 'tls', 'reality'}.contains(security) ||
        security == 'reality' &&
            !const {
              'raw',
              'tcp',
              'xhttp',
              'splithttp',
              'grpc',
            }.contains(network)) {
      _invalid();
    }
  }

  static void _transport(String key, Object? options) {
    if (options == null) return;
    final obj = _object(options);
    final kcp = key == 'kcpsettings';
    const xhttpKeys = {
      'sessionidlength': 'sessionIDLength',
      'sessionidtable': 'sessionIDTable',
      'mode': 'mode',
      'extra': 'extra',
      'downloadsettings': 'downloadSettings',
    };
    const kcpKeys = {'tti': 'tti', 'mtu': 'mtu'};
    for (final name in obj.keys) {
      final expected = (kcp ? kcpKeys : xhttpKeys)[_fold(name)];
      if (expected != null && name != expected) _invalid();
      if (!kcp && key != 'extra' && _fold(name) == 'extra') {
        _transport('extra', obj[name]);
      }
    }
    if (kcp) {
      TransportParameters.validateKcp(obj);
    } else {
      TransportParameters.validateSession(obj);
      final mode = obj['mode'];
      if (!const {
        null,
        '',
        'auto',
        'packet-up',
        'stream-up',
        'stream-one',
      }.contains(mode)) {
        _invalid();
      }
      if (mode == 'stream-one' &&
          (obj['downloadSettings'] != null ||
              obj['extra'] != null &&
                  _object(obj['extra'])['downloadSettings'] != null)) {
        _invalid();
      }
    }
  }

  static void _inspect(
    Object? value, {
    required int depth,
    Set<String>? links,
    String? parent,
  }) {
    if (depth > 64) _invalid();
    if (value is List) {
      for (final item in value) {
        _inspect(item, depth: depth + 1, links: links, parent: parent);
      }
      return;
    }
    if (value is String) {
      if (_outside.hasMatch(value)) {
        _invalid();
      }
      if ((parent == 'address' || parent == 'rewriteaddress') &&
          (value.startsWith('/') ||
              value.startsWith('@') ||
              value.contains(r'\'))) {
        _invalid();
      }
      return;
    }
    if (value is! Map) return;
    final seen = <String>{};
    for (final entry in value.entries) {
      final name = entry.key;
      if (name is! String) _invalid();
      final key = _fold(name);
      final item = entry.value;
      if (!seen.add(key) || _outside.hasMatch(name)) _invalid();
      // Имя хоста в dns.hosts может также совпасть со словом "pass".
      // Литерал пароля допустим только в записи аутентификации.
      if (item is String &&
          const {'pass', 'password', 'auth'}.contains(key) &&
          const {
            'users',
            'accounts',
            'servers',
            'settings',
            'hysteriasettings',
          }.contains(parent)) {
        continue;
      }
      if (parent == null ||
          const {
            'streamsettings',
            'sockopt',
            'downloadsettings',
            'rules',
            'balancers',
            'strategy',
            'servers',
          }.contains(parent)) {
        final expected = _canonical[key];
        if (expected != null && name != expected) _invalid();
      }
      switch (key) {
        case 'pinnedpeercertsha256' when parent == 'tlssettings':
          TransportParameters.validateTls(pin: item);
        case 'verifypeercertbyname' when parent == 'tlssettings':
          TransportParameters.validateTls(names: item);
        case 'downloadsettings':
          if (item != null) _stream(_object(item));
        case 'kcpsettings':
        case 'xhttpsettings':
        case 'splithttpsettings':
          _transport(key, item);
        case 'script':
        case 'masterkeylog':
        case 'certificatefile':
        case 'keyfile':
          if (item != null && item != '') _invalid();
        case 'customsockopt':
          if (item != null && (item is! List || item.isNotEmpty)) _invalid();
        case 'mark':
          if (item != null && item != 0) _invalid();
        case 'interface':
          if (item != null && item != '') _invalid();
        case 'allowinsecure':
        case 'usebrowserforwarding':
        case 'usesystemhosts':
          if (item != null && item != false) _invalid();
        case 'sendthrough':
          if (!const {null, '0.0.0.0', '::'}.contains(item)) _invalid();
        case 'tproxy':
          if (item != null && item != '' && item != 'off') _invalid();
        case 'webhook':
        case 'reverse':
        case 'masquerade':
        case 'exec':
        case 'command':
        case 'plugin':
          if (item != null) _invalid();
        case 'dialerproxy':
          if (item != null && item != '') {
            if (links == null) _invalid();
            links.add(_name(item));
          }
      }
      _inspect(item, depth: depth + 1, links: links, parent: key);
    }
  }
}
