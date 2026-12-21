import 'dart:async';

import 'package:flutter/services.dart';

/// Подписка существует, пока работает приложение. Количество серверов
/// и число замеров не увеличивают число запросов к платформе.
abstract final class WindowsPathMonitor {
  static Stream<void> watch({
    MethodChannel channel = const MethodChannel('pvpnass/desktop'),
  }) {
    late final StreamController<void> events;
    var stopped = false;

    Future<void> start() async {
      channel.setMethodCallHandler((call) async {
        if (!stopped &&
            call.method == 'physicalPathChanged' &&
            call.arguments == null) {
          events.add(null);
        }
      });
      try {
        final ready = await channel.invokeMethod<bool>('watchPhysicalPaths');
        if (ready != true && !stopped) await events.close();
      } on Object {
        // Отсутствие поддержки в оболочке не блокирует ручной замер.
        if (!stopped) await events.close();
      }
    }

    Future<void> stop() async {
      stopped = true;
      channel.setMethodCallHandler(null);
      try {
        await channel.invokeMethod<void>('stopPhysicalPaths');
      } on Object {
        // При уничтожении окна оболочка сама убирает обработчики ОС.
      }
    }

    events = StreamController<void>(
      sync: true,
      onListen: () => unawaited(start()),
      onCancel: stop,
    );
    return events.stream;
  }
}
