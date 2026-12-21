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
    this.waitingForReply = false,
  });

  final VpnPhase phase;
  final int? nodeId;
  final VpnError? error;
  final int seconds;
  final int downloadKiB;
  final int uploadKiB;

  /// После начала передачи ещё не было входящих данных. Сам VPN запущен.
  final bool waitingForReply;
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
