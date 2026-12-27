import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

String connectionStatusText(
  AppLocalizations l,
  VpnSession session, {
  required bool proxyOnly,
  required bool waiting,
  required String? mode,
}) => switch (session.phase) {
  VpnPhase.disconnected when proxyOnly => l.proxyStopped,
  VpnPhase.connected when proxyOnly =>
    waiting ? l.proxyNoReply : l.proxyRunning,
  VpnPhase.disconnected => l.statusOff,
  VpnPhase.connecting
      when session.error != null && (mode == 'linux' || mode == 'android') =>
    vpnErrorText(l, session.error, mode),
  VpnPhase.connecting => l.statusBusy,
  VpnPhase.connected => waiting ? l.statusNoReply : l.statusOn,
  VpnPhase.disconnecting => l.statusStopping,
  VpnPhase.error => vpnErrorText(l, session.error, mode),
};

String vpnErrorText(AppLocalizations l, VpnError? error, String? mode) =>
    switch (error) {
      VpnError.portUnavailable when mode == 'proxyOnly' || mode == 'android' =>
        l.proxyPortBusy,
      VpnError.connectionFailed ||
      VpnError.permissionDenied when mode == 'proxyOnly' => l.proxyFailed,
      VpnError.connectionFailed when mode == 'android' => l.androidFailure,
      VpnError.networkConflict when mode == 'android' || mode == 'proxyOnly' =>
        l.androidSwitchIncompatible,
      VpnError.switchUnconfirmed when mode == 'android' =>
        l.androidSwitchUnconfirmed,
      VpnError.networkUnavailable => l.linuxWaiting,
      VpnError.networkConflict => l.linuxBusy,
      VpnError.coreRestarting => l.linuxRecovering,
      VpnError.trafficBlocked => l.linuxBlocked,
      VpnError.switchUnconfirmed => l.linuxSwitchUnconfirmed,
      VpnError.selectionChanged => l.pickOutdated,
      VpnError.tunUnavailable => l.linuxNoTun,
      VpnError.dnsUnavailable => l.linuxNoDns,
      VpnError.permissionDenied when mode == 'linux' => l.linuxDenied,
      VpnError.helperUnavailable when mode == 'linux' => l.linuxMissing,
      VpnError.unsupportedProfile when mode == 'linux' => l.linuxUnsupported,
      VpnError.cleanupFailed when mode == 'linux' => l.linuxCleanupFailed,
      VpnError.cleanupFailed when mode == 'android' || mode == 'proxyOnly' =>
        l.androidCleanupFailed,
      VpnError.permissionDenied => l.androidDenied,
      VpnError.permissionRevoked => l.androidRevoked,
      VpnError.otherVpn => l.androidOtherVpn,
      VpnError.appMissing => l.androidMissing,
      VpnError.helperUnavailable => l.helperUnavailable,
      VpnError.helperOutdated => l.helperOutdated,
      VpnError.coreUnavailable => l.coreUnavailable,
      VpnError.portUnavailable => l.portUnavailable,
      VpnError.cleanupFailed => l.cleanupFailed,
      VpnError.unsupportedProfile => l.tunProfileUnsupported,
      VpnError.sampleNode => l.sampleOffline,
      VpnError.connectionLost => l.statusLost,
      _ => l.statusFailed,
    };
