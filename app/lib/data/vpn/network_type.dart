import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum NetworkKind { unknown, wifi, cellular, ethernet }

/// Физическая сеть по данным ОС. Неизвестный тип и неизвестная тарификация
/// различаются. Например, у VPN может быть виден Wi-Fi без статуса тарифа.
@immutable
final class NetworkType {
  const NetworkType(this.kind, {this.metered});

  factory NetworkType.decode(Object? event) {
    if (event is! Map<Object?, Object?>) return unknown;
    final kind = switch (event['kind']) {
      'wifi' => NetworkKind.wifi,
      'cellular' => NetworkKind.cellular,
      'ethernet' => NetworkKind.ethernet,
      _ => NetworkKind.unknown,
    };
    if (kind == NetworkKind.unknown) return unknown;
    final metered = event['metered'];
    return NetworkType(kind, metered: metered is bool ? metered : null);
  }

  static const unknown = NetworkType(NetworkKind.unknown);
  static const _events = EventChannel('pvpnass/network');
  final NetworkKind kind;
  final bool? metered;

  static Stream<NetworkType> watch() async* {
    if (Platform.isAndroid) {
      try {
        yield* _events
            .receiveBroadcastStream()
            .map(NetworkType.decode)
            .distinct();
        return;
      } on Object {
        // Недоступный канал не должен оставлять старую сеть в фильтре.
      }
    }
    yield unknown;
  }

  @override
  bool operator ==(Object other) =>
      other is NetworkType && kind == other.kind && metered == other.metered;

  @override
  int get hashCode => Object.hash(kind, metered);
}

final StreamProvider<NetworkType> networkTypeProvider =
    StreamProvider.autoDispose<NetworkType>((ref) => NetworkType.watch());
