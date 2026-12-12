// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get licensesSummary => 'App · GPL-3.0-or-later / Xray · MPL-2.0';

  @override
  String get copyJson => 'Copy JSON';

  @override
  String get sessionTime => 'Session';

  @override
  String get rateDown => 'Download';

  @override
  String get rateUp => 'Upload';

  @override
  String get speedUnit => 'KiB/s';

  @override
  String get linkPrivate =>
      'The configuration contains access keys. Only share it with people you trust.';

  @override
  String get versionSearch => 'version build support email contact';

  @override
  String get inputTooLarge => 'Text input is limited to 5 MiB.';

  @override
  String get privateLink =>
      'Keep your link private. It grants access to your subscription.';

  @override
  String get pasteLink => 'Paste link';

  @override
  String get qrImage => 'QR from image';

  @override
  String get settingsSearch => 'Search settings';

  @override
  String get settingNone => 'No matching settings. Try another word.';

  @override
  String get connectionMode => 'Connection mode';

  @override
  String get routeDefault => 'Default route';

  @override
  String get dnsHint =>
      'One address per line. A profile with its own DNS takes priority when JSON rules are enabled.';

  @override
  String get resetValue => 'Use default';

  @override
  String get noneSet => 'No exceptions';

  @override
  String get developerEmail => 'Developer email';

  @override
  String get copyVersions => 'Copy version details';

  @override
  String get appBuild => 'Application build';

  @override
  String get xrayApi => 'Xray API · bundled with core';

  @override
  String get androidMode => 'Android VPN';

  @override
  String get androidDenied =>
      'Allow VPN access in the system prompt and try again.';

  @override
  String get androidMissing =>
      'An app was removed. Update your VPN app selection.';

  @override
  String get androidApps => 'VPN apps';

  @override
  String get androidAll => 'All';

  @override
  String get androidOnly => 'Selected only';

  @override
  String get androidExcept => 'All except selected';

  @override
  String get androidSearch => 'Name or package';

  @override
  String get androidSystem => 'Show system apps';

  @override
  String get androidBoot => 'Restore active VPN after reboot';

  @override
  String get androidHint =>
      'Android asks for VPN access on first connection. Allow notifications to disconnect from the notification shade.';

  @override
  String get androidRefresh =>
      'Subscriptions refresh while the app is open and the VPN is off.';

  @override
  String get androidEmpty => 'Select at least one app.';

  @override
  String get androidFailure =>
      'Could not start VPN. Check the profile, permission and selected apps.';

  @override
  String get helperProtocol => 'Windows helper protocol';

  @override
  String get localSchema => 'Local database schema';

  @override
  String get distribution => 'Updates';

  @override
  String get unknownVersion => 'No build data';

  @override
  String get linkFailed =>
      'Could not open the link. Check your default browser.';

  @override
  String get clipboardError =>
      'Could not read the clipboard. Paste your link in the field.';

  @override
  String get partialImport =>
      'Some subscriptions were saved. Only the remaining links are shown.';

  @override
  String get uploadLabel => 'Uploaded';

  @override
  String get downloadLabel => 'Downloaded';

  @override
  String get remainingLabel => 'Remaining';

  @override
  String get usageDetails => 'Traffic details';

  @override
  String get emptyFavorites => 'Use the star next to a server to add it here.';

  @override
  String get resetFilters => 'Clear filters';

  @override
  String get fileSaved => 'File saved';

  @override
  String pingProgress(int done, int total) {
    return 'Stop · $done/$total';
  }

  @override
  String get pingSettings => 'Server latency';

  @override
  String get pingMode => 'GET via proxy';

  @override
  String get pingKeep => 'Keepalive';

  @override
  String get pingFresh => 'New connection';

  @override
  String get pingWarmHint =>
      'One warm-up GET, then timed requests on the same connection. The warm-up is excluded.';

  @override
  String get pingFreshHint =>
      'Each GET includes opening a new connection through the server.';

  @override
  String get pingHint =>
      'We use the median response time to www.gstatic.com/generate_204 over HTTPS. Changing these settings clears saved results.';

  @override
  String get pingSamples => 'Timed requests per server';

  @override
  String get pingTimeout => 'Time limit for the whole series';

  @override
  String pingSeconds(int count) {
    return '$count s';
  }

  @override
  String get pingButton => 'Test latency';

  @override
  String pingScope(int count) {
    return 'Test profiles in this list · $count';
  }

  @override
  String get pingStop => 'Stop';

  @override
  String pingSummary(int ok, int total) {
    return 'Profiles responding · $ok of $total';
  }

  @override
  String get pingRunning => 'Testing…';

  @override
  String get pingNone =>
      'No measurements. Check your connection or increase the time limit in Settings.';

  @override
  String get refreshSubscription => 'Refresh subscription';

  @override
  String refreshNamed(String name) {
    return 'Refresh subscription “$name”';
  }

  @override
  String refreshDone(String name) {
    return 'Subscription updated · $name';
  }

  @override
  String get refreshBusy => 'Updating…';

  @override
  String get refreshWarning => 'Last update failed. Showing saved data.';

  @override
  String autoInterval(int hours) {
    return 'Auto · $hours h';
  }

  @override
  String trafficReset(String date) {
    return 'Resets $date';
  }

  @override
  String trafficSpent(String amount) {
    return 'Used $amount';
  }

  @override
  String trafficLimit(String amount) {
    return 'Limit · $amount';
  }

  @override
  String get trafficExhausted => 'Traffic limit reached';

  @override
  String trafficMeter(String used, String limit) {
    return 'Used $used of $limit';
  }

  @override
  String get trafficUnits => 'B KiB MiB GiB TiB PiB EiB';

  @override
  String get trafficSource =>
      'Usage reported by the provider at the last update';

  @override
  String get sortTooltip => 'Sort servers';

  @override
  String get sourceTooltip => 'Filter by subscription';

  @override
  String get copiedNotice => 'Copied';

  @override
  String get selectWhenIdle => 'Disconnect to switch servers.';

  @override
  String get announcementTitle => 'Provider message';

  @override
  String expiredOn(String date) {
    return 'Expired $date';
  }

  @override
  String get recommendedTab => 'Recommended';

  @override
  String get noMeasurements => 'Test latency to see the fastest servers.';

  @override
  String get variantMenu => 'Connection options';

  @override
  String get balancedProfile => 'Auto · JSON';

  @override
  String get favoritesTab => 'Favorites';

  @override
  String get sampleOffline =>
      'This sample is for preview. Import a working server to connect.';

  @override
  String get measureLatency => 'Test latency';

  @override
  String get probeFailed => 'Test failed';

  @override
  String get helperChecking => 'Checking TUN service…';

  @override
  String get helperReady => 'TUN service ready';

  @override
  String get helperOutdated =>
      'Update the TUN service in Connection settings. The installer is included.';

  @override
  String get helperSetupHint =>
      'The installer is included. Windows will ask for administrator permission.';

  @override
  String get helperWorking => 'Installing TUN service…';

  @override
  String get helperFailed =>
      'Setup did not finish. Try again and approve the Windows prompt.';

  @override
  String get helperStopped => 'Repair TUN service';

  @override
  String get helperRetry => 'Check TUN service again';

  @override
  String get helperUnavailable =>
      'TUN service unavailable. Check its status in Connection settings.';

  @override
  String get tunProfileUnsupported =>
      'This profile contains unsupported settings. Choose another server or switch connection mode.';

  @override
  String get installHelper => 'Install TUN service';

  @override
  String get updateHelper => 'Update TUN service';

  @override
  String get directProcesses => 'Bypass TUN · one process name per line';

  @override
  String get advancedLater =>
      'Mux and fragmentation profiles are planned for the advanced features stage.';

  @override
  String get demoHint => 'Demo mode · Traffic stays on your current connection';

  @override
  String get importTitle => 'Import servers';

  @override
  String get inputLabel => 'Subscription or server links';

  @override
  String get pasteAction => 'Paste';

  @override
  String get sampleAction => 'Try a sample';

  @override
  String get previewAction => 'Preview';

  @override
  String get addAction => 'Add';

  @override
  String serverCount(int count) {
    return 'Servers found: $count';
  }

  @override
  String linkCount(int count) {
    return 'Subscriptions to download: $count';
  }

  @override
  String get serverList => 'Servers';

  @override
  String get chooseServer => 'Select a server';

  @override
  String get statusOff => 'Disconnected';

  @override
  String get statusBusy => 'Connecting…';

  @override
  String get statusOn => 'Connected';

  @override
  String get statusStopping => 'Disconnecting…';

  @override
  String get statusFailed => 'Connection failed';

  @override
  String get statusLost => 'Connection interrupted';

  @override
  String get connectAction => 'Connect';

  @override
  String get disconnectAction => 'Disconnect';

  @override
  String trafficStats(String elapsed, int down, int up) {
    return '$elapsed   ↓ $down KiB/s   ↑ $up KiB/s';
  }

  @override
  String get portsMode => 'Local ports';

  @override
  String get appearance => 'Appearance';

  @override
  String get unsupportedServer => 'This server configuration is unsupported.';

  @override
  String get storageFailed => 'Could not access local data. Please try again.';

  @override
  String get searchServers => 'Search servers';

  @override
  String get noResults => 'No matching servers';

  @override
  String get favoriteAction => 'Favorite';

  @override
  String get sampleName => 'Demo server';

  @override
  String get homeTab => 'Home';

  @override
  String get subsTab => 'Subscriptions';

  @override
  String get settingsTab => 'Settings';

  @override
  String get filesAction => 'Open file';

  @override
  String get qrAction => 'Scan QR code';

  @override
  String get qrError =>
      'Could not read a QR code. Choose a clear image with one code.';

  @override
  String get fileError =>
      'Could not read the file. Choose a UTF-8 file up to 5 MiB.';

  @override
  String get clipboardFound => 'Import link from clipboard';

  @override
  String get allGroups => 'All';

  @override
  String get manualGroup => 'Manual';

  @override
  String get sortOrder => 'Provider order';

  @override
  String get sortName => 'By name';

  @override
  String get sortPing => 'By latency';

  @override
  String get demoPing => 'Test latency (demo)';

  @override
  String delayValue(int ms) {
    return '$ms ms';
  }

  @override
  String get detailsAction => 'Server details';

  @override
  String get editAction => 'Edit';

  @override
  String get deleteAction => 'Delete';

  @override
  String get deletePrompt => 'Delete this item?';

  @override
  String get refreshAction => 'Refresh';

  @override
  String get renameAction => 'Rename';

  @override
  String get supportAction => 'Support';

  @override
  String get pageAction => 'Provider website';

  @override
  String get neverExpires => 'No expiry date';

  @override
  String get unlimitedData => 'Unlimited traffic';

  @override
  String expiryDate(String date) {
    return 'Valid until $date';
  }

  @override
  String updatedDate(String date) {
    return 'Updated $date';
  }

  @override
  String trafficUsage(String used, String total) {
    return '$used of $total MiB';
  }

  @override
  String get shareAction => 'Share';

  @override
  String get copyAction => 'Copy';

  @override
  String get showQr => 'Show QR code';

  @override
  String get sourceLabel => 'Configuration';

  @override
  String get profileLink => 'Connection link';

  @override
  String get profileJson => 'Original profile JSON';

  @override
  String get profileLinkOnly =>
      'Only the link is saved. Connections use the app’s routing settings.';

  @override
  String get saveAction => 'Save';

  @override
  String get qualityLabel => 'Glass effects';

  @override
  String get qualityAuto => 'Automatic';

  @override
  String get qualityHigh => 'High';

  @override
  String get qualityBalanced => 'Balanced';

  @override
  String get qualityLow => 'Low';

  @override
  String get animationsLabel => 'Animations';

  @override
  String get connectionSettings => 'Connection';

  @override
  String get routingSettings => 'Routing';

  @override
  String get dnsSettings => 'DNS servers';

  @override
  String get updateSettings => 'Subscription updates';

  @override
  String get advancedSettings => 'Advanced';

  @override
  String get aboutApp => 'About';

  @override
  String get logsTitle => 'Application log';

  @override
  String get logsExport => 'Export log';

  @override
  String get logsEmpty => 'No matching entries';

  @override
  String get logsSearch => 'Search log';

  @override
  String get licensesAction => 'Licenses';

  @override
  String get privacyText =>
      'Subscriptions and logs stay on this device. No telemetry is sent.';

  @override
  String get startupLabel => 'Launch at Windows sign-in';

  @override
  String get trayLabel => 'Minimize to tray';

  @override
  String get showWindow => 'Open PVPNASS';

  @override
  String get quitApp => 'Quit';

  @override
  String get globalRoute => 'All traffic';

  @override
  String get bypassRoute => 'Bypass local and Russian domains';

  @override
  String get systemProxyMode => 'System proxy';

  @override
  String get tunMode => 'TUN adapter';

  @override
  String get directDns => 'Direct DNS';

  @override
  String get vpnDns => 'DNS through VPN';

  @override
  String get intervalLabel => 'Refresh interval';

  @override
  String get providerDefault => 'Provider default';

  @override
  String intervalHours(int hours) {
    return '$hours hours';
  }

  @override
  String get hwidLabel => 'Send device identifier (HWID)';

  @override
  String get hwidHint => 'Your provider may reject requests without HWID.';

  @override
  String get agentLabel => 'User-Agent override';

  @override
  String get networkPrefsHint => 'Changes apply to the next connection.';

  @override
  String get routingHint =>
      'Full profiles use their JSON routing and DNS by default. Turn this off to use only the primary server with the app rules below.';

  @override
  String get useProfileRules => 'Use rules from JSON';

  @override
  String get routeProfile => 'Routing from JSON';

  @override
  String get routeApp => 'App routing';

  @override
  String get refreshOff => 'Manual only';

  @override
  String get refreshHint =>
      'While PVPNASS is open, including in the tray, subscriptions refresh between connections.';

  @override
  String get failSubProfileTitle =>
      'The provider did not return the expected JSON profiles. The previous subscription was kept.';

  @override
  String get failSubProfileAction =>
      'Try again later or ask the provider if the subscription format changed.';

  @override
  String get portUnavailable =>
      'SOCKS port unavailable. Choose another port in Advanced settings or set it to 0.';

  @override
  String get cleanupFailed =>
      'Could not confirm shutdown. Check Windows proxy settings and TUN status.';

  @override
  String get coreUnavailable =>
      'Windows helper missing or incompatible. Check that the PVPNASS installation is complete.';

  @override
  String get autoConnect => 'Connect on launch';

  @override
  String get coreVersion => 'Xray-core version';

  @override
  String get updateAction => 'Check for updates';

  @override
  String get introTitle => 'Welcome to PVPNASS';

  @override
  String get qrTooLong =>
      'This configuration is too large for a QR code. Copy it instead.';

  @override
  String get qrScreenHint =>
      'Take a screenshot with Win + Shift + S, then paste the image here.';

  @override
  String get clipboardQr => 'Paste QR image';

  @override
  String get logAll => 'All levels';

  @override
  String get logWarn => 'Warnings';

  @override
  String get logError => 'Errors';

  @override
  String get logInfo => 'Information';

  @override
  String get logDebug => 'Debug';

  @override
  String get noSubscription => 'No subscriptions yet';

  @override
  String rowCount(int count) {
    return 'Servers: $count';
  }

  @override
  String get dupNode => 'An identical server already exists.';

  @override
  String get saveCopy => 'Save as a manual server';

  @override
  String get invalidSetting => 'Check this value and try again.';

  @override
  String get registerLinks => 'Open pvpnass links with this copy of the app';

  @override
  String get linksReady => 'Link handler registered';

  @override
  String get perAppLater => 'Per-app routing will be available on Android.';

  @override
  String get providerSettingsHint =>
      'Edit HWID and User-Agent in the subscription card.';

  @override
  String get muxLabel => 'Multiplex streams (mux)';

  @override
  String get fragmentLabel => 'Fragment outgoing packets';

  @override
  String get portLabel => 'SOCKS port outside TUN (0 for automatic)';

  @override
  String get logLevel => 'Core log level';

  @override
  String get geoHint =>
      'Bundled geoip.dat and geosite.dat follow the core release.';

  @override
  String get releaseHint =>
      'The release repository will be linked after the first publication.';

  @override
  String get appTitle => 'PVPNASS';

  @override
  String get appSubtitle => 'Proxy client';

  @override
  String get homeEmptyTitle => 'Add a subscription';

  @override
  String get homeEmptyBody =>
      'Copy a subscription link from your provider. You can also add a single server.';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get languageRussian => 'Русский';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get themeSystem => 'System';

  @override
  String get errorUnexpectedTitle => 'Something went wrong';

  @override
  String get errorUnexpectedBody =>
      'The error has been written to the log. Restart the app; if it repeats, send the log to support.';

  @override
  String get errorPageNotFound => 'Page not found';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get failSubInvalidUrlTitle =>
      'This doesn\'t look like a subscription link';

  @override
  String get failSubInvalidUrlAction =>
      'Copy the whole link from your provider\'s personal account — it starts with https://';

  @override
  String get failSubNoConnectionTitle =>
      'No connection to the subscription server';

  @override
  String get failSubNoConnectionAction =>
      'Check your internet connection and try again.';

  @override
  String get failSubDnsFailureTitle => 'Couldn\'t find the subscription server';

  @override
  String get failSubDnsFailureAction =>
      'Check the link for typos. If it is correct, your network may be blocking the site — try another network.';

  @override
  String get failSubTimeoutTitle =>
      'The subscription server didn\'t respond in time';

  @override
  String get failSubTimeoutAction =>
      'Try again a bit later or switch to another network.';

  @override
  String get failSubTlsErrorTitle => 'Secure connection failed';

  @override
  String get failSubTlsErrorAction =>
      'Your network may be intercepting the connection. Try another network, for example mobile data.';

  @override
  String get failSubNotFoundTitle => 'Subscription not found';

  @override
  String get failSubNotFoundAction =>
      'The link may be outdated or deleted. Copy a fresh link from your provider.';

  @override
  String get failSubForbiddenTitle => 'Access to the subscription is denied';

  @override
  String get failSubForbiddenAction =>
      'The subscription may be disabled. Contact your provider\'s support.';

  @override
  String get failSubRateLimitedTitle => 'Too many requests';

  @override
  String get failSubRateLimitedAction => 'Wait a few minutes and try again.';

  @override
  String get failSubServerErrorTitle =>
      'The provider\'s server is having problems';

  @override
  String get failSubServerErrorAction =>
      'This is on the provider\'s side. Try again later.';

  @override
  String failSubHttpErrorTitle(int code) {
    return 'Unexpected server response (code $code)';
  }

  @override
  String get failSubHttpErrorAction =>
      'Try again later. If it repeats, contact your provider\'s support.';

  @override
  String get failSubTooLargeTitle => 'The response is too large';

  @override
  String get failSubTooLargeAction =>
      'This doesn\'t look like a subscription. Check the link.';

  @override
  String get failSubEmptyResponseTitle => 'The subscription is empty';

  @override
  String get failSubEmptyResponseAction =>
      'The provider returned nothing. Contact support.';

  @override
  String get failSubHtmlPageTitle =>
      'A web page came instead of a subscription';

  @override
  String get failSubHtmlPageAction =>
      'Copy the subscription link itself (for VPN apps), not the address of the page.';

  @override
  String get failSubUnknownFormatTitle => 'Unknown subscription format';

  @override
  String get failSubUnknownFormatAction =>
      'Make sure this is a subscription link for Xray/V2Ray apps.';

  @override
  String get failSubNoServersTitle => 'No servers in the subscription';

  @override
  String get failSubNoServersAction => 'Contact your provider\'s support.';

  @override
  String get failSubExpiredTitle => 'The subscription has expired';

  @override
  String get failSubExpiredAction =>
      'Renew it with your provider, then refresh the subscription.';

  @override
  String get failSubHwidNotSupportedTitle =>
      'The provider didn\'t accept the device ID';

  @override
  String get failSubHwidNotSupportedAction =>
      'Turn on “Send device ID (HWID)” in the subscription settings and refresh.';

  @override
  String get failSubHwidLimitReachedTitle => 'Device limit reached';

  @override
  String get failSubHwidLimitReachedAction =>
      'Remove an unused device in your provider\'s personal account or ask support to raise the limit.';

  @override
  String get failSubCancelledTitle => 'Cancelled';

  @override
  String get failSubCancelledAction => 'The request was cancelled.';

  @override
  String get nodeIssueRemovedTransport =>
      'This server uses HTTP/2 or QUIC, which the Xray core no longer supports. Ask your provider to switch it to XHTTP.';

  @override
  String get nodeIssueLegacyXtls =>
      'This server uses outdated XTLS, which the core no longer supports.';

  @override
  String get nodeIssueShadowsocksPlugin =>
      'Shadowsocks plugins aren\'t supported by Xray.';

  @override
  String get nodeIssuePlaintextProhibited =>
      'This server has no encryption (no TLS or REALITY). Xray refuses such connections to protect your data.';

  @override
  String get nodeIssueInsecureIgnored =>
      'The link asks to skip certificate checks. This is no longer supported: the server works only if its certificate is valid.';

  @override
  String get nodeIssueVmessLegacyAlterId =>
      'Outdated VMess settings (alterId). The server may not work.';

  @override
  String get failImportEmptyTitle => 'Nothing to import';

  @override
  String get failImportEmptyAction =>
      'Copy a subscription link or a server link and try again.';

  @override
  String get failImportUnsupportedLinkTitle => 'This protocol isn\'t supported';

  @override
  String get failImportUnsupportedLinkAction =>
      'Supported: VLESS, VMess, Trojan, Shadowsocks, Hysteria2, WireGuard, SOCKS.';

  @override
  String get failImportEncryptedLinkTitle => 'Encrypted link of another app';

  @override
  String get failImportEncryptedLinkAction =>
      'Only the app it was made for can open it. Ask your provider for a regular subscription link.';

  @override
  String get failImportInvalidDeepLinkTitle =>
      'The link contains no subscription address';

  @override
  String get failImportInvalidDeepLinkAction =>
      'Copy the subscription link directly from your provider.';

  @override
  String get failImportNoServersTitle => 'No servers found';

  @override
  String get failImportNoServersAction =>
      'The data contains no servers. Check what you copied.';

  @override
  String get failImportUnknownFormatTitle => 'Couldn\'t recognize the data';

  @override
  String get failImportUnknownFormatAction =>
      'Paste a subscription link (https://…), a server link (vless://…) or a configuration file.';
}
