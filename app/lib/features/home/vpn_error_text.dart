import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

String vpnErrorText(AppLocalizations l, VpnError? error, String? mode) =>
    switch (error) {
      VpnError.portUnavailable when mode == 'proxyOnly' => l.proxyPortBusy,
      VpnError.connectionFailed ||
      VpnError.permissionDenied when mode == 'proxyOnly' => l.proxyFailed,
      VpnError.connectionFailed when mode == 'android' => l.androidFailure,
      VpnError.permissionDenied => l.androidDenied,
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
