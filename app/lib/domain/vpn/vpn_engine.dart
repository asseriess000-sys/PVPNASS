enum VpnPhase { disconnected, connecting, connected, disconnecting, error }

enum VpnError {
  permissionDenied,
  appMissing,
  connectionFailed,
  connectionLost,
  helperUnavailable,
  helperOutdated,
  coreUnavailable,
  portUnavailable,
  cleanupFailed,
  unsupportedProfile,
  sampleNode,
  tunUnavailable,
  networkConflict,
  dnsUnavailable,
  networkUnavailable,
  coreRestarting,
  trafficBlocked,
  switchUnconfirmed,
  selectionChanged,
  permissionRevoked,
  otherVpn,
}

/// Один снимок связывает показания со своим сервером, даже если экран переоткрыли.
class VpnSession {
  const VpnSession(
    this.phase, {
    this.nodeId,
    this.error,
    this.seconds = 0,
    this.downloadKiB = 0,
    this.uploadKiB = 0,
    this.receivedBytes,
    this.sentBytes,
    bool? hasRateSample,
    this.waitingForReply = false,
    this.alwaysOn = false,
  }) : hasRateSample =
           hasRateSample ?? (sentBytes != null && receivedBytes != null);

  final VpnPhase phase;
  final int? nodeId;
  final VpnError? error;
  final int seconds;
  final int downloadKiB;
  final int uploadKiB;

  /// Накопленные байты сеанса. Пока служба не ответила, объём неизвестен.
  /// Складывать округлённые скорости нельзя, особенно когда окно скрыто.
  final int? receivedBytes;
  final int? sentBytes;

  /// Объём может быть известен до первого замера скорости нового ядра.
  final bool hasRateSample;

  /// После начала передачи ещё не было входящих данных. Сам VPN запущен.
  final bool waitingForReply;

  /// Подтверждённое состояние системного постоянного VPN на Android.
  final bool alwaysOn;
}

abstract interface class VpnEngine {
  VpnSession get current;
  Stream<VpnSession> get changes;
  void connect(int nodeId);
  void disconnect();
}

/// У Android есть кнопки остановки вне Flutter. Запуск после смены допустим
/// только до следующей ручной остановки, включая остановку из шторки.
abstract interface class ManagedSwitchEngine implements VpnEngine {
  int get stopEpoch;
  Future<VpnError?> validateSwitch(int nodeId);
  void disconnectForSwitch();
  void connectForSwitch(int nodeId, int stopEpoch);
}

/// Движок умеет сменить сервер, сохранив системный TUN. По завершении
/// current уже отражает подтверждённое состояние. Ошибка при работающем
/// прежнем сервере означает, что он остался активным.
abstract interface class LiveSwitchEngine implements ManagedSwitchEngine {
  Future<VpnError?> switchWhileConnected(
    int id,
    int epoch, {
    required bool restore,
  });
}
