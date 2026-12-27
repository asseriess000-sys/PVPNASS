import 'dart:convert';

import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/parsers/json_utils.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/subscription/profile_document.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/config/transport_parameters.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

part 'manual_transport_patch.dart';

enum ManualTransportProblem implements Exception {
  invalid,
  unchanged,
  changed,
  bound,
}

/// Это ограничения формы. Ядро также принимает варианты, в которых
/// одиночное число вообще не действует из-за приоритета массива.
enum ManualTransportField {
  length,
  delay,
  maxSplit,
  reset;

  bool valid(String text) {
    if (text.isEmpty || text.length > 11 || text.trim() != text) return false;
    return switch (this) {
      length => LinkTuning.valid(LinkTuning.lengthKey, text),
      delay => LinkTuning.valid(LinkTuning.delayKey, text),
      maxSplit => TransportParameters.count(text) != null,
      reset => _range(text, 1, 86400),
    };
  }
}

bool _range(Object? value, int first, int last) {
  if (value is! int && value is! String) return false;
  if (value is String && value.length > 11) return false;
  final parts = '$value'.split('-');
  if (parts.length > 2) return false;
  for (final part in parts) {
    final n = int.tryParse(part);
    if (n == null || n.toString() != part || n < first || n > last) {
      return false;
    }
  }
  return int.parse(parts.first) <= int.parse(parts.last);
}

final class ManualTransportTarget {
  ManualTransportTarget._(
    this.outbound,
    this.udp,
    Map<ManualTransportField, Object?> fields,
  ) : _fields = Map.unmodifiable(fields),
      values = Map.unmodifiable({
        for (final e in fields.entries) e.key: e.value?.toString() ?? '',
      });

  /// Нумерация с единицы. В заголовках формы не нужны теги, имена или
  /// адреса — в любом из этих полей могут оказаться персональные данные.
  final int outbound;
  final bool udp;
  final Map<ManualTransportField, Object?> _fields;
  final Map<ManualTransportField, String> values;
}

/// Точечная правка уже существующей маски. Никогда не создаёт выход,
/// маску, пакет или правило. Прочие виды конфигурации остаются в исходнике.
final class ManualTransport {
  const ManualTransport._(this._raw, this.targets, this.skipped);

  factory ManualTransport.read(String raw) {
    final config = _read(raw).config;
    final outbounds = Json.list(config['outbounds'])!;
    final targets = <ManualTransportTarget>[];
    var skipped = false;
    for (final (index, entry) in outbounds.indexed) {
      final outbound = Json.map(entry)!;
      final options = Json.map(outbound['settings']);
      if (options?['fragment'] != null ||
          options?['noises'] != null ||
          options?['noise'] != null) {
        skipped = true;
      }
      final stream = Json.map(outbound['streamSettings']);
      if (stream == null) continue;
      final network = (stream['method'] ?? stream['network'] ?? 'raw')
          .toString()
          .toLowerCase();
      final masks = Json.map(stream['finalmask']);
      if (masks == null) continue;
      for (final udp in [false, true]) {
        final rows = Json.list(masks[udp ? 'udp' : 'tcp']);
        if (rows == null || rows.isEmpty) continue;
        // Не выбираем первую запись сложной последовательности за
        // пользователя. Даже если прочие записи форма не поддерживает.
        if (rows.length != 1 || targets.length >= 16) {
          skipped = true;
          continue;
        }
        final mask = Json.map(rows.single);
        final values = Json.map(mask?['settings']);
        if (mask?['type'] != (udp ? 'noise' : 'fragment') || values == null) {
          skipped = true;
          continue;
        }
        final fields = udp
            ? _noise(network, values)
            : _fragment(network, stream['security'], values);
        if (fields == null) {
          skipped = true;
        } else {
          targets.add(ManualTransportTarget._(index + 1, udp, fields));
        }
      }
    }
    return ManualTransport._(raw, List.unmodifiable(targets), skipped);
  }

  final String _raw;
  final List<ManualTransportTarget> targets;
  final bool skipped;

  static XrayJsonNode _read(String raw) {
    const limit = 5 * 1024 * 1024;
    if (raw.length > limit || utf8.encode(raw).length > limit) {
      throw ManualTransportProblem.invalid;
    }
    final config = Json.map(Json.tryDecode(raw, uniqueKeys: true));
    if (config == null) throw ManualTransportProblem.invalid;
    final node = ProfileDocument.profile(config, raw: raw);
    if (node == null || node.summary.address == '0.0.0.0') {
      throw ManualTransportProblem.invalid;
    }
    return node;
  }

  static Map<ManualTransportField, Object?>? _fragment(
    String network,
    Object? security,
    Map<String, Object?> options,
  ) {
    if (!const {'raw', 'tcp'}.contains(network) ||
        security != 'tls' ||
        options['packets']?.toString().toLowerCase() != 'tlshello' ||
        options.keys.any(
          (key) =>
              !const {'packets', 'length', 'delay', 'maxSplit'}.contains(key),
        ) ||
        !_range(options['length'], 1, 16384) ||
        options.containsKey('delay') && !_range(options['delay'], 0, 1000) ||
        options.containsKey('maxSplit') &&
            !_range(options['maxSplit'], 1, 256)) {
      return null;
    }
    return {
      ManualTransportField.length: options['length'],
      ManualTransportField.delay: options['delay'],
      ManualTransportField.maxSplit: options['maxSplit'],
    };
  }

  static Map<ManualTransportField, Object?>? _noise(
    String network,
    Map<String, Object?> options,
  ) {
    final rows = Json.list(options['noise']);
    if (!const {'kcp', 'mkcp', 'hysteria'}.contains(network) ||
        options.keys.any((key) => !const {'reset', 'noise'}.contains(key)) ||
        rows == null ||
        rows.length != 1) {
      return null;
    }
    final item = Json.map(rows.single);
    final reset = options['reset'];
    if (item == null ||
        item.keys.any(
          (key) => !const {'rand', 'randRange', 'delay'}.contains(key),
        ) ||
        !_range(item['rand'], 1, 65507) ||
        item.containsKey('randRange') && !_range(item['randRange'], 0, 255) ||
        item.containsKey('delay') && !_range(item['delay'], 0, 1000) ||
        options.containsKey('reset') && !_range(reset, 0, 86400)) {
      return null;
    }
    // Отсутствие повторов не должно становиться разрешением на них.
    return {
      ManualTransportField.delay: item['delay'],
      if (_range(reset, 1, 86400)) ManualTransportField.reset: reset,
    };
  }

  ManualTransportChange change(
    ManualTransportTarget target,
    Map<ManualTransportField, String> proposed,
  ) {
    if (!targets.contains(target)) throw ManualTransportProblem.invalid;
    final edits = <ManualTransportField, String>{};
    for (final field in proposed.entries) {
      if (field.value == target.values[field.key]) continue;
      if (!target.values.containsKey(field.key) ||
          !field.key.valid(field.value)) {
        throw ManualTransportProblem.invalid;
      }
      edits[field.key] = field.value;
    }
    if (edits.isEmpty) throw ManualTransportProblem.unchanged;
    final updated = _patch(_raw, target, edits);
    return ManualTransportChange._(
      _raw,
      target,
      Map.unmodifiable(edits),
      _read(updated),
    );
  }
}

final class ManualTransportChange {
  const ManualTransportChange._(
    this._original,
    this.target,
    this.edits,
    this.node,
  );

  final String _original;
  final ManualTransportTarget target;
  final Map<ManualTransportField, String> edits;
  final XrayJsonNode node;

  /// Подтверждение уже получено. Транзакция защищает только повторную
  /// сверку и запись. Чужую привязку маршрутов не отсоединяем.
  Future<bool> save(
    AppDatabase db,
    SubscriptionRepository repository,
    ServerNodeRow expected,
  ) => db.transaction(() async {
    final row = await db.serverNodesDao.byId(expected.id);
    if (row == null ||
        row.subscriptionId != null ||
        row.providerJson != null ||
        expected.subscriptionId != null ||
        expected.providerJson != null ||
        row.name != expected.name ||
        row.stableKey != expected.stableKey ||
        row.rawSource != _original ||
        expected.rawSource != _original) {
      throw ManualTransportProblem.changed;
    }
    if ((await ProviderRoutes.affectedBy(db, {row.id})).isNotEmpty) {
      throw ManualTransportProblem.bound;
    }
    return await repository.editManualNode(
      row.id,
      node.copyWith(name: row.name),
    );
  });
}
