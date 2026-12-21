import 'dart:convert';
import 'dart:typed_data';

/// Ограничивает работу проигрывателя до создания модели Lottie. Объём
/// распакованного JSON сам по себе не ограничивает число фигур в кадре.
final class VectorValidator {
  static const _metadata = {
    'meta',
    'nm',
    'mn',
    'ln',
    'cl',
    'markers',
    'fonts',
    'chars',
    'slots',
    'metadata',
  };
  static const _maxDepth = 56;
  static const _nodeLimit = 220000;
  static const _layerLimit = 240;

  int _remaining = _nodeLimit;
  int _expanded = 2 * _nodeLimit;
  int _shapes = 8192;
  int _layers = _layerLimit;
  final _costs = Map<Map<String, Object?>, (int, int)>.identity();
  final _curves = <(num, num, num, num)>{};
  int _curveSamples = 512 * 1024;
  final _groups = <String, List<Map<String, Object?>>>{};

  static Uint8List validate(Uint8List json) {
    // Сильно сжимаемая цепочка пустых массивов может исчерпать память
    // уже при jsonDecode. Скобки и запятые внутри строк пропускаем.
    var depth = 0;
    var tokens = 0;
    var quoted = false;
    var escape = false;
    for (final byte in json) {
      if (quoted) {
        if (escape) {
          escape = false;
        } else if (byte == 92) {
          escape = true;
        } else if (byte == 34) {
          quoted = false;
        }
      } else if (byte == 34) {
        quoted = true;
      } else if (byte == 91 || byte == 123) {
        if (++depth > _maxDepth) throw const FormatException();
        tokens++;
      } else if (byte == 93 || byte == 125) {
        if (--depth < 0) throw const FormatException();
      } else if (byte == 44) {
        tokens++;
      }
      if (tokens > 2 * _nodeLimit) throw const FormatException();
    }
    final Object? raw = jsonDecode(utf8.decode(json));
    if (raw is! Map<String, Object?>) throw const FormatException();
    VectorValidator()._check(raw);
    return utf8.encode(jsonEncode(raw));
  }

  void _check(Map<String, Object?> raw) {
    num number(String key, num min, num max) {
      final v = raw[key];
      if (v is! num || !v.isFinite || v < min || v > max) {
        throw const FormatException();
      }
      return v;
    }

    number('w', 1, 1024);
    number('h', 1, 1024);
    final frames = number('op', 1, 600) - number('ip', 0, 600);
    final rate = number('fr', 1, 60);
    if (frames <= 0 || frames > rate * 5) throw const FormatException();
    final assets = raw['assets'] ?? const <Object?>[];
    if (assets is! List<Object?> || assets.length > 80) {
      throw const FormatException();
    }
    _scrub(raw);
    _register('', raw['layers']);
    if (_groups['']!.isEmpty) throw const FormatException();
    for (final asset in assets) {
      if (asset is! Map<String, Object?> ||
          asset.containsKey('p') ||
          asset.containsKey('u')) {
        throw const FormatException();
      }
      final id = asset['id'];
      if (id is! String || !RegExp(r'^[\w .-]{1,100}$').hasMatch(id)) {
        throw const FormatException();
      }
      _register(id, asset['layers']);
    }
    final reachable = <String>{};
    void visit(String id, Set<String> stack) {
      final layers = _groups[id];
      if (layers == null || !stack.add(id) || stack.length > 12) {
        throw const FormatException();
      }
      reachable.add(id);
      for (final layer in layers) {
        final (nodes, shapes) = _costs[layer]!;
        _expanded -= nodes;
        _shapes -= shapes;
        if (--_layers < 0 || _expanded < 0 || _shapes < 0) {
          throw const FormatException();
        }
        if (layer['ty'] == 0 || layer.containsKey('refId')) {
          final ref = layer['refId'];
          if (ref is! String || ref.isEmpty) throw const FormatException();
          visit(ref, stack);
        }
      }
      stack.remove(id);
    }

    visit('', <String>{});
    // Проигрыватель разбирает все вложенные композиции, даже неиспользуемые.
    if (assets.isNotEmpty) {
      assets.removeWhere(
        (asset) => !reachable.contains((asset! as Map<String, Object?>)['id']),
      );
    }
  }

  void _register(String id, Object? source) {
    if (source is! List<Object?> ||
        source.length > _layerLimit ||
        _groups.containsKey(id)) {
      throw const FormatException();
    }
    final layers = <Map<String, Object?>>[];
    final ids = <int>{};
    final parents = <int, int>{};
    for (final layer in source) {
      if (layer is! Map<String, Object?> ||
          !const {0, 1, 3, 4}.contains(layer['ty'])) {
        throw const FormatException();
      }
      // Парсер по умолчанию использует индекс 0 и родителя -1. Два слоя
      // с одинаковым индексом делают обход цепочки родителей неоднозначным.
      final index = layer['ind'] ?? 0;
      final parent = layer['parent'] ?? -1;
      if (index is! int ||
          index < 0 ||
          !ids.add(index) ||
          parent is! int ||
          parent < -1 ||
          parent != -1 && layer['ind'] == null) {
        throw const FormatException();
      }
      if (parent >= 0) parents[index] = parent;
      layers.add(layer);
    }
    for (final index in parents.keys) {
      var current = index;
      var steps = 0;
      while (parents.containsKey(current)) {
        if (++steps > 32) throw const FormatException();
        current = parents[current]!;
      }
      if (!ids.contains(current)) throw const FormatException();
    }
    _groups[id] = layers;
  }

  int _scrub(Object? v) {
    final before = _remaining;
    if (--_remaining < 0) throw const FormatException();
    var shapes = 0;
    if (v is Map<String, Object?>) {
      v.removeWhere((key, _) => _metadata.contains(key));
      for (final e in v.entries) {
        if (e.key.length > 64 ||
            e.key == 'x' && e.value is String ||
            e.key == 'ty' && e.value == 'rp') {
          throw const FormatException();
        }
        shapes += _scrub(e.value);
      }
      final ty = v['ty'];
      if (ty is String) shapes++;
      if (ty == 'gf' || ty == 'gs') shapes += _gradient(v);
      if (ty == 'sr') shapes += _star(v);
      final incoming = v['i'];
      final outgoing = v['o'];
      if (incoming != null &&
          outgoing != null &&
          (_control(incoming) || _control(outgoing))) {
        _curve(incoming, outgoing);
      }
      if (ty is num) _costs[v] = (before - _remaining, shapes);
    } else if (v is List<Object?>) {
      for (final item in v) {
        shapes += _scrub(item);
      }
    } else if (v is num && (!v.isFinite || v < -10000000 || v > 10000000) ||
        v is String &&
            (v.length > 256 ||
                v.contains('://') ||
                v.toLowerCase().contains('data:'))) {
      throw const FormatException();
    }
    return shapes;
  }

  // Число градиентных точек задаёт размеры двух массивов ещё до
  // проверки значений в Lottie. Допускаем цветовые и альфа-переходы.
  static int _gradient(Map<String, Object?> shape) {
    final g = shape['g'];
    if (g is! Map<String, Object?>) throw const FormatException();
    final p = g['p'];
    if (p is! int || p < 1 || p > 128) throw const FormatException();
    var maxStops = p;
    _values(g['k'], (value) {
      if (value is! List<Object?> ||
          value.length < p * 4 ||
          value.length > p * 4 + 256 ||
          value.length.isOdd ||
          !value.every((n) => n is num)) {
        throw const FormatException();
      }
      void positions(int start, int end, int stride) {
        num previous = 0;
        for (var i = start; i < end; i += stride) {
          final n = value[i]! as num;
          if (n < previous || n > 1) throw const FormatException();
          previous = n;
        }
      }

      positions(0, p * 4, 4);
      positions(p * 4, value.length, 2);
      if (p == 1) {
        // Для единственного цвета Lottie добавит начальную точку перед
        // передачей шейдеру, если этот цвет задан на конце отрезка.
        if (value.length != 4) throw const FormatException();
        value[0] = 1;
        maxStops = 2;
      }
      final count = p + (value.length - p * 4) ~/ 2;
      if (count > maxStops) maxStops = count;
    });
    // Порядок свойств важен для потокового парсера Lottie.
    shape['g'] = {'p': p, 'k': g['k']};
    return maxStops;
  }

  static int _star(Map<String, Object?> shape) {
    var most = 0;
    _values(shape['pt'], (value) {
      final n = value is List<Object?> && value.length == 1
          ? value.first
          : value;
      if (n is! num || n < 2 || n > 128) throw const FormatException();
      if (n > most) most = n.ceil();
    }, bounded: true);
    return 2 * most;
  }

  static void _values(
    Object? property,
    void Function(Object?) check, {
    bool bounded = false,
  }) {
    if (property is! Map<String, Object?>) throw const FormatException();
    final value = property['k'];
    if (value is! List<Object?> || value.isEmpty || value.first is! Map) {
      check(value);
      return;
    }
    var checked = false;
    for (final frame in value) {
      if (frame is! Map<String, Object?> || frame['t'] is! num) {
        throw const FormatException();
      }
      for (final key in const ['s', 'e']) {
        if (frame.containsKey(key)) {
          check(frame[key]);
          checked = true;
        }
      }
      if (bounded) {
        for (final key in const ['i', 'o']) {
          final control = frame[key];
          if (control == null) continue;
          if (control is! Map<String, Object?>) throw const FormatException();
          for (final y in _numbers(control['y'])) {
            if (y < 0 || y > 1) throw const FormatException();
          }
        }
      }
    }
    if (!checked) throw const FormatException();
  }

  static List<num> _numbers(Object? value) {
    if (value is num) return [value];
    if (value is List<Object?> &&
        value.isNotEmpty &&
        value.length <= 4 &&
        value.every((n) => n is num)) {
      return value.cast<num>();
    }
    throw const FormatException();
  }

  // Точки Безье в ключевом кадре бывают как {x, y}, так и [x, y].
  // У контуров i и o содержат целые списки точек, а не значения кривой.
  static bool _control(Object value) =>
      value is Map ||
      value is List<Object?> && value.isNotEmpty && value.first is num;

  static (List<num>, List<num>) _coordinates(Object value) {
    if (value is Map<String, Object?>) {
      return (_numbers(value['x'] ?? 0), _numbers(value['y'] ?? 0));
    }
    if (value case [final num x, final num y, ...]) return ([x], [y]);
    throw const FormatException();
  }

  // Затраты PathInterpolator зависят от длины кривой. Ограничиваем их
  // сверху длиной ломаной контрольных точек, считая совпадения один раз.
  void _curve(Object incoming, Object outgoing) {
    final (ax, ay) = _coordinates(outgoing);
    final (bx, by) = _coordinates(incoming);
    final values = [ax, ay, bx, by];
    for (var i = 0; i < 2; i++) {
      num at(int n) => values[n].length > i ? values[n][i] : values[n].first;
      final key = (at(0), at(1), at(2), at(3));
      if (!_curves.add(key)) continue;
      final (x, y, u, v) = key;
      final bound =
          x.abs() +
          y.abs() +
          (x - u).abs() +
          (y - v).abs() +
          (1 - u).abs() +
          (1 - v).abs();
      _curveSamples -= (bound * 500).ceil() + 1;
      if (_curveSamples < 0) throw const FormatException();
    }
  }
}
