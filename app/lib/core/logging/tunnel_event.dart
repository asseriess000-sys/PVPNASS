import 'package:logger/logger.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

enum TunnelStep {
  connecting,
  connected,
  recovering,
  waiting,
  response,
  disconnecting,
  disconnected,
  error;

  Level get level => switch (this) {
    error => Level.error,
    waiting || recovering => Level.warning,
    _ => Level.info,
  };
}

/// В журнал туннеля допускаем только целые записи известного формата.
/// Нельзя пропускать произвольное сообщение по совпадению с тегом VPN:
/// в продолжении строки или стеке могут оказаться данные пользователя.
class TunnelEvent {
  const TunnelEvent(
    this.time,
    this.step,
    this.error, {
    required this.android,
    this.linux = false,
  });

  final DateTime time;
  final TunnelStep step;
  final VpnError? error;
  final bool android;
  final bool linux;

  // Распознаём и смены состояния из версий до 1.0.8. Тогда все события,
  // включая ошибки, имели пометку INFO. Уровень берём из самого события.
  static final _pattern = RegExp(
    r'^(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d{3,6})?Z?) '
    r'(?:INFO |WARN |ERROR) \[(Android|Windows|Linux) VPN\] '
    r'([a-zA-Z]+)(?: ([a-zA-Z]+))?$',
  );

  static TunnelEvent? parse(String line) {
    if (line.length > 120 || !line.contains(' VPN] ')) return null;
    final match = _pattern.firstMatch(line);
    if (match == null) return null;
    final time = DateTime.tryParse(match[1]!);
    final step = TunnelStep.values.asNameMap()[match[3]];
    if (time == null || step == null) return null;
    final error = VpnError.values.asNameMap()[match[4]];
    if (match[4] != null && (error == null || step != TunnelStep.error)) {
      return null;
    }
    return TunnelEvent(
      time,
      step,
      error,
      android: match[2] == 'Android',
      linux: match[2] == 'Linux',
    );
  }
}
