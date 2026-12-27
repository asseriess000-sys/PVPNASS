// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String routeUpdateChoice(String name) {
    return 'A profile named “$name” already exists';
  }

  @override
  String get routeUpdateCopy => 'Create a copy';

  @override
  String get routeUpdateReplace => 'Replace profile';

  @override
  String get routeUpdateReuse => 'Use saved profile';

  @override
  String get routeUpdateSame =>
      'The rules and order match. Subscription assignments will stay in place.';

  @override
  String routeUpdateDetails(int count) {
    return 'Changed rule positions in the saved profile · $count';
  }

  @override
  String get routeUpdatePolicy => 'The routing policy will change.';

  @override
  String get routeUpdateBefore => 'Before';

  @override
  String get routeUpdateAfter => 'After';

  @override
  String get routeUpdateStore => 'Replace saved profile only';

  @override
  String get routeUpdateApply => 'Replace and apply';

  @override
  String routeUpdateNotice(String name) {
    return 'The previous version of “$name” will be replaced.';
  }

  @override
  String get routeUpdateInactive => 'The global rules will stay the same.';

  @override
  String get pairServerPrepare => 'Receive a server';

  @override
  String get pairServerOnly => 'One server only';

  @override
  String get pairServerGuide =>
      'On the phone, open the server menu and choose Link, QR and sharing → To a phone or Android TV.';

  @override
  String get pairServerScan =>
      'On the receiving device, open QR import, choose From another device and select One server only. Join the same network with VPN off on both devices.';

  @override
  String pairServerAllow(String address) {
    return 'Send the original server configuration to $address? Compare the digits below the QR code. The recipient will get the access keys. The subscription link and separate provider settings stay on this device.';
  }

  @override
  String get pairServerSent =>
      'Server transferred. Confirm adding it on the other device.';

  @override
  String pairServerReceived(String protocol) {
    return 'Received a $protocol server. Add it only if you trust the sender. It will stay disconnected.';
  }

  @override
  String get pairServerRejected =>
      'Use a supported link or JSON for one server up to 60 KiB. Profiles with multiple servers or inbound connections cannot be transferred.';

  @override
  String get pairWrongKind =>
      'The data type does not match. Choose server or subscription on the other device and show a new QR code.';

  @override
  String get nodeExportClipboard =>
      'Other apps and synced devices may read the clipboard.';

  @override
  String get nodeExportSystem =>
      'The selected app will receive the original configuration and may save it.';

  @override
  String get nodeExportQr =>
      'Anyone who sees the code can copy the settings. It disappears after two minutes or when you leave the app.';

  @override
  String get televisionAction => 'Send to INCY TV';

  @override
  String get televisionHint =>
      'Use the code on your TV via a third-party service. Requires a PVPNASS connection.';

  @override
  String get televisionCodeInfo =>
      'Connect PVPNASS on your phone. Enter the 8 characters shown in INCY on your TV. Use capital letters A–Z except I and O, and digits 2–9.';

  @override
  String get televisionPrivacy =>
      'The third-party service check.incytv.com will see the code and your exit IP address. This step requests transfer details only. The link stays on your phone.';

  @override
  String get televisionCode => 'TV code';

  @override
  String get televisionOpen => 'Get transfer details';

  @override
  String get televisionOpening => 'Requesting transfer details…';

  @override
  String get televisionReview =>
      'The TV displaying the code will get access to this subscription and can save the link. Your provider may count the TV as a new device.';

  @override
  String get televisionPayload =>
      'Your encrypted primary link goes through check.incytv.com. Send it only if you trust this service. Never use someone else’s code.';

  @override
  String get televisionConfirm =>
      'This is my TV. It still shows the code I entered.';

  @override
  String get televisionSend => 'Send subscription';

  @override
  String get televisionSending =>
      'Sending the link. If you cancel now, the link may still arrive.';

  @override
  String get televisionAccepted =>
      'The service accepted the transfer. Check whether the subscription appeared in INCY on your TV.';

  @override
  String get televisionInvalid =>
      'Check the code on the TV screen and the subscription link format.';

  @override
  String get televisionExpired =>
      'The transfer expired. Get a new code on your TV.';

  @override
  String get televisionUsed =>
      'This code was already used. Check the subscription on your TV.';

  @override
  String get televisionLimited =>
      'Too many attempts. Wait and get a new code on your TV.';

  @override
  String get televisionChanged =>
      'An active PVPNASS connection on your phone is required. Check the connection and start again.';

  @override
  String get televisionCancelled => 'Transfer cancelled.';

  @override
  String get televisionUnknown =>
      'The transfer status is unknown. Check the subscription on your TV before sending again.';

  @override
  String get televisionFailed => 'Could not complete the transfer.';

  @override
  String get televisionSourceChanged =>
      'The subscription changed or its link is hidden. Reopen the subscription.';

  @override
  String get televisionInvalidLink =>
      'Use a primary HTTPS link with a public host, up to 8 KiB, without a username or password before the host.';

  @override
  String get televisionAlternative =>
      'To transfer without this service, choose QR code in the subscription menu.';

  @override
  String get pairReceive => 'From another device';

  @override
  String get pairSend => 'To a phone or Android TV';

  @override
  String get pairSendHint => 'Scan a one-time QR code from PVPNASS';

  @override
  String get pairPrepare => 'Receive a subscription';

  @override
  String get pairPrepareBody =>
      'Turn off VPN on both devices and connect them to the same trusted Wi-Fi or Ethernet network. A local port will open for up to two minutes. Show the code only to the sender.';

  @override
  String get pairPrepareAction => 'Show code';

  @override
  String get pairScreenGuide =>
      'On the other device, open the subscription in PVPNASS. Choose Send to another device or TV → To a phone or Android TV.';

  @override
  String pairCount(String time) {
    return 'Code expires in $time';
  }

  @override
  String get pairCompare => 'Compare the code';

  @override
  String pairAllow(String address) {
    return 'Send the subscription link to $address? Check that the digits match those below the QR code on your device. The recipient will be able to use the subscription.';
  }

  @override
  String get pairConfirm => 'Codes match, send';

  @override
  String get pairSent =>
      'Link transferred. Confirm adding it on the other device.';

  @override
  String get pairReceived =>
      'Link received from another device. Check the address before adding it.';

  @override
  String get pairNetwork =>
      'Both devices need the same Wi-Fi or Ethernet network with a private IPv4 address. Turn off VPN on both devices.';

  @override
  String get pairChanged =>
      'The network changed. Connect both devices to the same network and request a new code.';

  @override
  String get pairInvalid =>
      'Use a PVPNASS code. On the receiving device, open QR import and select From another device.';

  @override
  String get pairExpired =>
      'Code expired. Check the time on both devices and show a new code.';

  @override
  String get pairFailed =>
      'Transfer not confirmed. Check the second device and make sure the network allows devices to reach one another.';

  @override
  String get pairRejected =>
      'Transfer rejected. Use a new code and one HTTPS subscription link.';

  @override
  String get pairNotAvailable =>
      'Screen capture protection is unavailable. Try again on a device with screen protection.';

  @override
  String get pairScanTitle => 'QR from another device';

  @override
  String get pairScanIntro =>
      'On the second device, open PVPNASS → QR code → From another device. Join the same Wi-Fi network and turn off VPN on both devices.';

  @override
  String get pingV2Filter => 'Filter by check result';

  @override
  String get pingV2FilterAll => 'Any result';

  @override
  String get commandsStatus => 'Connection status';

  @override
  String get commandsStatusLocal =>
      'Shown only on this device. The app that opened this link will not receive session details.';

  @override
  String get pingV2Check => 'Availability';

  @override
  String get pingV2Reachable => 'Reachable';

  @override
  String get pingV2Unreachable => 'No response';

  @override
  String get pingV2Unmeasured => 'Not yet checked';

  @override
  String get pingV2Stale => 'Outdated result';

  @override
  String get pingV2ShowTime => 'Show check time';

  @override
  String pingV2At(String date, String time) {
    return 'Checked $date at $time';
  }

  @override
  String get pingV2CheckHint =>
      'A check mark means the server responded, even with high latency. An exclamation mark means no response. A clock marks an outdated result.';

  @override
  String get pingV2Hint =>
      'After 5 minutes, a result expires and no longer affects fastest server selection. To see the date and exact time, press and hold or right-click the server row or the result on the main card.';

  @override
  String get activeCheckDirect =>
      'Your profile routes this address directly. The request was stopped. Select a different target in latency settings.';

  @override
  String get activeCheckBlocked =>
      'Profile rules stopped the check. Choose a different latency target.';

  @override
  String get activeCheckTimeout =>
      'The site did not reply in time. Retry or increase the latency timeout.';

  @override
  String get activeCheckInactive =>
      'The session changed. Try again once connected.';

  @override
  String get activeCheckInvalid =>
      'Check the target and timeout in latency settings.';

  @override
  String get activeCheckLimit =>
      'TCP connection limit reached. Try again later.';

  @override
  String get activeCheckNoReply =>
      'The site did not give the expected response through the profile. Try another latency target.';

  @override
  String get activeCheckDirectShort => 'Direct route';

  @override
  String get activeCheckBlockedShort => 'Blocked by profile';

  @override
  String get activeCheckTimeoutShort => 'Timed out';

  @override
  String get activeCheckInactiveShort => 'Session changed';

  @override
  String get activeCheckInvalidShort => 'Invalid settings';

  @override
  String get activeCheckLimitShort => 'TCP limit reached';

  @override
  String get activeCheckNoReplyShort => 'No matching reply';

  @override
  String get activeCheckCollapse => 'Show less';

  @override
  String get activeCheckFailedShort => 'Check failed';

  @override
  String get replaceCleanup =>
      'Your previous subscription was kept. Some new items could not be removed from secure storage.';

  @override
  String get studioColorField => 'Hex colour';

  @override
  String get studioColorHue => 'Hue';

  @override
  String get studioColorSat => 'Saturation';

  @override
  String get studioColorLight => 'Brightness';

  @override
  String get studioColorOrigin => 'Restore initial colour';

  @override
  String get studioColorExact => 'Fine adjustment';

  @override
  String get studioColorError => 'Use six digits or letters from A to F';

  @override
  String get studioColorPick => 'Custom colour';

  @override
  String get studioColorMix => 'Palette';

  @override
  String get studioColorCanvas =>
      'Drag right for saturation or down for a darker shade. Expand fine adjustment to use sliders.';

  @override
  String get studioPhotoPosition => 'Background position';

  @override
  String get studioPhotoPositionHint =>
      'Drag to reposition the image. Pinch or use the sliders to zoom. The preview uses your screen proportions.';

  @override
  String get studioPhotoScale => 'Zoom';

  @override
  String get studioPhotoHoriz => 'Horizontal position';

  @override
  String get studioPhotoVert => 'Vertical position';

  @override
  String get studioCustomGradient => 'Custom gradient';

  @override
  String get studioGradientFrom => 'Start colour';

  @override
  String get studioGradientTo => 'End colour';

  @override
  String get studioGradientRotate => 'Rotation';

  @override
  String get studioGradientSwap => 'Swap colours';

  @override
  String get studioGradientBlend => 'Gradient intensity';

  @override
  String replacePaused(int count) {
    return 'Subscriptions with affected routing targets · $count. Their personal routing profiles will be unlinked and custom rules paused.';
  }

  @override
  String get studioButtonBadge => 'Seasonal button decoration';

  @override
  String get studioFrame => 'Sticker frame';

  @override
  String get studioFrameTheme => 'Use theme';

  @override
  String get studioFrameFree => 'No frame';

  @override
  String get studioFrameCircle => 'Circle';

  @override
  String get studioFrameTile => 'Rounded square';

  @override
  String get replaceAddress => 'Change subscription link';

  @override
  String get replaceHint =>
      'Check a new link and compare server lists before replacing it.';

  @override
  String get replaceIdle =>
      'Disconnect the PVPNASS VPN or proxy first. The current link will stay in place.';

  @override
  String get replaceNew => 'New HTTPS link';

  @override
  String get replaceInvalid =>
      'Enter a complete HTTPS link without a username, password or # fragment. Redirects are blocked during the check.';

  @override
  String get replacePrivacy =>
      'Use a link from your provider. PVPNASS will not insert the current link or its token.';

  @override
  String replaceHost(String host) {
    return 'Request destination · $host';
  }

  @override
  String get replaceHwid =>
      'When you tap Check, this server will receive your HWID and device information. Verify the domain.';

  @override
  String get replaceNoHwid => 'HWID sharing is off for this subscription.';

  @override
  String get replaceAgent =>
      'The server will also receive this subscription’s custom User-Agent.';

  @override
  String get replaceBusy =>
      'A check or refresh is in progress. Try again when it finishes.';

  @override
  String get replaceDuplicate => 'Another subscription already uses this link.';

  @override
  String get replaceUnchanged =>
      'This is the current link. Enter a different one.';

  @override
  String get replaceStale =>
      'The data changed during the check. Reopen the subscription card.';

  @override
  String get replacePreview => 'Replace the link and server list?';

  @override
  String replaceSummary(int kept, int added, int removed) {
    return 'Kept · $kept. Added · $added. Removed · $removed.';
  }

  @override
  String replaceProfiles(int changed, int profiles) {
    return 'Changed among retained servers · $changed. JSON profiles in the new list · $profiles.';
  }

  @override
  String replaceLost(int count) {
    return 'Removed from favorites · $count.';
  }

  @override
  String get replaceSelection =>
      'Your current server is missing from this list. Choose another after the change.';

  @override
  String get replaceFallback =>
      'The previous fallback address will be removed.';

  @override
  String get replaceFallbackNew =>
      'The provider supplied a new fallback address on this domain and port.';

  @override
  String get replaceEffects =>
      'Personal preferences and subscription order will stay in place. Provider profiles and JSON rules may change. Review them before connecting.';

  @override
  String get replaceApply => 'Replace link';

  @override
  String get replaceDone => 'Link and server list updated.';

  @override
  String get replaceInterrupted =>
      'Check interrupted. The previous link was kept.';

  @override
  String get muxTcpLimit => 'TCP streams per connection';

  @override
  String get muxTcpHelp =>
      'Between 128 and 1024. The core raises lower values to 128.';

  @override
  String get muxUdpMode => 'UDP streams (XUDP)';

  @override
  String get muxUdpSkip => 'No multiplexing';

  @override
  String get muxUdpShare => 'Share with TCP';

  @override
  String get muxUdpSeparate => 'Separate';

  @override
  String get muxUdpLimit => 'UDP streams per connection (1–1024)';

  @override
  String get muxQuicPolicy => 'QUIC and other UDP on port 443';

  @override
  String get muxQuicSkip => 'Skip Mux';

  @override
  String get muxQuicAllow => 'Follow UDP mode';

  @override
  String get muxQuicReject => 'Block';

  @override
  String get muxUdpInactive =>
      'XUDP options are saved. UDP blocking is currently enabled.';

  @override
  String get fragmentBytes => 'Fragment length in bytes';

  @override
  String get fragmentDelay => 'Delay between fragments in ms';

  @override
  String get fragmentFormat =>
      'Enter a number or a range separated by a hyphen. Length can be 1 to 16384 bytes and delay can be 0 to 1000 ms. Long delays may prevent connection.';

  @override
  String get studioDemoTip =>
      'Tap the button to cycle through states. The VPN will stay unchanged.';

  @override
  String get studioDemoPlan => 'Sample subscription';

  @override
  String get studioDemoTraffic => '12.4 of 50 GiB';

  @override
  String get studioDemoMode => 'Interface preview';

  @override
  String get scheduleTitle => 'Subscription schedule';

  @override
  String get scheduleHint =>
      'See upcoming updates and retries, or refresh several subscriptions at once.';

  @override
  String get scheduleDue => 'Due now';

  @override
  String get scheduleBackground => 'Refresh in the background on Android';

  @override
  String get scheduleBackgroundHint =>
      'Android can refresh subscriptions while the app is closed and PVPNASS is disconnected. Timing depends on the network, battery and system limits.';

  @override
  String get scheduleConsent =>
      'Providers will receive normal subscription requests, including any enabled device headers. Mobile data charges may apply. Background updates never start the VPN or run latency tests. Manual subscriptions are skipped.';

  @override
  String get scheduleUnmetered => 'Unmetered networks only';

  @override
  String get scheduleUnmeteredHint =>
      'Applies only to Android background jobs. The system determines which networks are metered.';

  @override
  String get scheduleUnavailable =>
      'Android did not accept the schedule. Check the app’s battery settings and try again.';

  @override
  String get scheduleDelayed =>
      'Automatic updates wait for the connection to end.';

  @override
  String scheduleNext(String value) {
    return 'Next update · $value';
  }

  @override
  String scheduleRetry(String value) {
    return 'Retry from $value';
  }

  @override
  String scheduleLast(String value) {
    return 'Last success · $value';
  }

  @override
  String scheduleAttempt(String value) {
    return 'Last attempt · $value';
  }

  @override
  String get schedulePending => 'No successful updates yet';

  @override
  String get scheduleFromProvider => 'Provider interval';

  @override
  String get scheduleFromPersonal => 'Custom interval';

  @override
  String get scheduleFromGlobal => 'App interval';

  @override
  String get scheduleEmpty => 'Add a subscription to see its schedule here.';

  @override
  String get scheduleAll => 'Select all';

  @override
  String get scheduleClear => 'Clear selection';

  @override
  String get scheduleErrors => 'Failed';

  @override
  String scheduleRefresh(int count) {
    return 'Refresh selected · $count';
  }

  @override
  String get scheduleConfirm => 'Refresh the selected subscriptions now?';

  @override
  String scheduleDetails(int count) {
    return 'Selected subscriptions · $count. The app will request current lists from the providers. If a request fails, the previous list stays available. A successful refresh starts a new interval.';
  }

  @override
  String scheduleProgress(int done, int total) {
    return 'Completed $done of $total';
  }

  @override
  String scheduleResults(int ok, int failed, int skipped) {
    return 'Updated · $ok. Failed · $failed. Skipped · $skipped.';
  }

  @override
  String get scheduleStopped => 'Refresh stopped. Completed updates are saved.';

  @override
  String get scheduleActive =>
      'Disconnect the PVPNASS VPN or proxy before a batch refresh.';

  @override
  String scheduleSource(String name) {
    return 'Settings for $name';
  }

  @override
  String get scheduleRecheck => 'Reload schedule';

  @override
  String get scheduleStop => 'Stop refreshing';

  @override
  String get activeCheck => 'Check connection';

  @override
  String get activeCheckTitle => 'Check the active connection';

  @override
  String get activeCheckNote =>
      'Show a button on Home to send one HTTPS request through the active profile. It uses the ping address and timeout and only verifies that destination.';

  @override
  String activeChecked(int ms) {
    return 'Response · $ms ms';
  }

  @override
  String get activeCheckFailed =>
      'No response via this profile. Check the ping address and routing rules.';

  @override
  String get activeCheckAgain => 'Check again';

  @override
  String get activeCheckCancel => 'Cancel check';

  @override
  String get activeCheckWaiting => 'Checking connection…';

  @override
  String get providerOptionsProfileEditor =>
      'You are editing shared rules. The selected subscription has its own routing settings.';

  @override
  String get providerOptionsProfileActive =>
      'Custom rules are on for this subscription';

  @override
  String get providerOptionsProfileInactive =>
      'Custom rules are paused for this subscription';

  @override
  String get studioEarlier => 'Move up';

  @override
  String get studioFoldersHelp =>
      'Jump to a server folder from Home. With the inline list the folders appear above it.';

  @override
  String backupHiddenUrls(int count) {
    return 'Hidden subscription links included · $count. Anyone with the file and password can access them. After restoring, the app keeps them hidden until it receives new settings from the provider.';
  }

  @override
  String get studioMatte => 'Matte';

  @override
  String studioNameNotice(String name) {
    return 'Draft “$name”';
  }

  @override
  String get studioLeaveEdit => 'Keep as an unnamed theme';

  @override
  String get geoDataUnknownRule =>
      'This geodata version does not contain the category. Choose an available category or remove the unknown tag.';

  @override
  String get studioPair => 'Different day and night themes';

  @override
  String get studioPairHint =>
      'Switch the preview between day and night and edit each separately. Choose System or a schedule in Appearance for automatic changes.';

  @override
  String studioPairActive(String mode) {
    return 'Editing the $mode appearance.';
  }

  @override
  String get studioPairReady => 'Both versions will be saved together';

  @override
  String get studioPairMirror => 'Copy to the other mode';

  @override
  String studioPinnedTheme(String name) {
    return 'Selected theme “$name”';
  }

  @override
  String get studioButtonHint => 'Choose an image or animation for each state.';

  @override
  String get studioQuickPing => 'Ping server';

  @override
  String get studioQuickRoutes => 'Routing profiles';

  @override
  String get studioQuickFolders => 'Folder shortcuts';

  @override
  String get studioGrid => 'Button library';

  @override
  String get geoDataNetworks => 'GeoIP networks';

  @override
  String get geoDataDomains => 'GeoSite domains';

  @override
  String get geoDataHelp =>
      'Geodata updates ship with the app. Use PVPNASS updates to check for and install new versions.';

  @override
  String get geoOnlineTitle => 'Update GeoIP and GeoSite';

  @override
  String get geoOnlineSource =>
      'Source — XTLS/Xray-rules-dat on GitHub. GeoIP Lite and GeoSite Standard are downloaded together.';

  @override
  String get geoOnlineHelp =>
      'GeoIP and GeoSite help route traffic for networks and sites. The app verifies file sizes, SHA-256 and the presence of all built-in categories.';

  @override
  String get geoOnlineHint =>
      'Check the latest XTLS release, update both files or restore an earlier pair.';

  @override
  String get geoOnlineCheckHint =>
      'The check compares sizes and SHA-256 digests against the app bundle for built-in files and the selected release for working copies. Your connection stays open.';

  @override
  String get geoOnlineMismatch => 'This file differs from the selected release';

  @override
  String get geoOnlineApp =>
      'The built-in pair changes when you update the app.';

  @override
  String get geoOnlineBundled => 'Using the built-in pair';

  @override
  String get geoOnlineSelected => 'Selected release';

  @override
  String get geoOnlinePrevious => 'Previous release';

  @override
  String get geoOnlineOffered => 'Available release';

  @override
  String get geoOnlineCheck => 'Check GitHub for geodata';

  @override
  String get geoOnlineChecking => 'Checking the XTLS release…';

  @override
  String get geoOnlineInstalling => 'Downloading and verifying both files…';

  @override
  String get geoOnlineInstall => 'Download and select';

  @override
  String get geoOnlineApprove =>
      'An update can change how sites and networks are routed. While connected, downloads use your current profile. The new pair takes effect on your next connection.';

  @override
  String get geoOnlineRestore => 'Restore previous pair';

  @override
  String get geoOnlineReset => 'Restore built-in files';

  @override
  String get geoOnlineUndoHint =>
      'Both files will change on your next connection. Your current session will stay open. Restoring a pair turns off scheduled geodata updates.';

  @override
  String get geoOnlinePending =>
      'Your current session still uses the previous files. Reconnect when ready.';

  @override
  String get geoOnlineFallback =>
      'The selected pair failed verification. The app switched to the fallback pair.';

  @override
  String get geoOnlineSaved => 'Selection saved';

  @override
  String get geoOnlineCurrent => 'No newer compatible release';

  @override
  String get geoOnlineCancelled => 'Cancelled. Your selection is unchanged.';

  @override
  String get geoOnlineBusy =>
      'The connection or release changed. Wait for switching to finish, then check again.';

  @override
  String get geoOnlineInvalid =>
      'The release or files could not be verified. Your previous pair is unchanged.';

  @override
  String get geoOnlineIncompatible =>
      'A category from the built-in catalog is missing. Your previous pair is unchanged.';

  @override
  String get geoOnlineNetwork =>
      'The check could not finish. Check your connection and try again.';

  @override
  String get geoOnlineStorage =>
      'Could not save both files. Check your free space and try again.';

  @override
  String get geoSchedule => 'Automatic geodata updates';

  @override
  String get geoScheduleHelp =>
      'Android can defer updates to save battery or wait for a suitable network. Restoring an earlier pair turns off geodata updates and leaves subscription settings unchanged.';

  @override
  String get geoScheduleOff => 'Off';

  @override
  String get geoScheduleDay => 'Every day';

  @override
  String get geoScheduleThree => 'Every 3 days';

  @override
  String get geoScheduleWeek => 'Every 7 days';

  @override
  String get geoScheduleMonth => 'Every 30 days';

  @override
  String get geoSchedulePrompt =>
      'PVPNASS will check GitHub and automatically select verified XTLS updates on an unmetered network. Requests use the active profile while connected. With the VPN off, the app contacts GitHub directly. New routing rules take effect on your next connection.';

  @override
  String get geoScheduleAccept => 'Turn on schedule';

  @override
  String get geoScheduleLast => 'Last scheduled check';

  @override
  String get geoScheduleBusy => 'Checking geodata in the background';

  @override
  String get geoScheduleError =>
      'Could not save this setting. Reopen this page to verify the schedule.';

  @override
  String get geoAgent => 'Short User-Agent';

  @override
  String get geoAgentHelp =>
      'The shorter header omits your operating system when contacting GitHub. Both options exclude your device ID, phone model and subscription data.';

  @override
  String get geoDataTitle => 'Xray geodata';

  @override
  String get geoDataSummary =>
      'Check GeoIP and GeoSite and find routing categories';

  @override
  String get geoDataIntro =>
      'GeoIP groups IP networks and GeoSite groups domains. Add a category to a selector instead of listing each address.';

  @override
  String geoDataVersion(String version, String date) {
    return 'Xray bundle $version · version checked on $date';
  }

  @override
  String geoDataCount(int count) {
    return 'Categories · $count';
  }

  @override
  String geoDataRows(int count) {
    return 'Entries · $count';
  }

  @override
  String geoDataSize(String value) {
    return 'Expected size · $value bytes';
  }

  @override
  String geoDataCurrent(String value) {
    return 'File size · $value bytes';
  }

  @override
  String get geoDataExpected => 'Expected SHA-256';

  @override
  String get geoDataActual => 'Actual SHA-256';

  @override
  String get geoDataStatus => 'Check files';

  @override
  String get geoDataBundle => 'Bundled files';

  @override
  String get geoDataWorking => 'Android working copy';

  @override
  String get geoDataCheck => 'Verify files';

  @override
  String get geoDataCheckHint =>
      'Checks file size and SHA-256 against the app bundle. Files and your connection remain unchanged.';

  @override
  String get geoDataNotChecked => 'Not checked yet';

  @override
  String get geoDataChecking => 'Reading file';

  @override
  String get geoDataGood => 'Size and SHA-256 match';

  @override
  String get geoDataInvalid => 'File differs from the app bundle';

  @override
  String get geoDataFailed => 'Could not verify the file';

  @override
  String get geoDataPending =>
      'The working copy for this version will be prepared when the core starts.';

  @override
  String get geoDataWarning =>
      'Check for an app update or reinstall a trusted release. Back up your data first.';

  @override
  String get geoDataUpdates => 'Geodata updates';

  @override
  String get geoDataUpdatesHint =>
      'New databases are bundled with app updates. Files from third-party URLs are never downloaded.';

  @override
  String get geoDataChoose => 'Choose a category';

  @override
  String get geoDataFind => 'Find categories';

  @override
  String get geoDataFindHint =>
      'Enter a name or part of a tag such as google or geoip:ru. Search works offline.';

  @override
  String get geoDataAll => 'All categories';

  @override
  String get geoDataUnknown =>
      'No match in this version. Check the category name.';

  @override
  String get geoDataTagHint =>
      'A tag with @ identifies a subset of domains. Entry counts refer to the bundled database.';

  @override
  String get geoDataEmpty =>
      'These files are available on Android and Windows builds only.';

  @override
  String geoDataProgress(int progress) {
    return 'Checking · $progress%';
  }

  @override
  String get geoDataCancel => 'Stop checking';

  @override
  String get geoDataStopped => 'Verification stopped';

  @override
  String get geoDataComplete => 'Verification complete';

  @override
  String get geoDataTagLimit =>
      'A group holds up to 256 addresses or categories. Shorten this list or add another group.';

  @override
  String get studioTelegram => 'Stickers from Telegram';

  @override
  String get studioTelegramNote =>
      'Open a pack in Telegram, tap Share and copy its link. Emoji packs work too.';

  @override
  String get studioTelegramPrivacy =>
      'Loading shares the pack name and requested file IDs with a third-party service, stickerapi.sbs. No account or chat access is needed. You can also pick a file offline.';

  @override
  String get studioTelegramInput => 'Link or pack name';

  @override
  String get studioTelegramExample => 'For example, t.me/addstickers/…';

  @override
  String get studioTelegramFetch => 'Load pack';

  @override
  String get studioTelegramLinkError =>
      'Enter a link to a Telegram sticker or emoji pack.';

  @override
  String get studioTelegramMissing =>
      'This pack was not found or has no available stickers.';

  @override
  String get studioTelegramNetwork =>
      'The sticker service is unavailable. Try again later or choose a file.';

  @override
  String get studioTelegramRate =>
      'The service is busy. Please try again in a minute.';

  @override
  String get studioTelegramOversize =>
      'This pack or sticker is too large. Try a different one.';

  @override
  String get studioTelegramPick =>
      'Choose a button state, then tap a sticker. Connecting can keep its default animation.';

  @override
  String studioTelegramCount(int count) {
    return 'Stickers in pack · $count';
  }

  @override
  String studioTelegramItem(int number, String format) {
    return 'Sticker $number · $format';
  }

  @override
  String get studioTelegramStill => 'Image';

  @override
  String get studioTelegramVector => 'TGS animation';

  @override
  String get studioTelegramVideo => 'WebM video';

  @override
  String get studioTelegramChoose => 'Use on button';

  @override
  String get studioTelegramAnother => 'Change pack';

  @override
  String get studioTelegramShared => 'Sticker from file';

  @override
  String get studioTelegramShareHint =>
      'Choose when to show the sticker. You’ll see the changes in the preview.';

  @override
  String get studioTelegramEvery => 'All states';

  @override
  String get studioTelegramLocal => 'Choose a file';

  @override
  String get studioTelegramClear => 'Clear selection';

  @override
  String get studioTelegramSelected => 'Sticker selected';

  @override
  String get studioTelegramTry => 'Try loading again';

  @override
  String get studioTelegramLoading => 'Preparing sticker…';

  @override
  String get studioMediaHelp =>
      'Photos and WebP up to 10 MB, video or GIF up to 25 MB. Backgrounds use the first 6 seconds, buttons use 4. Audio is discarded.';

  @override
  String get studioDimming => 'Background shade';

  @override
  String get studioPhotoMotion => 'Animate background';

  @override
  String get studioButtonMotion => 'Animate stickers';

  @override
  String get studioArtScale => 'Sticker size';

  @override
  String get studioMyButtons => 'My buttons';

  @override
  String get studioButtonSave => 'Save button';

  @override
  String get studioButtonName => 'Button name';

  @override
  String get studioButtonReuse =>
      'Saves the style, size and all three states for use in any theme.';

  @override
  String get studioButtonEmpty => 'Your saved buttons will appear here.';

  @override
  String get studioCopy => 'Duplicate';

  @override
  String get studioUpdate => 'Update from preview';

  @override
  String studioReplace(String name) {
    return 'Replace “$name” with the current preview?';
  }

  @override
  String get studioNew => 'Create theme';

  @override
  String get studioNewHint =>
      'Start from the current appearance. The named copy will stay in My themes.';

  @override
  String get studioMyHint =>
      'Tap a style to preview it. Use Save at the top to apply.';

  @override
  String get studioCompare => 'Compare day and night';

  @override
  String get studioCompareHelp => 'Drag the divider to compare brightness.';

  @override
  String get studioCompareSlide => 'Day and night divider';

  @override
  String get studioExpandPreview => 'Expand preview';

  @override
  String get studioShrinkPreview => 'Collapse preview';

  @override
  String get studioShortcuts => 'Quick actions on Home';

  @override
  String get studioFolders => 'Folders on Home';

  @override
  String get studioShortcutHint =>
      'Jump to search, ping and settings from the main screen.';

  @override
  String get studioAllButtons => 'All buttons';

  @override
  String get studioButtonEffects => 'Lights and shapes';

  @override
  String get studioButtonFaces => 'Characters';

  @override
  String get studioLocalOnly => 'Offline';

  @override
  String get studioButtonAdded => 'Button saved to My buttons';

  @override
  String get studioThemeAdded => 'Theme saved to My themes';

  @override
  String get studioConfirmBack => 'Discard unsaved changes?';

  @override
  String get studioKeepEditing => 'Keep editing';

  @override
  String get studioDiscard => 'Discard';

  @override
  String get providerOptionsProfile => 'Routing profile';

  @override
  String get providerOptionsProfileShared => 'App routing rules';

  @override
  String get providerOptionsProfileHelp =>
      'Choose a saved profile. Its groups, their order and the default route apply to this subscription only.';

  @override
  String get providerOptionsProfileNone =>
      'First save or import a profile under Selectors.';

  @override
  String providerOptionsProfileUse(String name) {
    return 'Apply “$name” to this subscription?';
  }

  @override
  String get providerOptionsProfileLeave => 'Use the app routing rules?';

  @override
  String get providerOptionsProfileLeaveHint =>
      'This subscription will use the shared groups and default route. The saved profile will remain in the app.';

  @override
  String get providerOptionsProfileStale =>
      'The profile or one of its servers could not be verified. Open Selectors and check each destination.';

  @override
  String providerOptionsProfileBound(String name) {
    return 'Routing · $name';
  }

  @override
  String providerOptionsProfilePaused(String name) {
    return 'Paused · $name';
  }

  @override
  String get providerOptionsProfileDetached =>
      'The profile or one of its servers changed. The profile was unlinked and your rules are paused. Review routing in subscription settings.';

  @override
  String providerOptionsProfileConfirm(int count) {
    return 'Subscriptions using this profile · $count. Deleting or changing it unlinks the profile and pauses custom rules on these subscriptions. Choose new rules manually.';
  }

  @override
  String get providerOptionsProfileEnable =>
      'Custom rules will be enabled for this subscription. Other subscriptions and shared rules will stay unchanged.';

  @override
  String get providerOptionsProfileDirect =>
      'The profile contains direct routes. Sites in those groups may see your real IP.';

  @override
  String get alwaysManaged =>
      'Android controls always-on VPN. To disconnect, open system VPN settings.';

  @override
  String get alwaysOpen => 'Always-on VPN · Android settings';

  @override
  String get policyUdp => 'Block UDP';

  @override
  String get policyUdpHint =>
      'Blocks UDP from the tunnel and local inputs except DNS on port 53. Also applies to subscription JSON. Games, calls and video may stop working.';

  @override
  String get policySniff => 'Use detected names for routing only';

  @override
  String get policySniffHint =>
      'Xray normally keeps the original IP. Turning this off lets it connect using the detected host name. This may change the destination.';

  @override
  String get policyLan => 'Local network route';

  @override
  String get policyLanAuto => 'Follow preset';

  @override
  String get policyLanProxy => 'Use proxy';

  @override
  String get policyLanDirect => 'Connect directly';

  @override
  String get policyLanHint =>
      'Overrides the preset for private addresses and local domain names. Applies after selectors when using app routing. Direct connections to these addresses bypass the proxy.';

  @override
  String get policyLanExcluded =>
      'Android excludes local network traffic from the VPN. To send it through the proxy, turn off local network bypass in IP exclusions.';

  @override
  String get policyServerIp => 'Server IP preference';

  @override
  String get policyIpAuto => 'Automatic';

  @override
  String get policyIp4 => 'Prefer IPv4';

  @override
  String get policyIp6 => 'Prefer IPv6';

  @override
  String get policyIpHelp =>
      'When the server is a domain name, Xray tries the preferred address family first. Literal IPs and explicit JSON strategies are preserved. Allow both address families in DNS to use both.';

  @override
  String get policyIpResolution =>
      'With a manual IP preference, Xray resolves the server address.';

  @override
  String get policyAppOnly =>
      'Local network routing, name detection and selectors are configured for app rules. This server currently uses JSON routing.';

  @override
  String get decorStudent => 'Students’ Day';

  @override
  String get decorStudentDate => 'January 25';

  @override
  String get decorYouth => 'Youth Day';

  @override
  String get decorFather => 'Father’s Day';

  @override
  String get styleLiveRates => 'Speed on the home screen';

  @override
  String get styleLiveRatesHint =>
      'Show download and upload speeds while connected. This does not change statistics or notifications.';

  @override
  String get providerOptionsOrder => 'Subscription order';

  @override
  String providerOptionsPosition(int position, int total) {
    return 'Position $position of $total';
  }

  @override
  String providerOptionsMove(String name) {
    return 'Move “$name”';
  }

  @override
  String get providerOptionsMoveFirst => 'Move to top';

  @override
  String get providerOptionsMoveUp => 'Move up';

  @override
  String get providerOptionsMoveDown => 'Move down';

  @override
  String get providerOptionsMoveLast => 'Move to bottom';

  @override
  String get providerOptionsShare => 'Send to another device or TV';

  @override
  String get providerOptionsShareHint =>
      'View or copy your URL, or share it by QR code or the system share sheet.';

  @override
  String get providerOptionsSharePrivacy =>
      'The link grants access to your subscription. Only send it to your own devices. Check the recipient. The app or device you select can save the link.';

  @override
  String get providerOptionsShareMenu => 'Open system share sheet';

  @override
  String get providerOptionsShareTarget =>
      'Choose a device or app that accepts text links. TV support depends on the available receivers.';

  @override
  String get providerOptionsShareQr =>
      'Scan the code on your device. Anyone who sees it can get the link.';

  @override
  String get providerOptionsShareNoMenu =>
      'This device supports sharing by QR code.';

  @override
  String get providerOptionsShareFailed =>
      'Could not open the system share sheet. Try the QR code.';

  @override
  String get providerOptionsShareNoUrl =>
      'The subscription link is unavailable.';

  @override
  String get providerOptionsShareQrFailed =>
      'The link is too long for a QR code or the code could not be created.';

  @override
  String get providerOptionsCompact => 'Compact connection button';

  @override
  String get providerOptionsDnsPreset => 'Cloudflare and Google · DoH';

  @override
  String get providerOptionsCommon => 'Global';

  @override
  String get providerOptionsTitle => 'Subscription settings';

  @override
  String get providerOptionsHint =>
      'Choose how this subscription refreshes, checks latency, resolves DNS, routes traffic and appears on Home.';

  @override
  String providerOptionsInherited(String value) {
    return 'Global setting · $value';
  }

  @override
  String providerOptionsLocal(String value) {
    return 'For this subscription · $value';
  }

  @override
  String get providerOptionsHelp =>
      'Changes save immediately. Inherited values follow the app settings.';

  @override
  String providerOptionsCount(int count) {
    return 'Overrides · $count';
  }

  @override
  String get providerOptionsReset => 'Restore global settings';

  @override
  String get providerOptionsResetHint =>
      'The overrides for this subscription will be removed. Global startup, DNS, latency and routing settings will apply again. Servers, HWID and User-Agent will stay unchanged.';

  @override
  String get providerOptionsConflict =>
      'The subscription or settings changed. Check the current values and try again.';

  @override
  String get providerOptionsDamaged =>
      'The subscription settings are damaged. Your rules are paused. Reset the subscription settings to continue.';

  @override
  String get providerOptionsHalf => '30 minutes';

  @override
  String get providerOptionsHalfSchedule => 'Auto refresh · 30 min';

  @override
  String get providerOptionsByHours => 'Custom interval in hours';

  @override
  String get providerOptionsInterval => 'Interval from 1 to 730 hours';

  @override
  String get providerOptionsIntervalHelp =>
      'The schedule runs while the app is running and disconnected. Manual mode also disables refresh at launch.';

  @override
  String get providerOptionsTimeoutDefault =>
      '10 s to connect and 20 s to receive data';

  @override
  String get providerOptionsTimeout => 'Timeout from 5 to 60 seconds';

  @override
  String get providerOptionsHide => 'Hide on Home';

  @override
  String get providerOptionsHideHint =>
      'Hide the card and inline server list. The connection button and selected server remain visible. All nodes are still available under Servers.';

  @override
  String get providerOptionsExpand => 'Keep summary expanded';

  @override
  String get providerOptionsExpandHint =>
      'Keep the summary open wherever the layout includes one.';

  @override
  String get providerOptionsRemote => 'DNS and routing';

  @override
  String get providerOptionsRemoteHint =>
      'When enabled, DNS and rules from the subscription JSON still take priority. Overrides take effect on the next connection.';

  @override
  String get providerOptionsDnsTitle => 'DNS or DoH, one address per line';

  @override
  String get providerOptionsDnsHint =>
      'Enter up to 16 addresses. Leave this blank to return to global DNS settings.';

  @override
  String get providerOptionsStartConfirm =>
      'Allow automatic connection at launch?';

  @override
  String get providerOptionsStartHint =>
      'If a server from this subscription is selected, the app will try to connect the next time it starts.';

  @override
  String providerOptionsHost(String host) {
    return 'Custom address · $host';
  }

  @override
  String get providerOptionsCustomDns => 'Custom DNS servers';

  @override
  String providerOptionsDnsCount(int count) {
    return 'DNS servers · $count';
  }

  @override
  String get providerOptionsCustomTimeout => 'Custom timeout';

  @override
  String get providerOptionsResetDone =>
      'This subscription now follows global settings.';

  @override
  String get androidChoiceHint =>
      'Random and fastest use successful checks from the last 5 minutes in the current subscription. If none qualify, the current server stays selected.';

  @override
  String get androidChoiceHelp =>
      'Keep the last server or choose a random server or the fastest one at startup. The app uses existing successful tests from the last 5 minutes for compatible servers in this subscription.';

  @override
  String get startChoice => 'Server on launch';

  @override
  String get startLast => 'Last selected';

  @override
  String get startFastest => 'Lowest latency';

  @override
  String get startRandom => 'Random';

  @override
  String get startChoiceHint =>
      'Only servers in the active subscription are considered. Lowest latency uses recent successful tests. Without one, the selected server stays in use.';

  @override
  String get startRulesHint =>
      'The subscription’s launch preferences apply when one of its servers is selected at launch.';

  @override
  String get timeoutRequest => 'Subscription request timeout';

  @override
  String get timeoutRequestHint =>
      'From 5 to 60 seconds. Leave blank for the default timeouts.';

  @override
  String get decorTitle => 'Seasons and holidays';

  @override
  String get decorAuto => 'Automatic';

  @override
  String get decorManual => 'My choice';

  @override
  String get decorOff => 'Off';

  @override
  String decorTeam(String date) {
    return 'Today · $date';
  }

  @override
  String get decorNone => 'No decorations';

  @override
  String get decorNote =>
      'Decorations follow your local date. Holidays take precedence over seasonal details.';

  @override
  String get decorPinned => 'This style stays in place until you change it.';

  @override
  String get decorOffNote => 'Your theme’s colours and effects stay in place.';

  @override
  String get decorLevel => 'Detail level';

  @override
  String get decorQuiet => 'Subtle';

  @override
  String get decorNormal => 'Balanced';

  @override
  String get decorRich => 'Vivid';

  @override
  String get decorMoving => 'Motion and shimmer';

  @override
  String get decorPaused =>
      'Decorations are currently still. Check animation, effect quality and your system’s reduced motion setting.';

  @override
  String get decorSeasons => 'Seasons';

  @override
  String get decorHolidays => 'Holidays';

  @override
  String get decorBrowse =>
      'Tap a card to preview it. Save to apply your changes across the app.';

  @override
  String get decorCustomize => 'Choose holidays';

  @override
  String get decorAll => 'All holidays';

  @override
  String get decorOnlySeasons => 'Seasons only';

  @override
  String get decorSkipHint =>
      'Uncheck dates to keep seasonal decorations. If two holidays coincide, the next enabled one can still appear.';

  @override
  String decorCount(int count, int total) {
    return 'Holidays enabled · $count of $total';
  }

  @override
  String get decorViewing => 'Preview';

  @override
  String decorShow(String name) {
    return 'Keep · $name';
  }

  @override
  String decorActive(String name) {
    return 'Active · $name';
  }

  @override
  String get decorCustomizing => 'Preview all styles';

  @override
  String get decorSkipDisabled => 'Disabled in calendar';

  @override
  String get decorSaved => 'Decorations saved';

  @override
  String get decorSave => 'Apply';

  @override
  String get decorWinter => 'Winter';

  @override
  String get decorWinterDate => 'December – February';

  @override
  String get decorSpring => 'Spring';

  @override
  String get decorSpringDate => 'March – May';

  @override
  String get decorSummer => 'Summer';

  @override
  String get decorSummerDate => 'June – August';

  @override
  String get decorAutumn => 'Autumn';

  @override
  String get decorAutumnDate => 'September – November';

  @override
  String get decorNewYear => 'New Year';

  @override
  String get decorNewYearDate => '10 December – 14 January';

  @override
  String get decorChristmas => 'Christmas';

  @override
  String get decorChristmasDate => '6–7 January';

  @override
  String get decorOldNewYear => 'Old New Year';

  @override
  String get decorOldNewYearDate => '13–14 January';

  @override
  String get decorHearts => 'Valentine’s Day';

  @override
  String get decorHeartsDate => '14 February';

  @override
  String get decorDefender => 'Defender of the Fatherland Day';

  @override
  String get decorDefenderDate => '23 February';

  @override
  String get decorMaslenitsa => 'Maslenitsa';

  @override
  String get decorTulips => 'International Women’s Day';

  @override
  String get decorTulipsDate => '8 March';

  @override
  String get decorSpace => 'Cosmonautics Day';

  @override
  String get decorSpaceDate => '12 April';

  @override
  String get decorEaster => 'Orthodox Easter';

  @override
  String get decorMayDay => 'Spring and Labour Day';

  @override
  String get decorMayDayDate => '1 May';

  @override
  String get decorVictory => 'Victory Day';

  @override
  String get decorVictoryDate => '9 May';

  @override
  String get decorChildhood => 'Children’s Day';

  @override
  String get decorChildhoodDate => '1 June';

  @override
  String get decorRussia => 'Russia Day';

  @override
  String get decorRussiaDate => '12 June';

  @override
  String get decorFamily => 'Family, Love and Fidelity Day';

  @override
  String get decorFamilyDate => '8 July';

  @override
  String get decorSchool => 'Knowledge Day';

  @override
  String get decorSchoolDate => '1 September';

  @override
  String get decorUnity => 'National Unity Day';

  @override
  String get decorUnityDate => '4 November';

  @override
  String get decorMother => 'Mother’s Day';

  @override
  String get winPortsHelp =>
      'Apps on this PC can use the ports at 127.0.0.1. The Windows system proxy stays unchanged. After starting, open Proxy access on the home screen.';

  @override
  String get winPortsAuto =>
      'Enter 0 for automatic assignment or choose different ports from 1024 to 65535.';

  @override
  String get backupResetPhone =>
      'Android will restore the default icon and turn off background subscription refresh. Existing Tasker commands will lose access.';

  @override
  String get backupRestorePhone =>
      'Existing Tasker commands will lose access when the data is replaced. You will need to enable background refresh again for the new subscriptions.';

  @override
  String get backupPhoneIncomplete =>
      'Data changed. Check Tasker access and the app icon. Android could not confirm all system changes.';

  @override
  String routingImportOldGroup(int number, String name, String option) {
    return 'Group $number · $name · $option';
  }

  @override
  String routingImportOldList(int count) {
    return 'Groups to replace · $count';
  }

  @override
  String get routingImportNames =>
      'Bare domains, domain: and *. include subdomains. The full: prefix matches exactly.';

  @override
  String routingImportOrder(int count) {
    return 'Rule order · $count';
  }

  @override
  String get routingImportEnable =>
      'Applying will enable your local rules again.';

  @override
  String get routingImportSaveTitle => 'Save profile?';

  @override
  String get routingImportNoSelection => 'Choose a file or paste text.';

  @override
  String get routingExportWarning =>
      'Open the link only in the intended app. That app may activate the first profile immediately.';

  @override
  String get proxyCreateAccess => 'Generate username and password';

  @override
  String get proxyReveal => 'Show password';

  @override
  String get proxyConceal => 'Hide password';

  @override
  String get proxyPortConflict =>
      'SOCKS5, HTTP and local DNS need different ports. Change the DNS or proxy port.';

  @override
  String get dynamicMtu => 'Auto by network';

  @override
  String get dynamicMtuHint =>
      'The packet size is selected at connection time using the phone’s network settings.';

  @override
  String get proxyAccessWhere => 'How to share with another device';

  @override
  String get proxyAccessSteps =>
      'Connect in a mode with a proxy, then open Proxy access on the home screen. You can allow one device over a trusted Wi-Fi network or your phone’s hotspot.';

  @override
  String get routingImportTitle => 'Import routes';

  @override
  String get routingSourceHint =>
      'You can paste an HTTPS link to a .json or .deeplink file. Confirm the site before downloading.';

  @override
  String routingSourceAsk(String host) {
    return 'Download rules from $host?';
  }

  @override
  String get routingSourceNotice =>
      'This is a direct request with VPN off. The site will see your IP address. Only continue if you trust it. You can review the rules before saving.';

  @override
  String get routingSourceDownload => 'Download';

  @override
  String get routingSourceBlocked =>
      'Direct download is only available in the foreground with VPN off. If protection is enabled, choose a local file.';

  @override
  String get routingSourceFailed =>
      'Could not load rules. Check the HTTPS address and file format. Redirects are blocked.';

  @override
  String get routingSourceWatch => 'Check for changes';

  @override
  String get routingSourceHelp =>
      'By default the app checks the site only while open with VPN off. You can allow background checks or unlink the site on the import screen. New rules require your approval.';

  @override
  String get routingBackground => 'Check in the background';

  @override
  String get routingBackgroundHelp =>
      'Background checks contact the site directly with VPN off on a network Android considers unmetered. The site sees your IP. Android may delay the check. Replacing rules requires your approval.';

  @override
  String routingBackgroundConsent(String host, String period) {
    return 'Allow checks at $host every $period, even when the app is closed?';
  }

  @override
  String get routingBackgroundFailed =>
      'Could not enable background checks. Verify the source and try again.';

  @override
  String routingSourceConsent(String host, String period) {
    return 'Allow a direct check at $host every $period while the app is open with VPN off. This replaces any previous source for this set.';
  }

  @override
  String get routingSourceName =>
      'Checks require a named profile. If the name is already in use, select the existing set.';

  @override
  String get routingSourceRemove => 'Unlink source';

  @override
  String routingSourceKeep(String name) {
    return 'Checks for “$name” will stop. Saved rules will remain on this device.';
  }

  @override
  String get routingSourceChanged => 'Changes found. Review the new rules.';

  @override
  String get routingSourceSame => 'No changes';

  @override
  String routingSourceChecked(String date) {
    return 'Last checked $date';
  }

  @override
  String get routingSourceAuto =>
      'This source suggests scheduled checks. Choose an interval to enable them.';

  @override
  String get routingImportHint =>
      'Paste a Happ, INCY or PVPNASS link, or open a JSON file. Review all rules before saving.';

  @override
  String get routingImportInput => 'Link or JSON text';

  @override
  String get routingImportInvalid =>
      'Check the link and JSON content. Files must use UTF-8.';

  @override
  String get routingImportUnsupported =>
      'This profile contains unknown rules or an unsupported order. Nothing was imported.';

  @override
  String get routingImportLarge =>
      'Open up to 1 MB of JSON or a link up to 2 MB long. A profile holds up to 24 groups of 256 addresses each.';

  @override
  String get routingImportEmpty => 'This profile has no website or IP rules.';

  @override
  String get routingImportGeoError =>
      'The local geo databases lack a category used by this profile. Nothing was imported.';

  @override
  String get routingImportGeo =>
      'GeoSite and GeoIP categories were checked against the bundled databases. No other databases will be downloaded.';

  @override
  String routingImportIgnored(String fields) {
    return 'Skipped third-party fields · $fields';
  }

  @override
  String get routingImportOnAdd =>
      'The link requests immediate activation. You choose whether to enable the rules.';

  @override
  String get routingImportDefault => 'Imported routes';

  @override
  String get routingImportPrevious => 'Before import';

  @override
  String get routingImportReview => 'Review rules';

  @override
  String routingImportReviewName(String name) {
    return 'New profile “$name”';
  }

  @override
  String routingImportGroup(int number, String label, int count) {
    return '$number. $label · $count addresses';
  }

  @override
  String routingImportPolicy(String destination, String strategy) {
    return 'Unmatched addresses · $destination\nIP resolution · $strategy';
  }

  @override
  String get routingImportBypass =>
      'Warning! All unmatched connections will bypass the VPN. Websites may see your real IP address.';

  @override
  String routingImportPreserve(String previous) {
    return 'The previous groups will be saved as “$previous”.';
  }

  @override
  String routingImportChanges(int oldCount) {
    return 'Applying will replace all current groups ($oldCount) and enable your rules on the next connection.';
  }

  @override
  String get routingImportPriority =>
      'DNS, exclusions and filters stay unchanged. Subscription JSON rules still take priority.';

  @override
  String get routingImportManual =>
      'DNS, exclusions and filters stay unchanged. Subscription JSON rules will stay off.';

  @override
  String routingImportFilters(String option, String preset) {
    return 'Ad filter before groups · $option\nAfter groups · $preset';
  }

  @override
  String get routingImportNoPreset => 'No extra exclusions';

  @override
  String get routingImportCurrent => 'Current rules';

  @override
  String get routingImportNext => 'After applying';

  @override
  String routingImportReplace(String name) {
    return 'Apply “$name”?';
  }

  @override
  String get routingImportStore => 'Save only';

  @override
  String routingImportStoreDetail(String name) {
    return '“$name” will appear in the list. Current routes will stay unchanged.';
  }

  @override
  String get routingImportApply => 'Save and apply';

  @override
  String get routingImportAnother => 'Choose another profile';

  @override
  String get routingImportProfiles => 'Share with Happ and INCY';

  @override
  String get routingExportTitle => 'Export routes';

  @override
  String get routingExportWhat =>
      'The file or link reveals website names, IP addresses, rule order, IP resolution and the default route. Links are unencrypted.';

  @override
  String get routingExportWithout =>
      'Group names, server details, DNS, subscription rules, filters and exclusions stay in the app.';

  @override
  String get routingExportNotSupported =>
      'Happ and INCY cannot preserve specific servers, disabled groups or interleaved actions. Use a PVPNASS file for this set.';

  @override
  String routingExportLink(String app) {
    return 'Copy link for $app';
  }

  @override
  String get routingExportFile => 'Save JSON file';

  @override
  String get routingExportLinkLimit =>
      'Large profiles can only be shared as JSON files.';

  @override
  String get routingExportFormat => 'Happ and INCY format';

  @override
  String get routingImportMissingPolicy =>
      'This older set has no default route. Unmatched connections will use the main VPN server.';

  @override
  String get routingEnableLocal => 'Enable my rules';

  @override
  String get routingDefaultDirect => 'Send unmatched traffic directly';

  @override
  String get routingDefaultHint =>
      'Unmatched traffic will bypass the VPN. Add destinations for the proxy in selectors. Subscription JSON still takes priority.';

  @override
  String get routingConfirmDirect =>
      'Allow unmatched traffic to bypass the VPN?';

  @override
  String get routingPaused =>
      'Selectors and the direct fallback are paused. Saved profiles remain on this device.';

  @override
  String get commandsTitle => 'URL schemes and commands';

  @override
  String get commandsHint =>
      'Tap a link to copy it. Connection or settings changes require confirmation. The status command only displays the current state.';

  @override
  String get commandsStart => 'Start the selected connection';

  @override
  String get commandsStop => 'Stop the connection';

  @override
  String get commandsToggle => 'Toggle the connection';

  @override
  String get commandsImport => 'Add a subscription';

  @override
  String get commandsImportCode => 'Import a Base64 configuration';

  @override
  String get commandsRoute => 'Import routing rules';

  @override
  String get commandsPause => 'Pause my rules';

  @override
  String get commandsConfirm => 'External app command';

  @override
  String get commandsNeedServer => 'Select a server in the app first.';

  @override
  String get commandsInUse => 'The state has changed. Check the home screen.';

  @override
  String get commandsExample =>
      'Replace URL_ENCODED with the encoded URL and BASE64 with the Base64 profile.';

  @override
  String get commandsCopied => 'Command copied';

  @override
  String get commandsOffNote =>
      'Profiles stay on this device. Personal rules stop applying on the next connection. Subscription JSON rules keep priority.';

  @override
  String get backupTitle => 'Encrypted backup';

  @override
  String get backupHint =>
      'Move subscriptions, servers, rules and appearance to another device. A password is required to open the file.';

  @override
  String get backupExport => 'Create backup';

  @override
  String get backupRestore => 'Restore';

  @override
  String get backupImport => 'Restore a backup';

  @override
  String get backupShort => 'From backup';

  @override
  String get profileFileAction => 'Servers without a subscription link';

  @override
  String get profileFileHint =>
      'Save a password-protected file to open on another Android device.';

  @override
  String profileFileSummary(int count, int profiles) {
    return 'Servers to transfer · $count. Full Xray profiles · $profiles.';
  }

  @override
  String get profileFileWarning =>
      'The file includes server credentials and routing rules. Anyone with the file and password can use them. Keep the password separate. On the other device, choose Import servers → Open file.';

  @override
  String get profileFileLocal =>
      'Added servers are local. They will not refresh automatically. Your subscriptions and settings stay unchanged.';

  @override
  String get profileFilePassword => 'File password';

  @override
  String get profileFileOpen => 'Open server file';

  @override
  String get profileFilePreview => 'Preview servers';

  @override
  String get profileFileBlocked =>
      'The file cannot be saved safely. Check the profiles for embedded links, subscription credentials or unsupported settings.';

  @override
  String get profileFileLarge =>
      'The file can contain up to 4,096 servers and must be smaller than 5 MiB.';

  @override
  String get profileFileInvalid =>
      'This file does not contain a valid set of servers. Choose a server file saved by PVPNASS.';

  @override
  String get configZipInvalid =>
      'Unable to open the ZIP. Use up to 64 configuration files without folders or passwords. Keep HTTPS links separate from server profiles. Limit the archive to 5 MiB and its contents to 10 MiB.';

  @override
  String get backupPassword => 'Backup password';

  @override
  String get backupConfirm => 'Confirm password';

  @override
  String get backupRequired =>
      'Use 12 to 256 characters. Keep your password safe. It cannot be recovered.';

  @override
  String get backupMismatch => 'Passwords differ. Confirm your password again.';

  @override
  String get backupBadPassword =>
      'Enter 12 to 256 characters. Outer spaces do not count toward the minimum.';

  @override
  String get backupSave => 'Encrypt and save';

  @override
  String get backupOpen => 'Open backup';

  @override
  String get backupOpenHint =>
      'Use only your own PVPNASS backup. Enter its password to review the contents before deciding whether to replace your data.';

  @override
  String backupAt(String date, String clock, String bytes) {
    return '$date at $clock · $bytes bytes';
  }

  @override
  String backupCounts(int subs, int servers, int profiles) {
    return 'Subscriptions $subs · Servers $servers · JSON profiles $profiles';
  }

  @override
  String backupItems(int stars, int folders, int routes) {
    return 'Favorites $stars · Folders $folders · Rules and sets $routes';
  }

  @override
  String backupMore(int settings, int pictures) {
    return 'Settings $settings · Images $pictures';
  }

  @override
  String get backupPrivate =>
      'Subscription links and server credentials are included. Keep the file and password separate.';

  @override
  String get backupLocal =>
      'Review restored routes before connecting. Profiles can include direct routes. Device ID, launch settings, local proxy settings and Android permissions stay on this device. Fallback links and custom per-subscription latency and DNS addresses are excluded.';

  @override
  String backupWillReplace(int subs, int servers) {
    return 'This device currently has $subs subscriptions and $servers servers. Restoring will replace them along with folders, rules, DNS and appearance. This cannot be undone. While open, PVPNASS may immediately request updates from providers for any subscriptions that are due, using their HWID settings.';
  }

  @override
  String get backupReplace => 'Replace data';

  @override
  String get backupPreparing => 'Preparing backup…';

  @override
  String get backupChecking => 'Checking backup…';

  @override
  String get backupWriting => 'Saving data…';

  @override
  String get backupComplete =>
      'Data restored. Check rules and apps before connecting.';

  @override
  String get backupCleanup =>
      'Data updated. Some old secrets could not be removed from device storage.';

  @override
  String get backupRestart =>
      'Data updated. Restart the app to refresh its appearance.';

  @override
  String get backupInvalid =>
      'Backup contents could not be verified. Check the file, rule bindings and settings.';

  @override
  String get backupUnsupported =>
      'Unsupported backup version. Check for PVPNASS updates.';

  @override
  String get backupLarge => 'Backup size cannot exceed 32 MiB.';

  @override
  String get backupLocked =>
      'Wrong password or damaged file. Check the password and backup.';

  @override
  String get backupEmpty => 'Add a subscription or server first.';

  @override
  String get backupMissing =>
      'A subscription link could not be read. No partial backup was saved.';

  @override
  String get backupChanged =>
      'Data changed during the review. Open the preview again.';

  @override
  String get backupActive => 'Disconnect VPN and proxy, then try again.';

  @override
  String get backupStorage =>
      'Could not read or save data. Check storage access and available space.';

  @override
  String get backupReset => 'Reset settings';

  @override
  String get backupResetHint =>
      'Restore the default appearance, connection settings and latency tests.';

  @override
  String backupResetCount(int count) {
    return 'App preferences ($count), including subscription overrides, will be reset. Fallback links, latency results and custom proxy passwords will be removed.';
  }

  @override
  String get backupResetKeep =>
      'Language, subscriptions, profiles, servers, labels, favorites, folders, rules, saved themes and device ID will be kept. System startup, permissions, notifications and log settings will stay as they are.';

  @override
  String get backupResetDone => 'Default settings restored.';

  @override
  String get backupDefaults => 'Default settings are already in use.';

  @override
  String get styleAmoled => 'AMOLED black';

  @override
  String get styleAmoledNote =>
      'Hides the background artwork in dark mode. Your scene and effects stay saved with the theme.';

  @override
  String get styleDynamic => 'Android wallpaper colors';

  @override
  String get styleHoliday => 'Festive lights';

  @override
  String get stylePower => 'Connection button';

  @override
  String get stylePowerClassic => 'Classic';

  @override
  String get stylePowerSmall => 'Compact';

  @override
  String get styleOnePage => 'Servers on home screen';

  @override
  String get stylePin => 'Pin connection and subscription';

  @override
  String get stylePinHint =>
      'Only the list scrolls. On short screens the connection panel can scroll separately.';

  @override
  String get styleIcon => 'App icon';

  @override
  String get styleIconNote =>
      'Launcher updates may take a few seconds. Some devices may require adding the shortcut to your home screen again.';

  @override
  String get styleIconBase => 'Classic';

  @override
  String get styleIconAurora => 'Amethyst';

  @override
  String get styleIconMint => 'Mint';

  @override
  String get providerDisabledAlerts =>
      'Results appear in the app. To receive notifications, allow them in Android settings.';

  @override
  String get providerOnStart => 'Refresh on startup';

  @override
  String get expiryReminderSetting => 'Remind me when subscriptions expire';

  @override
  String get expiryReminderHint =>
      'About three days before the saved expiry date, Android shows a reminder without the provider name or address. It works offline and delivery time depends on your phone settings.';

  @override
  String get providerNotice => 'Notify when subscriptions refresh';

  @override
  String get providerTestStart => 'Test latency on startup';

  @override
  String get providerTestRefresh => 'Test latency after refresh';

  @override
  String get providerTestHelp =>
      'Tests send requests and use data. They only run on the phone with the app open and VPN off. Tap the test button to stop.';

  @override
  String providerRefreshDone(int count) {
    return 'Subscriptions updated · $count';
  }

  @override
  String get providerNewDefaults => 'For new subscriptions';

  @override
  String get providerNewHelp =>
      'Existing subscriptions keep their own values. You can change them in each subscription’s settings.';

  @override
  String get providerAllowCopies => 'Allow duplicate subscriptions';

  @override
  String get providerCopiesHelp =>
      'When disabled, importing the same URL refreshes the existing subscription. Copies refresh independently.';

  @override
  String get providerSort => 'Default server order';

  @override
  String get providerPerRow => 'Individual subscription settings';

  @override
  String get providerReminder => 'Subscription updates';

  @override
  String get combinedMode => 'VPN and proxy';

  @override
  String get combinedHint =>
      'VPN covers selected apps. Local ports accept authenticated connections on this device. Sharing is a separate action.';

  @override
  String get httpEnabled => 'Separate HTTP port';

  @override
  String get manualAccess => 'Custom username and password';

  @override
  String get manualHint =>
      'Use 3 to 48 letters A–Z, digits, dots, hyphens or underscores for the username. Use 12 to 96 printable ASCII characters without spaces for the password.';

  @override
  String get autoAccess => 'New credentials for every session';

  @override
  String get proxyUsername => 'Proxy username';

  @override
  String get proxyPasscode => 'Proxy password';

  @override
  String get proxyChangeAuth => 'Change username and password';

  @override
  String get dnsFromProfile => 'Use DNS from JSON';

  @override
  String get dnsFromProfileHint =>
      'Applies with provider rules. Turn this off to keep provider routing while using DNS from this section.';

  @override
  String get dnsEndpoint => 'Resolve the server address with Xray';

  @override
  String get dnsEndpointHint =>
      'Automatic in VPN and TUN modes. Server names use direct DNS to avoid a routing loop.';

  @override
  String get dnsLoopback => 'Local DNS on this phone';

  @override
  String get dnsLoopbackHint =>
      'With VPN connected, apps on this device can send DNS requests over TCP and UDP to 127.0.0.1. Choose an available port from 1024 to 65535.';

  @override
  String get dnsListenPort => 'Local DNS port';

  @override
  String get coreIdle => 'Connection idle timeout, s';

  @override
  String get coreIdleHint =>
      'From 30 to 3600 seconds without data. Leave empty to use the Xray default. Applies on next connection.';

  @override
  String get tunnelMemory => 'Show core memory on home screen';

  @override
  String tunnelMemoryValue(int value) {
    return 'Core · $value MiB';
  }

  @override
  String get pingDisplay => 'Result display';

  @override
  String get pingDigits => 'Time';

  @override
  String get pingBars => 'Bars';

  @override
  String get pingCombined => 'Bars and time';

  @override
  String get pingDot => 'Dot';

  @override
  String get pingAddress => 'Custom test URL';

  @override
  String get pingAddressHint =>
      'Use a small HTTPS resource without parameters or personal data. A 2xx response up to 64 KiB with no redirects counts as a success.';

  @override
  String get pingExact => 'Custom timeout in seconds (1–20)';

  @override
  String get androidDnsAutomatic =>
      'Automatic · Android resolves VPN server addresses';

  @override
  String get androidDnsResetHint =>
      'Clear the direct DNS field and save to restore automatic selection.';

  @override
  String fillProfiles(int count) {
    return 'Add missing JSON ($count)';
  }

  @override
  String get fillExplanation =>
      'Original links are kept. Automatic server groups appear as a separate option. Select a profile and reconnect to use it.';

  @override
  String get formatChange =>
      'The provider changed the format and server list. Your saved links were kept.';

  @override
  String get reviewFormat => 'Check the response before refreshing manually.';

  @override
  String get inspectSubscription => 'Check without saving';

  @override
  String get inspectNote =>
      'Uses your current settings to fetch the subscription. Saved servers and rules stay unchanged.';

  @override
  String inspectStored(Object profiles, Object rules, Object total) {
    return 'On device • Servers $total · JSON $profiles · Rules $rules';
  }

  @override
  String inspectResponse(Object profiles, Object rules, Object total) {
    return 'Panel response • Servers $total · JSON $profiles · Rules $rules';
  }

  @override
  String inspectSupplement(Object count) {
    return 'Additional request • $count JSON';
  }

  @override
  String get inspectNotFound =>
      'No JSON profiles in the additional response. Ask your provider to check the subscription URL and format for PVPNASS.';

  @override
  String get inspectLinks =>
      'Only links were received. Ask your provider for an Xray JSON subscription to get their routing rules.';

  @override
  String inspectMetadata(Object hwid, Object refill) {
    return 'Active HWID in response — $hwid. Traffic reset date — $refill.';
  }

  @override
  String get inspectYes => 'present';

  @override
  String get inspectNo => 'absent';

  @override
  String inspectFormat(Object format) {
    return 'Primary response • $format';
  }

  @override
  String get inspectPlain => 'Link list';

  @override
  String get inspectRulesDisabled =>
      'JSON rules are disabled in routing settings.';

  @override
  String get inspectChange =>
      'To apply the new profiles, tap Refresh and reconnect.';

  @override
  String get androidAppsNoMatches =>
      'No apps found. Change your search or show system apps.';

  @override
  String get androidAppsUnavailable =>
      'Could not load the app list. Try refreshing it or go back to keep your settings.';

  @override
  String get androidAppsMissing =>
      'Android did not return some selected packages. Refresh the list or uncheck them to remove them from this rule.';

  @override
  String get swapQueued => 'Waiting to switch servers';

  @override
  String get swapInvalid =>
      'Profile validation failed. The current connection is unchanged.';

  @override
  String get preparedJson => 'Configuration for Xray';

  @override
  String get generatedFromLink =>
      'The provider sent a link. DNS and routes come from your app settings.';

  @override
  String get preparedJsonInfo =>
      'Preview for the next connection. The app supplies inbounds and service settings.';

  @override
  String get previewPorts =>
      'Example ports. The app picks available ports at connection time.';

  @override
  String get damagedRefresh =>
      'Some entries are invalid. Your previous subscription was kept.';

  @override
  String invalidEntries(Object positions) {
    return 'Check entries numbered $positions.';
  }

  @override
  String get damagedAction =>
      'Check the format with your provider, then refresh again.';

  @override
  String get partialProfile => 'Some entries were skipped.';

  @override
  String importAccepted(int accepted, int rejected) {
    return '$accepted servers saved, $rejected entries skipped.';
  }

  @override
  String get previewFailed =>
      'Could not prepare the profile. Check routing settings and JSON format.';

  @override
  String scalePercent(int value) {
    return 'Text size · $value%';
  }

  @override
  String sampleTransfer(String unit) {
    return 'Speed ↓ 2456  ↑ 310 $unit';
  }

  @override
  String get folderVisibility => 'Server folders';

  @override
  String get moveTabUp => 'Move up';

  @override
  String get moveTabDown => 'Move down';

  @override
  String get orderTabsAction => 'Reorder';

  @override
  String get dayStartAt => 'Light from';

  @override
  String get nightStartAt => 'Dark from';

  @override
  String get differentTime => 'Choose different times for light and dark mode';

  @override
  String get sampleScale => 'Text preview';

  @override
  String get smallerText => 'Decrease text size';

  @override
  String get largerText => 'Increase text size';

  @override
  String get settingsStyleTitle => 'Interface';

  @override
  String get tipWallpaper =>
      'The app takes its accent color from your wallpaper. Changing your wallpaper can change the accent too.';

  @override
  String get tipHaptic =>
      'Your phone vibrates lightly when you press key controls. Turn this off if the feedback distracts you.';

  @override
  String get tipFolders =>
      'Choose the folders shown above the server list and arrange them in a convenient order. This leaves your servers intact.';

  @override
  String get tipFilter =>
      'Hide servers that do not match your filters. The current connection stays active.';

  @override
  String get tipSwipeFolders =>
      'Swipe left or right across the server list to switch folders.';

  @override
  String get tipPowerSize =>
      'The smaller power button leaves more room for connection details and the server list.';

  @override
  String get tipExpanded =>
      'Keep the subscription summary open to see the quota and expiration date when the provider supplies them.';

  @override
  String get tipInline =>
      'Tap a subscription to collapse its list or tap a flag or server name to select a server. Tap the lightning bolt or response time on the right to measure latency.';

  @override
  String get tipGlass =>
      'Higher quality uses more graphics power. Lower the quality or use automatic adjustment if scrolling slows down.';

  @override
  String get tipMotion =>
      'Smooth transitions when you open a panel or change screens. Turn this off to reduce motion.';

  @override
  String get tipAndroidMode =>
      'VPN routes selected apps through the tunnel. In proxy-only mode, only apps you configure to use the proxy send traffic through it.';

  @override
  String get tipWindowsMode =>
      'The system proxy works with apps that follow system settings. Use TUN to route other apps or choose ports to configure each app yourself.';

  @override
  String get tipSocks =>
      'Enable a local SOCKS5 proxy on this device. Enter its address, port and password in the app that needs it.';

  @override
  String get tipHttp =>
      'Enable a separate HTTP port for apps that only support HTTP proxies. You can give it a different password.';

  @override
  String get tipSocksPort =>
      'Apps use this port to reach the SOCKS5 proxy. Choose an available port different from the HTTP port.';

  @override
  String get tipHttpPort =>
      'Enter this port in apps that support HTTP proxies. Use an available port different from the SOCKS5 port.';

  @override
  String get tipAutoConnect =>
      'The app will try to connect when it opens. Check which server will be used before turning this on.';

  @override
  String get tipStartChoice =>
      'Keep the last server or pick a random or fast server in the selected subscription at startup. The fastest option keeps your current server if no recent result is available.';

  @override
  String get tipConfirmSwitch =>
      'The app will ask before switching an active server. Traffic can go directly while the connection changes.';

  @override
  String get tipRestoreSwitch =>
      'If the new server fails to start, the app will try to reconnect to the previous one. That attempt may also fail.';

  @override
  String get tipMtu =>
      'This limits the packet size in the tunnel. If some pages fail to load, try automatic selection or a smaller value.';

  @override
  String get tipMetered =>
      'Android will tell apps that data is limited. Some apps may sync less often in the background.';

  @override
  String get tipStartup =>
      'Open the app when you sign in to Windows. Turn on automatic connection separately if you want to connect then.';

  @override
  String get tipTray =>
      'Keep the connection running and hide the window in the system tray. Select the app icon to bring it back.';

  @override
  String get tipRegisterLinks =>
      'Let Windows open PVPNASS links in this app. Check the source of each link before importing.';

  @override
  String get tipHelper =>
      'TUN on Windows requires a system service. Windows will ask for administrator approval during installation.';

  @override
  String get tipPingMethod =>
      'GET and HEAD check a site through the server. TCP and ICMP test the server itself and cannot tell whether sites will load.';

  @override
  String get tipAndroidPingMethod =>
      'GET and HEAD check a site through the server, while TCP and ICMP test the server itself. An HTTP estimate (≈) shows the GET time divided by 3.3.';

  @override
  String get tipPingService =>
      'Choose a site to use when comparing servers. If the site is unavailable, the test may fail even on a working server.';

  @override
  String get tipPingMode =>
      'Choose when to open a new connection during the test. Reusing an existing connection measures latency without startup time.';

  @override
  String get tipPingSamples =>
      'Multiple samples smooth out spikes in latency. More requests take longer and use more data.';

  @override
  String get tipPingTimeout =>
      'This is the time allowed for all samples on one server. Too little time can make slow servers appear unavailable.';

  @override
  String get tipPingDisplay =>
      'Choose how the list shows latency and availability. This leaves the test method unchanged.';

  @override
  String get tipPingTime =>
      'Show when a result was measured so you can spot older tests.';

  @override
  String get tipActiveCheck =>
      'Add a button to check one site through the active connection. Pressing it sends a request and uses data.';

  @override
  String get tipProfileRules =>
      'Rules in the profile JSON decide which sites use the VPN, connect directly or are blocked. Use them if your provider set up your routes.';

  @override
  String get tipLocalRules =>
      'Use your rules for matching traffic. You can turn them off temporarily without deleting them.';

  @override
  String get tipDefaultDirect =>
      'With your rules active, unmatched connections will bypass the VPN. Add the sites that need the proxy before enabling this.';

  @override
  String get tipSelectors =>
      'Choose which sites to proxy, connect to directly or block. A wrong rule can send traffic outside the VPN.';

  @override
  String get tipBlockAds =>
      'Block known advertising domains from the GeoSite list. Some sites may stop working correctly.';

  @override
  String get tipBlockUdp =>
      'Block UDP except DNS on port 53, even with subscription rules. Calls, video and games may stop working.';

  @override
  String get tipRouteOnly =>
      'Xray uses the detected site name for routing while keeping its original IP. Turning this off may change the destination address.';

  @override
  String get tipResolveRoutes =>
      'Choose when to look up a site’s IP for matching rules. Extra DNS requests may slow page loading.';

  @override
  String get tipDefaultRoutes =>
      'Choose which destinations may connect directly when using app rules. Direct traffic bypasses the VPN.';

  @override
  String get tipLan =>
      'Choose how to reach your home or work network. Direct access bypasses the proxy and can help you reach a printer or router.';

  @override
  String get tipDirectProcesses =>
      'Enter one Windows process name per line. Its connections will bypass the VPN.';

  @override
  String get tipServerIp =>
      'Xray will try the preferred address type first when looking up a server name. Keep the automatic setting if you are unsure which type your network supports.';

  @override
  String get tipResolveServer =>
      'Xray will look up the server address using direct DNS. Try this if your device has trouble resolving the server name.';

  @override
  String get tipDnsPort =>
      'Apps will send DNS requests to this local port. Choose an available number different from the proxy ports.';

  @override
  String get tipDnsQuery =>
      'Choose which address types to request from DNS. Using only one type may make some sites unreachable.';

  @override
  String get tipDnsPresets =>
      'Replace the VPN DNS list with the selected preset. Plain UDP leaves DNS queries unencrypted.';

  @override
  String get tipDirectDns =>
      'This DNS server handles direct lookups, including the VPN server address. Choose a service you trust.';

  @override
  String get tipRemoteDns =>
      'Enter one DNS server for the tunnel per line. Sites may fail to load by name if these servers are unreachable.';

  @override
  String get tipWidget =>
      'The widget opens your chosen screen without connecting. The button on the right stops VPN or proxy when the phone is unlocked, and Android manages always-on VPN.';

  @override
  String get tipNotificationServer =>
      'Show the server name in the notification. Turn this off to keep it off the lock screen.';

  @override
  String get tipNotificationSpeed =>
      'See current download and upload rates in the notification. This lets you check activity without opening the app.';

  @override
  String get tipSpeedIcon =>
      'See the combined transfer rate on the status bar icon. The digits may be hard to read on small screens.';

  @override
  String get tipNotificationDelay =>
      'See the last measured latency in the notification. Turning this on does not start a new test.';

  @override
  String get tipNotificationSwitch =>
      'Add a server switch action to the notification. Switching may briefly interrupt your connection.';

  @override
  String get tipBoot =>
      'After a reboot, the app will try to restore the VPN. Android must allow background activity.';

  @override
  String get tipInterval =>
      'The app checks for changes and updates the server list automatically. More frequent checks use more data.';

  @override
  String get tipTimeout =>
      'Choose how long to wait for a subscription download, in seconds. Allow more time on slow networks.';

  @override
  String get tipRefreshStart =>
      'Check the server list when the app opens. This uses data even when the VPN is off.';

  @override
  String get tipSubscriptionNotices =>
      'See the outcome of background subscription updates so you can spot changes or download failures.';

  @override
  String get tipTestStart =>
      'Test server latency when the app opens if the VPN is off. This uses data.';

  @override
  String get tipTestRefresh =>
      'Test server latency after a refresh when the VPN is off. This uses data.';

  @override
  String get tipSort =>
      'Sort by name, latency or provider order. Reordering the list keeps your current server selected.';

  @override
  String get tipHwid =>
      'Share a device identifier with the subscription provider. Some providers reject requests without it.';

  @override
  String get tipAgent =>
      'This identifies the app in subscription requests. Change it only as directed by your provider to get the right list format.';

  @override
  String get tipIdle =>
      'Xray closes idle connections after this many seconds. Very short limits may interrupt apps.';

  @override
  String get tipMemory =>
      'See how much memory the running core uses. This can help you spot changes during a session.';

  @override
  String get tipPort =>
      'Windows will use this local proxy port. Enter zero to let the app choose an available port.';

  @override
  String get tipFragment =>
      'Xray splits the start of a secure connection into parts on supported servers. If connections get worse, turn this off and reconnect.';

  @override
  String get tipFragmentBytes =>
      'Enter the fragment size as a number or range. Very small pieces may slow down connections.';

  @override
  String get tipFragmentDelay =>
      'Set the pause between fragments in milliseconds. A longer pause increases connection time.';

  @override
  String get tipMux =>
      'Share one connection between multiple streams on supported servers. If downloads slow down, turn this off and reconnect.';

  @override
  String get tipMuxTcp =>
      'Limit how many TCP streams share a connection. Under heavy load they can slow each other down.';

  @override
  String get tipMuxUdp =>
      'Group UDP streams with TCP, use a separate connection or leave UDP ungrouped. If calls break up, try leaving UDP ungrouped.';

  @override
  String get tipMuxUdpLimit =>
      'Limit how many UDP streams share one connection. If it drops, all streams on it are affected.';

  @override
  String get tipMuxQuic =>
      'Choose how to handle UDP on port 443, often used by browsers. Blocking it can slow down or interrupt page loads.';

  @override
  String get tipLog =>
      'Detailed logs help diagnose failures but may contain addresses. Restore the normal level after troubleshooting.';

  @override
  String get settingsNetworkGroup => 'Network and testing';

  @override
  String get tipAdvancedNetwork =>
      'Adjust latency tests, routing rules and DNS. Changes to network rules take effect on the next connection.';

  @override
  String get tipOkHttp =>
      'Try HTTP/1.1 if direct downloads fail. When the VPN is on, requests use the active profile.';

  @override
  String get tipAndroidApps =>
      'Choose which apps use the VPN. Apps outside its coverage can send data directly.';

  @override
  String get tipAndroidAppsMode =>
      'Route all apps, only selected apps or everything except the selected apps through the VPN. Check the mode before saving.';

  @override
  String get tipAndroidSystem =>
      'Include Android system apps in the list. Changing their routes can affect phone services.';

  @override
  String get tipNativeLimits =>
      'Limit core memory and open connections on a busy phone. Low limits may slow down the connection.';

  @override
  String get tipMemoryLimit =>
      'The core will try to stay within this memory budget. It can exceed the limit, and low values can slow it down.';

  @override
  String get tipFlowLimit =>
      'New connections of this type may be rejected when the limit is reached. Enter zero to remove the limit.';

  @override
  String get tipScreenStop =>
      'When you lock the screen, the VPN disconnects and traffic may go directly. Reconnect manually after unlocking.';

  @override
  String get tipTile =>
      'Use the Quick Settings tile to control the VPN without opening the app. If Android does not add it, drag it into place in the Quick Settings editor.';

  @override
  String get tipTileDetails =>
      'Show the server name and connection state in Quick Settings. Turn this off to keep them private.';

  @override
  String get tipPinWidget =>
      'Place VPN controls on the home screen. If the launcher shows no prompt, use its widget menu to add the widget.';

  @override
  String get tipAutomation =>
      'Allow Tasker to connect and disconnect the VPN without confirmation. Command links include a secret key, so keep them private.';

  @override
  String get tipSeparateAuth =>
      'Use separate credentials for SOCKS5 and HTTP. The app creates a password automatically for ports without custom credentials.';

  @override
  String get tipManualAuth =>
      'Choose your own proxy username and password. Avoid reusing a password from another account.';

  @override
  String get tipProxyUser =>
      'Enter this username in the app that uses the proxy. The username must match the one saved here.';

  @override
  String get tipProxyPassword =>
      'Apps will need this password to use the proxy. Use the generator to create a new password.';

  @override
  String get tipSchedule =>
      'See when your subscriptions are due and which retries are pending. Refresh selected subscriptions now if needed.';

  @override
  String get tipRefreshBackground =>
      'Allow Android to check subscriptions while the app is closed. Power restrictions can delay checks.';

  @override
  String get tipDensity =>
      'Change row height to show more servers or make them easier to tap.';

  @override
  String get tipSeason =>
      'Follow the calendar or keep a favorite scene all year. Turn scenes off to use only your base theme.';

  @override
  String get tipSeasonLevel =>
      'Choose how much detail to show in the scene. Lower it if scrolling slows down.';

  @override
  String get tipSeasonMotion =>
      'Let elements in the scene move. Turn this off or reduce motion in system settings for a still background.';

  @override
  String get tipRecord =>
      'Choose which events the app records. Detailed logs may include addresses, so review them before sharing.';

  @override
  String get tipRetention =>
      'Choose how long to keep event history. If you shorten the period, older records are deleted after confirmation.';

  @override
  String get tipFallback =>
      'If a download fails temporarily, the app can retry at another address. Use an address provided by your subscription service.';

  @override
  String get tipOrder =>
      'Move the subscription in the list. Your current server and connection stay the same.';

  @override
  String get tipHiddenHome =>
      'Hide this subscription’s summary and inline list. Its servers remain available in the full list.';

  @override
  String get tipSelectorEnabled =>
      'Enable or pause this group without losing its addresses or action. Group order matters when multiple rules match.';

  @override
  String get tipSelectorName =>
      'Name the group so you can find it among other rules. Its name is only for display.';

  @override
  String get tipSelectorAction =>
      'Choose what to do with addresses in this group. A direct connection sends traffic outside the VPN.';

  @override
  String get tipSelectorTarget =>
      'Use the selected server for these destinations. Review this rule if that server disappears from the subscription.';

  @override
  String get tipSelectorSites =>
      'Enter one site, IP or category per line. Test a sample address before connecting.';

  @override
  String get tipSelectorProfile =>
      'Choose a rule set for this subscription. Profile rules take priority when JSON routing is enabled.';

  @override
  String get tipProxyPeer =>
      'Enter a trusted device’s IPv4 address to grant access for 15 minutes. Use a protected network because the proxy password travels unencrypted.';

  @override
  String get tipGateway =>
      'Find the gateway in Wi-Fi details on the other device. A wrong address can prevent hotspot access.';

  @override
  String get tipRouteUpdate =>
      'Save a copy to try new rules first. Replacing the set affects subscriptions that use it.';

  @override
  String get tipPreferences =>
      'Save interface and test preferences or move them to another device. This file excludes subscriptions and server addresses.';

  @override
  String get tipLockedProfile =>
      'Disconnect before editing or removing this profile.';

  @override
  String get tipBusyPing =>
      'Testing will be available when the current test or refresh finishes.';

  @override
  String optionHelpTitle(String title) {
    return 'Help with $title';
  }

  @override
  String get connectionRetry => 'Retry';

  @override
  String get connectionFix => 'Fix';

  @override
  String get androidPreviousUnsupported =>
      'The previous server uses unsupported settings. Retry with the selected server.';

  @override
  String get androidRecentResults =>
      'The app uses results from the last 5 minutes.';

  @override
  String get settingsSystemTitle => 'System';

  @override
  String get alertLatency => 'Show last measured latency';

  @override
  String get alertSwitch => 'Show switch server button';

  @override
  String get shortcutTarget => 'When the widget is tapped';

  @override
  String get widgetName => 'PVPNASS widget';

  @override
  String get alertSample => 'Notification preview';

  @override
  String get gestureLegend =>
      'Swipe right to check latency. Hold a server to open its menu.';

  @override
  String get swapBusy => 'Wait for the current operation to finish';

  @override
  String get swapNow => 'Switch server';

  @override
  String get swapAsk => 'Ask before switching servers';

  @override
  String get swapHint =>
      'Switching briefly disconnects the VPN. Traffic may use the direct connection during this interval.';

  @override
  String get swapRestore => 'Return to the previous server if startup fails';

  @override
  String get swapReturned =>
      'The new server failed to start. Your previous connection was restored.';

  @override
  String get swapError =>
      'The switch did not finish. Check your connection status.';

  @override
  String get swapBad =>
      'This profile is unavailable. Your current connection was kept.';

  @override
  String get adFilter => 'Block ad domains with GeoSite';

  @override
  String get resolverMode => 'Resolve IP addresses for routing';

  @override
  String get resolverAuto => 'Automatic';

  @override
  String get resolverNone => 'Domain only';

  @override
  String get resolverMiss => 'If no match';

  @override
  String get resolverDemand => 'On demand';

  @override
  String get meteredVpn => 'Mark VPN as a metered network';

  @override
  String get mobileMtu => 'Tunnel packet size (MTU)';

  @override
  String get systemInstaller => 'Android installer';

  @override
  String get useInstaller => 'Open installer';

  @override
  String get installFallback =>
      'Android could not start the installation. Open the verified file in the system installer? No new download is needed.';

  @override
  String get forgetSub => 'Remove subscription';

  @override
  String get pickRemoval => 'Which subscription do you want to remove?';

  @override
  String get forgetWarning =>
      'This removes the subscription and its servers from this device. You’ll need the link to add it again. Your plan with the provider stays active.';

  @override
  String get forgetActive =>
      'Disconnect from this subscription’s server first.';

  @override
  String get forgetDone => 'Subscription removed from this device';

  @override
  String get chooseSub => 'Choose a subscription';

  @override
  String get subDetails => 'Subscription details';

  @override
  String get subAdd => 'Add subscription';

  @override
  String get subCurrent => 'Selected';

  @override
  String get subKeep => 'Keep';

  @override
  String get subGone =>
      'The list of subscriptions has changed. Reopen the menu.';

  @override
  String subNumber(String number) {
    return 'Subscription #$number';
  }

  @override
  String get releaseHistory => 'What’s new';

  @override
  String get releaseNew => 'New';

  @override
  String get releaseBetter => 'Improvements';

  @override
  String get releaseFixes => 'Fixes';

  @override
  String releaseTag(String version) {
    return 'v$version';
  }

  @override
  String releaseHash(String checksum) {
    return 'SHA-256\n$checksum';
  }

  @override
  String releaseTo(String version) {
    return 'Update to v$version';
  }

  @override
  String get releaseDetails => 'File and verification';

  @override
  String releaseLimited(String time) {
    return 'GitHub temporarily limited requests. Try again after $time.';
  }

  @override
  String get pingNetworkChanged => 'Network changed. Start a new latency test.';

  @override
  String get welcomeLink => 'Subscription link';

  @override
  String get welcomeContinue => 'Continue';

  @override
  String get welcomeDescription =>
      'Paste your provider’s link or use a QR code.';

  @override
  String get releaseCheckFile => 'Verifying file…';

  @override
  String get saveRelease => 'Update';

  @override
  String get releaseBusy =>
      'Disconnect the VPN in PVPNASS and try updating again.';

  @override
  String get releaseDownloadFailed =>
      'Could not download the update. Check your connection and free space.';

  @override
  String get releaseInstallFailed =>
      'Installation did not finish. Check installation permissions or download the file from GitHub.';

  @override
  String get releaseWindowsHint =>
      'After verifying SHA-256, PVPNASS will close, update and reopen. The ZIP edition opens the setup wizard.';

  @override
  String get releaseMismatch =>
      'The file could not be verified and was not saved.';

  @override
  String get releaseFetching => 'Downloading update…';

  @override
  String get releaseVerified => 'File verified. Waiting for the installer…';

  @override
  String get themePackIn => 'Import theme';

  @override
  String get themePackOut => 'Export theme';

  @override
  String get themePackInfo =>
      'The file includes the design and selected images. If you use separate day and night themes, both are saved. Review the preview after importing.';

  @override
  String get themePackError =>
      'Could not open this PVPNASS theme. Check its format and file size.';

  @override
  String get themeDayCycle => 'Day and night';

  @override
  String get selExamples =>
      'Examples include example.org, *.example.net, 192.0.2.0/24, geosite:youtube, geoip:ru';

  @override
  String get scEmerald => 'Emerald';

  @override
  String get scBusiness => 'Business';

  @override
  String get scDawn => 'Dawn';

  @override
  String get scTitan => 'Titanium';

  @override
  String get scTerminal => 'Terminal';

  @override
  String get scObsidian => 'Obsidian';

  @override
  String get scGlass => 'Liquid glass';

  @override
  String get scSilk => 'Midnight silk';

  @override
  String get scGold => 'Golden silk';

  @override
  String get scSapphire => 'Sapphire silk';

  @override
  String get scTeal => 'Teal aura';

  @override
  String get scEsports => 'Esports';

  @override
  String get scAlps => 'Alps';

  @override
  String get scFrost => 'Winter tale';

  @override
  String get scHoliday => 'New Year';

  @override
  String get scForestLake => 'Forest lake';

  @override
  String get scFuji => 'Fuji';

  @override
  String get scDolphin => 'Dolphins';

  @override
  String get scKitten => 'Fluffy cat';

  @override
  String get scDog => 'Puppy';

  @override
  String get scOwl => 'Owl';

  @override
  String get scEyes => 'Cat eyes';

  @override
  String get scCloud => 'Light glass';

  @override
  String get studioDynamic => 'Scene button';

  @override
  String get studioDay => 'Day';

  @override
  String get studioNight => 'Night';

  @override
  String get studioCustom => 'Custom files';

  @override
  String get studioView => 'Full screen';

  @override
  String get studioPhase => 'Change state';

  @override
  String get selTitle => 'Selectors';

  @override
  String get selProfiles => 'Routing profiles';

  @override
  String get selSaveSet => 'Save current rules as a profile';

  @override
  String get selSavedSets => 'Saved on this device';

  @override
  String get selSetName => 'Profile name';

  @override
  String get selOverwrite => 'Overwrite the saved profile?';

  @override
  String get selSetSaved => 'Profile saved';

  @override
  String get selSetLimit =>
      'Save up to 12 profiles, 4 MB in total. Replace an existing profile or delete one.';

  @override
  String get selFileScope =>
      'The file includes site and IP lists, actions, order and enabled states. Profile names, group names and server details stay on this device. Choose separate servers again on import.';

  @override
  String get selFileInvalid =>
      'Choose a PVPNASS routing file up to 1 MB with 1–24 valid groups.';

  @override
  String get selFileError => 'Could not read or save the routing file.';

  @override
  String get selFileReview => 'Review imported rules';

  @override
  String selGroupNumber(int number) {
    return 'Group $number';
  }

  @override
  String get selBind =>
      'Choose a server for each separate route, including disabled groups.';

  @override
  String get selApply => 'Apply rules';

  @override
  String get selReplace => 'Replace the current rules?';

  @override
  String get selReplaceHint =>
      'All current groups will be replaced, including disabled ones. Saved profiles stay intact. Direct routes bypass the VPN. The new rules apply on the next connection unless the server uses JSON rules.';

  @override
  String get selApplied => 'Rules saved for the next connection';

  @override
  String get selOutdated =>
      'Rules or servers changed. Reopen routing profiles and check your selections.';

  @override
  String get selAction => 'Action for matching addresses';

  @override
  String get selPrimary => 'Use the main VPN server';

  @override
  String get selDirect => 'Connect directly';

  @override
  String get selBlock => 'Block';

  @override
  String get selServer => 'Use a separate server';

  @override
  String get selDirectHint =>
      'Matching connections bypass the VPN. DNS settings stay the same.';

  @override
  String get selNew => 'Create selector';

  @override
  String get selName => 'Group name';

  @override
  String get selHint =>
      'Rules for sites and IPs apply on the next connection. JSON profile rules take priority. A separate server requires an individual link without balancing.';

  @override
  String get selDest => 'Group server';

  @override
  String get selSites => 'Sites, domains, IPs and subnets';

  @override
  String get selMissing => 'Server missing. Pick another or disable the group.';

  @override
  String get selOrder => 'First matching rule wins.';

  @override
  String get selRuleTest => 'Check rules';

  @override
  String get selRuleHint =>
      'Enter a domain or IP to check these groups offline. The preview skips DNS lookups, app exclusions and ad filters.';

  @override
  String get selCore => 'The core evaluates geographic rules';

  @override
  String get selNone => 'No matching selectors';

  @override
  String get selUp => 'Move up';

  @override
  String get selDown => 'Move down';

  @override
  String get selPaste => 'Paste list';

  @override
  String get selAi => 'AI services';

  @override
  String get selVideo => 'Video';

  @override
  String get selGames => 'Games';

  @override
  String get selMusic => 'Music';

  @override
  String get selUnavailable => 'No individual server links available';

  @override
  String get selCheck => 'Check';

  @override
  String get selDormant =>
      'JSON rules are active for this server. Selectors will not apply.';

  @override
  String get studioGallery => 'Themes';

  @override
  String get studioMine => 'Mine';

  @override
  String get studioStyle => 'Style';

  @override
  String get studioScreen => 'Screen';

  @override
  String get studioPalette => 'Colors';

  @override
  String get studioSearch => 'Find themes';

  @override
  String get studioButtons => 'Buttons';

  @override
  String get previewOff => 'Off';

  @override
  String get previewBusy => 'Starting';

  @override
  String get previewOn => 'On';

  @override
  String get studioLive => 'Preview';

  @override
  String get studioGlass => 'Glass';

  @override
  String get studioMinimal => 'Minimal';

  @override
  String get studioSolid => 'Solid';

  @override
  String get studioButtonSize => 'VPN button size';

  @override
  String get studioTimer => 'Timer style';

  @override
  String get studioThin => 'Thin';

  @override
  String get studioDigital => 'Digital';

  @override
  String get studioHeart => 'Heart';

  @override
  String get studioSwitch => 'Lever';

  @override
  String get studioTorch => 'Torch';

  @override
  String get studioDuck => 'Duck';

  @override
  String get studioGhost => 'Ghost';

  @override
  String get studioPanda => 'Panda';

  @override
  String get studioCat => 'Peach';

  @override
  String get studioSignal => 'Connected color';

  @override
  String get studioStatus => 'Status color';

  @override
  String get studioPanel => 'Card style';

  @override
  String get studioRounding => 'Corner radius';

  @override
  String get studioOpacity => 'Glass transparency';

  @override
  String get studioBorder => 'Outline';

  @override
  String get studioSquare => 'Sharp';

  @override
  String get studioRound => 'Round';

  @override
  String get studioBlur => 'Reduced blur';

  @override
  String get studioHidden => 'Connection status';

  @override
  String get studioScene => 'Backgrounds';

  @override
  String get studioFav => 'Favorite themes';

  @override
  String get studioFavEmpty =>
      'Select the star on a theme to add it to your favorites.';

  @override
  String get studioNoMatches =>
      'No matching themes. Try another search or filter.';

  @override
  String get scPolar => 'Snowy owl';

  @override
  String get scTawny => 'Woodland owl';

  @override
  String get scCarbon => 'Scarlet carbon';

  @override
  String get scCarbonGold => 'Gold carbon';

  @override
  String get scAurora => 'Northern lights';

  @override
  String get scKyoto => 'Kyoto';

  @override
  String get scPixel => 'Pixel night';

  @override
  String get scFireflies => 'Fireflies';

  @override
  String get studioBeams => 'Twin lights';

  @override
  String get studioGrin => 'Big grin';

  @override
  String get studioBud => 'Cactus';

  @override
  String get studioSprite => 'Pixel';

  @override
  String get studioBot => 'Robot';

  @override
  String get studioOrbit => 'Astronaut';

  @override
  String get studioGem => 'Crystal';

  @override
  String get studioFox => 'Fox cub';

  @override
  String get studioScenery => 'Scenery';

  @override
  String get studioPals => 'Characters';

  @override
  String get studioLighting => 'Light and colour';

  @override
  String get studioDepth => 'Layer motion';

  @override
  String get studioDepthHint =>
      'Gently shift the background as you touch it or move the pointer';

  @override
  String get scGradient => 'Gradient';

  @override
  String get scMesh => 'Flowing mesh';

  @override
  String get scCosmos => 'Cosmos';

  @override
  String get scSakura => 'Sakura';

  @override
  String get scTide => 'Tide';

  @override
  String get scMountain => 'Mountains';

  @override
  String get scLake => 'Lake';

  @override
  String get scSunset => 'Sunset';

  @override
  String get scSnow => 'Snowfall';

  @override
  String get scMatrix => 'Matrix';

  @override
  String get scForest => 'Misty forest';

  @override
  String get scRiver => 'Mountain river';

  @override
  String get scPines => 'Pine peaks';

  @override
  String get scWinter => 'Winter forest';

  @override
  String get scNeon => 'Neon city';

  @override
  String get scParis => 'Paris';

  @override
  String get scOrbit => 'Earth orbit';

  @override
  String get scTokyo => 'Tokyo at night';

  @override
  String get scDubai => 'Dubai';

  @override
  String get scCity => 'Manhattan';

  @override
  String get scNight => 'Night forest';

  @override
  String get scStars => 'Starry sky';

  @override
  String get scRetro => 'Retro';

  @override
  String get scCyber => 'Cyberpunk';

  @override
  String get scCyberRain => 'Digital rain';

  @override
  String get scLoFi => 'Cozy evening';

  @override
  String get scOcean => 'Ocean';

  @override
  String get scLava => 'Lava';

  @override
  String get scSky => 'Altitude';

  @override
  String get scPink => 'Cotton candy';

  @override
  String get scPortal => 'Portal';

  @override
  String get autoFolder => 'Auto';

  @override
  String get mobileFolder => 'Mobile';

  @override
  String get listDensity => 'Row size';

  @override
  String get listCompact => 'Compact';

  @override
  String get listMedium => 'Medium';

  @override
  String get listRegular => 'Standard';

  @override
  String get listLarge => 'Large';

  @override
  String get sortLayout => 'View and sorting';

  @override
  String get selectFavorites => 'Use the heart to add servers';

  @override
  String get accountLink => 'Manage subscription';

  @override
  String get lanRoute => 'Bypass VPN for local networks';

  @override
  String get batteryPage => 'Battery optimization';

  @override
  String get backgroundWorkTitle => 'Background activity';

  @override
  String get backgroundWorkHint => 'Permissions, battery and service status';

  @override
  String get backgroundWorkHelp =>
      'If VPN disconnects when the screen locks, check whether your phone allows the app to run in the background.';

  @override
  String get backgroundVpn => 'VPN permission';

  @override
  String get backgroundVpnHelp =>
      'When connecting, Android may ask for permission and replace another VPN. Tap here to open VPN settings.';

  @override
  String get backgroundVpnActive => 'Granted for this tunnel';

  @override
  String get backgroundVpnDenied =>
      'The last request was denied or access was revoked. Reconnect to try again.';

  @override
  String get backgroundVpnPending =>
      'Android will check access when you connect';

  @override
  String get backgroundNotificationsHelp =>
      'The notification lets you disconnect from the notification shade. The service can keep running even when the notification is hidden.';

  @override
  String get backgroundNotificationsOff => 'App notifications are off';

  @override
  String get backgroundNotificationsOn => 'Notifications allowed';

  @override
  String get backgroundChannelOff => 'VPN notification channel is off';

  @override
  String get backgroundBatteryHelp =>
      'Battery saving can interrupt VPN while the phone sleeps. Removing limits increases battery use.';

  @override
  String get backgroundOptimized => 'Android battery optimization is on';

  @override
  String get backgroundRestricted => 'Android restricts background activity';

  @override
  String get backgroundExempt => 'Exempt from Android battery optimization';

  @override
  String get backgroundBatteryXiaomi =>
      'On Xiaomi, open Power → Battery details → Battery saver and check No restrictions.';

  @override
  String get backgroundPowerSaving => 'Battery saver is on';

  @override
  String get backgroundAutostart => 'Autostart';

  @override
  String get backgroundAutostartHelp =>
      'Your phone may block the app from starting in the background. To restore VPN after a reboot, also turn on that setting in PVPNASS.';

  @override
  String get backgroundXiaomiStart =>
      'On Xiaomi, look for PVPNASS in Background autostart.';

  @override
  String get backgroundCheckSettings => 'Check in settings';

  @override
  String get backgroundFallback =>
      'PVPNASS app info opened. Check the setting manually.';

  @override
  String get backgroundUnavailable =>
      'Android did not return status information. Refresh or open the setting directly.';

  @override
  String get backgroundLoading => 'Reading Android settings…';

  @override
  String get backgroundDiagnostics => 'VPN diagnostics';

  @override
  String get backgroundSampled => 'Measured at';

  @override
  String get backgroundWifiTitle => 'Suggest switching servers on Wi-Fi';

  @override
  String get backgroundWifiHelp =>
      'When your phone switches from mobile data to Wi-Fi during a VPN session, tap the notification to see the server list. You decide whether to switch.';

  @override
  String get backgroundWifiHint =>
      'Only sends a notification when mobile data changes to Wi-Fi';

  @override
  String get backgroundWifiDenied =>
      'Allow VPN notifications to get suggestions';

  @override
  String get reserveTitle => 'Backup server';

  @override
  String get reserveHelp =>
      'Choose one server from the same subscription for your current VPN. Stopping the VPN or switching manually cancels this choice.';

  @override
  String get reserveDisabled =>
      'Off. Connect a VPN from a subscription with local ports off.';

  @override
  String get reserveOff => 'Off. Choose for this session';

  @override
  String get reserveEmpty => 'This subscription has no other eligible server.';

  @override
  String get reserveWifi => 'Switch on stable Wi-Fi';

  @override
  String get reserveWifiHelp =>
      'The timer starts when Android confirms internet access over Wi-Fi, including an existing connection. Changing or losing the network resets it.';

  @override
  String get reserveDelay => 'Wait on Wi-Fi';

  @override
  String get reserveDelayHelp =>
      'Choose 1 to 20 minutes of continuous Wi-Fi. Android may delay the check while the screen is off.';

  @override
  String get reserveRecovery => 'Switch if Xray fails';

  @override
  String get reserveRecoveryHelp =>
      'Switches after four unsuccessful attempts to restore Xray with a working network. A slow site or a lost signal alone never triggers this.';

  @override
  String get reserveConsent => 'Allow one automatic attempt';

  @override
  String get reserveEffect =>
      'The chosen profile’s rules will apply. If the switch fails, the app will try to restore the working server or keep VPN traffic blocked.';

  @override
  String get reserveDuration =>
      'Permission lasts until the first attempt or until you stop the VPN. Your original selection stays in place for the next connection.';

  @override
  String get reserveArm => 'Allow once';

  @override
  String get reserveCancel => 'Cancel automatic switch';

  @override
  String get reserveFailed => 'Automatic switch failed. Check VPN status.';

  @override
  String get reserveUsedWifi => 'Switched to the backup server on Wi-Fi';

  @override
  String get reserveUsedRecovery => 'Xray started with the backup server';

  @override
  String get reserveWifiOnly => 'This server is for Wi-Fi only.';

  @override
  String get reservePending => 'Automatic switch is pending';

  @override
  String get reserveCheckAction => 'Check for failure now';

  @override
  String get reserveCheckHelp =>
      'Allow one switch if VPN traffic gets no replies and two checks fail. Keep this screen open on Wi-Fi.';

  @override
  String get reserveCheckTitle => 'Allow a check and a switch?';

  @override
  String get reserveCheckConsent =>
      'If the VPN sends data repeatedly without a reply on working Wi-Fi, the app checks two sites over HTTPS through the VPN. If both checks fail on the same route, it automatically tries the selected server once.';

  @override
  String get reserveCheckLimits =>
      'This applies only to the current session. A reply, a network change or leaving the screen cancels the check.';

  @override
  String get reserveCheckConfirm => 'Allow once';

  @override
  String get reserveCheckWaiting =>
      'Keep this screen open. The app watches VPN traffic for up to 12 seconds, then checks two sites if needed.';

  @override
  String get reserveCheckReply => 'Received a reply. Kept the current server.';

  @override
  String get reserveCheckNoTraffic =>
      'Too little outgoing traffic to check. Kept the current server.';

  @override
  String get reserveCheckUnknown =>
      'Could not confirm a failure. Both checks need working Wi-Fi and the same VPN route.';

  @override
  String get reserveCheckCancelled =>
      'Check cancelled. Kept the current server.';

  @override
  String get reserveCheckSwitched =>
      'VPN switched to the reserve server for this session.';

  @override
  String get backgroundExcludedHelp =>
      'Excluded apps connect directly and may go offline while Android blocks connections without a VPN.';

  @override
  String get androidCleanupFailed =>
      'Could not confirm shutdown. Open PVPNASS app info, tap Force stop, then reopen the app.';

  @override
  String get androidOtherVpn =>
      'Check whether another VPN is connected. PVPNASS won’t turn it off automatically.';

  @override
  String get androidSwitchIncompatible =>
      'The connection settings changed. Stop the VPN or proxy manually, then reconnect to apply them.';

  @override
  String get androidSwitchUnconfirmed =>
      'Android did not confirm the server switch. Check the VPN status before trying again.';

  @override
  String get backgroundDiagnosticHelp =>
      'For a website response through this profile, use Check connection on Home. If the button is hidden, enable it under Server latency.';

  @override
  String get backgroundService => 'VPN service';

  @override
  String get backgroundCore => 'Xray core';

  @override
  String get backgroundTunnel => 'TUN interface';

  @override
  String get backgroundNetwork => 'Tunnel network';

  @override
  String get backgroundNotification => 'Notification in Android';

  @override
  String get backgroundRunning => 'Running';

  @override
  String get backgroundStopped => 'Stopped';

  @override
  String get backgroundOpen => 'Open';

  @override
  String get backgroundClosed => 'Closed';

  @override
  String get backgroundReady => 'Selected';

  @override
  String get backgroundWaiting => 'Waiting for network';

  @override
  String get backgroundPosted => 'Posted';

  @override
  String get backgroundNotPosted => 'Not posted';

  @override
  String get backgroundUnknown => 'No data';

  @override
  String get backgroundEvents => 'Events in the last hour';

  @override
  String get backgroundEventsHelp =>
      'Up to 16 events remain here while the app process is running. Links and addresses are never recorded.';

  @override
  String get backgroundLastExit => 'Last app exit reported by Android';

  @override
  String get backgroundStarted => 'Tunnel and Xray started';

  @override
  String get backgroundOffline => 'Network lost or unavailable at startup';

  @override
  String get backgroundRetry => 'Restarting Xray';

  @override
  String get backgroundCoreLost => 'Xray did not respond';

  @override
  String get backgroundTunLost => 'TUN interface lost';

  @override
  String get backgroundRevoked => 'Android revoked VPN access';

  @override
  String get backgroundManualStop => 'VPN stop requested';

  @override
  String get backgroundScreenStop => 'Stopped when the screen locked';

  @override
  String get backgroundRemoved => 'Window removed from recent apps';

  @override
  String get backgroundDestroyed => 'Android stopped the service';

  @override
  String get backgroundNotifyFailed => 'Notification update failed';

  @override
  String get backgroundStartFailed => 'Service failed to start';

  @override
  String get backgroundCheckOk => 'Site responded to a manual check';

  @override
  String get backgroundCheckFailed =>
      'Manual check could not confirm a response';

  @override
  String get backgroundCheckDirect => 'Manual check stopped at a direct route';

  @override
  String get backgroundCheckBlocked => 'Routing rules blocked the manual check';

  @override
  String get backgroundRestoreSkipped => 'Automatic recovery skipped';

  @override
  String get backgroundExitMemory => 'Android reclaimed memory';

  @override
  String get backgroundExitCrash => 'App crash';

  @override
  String get backgroundExitHang => 'App was unresponsive';

  @override
  String get backgroundExitPermission => 'Permissions changed';

  @override
  String get backgroundExitUpdate => 'App update';

  @override
  String get backgroundExitUser => 'User request or app replacement';

  @override
  String get backgroundExitOther => 'Other or unknown reason';

  @override
  String get batteryHelp => 'Open Android battery settings';

  @override
  String get dnsWarning =>
      'Plain UDP does not encrypt queries to the resolver.';

  @override
  String get fontSizeLabel => 'Text size';

  @override
  String get hapticLabel => 'Haptic feedback';

  @override
  String get folderOrder => 'Folder order and visibility';

  @override
  String get swipeFolders => 'Swipe between folders';

  @override
  String get moreNodes => 'Other';

  @override
  String get queryHint => 'Search';

  @override
  String get notifySettings => 'Notifications and startup';

  @override
  String get folderHint =>
      'Swipe the tabs to switch folders. Hold a server to open its menu.';

  @override
  String sourceName(String name) {
    return 'Subscription · $name';
  }

  @override
  String favoriteAdded(String name) {
    return 'Added “$name” to favorites';
  }

  @override
  String favoriteRemoved(String name) {
    return 'Removed “$name” from favorites';
  }

  @override
  String get undoAction => 'Undo';

  @override
  String get logsPreview => 'Log preview';

  @override
  String get logsReview =>
      'Check the text before sharing. Links and keys are masked, but names and addresses may still appear.';

  @override
  String get folderChoices => 'Folder visibility and order';

  @override
  String pingNode(String name) {
    return 'Measure latency for $name';
  }

  @override
  String pingNodeAgain(String name, int ms) {
    return '$name, $ms ms. Measure again';
  }

  @override
  String get showAnnouncement => 'Expand announcement';

  @override
  String get foldAnnouncement => 'Collapse announcement';

  @override
  String get auraLayout => 'Aura home screen';

  @override
  String get auraStyle => 'Aura';

  @override
  String get tapConnect => 'Tap to connect';

  @override
  String get tapStop => 'Tap to disconnect';

  @override
  String get expiryCaption => 'Valid until';

  @override
  String get expiryEnded => 'Expired';

  @override
  String get subCaption => 'Subscription';

  @override
  String get trafficCaption => 'Traffic';

  @override
  String get fastTab => 'Fast';

  @override
  String get auraMode => 'Home screen style';

  @override
  String get flatLayout => 'Panels';

  @override
  String get addLocations => 'Add locations';

  @override
  String get getStarted => 'Welcome to PVPNASS';

  @override
  String get startHint =>
      'Add your subscription link or scan a QR code from a compatible provider.';

  @override
  String get editInterface => 'Interface';

  @override
  String get systemTitle => 'System';

  @override
  String get updateData => 'Updates and data';

  @override
  String get displayTimer => 'Connection timer';

  @override
  String get displayInfo => 'Connection hint';

  @override
  String get displaySub => 'Subscription card';

  @override
  String get displayTraffic => 'Traffic usage';

  @override
  String get displayLogo => 'Logo and version';

  @override
  String get connectionNetwork => 'Connection and network';

  @override
  String get dnsQuery => 'DNS address families';

  @override
  String get dnsBoth => 'IPv4 and IPv6';

  @override
  String get dnsV4 => 'IPv4 only';

  @override
  String get dnsV6 => 'IPv6 only';

  @override
  String get androidDnsBootstrap => 'DNS for VPN server names';

  @override
  String get androidDnsBootstrapHint =>
      'Enter a public IP or a DoH URL with an IP and the path /dns-query. This lookup runs directly before the tunnel starts, and clearing the field restores the usual resolver.';

  @override
  String get androidDnsSplit => 'Direct DNS for direct sites';

  @override
  String get androidDnsSplitHint =>
      'Explicit direct domains use the direct DNS server, 77.88.8.8 by default. DNS requests stay in the tunnel when proxy or blocking rules might overlap.';

  @override
  String get androidDnsHosts => 'Local DNS records';

  @override
  String get androidDnsHostsHint =>
      'Enter an exact site name and public IP separated by a space on each of up to 32 lines. Leave out the VPN server name.';

  @override
  String get androidDnsFake => 'Virtual addresses with FakeDNS';

  @override
  String get androidDnsFakeHint =>
      'In VPN mode without local proxy or DNS ports, Xray uses temporary addresses to identify domains. Some sites may be unavailable after disconnecting until the DNS cache clears.';

  @override
  String get androidDnsFakeOff =>
      'FakeDNS only runs in VPN mode without local ports.';

  @override
  String get androidDnsLocalHint =>
      'Split DNS and FakeDNS use local rules. A full subscription JSON keeps its own DNS and routing by default.';

  @override
  String get androidDnsImported => 'Remove imported DNS';

  @override
  String get androidDnsImportedHint =>
      'Imported DNS only applies to the approved set of rules. Editing your own DNS addresses also revokes this approval.';

  @override
  String get androidDnsApprove => 'Apply DNS with these rules';

  @override
  String get androidDnsConsent =>
      'The selected resolvers see the names you request, and local records can change site addresses. Review the values before applying, especially the direct resolver.';

  @override
  String get androidDnsOnlyApply =>
      'DNS only applies to these rules when activated. Saving a copy alone does not import DNS.';

  @override
  String get androidDnsRevoke =>
      'Applying this set removes the previous imported DNS approval.';

  @override
  String get dnsScope =>
      'These settings control how website addresses are looked up. Choosing IPv4 or IPv6 for DNS does not block other IP connections.';

  @override
  String get folderLte => 'LTE';

  @override
  String get folderMenu => 'All folders';

  @override
  String get measuredHint =>
      'Uses the last results in this folder. Press the power button to connect.';

  @override
  String get newFolder => 'New folder';

  @override
  String get editFolder => 'Edit folder';

  @override
  String get folderName => 'Folder name';

  @override
  String get removeFolder => 'Delete folder only';

  @override
  String get gameNodes => 'Gaming';

  @override
  String get torrentNodes => 'Torrents';

  @override
  String get bestMeasured => 'Select lowest latency';

  @override
  String get quickMenu => 'Quick menu';

  @override
  String get themeStudio => 'Themes and buttons';

  @override
  String get themeAccent => 'Accent colour';

  @override
  String get themeBackground => 'Background';

  @override
  String get themePower => 'Power button';

  @override
  String get themeWaves => 'Waves';

  @override
  String get themeOrbit => 'Orbits';

  @override
  String get themeGlow => 'Glow';

  @override
  String get themeFlat => 'Solid';

  @override
  String get themeBlack => 'Pure black (AMOLED)';

  @override
  String get themeCustom => 'Custom colour (#RRGGBB)';

  @override
  String get themeShield => 'Shield';

  @override
  String get themeBolt => 'Bolt';

  @override
  String get themeClassic => 'Classic';

  @override
  String get themePhoto => 'Custom image';

  @override
  String get themeImageError =>
      'Could not read the file. Choose PNG, JPEG, WebP, TGS, GIF, MP4 or WebM and check its size and format.';

  @override
  String get themeRed => 'Berry';

  @override
  String get themeBlue => 'Azure';

  @override
  String get themeMint => 'Mint';

  @override
  String get themeGold => 'Amber';

  @override
  String get themePurple => 'Amethyst';

  @override
  String get themeRose => 'Rose';

  @override
  String get themePreset => 'Presets';

  @override
  String get themeSaved => 'My themes';

  @override
  String get themeName => 'Theme name';

  @override
  String get themeSave => 'Save theme';

  @override
  String get themeCustomize => 'Customize';

  @override
  String get themePreview => 'Theme preview';

  @override
  String get appearanceHueHelp =>
      'Pick a hue from the colour bar. For an exact match, enter six digits or letters from A to F in the HEX field.';

  @override
  String get appearanceSaturationHelp =>
      'Lower saturation for a greyer colour. Increase it for a more vivid colour.';

  @override
  String get appearanceLightnessHelp =>
      'Lower values bring the colour closer to black. For white choose 100% brightness and 0% saturation.';

  @override
  String get appearancePositionHelp =>
      'Use the sliders to move the crop. At 50% it is centred. Zoom in first if the edges are already visible.';

  @override
  String get reduceTransparency => 'Reduce transparency';

  @override
  String get opaqueSurfaceHelp =>
      'Cards, help and menus become solid for easier reading. Turn this off to restore the transparency of your theme.';

  @override
  String get resetAppearance => 'Reset appearance';

  @override
  String get resetAppearanceConfirm =>
      'Restore the dark Aura theme, default text size and effects? Your language, app icon, subscriptions, rules and theme library will be kept.';

  @override
  String get resetAppearanceDone => 'Default appearance restored';

  @override
  String get appearanceLanguageHelp =>
      'Choose the language of the app. System mode follows the device language.';

  @override
  String get appearanceBrightnessHelp =>
      'Choose a fixed appearance, follow your device or set a schedule. You can design separate day and night themes in the studio.';

  @override
  String get appearanceScheduleHelp =>
      'Set when each theme starts, using local time. Day and night must start at different times.';

  @override
  String get appearanceSizeHelp =>
      'This changes the text size in this app and respects your system text scale. Larger labels may wrap on small screens.';

  @override
  String get appearanceStudioHelp =>
      'Compare themes on a sample Home screen. Changes take effect when you save.';

  @override
  String get appearanceAccentHelp =>
      'Pick the colour of controls and highlights. Text may use a lighter or darker shade to stay readable.';

  @override
  String get appearanceAccentOverride =>
      'Your device accent is active. Turn off the system accent in Appearance to use this colour in the app.';

  @override
  String get appearanceOpacityOverride =>
      'Cards stay solid while Reduce transparency is on or the lowest effects level is selected.';

  @override
  String get appearanceMotionOverride =>
      'Motion is off. Check your device animation settings and the effects level in the app.';

  @override
  String get appearanceColorHelp =>
      'Set the connected colour or status text colour. Check it against both light and dark backgrounds.';

  @override
  String get appearanceBlackHelp =>
      'Use black as the base of the dark theme. To also hide the artwork, enable the black background in Appearance.';

  @override
  String get appearanceCardsHelp =>
      'Choose the material for cards and menus. Matte surfaces stay opaque even on bright wallpapers.';

  @override
  String get appearanceRadiusHelp =>
      'Adjust the corners of cards, menus and dialogs. Button sizes stay the same.';

  @override
  String get appearanceBlurHelp =>
      'Simplified blur replaces glass with solid surfaces. Try it if scrolling feels slow.';

  @override
  String get appearanceGlassHelp =>
      'Higher values reveal more of the background behind cards. Reduce transparency if text is hard to read.';

  @override
  String get appearanceImageHelp =>
      'Choose a wallpaper or a built-in scene. Check the labels and power button in the full-screen preview.';

  @override
  String get appearanceGradientHelp =>
      'Choose two colours, direction and intensity. The background is softened in light mode.';

  @override
  String get appearancePictureHelp =>
      'Adjust the crop and zoom, or use dimming to improve readability. The original picture is kept.';

  @override
  String get appearanceAnimationHelp =>
      'Motion plays while you interact with the app. Artwork stays still when idle or when animations are disabled.';

  @override
  String get appearanceAnimationHelpAndroid =>
      'Animations keep playing while the app is open, even without touch. They pause when you leave the app or lock the screen.';

  @override
  String get appearancePowerHelp =>
      'Choose a style and size for the power button. Tapping the preview never starts a VPN.';

  @override
  String get appearanceFrameHelp =>
      'Choose a frame and scale for the button image. Preview all three states before saving.';

  @override
  String get appearanceBadgeHelp =>
      'Seasonal decorations can appear on the button. Turn this off if the decoration covers your artwork.';

  @override
  String get appearanceDynamicHelp =>
      'The character is grey while the VPN is off. Its colour returns as you connect.';

  @override
  String get appearanceLayoutHelp =>
      'Choose a large power button or a panel layout for Home. You can switch back at any time.';

  @override
  String get appearanceHomeHelp =>
      'Show this item on Home. Hiding it only changes what you see and does not affect the connection.';

  @override
  String get appearanceTimerHelp =>
      'Choose how digits look on the session timer. This does not change the connection time.';

  @override
  String get appearancePairHelp =>
      'Design separate day and night themes. For automatic changes choose a schedule or follow your device.';

  @override
  String get appearanceThemePrevious => 'Previous theme';

  @override
  String get appearanceThemeNext => 'Next theme';

  @override
  String get appearanceThemeDraft => 'Custom style';

  @override
  String appearanceThemeLabels(String scene, String power) {
    return '$scene background, $power button';
  }

  @override
  String get themeWallpaper => 'Background photo or video';

  @override
  String get sysVpn => 'System VPN settings';

  @override
  String get sysVpnHint =>
      'Open Android to configure always-on VPN and block connections without VPN.';

  @override
  String get dnsPresets => 'Quick selection for VPN DNS';

  @override
  String get notificationTitle => 'VPN notification';

  @override
  String get showServer => 'Show server';

  @override
  String get showSpeed => 'Show speed';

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
  String get dnsHint => 'Enter one address per line.';

  @override
  String get detectDomains => 'Detect domains for routing';

  @override
  String get tunDetectDomains =>
      'In TUN mode the Windows service always detects domains for routing.';

  @override
  String get detectDomainsHint =>
      'Xray detects website names in HTTP, TLS and QUIC for app rules. Some domain rules may fail when detection is off.';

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
  String get proxyOnly => 'Proxy only';

  @override
  String get proxyPortBusy =>
      'A port is busy. Check the proxy ports in Connection and your local DNS port.';

  @override
  String get proxyFailed =>
      'Could not start the proxy. Check the ports and selected server settings.';

  @override
  String get linkOptionsInactive =>
      'Fragment and Mux are unavailable for this connection.';

  @override
  String get linkOptionsProfile =>
      'The provider JSON controls Fragment and Mux. The app preserves these settings.';

  @override
  String get proxyDetails => 'Proxy access';

  @override
  String get proxyRunning => 'Proxy on · no VPN';

  @override
  String get proxyStopped => 'Proxy only · off';

  @override
  String get proxyHint =>
      'Only apps you configure will use this proxy. After starting, open Proxy access on the home screen.';

  @override
  String get proxyPortsHint =>
      'Use two different ports from 1024 through 65535. TCP connections are supported.';

  @override
  String proxySwitch(String mode) {
    return '$mode · Stop the connection to change mode or ports.';
  }

  @override
  String proxyEndpoint(String host, int socks, int http) {
    return '$host\nSOCKS5 port · $socks\nHTTP port · $http';
  }

  @override
  String proxyTrustedPeer(String ip) {
    return 'Trusted device IPv4 · $ip';
  }

  @override
  String get proxySocks => 'SOCKS5 port';

  @override
  String get proxyHttp => 'HTTP port';

  @override
  String get proxyLogin => 'Username';

  @override
  String get proxyPassword => 'Password';

  @override
  String get proxySecret => 'Show credentials';

  @override
  String get proxyMask => 'Hide credentials';

  @override
  String get proxyNotRunning =>
      'Proxy stopped. Credentials are only available during a connection.';

  @override
  String get proxyWifi => 'Wi-Fi access';

  @override
  String get proxyLocal => 'On this device';

  @override
  String get proxyPeer => 'Trusted device IPv4';

  @override
  String get proxyInvalidPeer =>
      'Enter the address of another device on this private Wi-Fi network.';

  @override
  String get proxyLimit =>
      'One IP address for 15 minutes. Use a trusted private network. SOCKS5 and HTTP do not encrypt the password. Changing the network or stopping the proxy closes access.';

  @override
  String get proxyDisable => 'Stop sharing';

  @override
  String get proxyEnable => 'Allow for 15 minutes';

  @override
  String get proxyWifiError =>
      'Sharing is off. Check your private Wi-Fi connection and try again.';

  @override
  String get proxyInactiveVpn =>
      'The quick tile, start on boot, per-app routing and system lockdown apply to VPN mode.';

  @override
  String get proxyNoReply => 'No response through proxy yet';

  @override
  String get proxyLoad => 'Could not read the status. Open this window again.';

  @override
  String get proxySwap =>
      'Switching servers stops Wi-Fi proxy sharing. An automatically generated password will change.';

  @override
  String get androidProxyConfirm =>
      'The app asks before switching servers. This helps prevent accidental interruptions to proxy access.';

  @override
  String get androidSwitchFaq =>
      'The VPN tunnel stays open while switching between compatible servers, though data may pause briefly. Enable confirmation to avoid accidental switches. You can allow one attempt to return to the previous server if startup fails. When system VPN settings change, the app may ask you to disconnect and reconnect. Proxy only mode has no VPN tunnel.';

  @override
  String get proxyStart => 'Start proxy';

  @override
  String get proxyStop => 'Stop proxy';

  @override
  String get androidDenied =>
      'Allow VPN access in the system prompt and try again.';

  @override
  String get androidRevoked =>
      'Android revoked VPN access. Check other VPN apps or system settings, then reconnect.';

  @override
  String get androidMissing =>
      'An app was removed. Update your VPN app selection.';

  @override
  String get androidListImport => 'Import app list';

  @override
  String get androidListHint =>
      'Enter package names separated by commas or new lines. Use TXT, CSV, Base64 with a base64: prefix or an HTTPS link to a TXT or CSV file.';

  @override
  String get androidListHelp =>
      'Add keeps your current selection, and Replace selects only the listed apps. Invert selects all available apps outside the list, including system apps, without changing your VPN mode.';

  @override
  String get androidListBad =>
      'Check the package names and VPN mode. The limit is 512 entries and 64 KiB. The entire list was rejected.';

  @override
  String get androidListMissing =>
      'Some packages are unavailable to Android. The list was not applied. Check the installed apps and try again.';

  @override
  String get androidListAllow =>
      'Only selected apps will use VPN. All others will be outside the tunnel.';

  @override
  String get androidListDeny =>
      'Selected apps will be outside the tunnel. All others will use VPN.';

  @override
  String get androidListSet => 'Replace';

  @override
  String get androidListInvert => 'Invert';

  @override
  String get androidListChange => 'Use selection';

  @override
  String get androidListDraft =>
      'Review the selection and tap Save. Changes take effect on the next connection.';

  @override
  String androidListDownload(String host) {
    return 'Download app list from $host?';
  }

  @override
  String androidListAddCount(String count) {
    return 'New selections ($count)';
  }

  @override
  String androidListRemoveCount(String count) {
    return 'Deselected apps ($count)';
  }

  @override
  String androidListTotal(String count, String system) {
    return 'Selected $count, including $system system apps';
  }

  @override
  String get androidApps => 'VPN apps';

  @override
  String get androidAll => 'All';

  @override
  String get androidOnly => 'Selected only';

  @override
  String get androidExcept => 'All except selected';

  @override
  String get androidAppsOutsideSelected =>
      'On the next connection, selected apps may access the internet directly. If Android blocks connections without VPN, they may lose internet access.';

  @override
  String get androidAppsOutsideOthers =>
      'On the next connection, unselected apps may access the internet directly. If Android blocks connections without VPN, they may lose internet access.';

  @override
  String get androidAppsProtection => 'Check Android protection';

  @override
  String get androidAppsActive => 'When the current VPN started';

  @override
  String get androidAppsChanged =>
      'Your current selection is different. Save and reconnect to apply it.';

  @override
  String get androidAppsMatched =>
      'The mode and app list match your current selection.';

  @override
  String get androidAppsNoSession =>
      'The active app list is unavailable. Connect in VPN mode and check again.';

  @override
  String get androidAppsLockHint =>
      'In Always-on VPN settings, you can turn on “Block connections without VPN” for the whole Android profile. Turning it off may let excluded apps connect directly again.';

  @override
  String get androidAppsShared =>
      'Apps that share a system user ID may use the same route. Reconnect the VPN after reinstalling an app.';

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
      'Subscriptions refresh between connections. Enable background refresh in the schedule to update them while the app is closed.';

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
  String get emptyFavorites =>
      'Servers you mark as favorites will appear here.';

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
  String get pingMethod => 'Method';

  @override
  String get pingService => 'HTTPS service';

  @override
  String get pingDouble => 'Double';

  @override
  String get pingDoubleHint =>
      'Open a new proxy connection per pair and time only the second request.';

  @override
  String get pingDirectHint =>
      'Tests the primary server address directly, without testing the proxy route. TCP checks the port. ICMP waits for an echo reply and may be blocked by the device or network. Use GET or HEAD for UDP-only servers.';

  @override
  String get quickPing => 'Ping';

  @override
  String get viewJson => 'View JSON';

  @override
  String get copyConfig => 'Copy config';

  @override
  String get nodeMore => 'Link, QR and sharing';

  @override
  String get mbps => 'Mbps';

  @override
  String get appUpdates => 'App updates';

  @override
  String get updateAuto => 'Notify me about new versions automatically';

  @override
  String get updateCheck => 'Check for updates';

  @override
  String get updateBeta => 'Get beta versions';

  @override
  String get updateBetaHelp =>
      'Try new features sooner. Test versions can have more bugs.';

  @override
  String get updateAutoHelp =>
      'PVPNASS checks GitHub for new versions periodically. You decide when to download and install them.';

  @override
  String get releaseStable => 'Stable release';

  @override
  String get releasePreview => 'Preview release';

  @override
  String get releaseAwaitStable =>
      'You have a preview build. It will stay installed until a newer compatible stable release is available.';

  @override
  String releaseSize(String size) {
    return '$size MB';
  }

  @override
  String get releaseLater => 'Later';

  @override
  String get releaseConfirm => 'Install update?';

  @override
  String get releaseConfirmed =>
      'APK signature, version and SHA-256 verified. Confirm the installation in Android.';

  @override
  String get releasePermission =>
      'Allow installs from PVPNASS in Android settings, then return to the app.';

  @override
  String get releaseInterruption =>
      'Android may interrupt the VPN while replacing this app. Traffic could go directly until you reconnect. Choose Later if you need continuous protection.';

  @override
  String get releaseProtected =>
      'You may temporarily lose your connection during the update. Android will still block traffic without VPN.';

  @override
  String get releaseProxyInterruption =>
      'Updating may stop the proxy. Check the connection in apps that use it, or choose Later.';

  @override
  String get releaseDisconnected =>
      'The VPN is off and will stay off after the update.';

  @override
  String get releaseChannelChanged =>
      'The channel or package changed. Check for updates again.';

  @override
  String get releaseStateChanged =>
      'The VPN state changed. Wait for the switch to finish, then try again.';

  @override
  String get releaseSpace =>
      'Not enough storage for the update. Free some space and try again.';

  @override
  String get releaseSigner =>
      'The APK signature does not match this app. Do not install the file.';

  @override
  String get releasePackage =>
      'This package is not compatible with your installed version of PVPNASS. Check for updates again.';

  @override
  String get releaseSystem =>
      'The system installer is unavailable. Check your app installation settings.';

  @override
  String get releaseNoAccess =>
      'Android did not allow installation from PVPNASS. You can change this permission in app settings.';

  @override
  String get releaseCancelled =>
      'Installation cancelled. You can try again later.';

  @override
  String get releaseResultUnknown =>
      'Installation was not confirmed. Check your version before trying again.';

  @override
  String get releaseRestored =>
      'Update installed. Profiles, routes, appearance and update channel verified.';

  @override
  String get releaseChanged =>
      'Settings or profiles changed during the update. Check your server, routes, appearance and update channel before reconnecting.';

  @override
  String get releaseReconnect => 'Reconnect';

  @override
  String get releaseStopped =>
      'The connection was interrupted during the update. Reconnect to your previous server?';

  @override
  String get releaseLinuxHint =>
      'PVPNASS will verify SHA-256 and open the DEB package in your system app. Finish the installation there and restart PVPNASS.';

  @override
  String get releaseLinuxInstall =>
      'PVPNASS will disconnect the VPN before opening the package. Traffic could go directly. If the package cannot be opened, the app will try to restore your connection. Choose Later if you need continuous protection.';

  @override
  String get releaseLinuxUnavailable =>
      'Could not open the DEB package. Install a package manager or download it from GitHub.';

  @override
  String get releaseLinuxActive =>
      'The VPN session could not be stopped safely. Check your connection and crash protection. Installation has been postponed.';

  @override
  String get releaseAndroidRetry => 'Check and retry';

  @override
  String get releaseTransfer => 'Download update';

  @override
  String get updateFailed => 'Could not check GitHub. Try again later.';

  @override
  String get updateLatest => 'You are up to date';

  @override
  String get updateReady => 'Update available';

  @override
  String get updateDownload => 'Download from GitHub';

  @override
  String get updateInvalid =>
      'No compatible file with a SHA-256 digest was found.';

  @override
  String get serviceGoogle => 'Google';

  @override
  String get serviceCloudflare => 'Cloudflare';

  @override
  String get serviceApple => 'Apple';

  @override
  String get methodGet => 'GET';

  @override
  String get methodHttpEstimate => 'HTTP estimate';

  @override
  String get pingEstimateHint =>
      'GET time through the selected server is divided by 3.3. The ≈ symbol marks an estimate. Sorting, automatic selection and statistics use the full response time. After a restart, the full time is shown until the next check.';

  @override
  String pingEstimateValue(int ms) {
    return '≈$ms ms';
  }

  @override
  String pingEstimateDetails(String estimate, String measured) {
    return 'HTTP estimate $estimate. Full GET time $measured';
  }

  @override
  String get methodHead => 'HEAD';

  @override
  String get methodTcp => 'TCP';

  @override
  String get methodIcmp => 'ICMP';

  @override
  String get providerDetailsRoutes => 'Subscription routing rules';

  @override
  String get providerDetailsReview =>
      'Review the rules, then choose whether to save or apply them.';

  @override
  String providerDetailsProfile(int number) {
    return 'Profile $number';
  }

  @override
  String get providerDetailsSkipped =>
      'Some instructions were skipped. You can review up to 5 proposals totaling 64 KiB. Downloads require confirmation. Requests to disable routing are ignored.';

  @override
  String get providerBannerNew => 'New provider message';

  @override
  String get providerBannerOpen => 'Read message';

  @override
  String get providerBannerAction => 'Open in browser';

  @override
  String get providerHttpWarning =>
      'This site uses HTTP. Data is sent without encryption.';

  @override
  String get providerBannerWarning =>
      'This link from your provider opens in an external browser. Check the address first.';

  @override
  String get providerBannerExpiry => 'Subscription expiry reminder';

  @override
  String get providerProposalOrder => 'Suggested server order';

  @override
  String get providerProposalInterval => 'Suggested refresh interval';

  @override
  String get providerProposalOrderHelp =>
      'Pin the suggested order for this subscription only. You can change it later in the server list sorting menu.';

  @override
  String get providerProposalIntervalHelp =>
      'Pin the proposed interval for this subscription only and change how often it requests updates. To follow future changes, select the provider default.';

  @override
  String providerProposalReview(String current, String proposed) {
    return 'Current value is $current. Pin “$proposed” for this subscription?';
  }

  @override
  String get providerProposalPin => 'Pin value';

  @override
  String get providerProposalManual =>
      'In manual mode the suggested interval does not apply.';

  @override
  String get replaceMessages =>
      'The old address’s message history will be deleted. You can enable history separately for the new address.';

  @override
  String get providerProposalSaved => 'Saved for this subscription';

  @override
  String get providerHistoryTitle => 'Message history';

  @override
  String get providerHistoryHint =>
      'Starting with the next update, save up to ten messages from the main HTTPS subscription on this device? Only text is kept, without links or buttons.';

  @override
  String get providerHistoryEnable => 'Start saving';

  @override
  String get providerHistoryOff => 'Turn off and clear';

  @override
  String get providerHistoryRemove =>
      'Delete saved messages for this subscription and stop recording new ones? The current banner will remain on the subscription card.';

  @override
  String get providerHistoryEmpty =>
      'No eligible messages yet. New messages can be added when you refresh the subscription.';

  @override
  String get providerHistoryChanged =>
      'The subscription changed or did not use HTTPS. Close this window and check the source.';

  @override
  String get providerDetailsInfo => 'Provider information';

  @override
  String get providerDetailsEmail => 'Email support';

  @override
  String get providerDetailsEmailHint =>
      'Your mail app will open a blank draft. You decide whether to send it.';

  @override
  String get providerDetailsAnnouncement => 'Open announcement';

  @override
  String get providerDetailsChanged =>
      'Details changed or are unavailable. Refresh the subscription and reopen its card.';

  @override
  String get privateDisplayUnavailable =>
      'Screen capture protection is unavailable. Make sure only you can see your screen.';

  @override
  String get providerLinkView => 'View my subscription URL';

  @override
  String get providerLinkDuration =>
      'The URL closes after a minute or when you leave this window. Only copy it on your own device.';

  @override
  String get providerLinkCopyFailed =>
      'The URL is unavailable or could not be copied. Reopen the subscription card.';

  @override
  String get helpProviderQuestion =>
      'How can I find provider contacts and subscription routing rules?';

  @override
  String get helpProviderAnswer =>
      'Open Provider information on the subscription card. If an email address is available, you can open a blank draft and send it yourself. In Subscription routing rules, review the embedded profiles and choose whether to save or apply them. These options appear when the provider supplies the data. External routing files are never downloaded automatically.';

  @override
  String get wireguardInvalid => 'Could not read the WireGuard profile';

  @override
  String get wireguardBatchPreview =>
      'Each WireGuard profile adds a separate server. AllowedIPs limits addresses within its tunnel. Each server uses the DNS addresses from its own profile or the core defaults.';

  @override
  String get wireguardCorrect =>
      'Use a standard .conf file up to 64 KiB with one Interface and one Peer. Check the keys, Address, Endpoint and AllowedIPs. Commands, unknown or duplicate fields, AmneziaWG and multiple peers are unsupported.';

  @override
  String get wireguardPreview =>
      'WireGuard · one server. AllowedIPs limits addresses within the tunnel. WireGuard uses the DNS IPs in the file or the core defaults. System settings from the file are ignored.';

  @override
  String get helpWireguardQuestion => 'How do I import a WireGuard .conf file?';

  @override
  String get helpWireguardAnswer =>
      'In the import dialog, choose Open file, select a .conf file and review the result before adding it. Use one Interface and one Peer. Include both keys, Address, Endpoint and AllowedIPs networks. You can specify up to four IP addresses for DNS within WireGuard. Otherwise Xray uses its own Cloudflare defaults. Commands, routing tables, unknown fields and AmneziaWG are rejected. Keep the file private as it contains your private key.';

  @override
  String get helpTransportQuestion =>
      'Which server parameters are read from a link?';

  @override
  String get helpTransportAnswer =>
      'Hysteria2 accepts a port list in mport, a mportHopInt interval of at least 5 seconds and up/down values in Mbps. The server may limit the rate. Profile settings take precedence. Fragment length and interval from the link only apply to compatible TLS servers when fragmentation is enabled. Your own choices take priority.';

  @override
  String get wizardCreate => 'Set up manually';

  @override
  String get wizardProtocol => 'Server protocol';

  @override
  String get wizardProtocolHint =>
      'Choose the protocol specified by your provider.';

  @override
  String get wizardEndpoint => 'Server endpoint';

  @override
  String get wizardName => 'Name';

  @override
  String get wizardAddress => 'Domain or IP address';

  @override
  String get wizardPort => 'Port';

  @override
  String get wizardID => 'UUID';

  @override
  String get wizardUser => 'Username';

  @override
  String get wizardPassword => 'Password';

  @override
  String get wizardMethod => 'Cipher';

  @override
  String get wizardFlow => 'Flow';

  @override
  String get wizardNetwork => 'Transport';

  @override
  String get wizardSecurity => 'Transport security';

  @override
  String get wizardSni => 'Server name (SNI)';

  @override
  String get wizardFingerprint => 'TLS fingerprint';

  @override
  String get wizardAlpn => 'ALPN protocols, comma-separated';

  @override
  String get wizardPublicKey => 'REALITY public key';

  @override
  String get wizardShortId => 'Short ID';

  @override
  String get wizardSpiderX => 'SpiderX path';

  @override
  String get wizardPath => 'Request path';

  @override
  String get wizardHost => 'Host header';

  @override
  String get wizardService => 'gRPC service name';

  @override
  String get wizardAuthority => 'Authority';

  @override
  String get wizardMode => 'Transport mode';

  @override
  String get wizardSeed => 'mKCP seed';

  @override
  String get wizardHeader => 'Header type';

  @override
  String get wizardObfsPassword => 'Salamander password';

  @override
  String get wizardHopPorts => 'Ports and ranges, comma-separated';

  @override
  String get wizardHopInterval => 'Port hopping interval in seconds';

  @override
  String get wizardUp => 'Upload, Mbps';

  @override
  String get wizardDown => 'Download, Mbps';

  @override
  String get wizardPrivateKey => 'Device private key';

  @override
  String get wizardPeerKey => 'Peer public key';

  @override
  String get wizardSharedKey => 'Pre-shared key';

  @override
  String get wizardAddresses => 'Interface addresses in CIDR notation';

  @override
  String get wizardAllowedIPs => 'Allowed networks (AllowedIPs)';

  @override
  String get wizardDns => 'DNS server IPs, comma-separated';

  @override
  String get wizardMtu => 'MTU';

  @override
  String get wizardKeepAlive => 'Keepalive interval in seconds';

  @override
  String get wizardReserved => 'Reserved bytes, comma-separated';

  @override
  String get wizardDetails => 'Connection details';

  @override
  String get wizardChoiceDefault => 'Default';

  @override
  String get wizardPlain => 'Unencrypted';

  @override
  String get wizardSecrets => 'Credentials';

  @override
  String get wizardShow => 'Show value';

  @override
  String get wizardHide => 'Hide value';

  @override
  String get wizardHideSource => 'Hide source';

  @override
  String get wizardSource => 'Edit source';

  @override
  String get manualTransport => 'Transport settings';

  @override
  String get manualTransportIntro =>
      'Choose an outbound by its position in the JSON. Only existing transport options are shown. Changes stay in the draft until you review and save.';

  @override
  String manualTransportTcp(int index) {
    return 'Outbound $index · TCP fragmentation';
  }

  @override
  String manualTransportUdp(int index) {
    return 'Outbound $index · UDP noise';
  }

  @override
  String get manualTransportRange =>
      'Enter a number or a range separated by a hyphen. Leave an unset field empty to keep it unchanged.';

  @override
  String get manualSplitLimit => 'Maximum parts (1–256)';

  @override
  String get manualNoiseDelay => 'Delay in ms (0–1000)';

  @override
  String get manualNoiseReset => 'Reset interval in seconds (1–86400)';

  @override
  String get manualNoiseHint =>
      'Only timing can be changed. Packet contents and the number of entries stay as configured.';

  @override
  String get manualTransportOther =>
      'Only single TCP fragment settings for TLS and timing for a single numeric UDP noise entry in FinalMask can be edited here. Other entries stay unchanged.';

  @override
  String get manualTransportUnchanged =>
      'No changes yet. Edit a value or cancel.';

  @override
  String get manualTransportInvalid =>
      'Check the limits. Enter whole numbers in ascending order without spaces.';

  @override
  String get manualTransportUnset => 'Not set';

  @override
  String get manualTransportBound =>
      'The routing rules may use this server. Check the linked routing profiles before editing. Nothing was saved.';

  @override
  String get wizardSourceHint =>
      'The source may contain passwords and keys. Open it when only you can see your screen.';

  @override
  String get wizardOnlySource =>
      'Edit this profile in its original format to keep provider rules and custom fields.';

  @override
  String get wizardSourceConflict =>
      'The form and source keep separate drafts until this window closes. Only the draft you confirm will be saved.';

  @override
  String get wizardToForm => 'Back to fields';

  @override
  String get wizardRequired =>
      'Fill in the starred fields. Leave other fields blank unless provided.';

  @override
  String get wizardLocked =>
      'Use the source to change locked settings that depend on other profile fields.';

  @override
  String get wizardMissing => 'Fill in this field.';

  @override
  String get wizardInvalid => 'Check the value and format.';

  @override
  String get wizardBadAddress =>
      'Enter a domain or IP without a scheme, path or port.';

  @override
  String get wizardBadPort => 'Enter a whole number between 1 and 65535.';

  @override
  String get wizardBadCredential =>
      'Check the key or credential format. Remove leading or trailing spaces.';

  @override
  String get wizardBadWireguard =>
      'Check the keys, CIDR networks, DNS server IPs and WireGuard options.';

  @override
  String get wizardBadSource =>
      'Enter one server without extra entries or errors.';

  @override
  String get wizardRoundTrip =>
      'Some settings could not be preserved. Check the fields or edit the source. Your saved profile is unchanged.';

  @override
  String get wizardReview => 'Review profile';

  @override
  String get wizardNoConnection =>
      'The server will be saved on this device. Connect later from the home screen.';

  @override
  String get wizardPlainWarning =>
      'The proxy connection has no TLS. Credentials may be visible on this network.';

  @override
  String get wizardHttpHint =>
      'HTTP proxies use TCP. This profile will be saved as Xray JSON.';

  @override
  String get wizardAuthHint =>
      'Leave both fields empty to use the proxy without credentials.';

  @override
  String get wizardHydraHint =>
      'For example, enter 443,2000-2010. Set an interval of 5 to 86400 seconds.';

  @override
  String get wizardWireHint =>
      'Separate networks and addresses with commas. AllowedIPs limits addresses inside the tunnel. DNS settings apply only inside WireGuard.';

  @override
  String get wizardCheck => 'Review';

  @override
  String get wizardChanged => 'This profile changed. Open it again.';

  @override
  String get wizardCopyHint =>
      'Your changes will be saved as a separate server. The original subscription entry stays unchanged.';

  @override
  String get wizardManualQuestion => 'How do I add a server manually?';

  @override
  String get wizardManualAnswer =>
      'Open Import servers and choose Set up manually. Pick the protocol and complete the starred fields using your provider’s instructions. Review the endpoint and confirm. To edit an existing server, choose Edit from its menu. Subscription entries are saved as separate copies. Use the source editor for full JSON profiles. The first launch screen offers a subscription link and a QR code.';

  @override
  String get helpAddressQuestion => 'How can I view my own subscription URL?';

  @override
  String get helpAddressAnswer =>
      'On the subscription card, select Send to another device or TV, then View my subscription URL. For a hidden URL, select the row with the lock and confirm one-time access. The window closes after a minute or when you switch apps. Keep this URL private because it grants access to the subscription.';

  @override
  String get providerPrivateTitle => 'URL hidden at the provider’s request';

  @override
  String get providerPrivateHint =>
      'Confirm before viewing your URL or QR code or sharing the URL';

  @override
  String get providerPrivateBody =>
      'Your provider asks you to keep this URL private. Anyone who receives it could use your subscription. Only continue to view it yourself or transfer it to your own device. Permission applies once.';

  @override
  String get providerPrivateOnce => 'Continue once';

  @override
  String get fallbackAndroidScope =>
      'Enter the full HTTPS URL. Another domain is only used when the VPN is off. Certificate errors and access denials do not trigger another request.';

  @override
  String get fallbackAndroidInvalid =>
      'Enter a complete HTTPS URL without credentials or a fragment after #. For another domain use a public DNS name and port 443.';

  @override
  String get fallbackOtherHost => 'Backup domain';

  @override
  String get fallbackApproveTitle => 'Trust another domain?';

  @override
  String get fallbackApproveText =>
      'If the main site is temporarily unavailable, the app may request the URL you entered, even during automatic updates. The other site sees the entire URL and can replace your servers and their rules. Verify the address with your provider.';

  @override
  String get fallbackApprovePrivacy =>
      'The main URL, device identifier and personal headers stay private. This backup works only when the VPN is off. You can revoke access here.';

  @override
  String get fallbackAllow => 'Allow';

  @override
  String get fallbackTitle => 'Backup subscription URL';

  @override
  String get fallbackTile => 'One additional attempt after a temporary error';

  @override
  String get fallbackScope =>
      'Use a full HTTPS URL with the same domain and port. The app will not retry certificate errors or access denials. The URL stays on this device.';

  @override
  String get fallbackHost => 'Subscription domain';

  @override
  String get fallbackProvider => 'URL supplied by the subscription';

  @override
  String get fallbackAutomatic => 'No backup URL yet';

  @override
  String get fallbackPersonal => 'Your own URL is saved';

  @override
  String get fallbackInactive => 'Backup URL disabled';

  @override
  String get fallbackUnavailable =>
      'The primary subscription needs to use HTTPS before a backup URL is available.';

  @override
  String get fallbackInput => 'New HTTPS URL';

  @override
  String get fallbackManual => 'Custom URL';

  @override
  String get fallbackDisable => 'Do not use';

  @override
  String get fallbackReset => 'From subscription';

  @override
  String get fallbackResetHint =>
      'Your current backup URL will be deleted. The primary server can provide a new one on the next refresh.';

  @override
  String get fallbackDisableHint =>
      'The saved URL will be deleted. Backup URLs supplied by the subscription will be ignored.';

  @override
  String get fallbackInvalid =>
      'Use a different path on the same HTTPS domain and port. Omit credentials and any fragment after #.';

  @override
  String get fallbackSaved => 'Backup URL settings saved';

  @override
  String get fallbackUsed => 'Response received from the backup URL';

  @override
  String get statsTunnelTitle => 'Tunnel log';

  @override
  String get statsTunnelHint => 'Connections, recovery and errors';

  @override
  String get statsTunnelScope =>
      'Only connection events appear here. Addresses and traffic content are excluded. Recording level and retention are shared with the application log.';

  @override
  String get statsTunnelClear => 'Delete all tunnel events?';

  @override
  String get statsTunnelKeep =>
      'Events hidden by filters will also be deleted. Other application log entries will be kept.';

  @override
  String get statsTunnelRecovery => 'Restoring the connection';

  @override
  String get statsTunnelWaiting => 'Connected, waiting for a response';

  @override
  String get statsTunnelResponse => 'Response received';

  @override
  String get statsTitle => 'Session statistics';

  @override
  String get statsSubtitle => 'Speed, duration and data transferred';

  @override
  String get statsStart => 'Session started';

  @override
  String get statsDuration => 'Duration';

  @override
  String get statsInactive =>
      'Connect to see transfer speeds and data usage here.';

  @override
  String get statsNoData => 'No data';

  @override
  String get statsActivity => 'Transfer speed';

  @override
  String get statsCurrent => 'Now';

  @override
  String statsMinutes(int count) {
    return '$count min';
  }

  @override
  String get statsChartHint =>
      'Select a point to see its speed. Gaps indicate missing samples.';

  @override
  String get statsResetPoint => 'Back to live values';

  @override
  String get statsLocal =>
      'Only this session is shown. The graph stays in memory and clears when you disconnect. Subscription usage comes from your provider.';

  @override
  String get statsRecording => 'Log recording';

  @override
  String get statsLogOff => 'Off';

  @override
  String get statsLogErrors => 'Errors only';

  @override
  String get statsLogWarnings => 'Errors and warnings';

  @override
  String get statsLogInfo => 'Info, warnings and errors';

  @override
  String get statsLogDebug => 'All events including debug';

  @override
  String get statsRetention => 'Keep entries for';

  @override
  String get statsOneHour => '1 hour';

  @override
  String get statsSixHours => '6 hours';

  @override
  String get statsOneDay => '24 hours';

  @override
  String get statsOneWeek => '7 days';

  @override
  String get statsAllEntries => 'Until the size limit';

  @override
  String get statsLimit =>
      'The log holds up to 3 MiB. New entries replace the oldest ones when full.';

  @override
  String get statsRecordingOff =>
      'Recording is off. Existing entries follow the selected retention period.';

  @override
  String get statsShorter => 'Shorten the retention period?';

  @override
  String get statsPurgeHint =>
      'Older entries will be deleted immediately. This cannot be undone.';

  @override
  String get statsClear => 'Clear log';

  @override
  String get statsClearPrompt => 'Delete all log entries?';

  @override
  String get statsClearHint =>
      'This also deletes tunnel events and entries hidden by filters. Settings and subscriptions will be kept.';

  @override
  String get statsCleared => 'Log cleared';

  @override
  String statsCount(int shown, int total) {
    return 'Showing $shown of $total';
  }

  @override
  String get statsSettings => 'Log settings';

  @override
  String get statsLogFilters => 'Show in log';

  @override
  String get helpTitle => 'Frequently asked questions';

  @override
  String get helpSubtitle => 'Offline guides and shortcuts to settings';

  @override
  String get androidHelpIntro =>
      'Ask a question in your own words. Get offline answers and links to settings.';

  @override
  String get androidHelpAsk => 'Find an offline answer';

  @override
  String get androidHelpSearch => 'Ask or search';

  @override
  String get androidHelpAnswer => 'Answer from on-device help';

  @override
  String get androidHelpClarify => 'Several topics match. Choose one.';

  @override
  String get helpSearch => 'Search questions and answers';

  @override
  String get helpNoResults => 'No matches. Try another word.';

  @override
  String get helpClear => 'Clear search';

  @override
  String get helpHome => 'Back to top';

  @override
  String helpCount(int count) {
    return 'Answers found · $count';
  }

  @override
  String get helpConnect => 'Connection and speed';

  @override
  String get helpSources => 'Subscriptions and servers';

  @override
  String get helpRules => 'Routing and DNS';

  @override
  String get helpPhone => 'Android features';

  @override
  String get helpDesktop => 'Windows features';

  @override
  String get helpApp => 'App and data';

  @override
  String helpOpen(String title) {
    return 'Open $title settings';
  }

  @override
  String get helpStartQuestion => 'How do I connect for the first time?';

  @override
  String get helpStartAnswer =>
      'Paste your provider’s personal link on the welcome screen or add the subscription with a QR code. Select a server and press the main connection button. To use the selected server whenever the app starts, turn on Connect on launch.';

  @override
  String get helpPhoneModesQuestion =>
      'Which connection mode should I use on my phone?';

  @override
  String get helpPhoneModesAnswer =>
      'Android VPN routes the selected apps through the VPN service. Android asks for permission the first time. In Proxy only mode, enter the proxy address and port in each app that needs it. VPN and proxy combines both options. Disconnect before switching modes.';

  @override
  String get helpDesktopModesQuestion =>
      'Which connection mode should I use in Windows?';

  @override
  String get helpDesktopModesAnswer =>
      'System proxy works with programs that follow Windows proxy settings. If a program ignores them, consider the TUN adapter. It requires the TUN service. Choose Local ports to set up a proxy inside a single program.';

  @override
  String get helpNoReplyQuestion =>
      'Why do pages fail to load while connected?';

  @override
  String get helpNoReplyAnswer =>
      'Try several sites and check the network on your device. Check the subscription card for expiry and remaining data. If your provider changed server addresses, disconnect, refresh the subscription and try a different server. If it keeps happening, check the application log.';

  @override
  String get helpSwitchQuestion => 'What happens when I switch servers?';

  @override
  String get helpSwitchAnswer =>
      'The VPN disconnects briefly. Traffic may go directly to the network during this gap. Turn on Ask before switching servers to avoid accidental changes. Enable Return to the previous server if startup fails to let the app try the previous connection again.';

  @override
  String get helpPingQuestion =>
      'Why can a server respond to a ping while a site is unreachable?';

  @override
  String get helpPingAnswer =>
      'TCP checks the server port and ICMP waits for a reply from its address. Both tests are direct. To check the route through the proxy, choose GET or HEAD and an HTTPS service. The list shows the median result. Low latency alone does not guarantee fast downloads.';

  @override
  String get helpTestsQuestion =>
      'How do Keepalive, Default and Double differ?';

  @override
  String get helpTestsAnswer =>
      'Keepalive warms up one connection and then reuses it. Default includes opening a new connection in every measurement. Double sends two requests and times the second one. If tests time out, check the time limit for the full series or reduce the number of requests.';

  @override
  String get helpRefreshQuestion =>
      'How do I refresh the server list automatically?';

  @override
  String get helpRefreshAnswer =>
      'Choose a refresh interval or Provider default. Turn on Refresh on startup to check when you open the app. Scheduled refreshes run between connections. On Windows, keep PVPNASS open or minimize it to the tray. On Android, enable background refresh in Subscription schedule to allow updates while the app is closed. With Manual only, refresh from a subscription card or select several subscriptions in the schedule.';

  @override
  String get helpFallbackQuestion =>
      'How do I add a backup URL for subscription updates?';

  @override
  String get helpFallbackAnswer =>
      'Open Backup subscription URL on the subscription card and choose Custom URL. Paste a full HTTPS URL with the same host and port. If an update fails temporarily, the app tries this address once. Choose Do not use to remove it. Choose From subscription to let the provider supply a new address on the next update. Backup URLs stay on this device and are excluded from backup files.';

  @override
  String get helpFilterQuestion => 'Why are some servers hidden by filters?';

  @override
  String get helpFilterAnswer =>
      'Open Network and data filters and check whether servers with no data left are hidden. The app reads data usage when the subscription refreshes. The provider can disable filtering for its subscription. Filtering keeps your current selection.';

  @override
  String get helpFilterPhone =>
      'With network filtering enabled, servers marked only WiFi or only Mobile appear on the corresponding network. Both groups are visible if the network type is unknown.';

  @override
  String get helpIdentityQuestion =>
      'Why does my provider say the app is unsupported?';

  @override
  String get helpIdentityAnswer =>
      'Some providers check your device identifier (HWID) and client name (User-Agent). For an existing subscription, check those fields on its card and refresh the list. The “For new subscriptions” section sets the initial values. Keep your personal link and HWID private.';

  @override
  String get helpJsonQuestion => 'Where can I see the server JSON?';

  @override
  String get helpJsonAnswer =>
      'Tap the info icon in a server row or press and hold the row, then choose View JSON. When both versions are available, compare Original profile JSON and Configuration for Xray. The second shows settings for the next connection. The text may contain access keys.';

  @override
  String get helpFoldersQuestion =>
      'How do I bring back a missing server folder?';

  @override
  String get helpFoldersAnswer =>
      'Open Folder visibility and order, enable the folder and check its position. If the servers are still missing, clear the search and check the subscription filter. The default server order is in the subscription refresh settings.';

  @override
  String get helpPriorityQuestion =>
      'Why are my routing rules not taking effect?';

  @override
  String get helpPriorityAnswer =>
      'When Use rules from JSON is enabled, a provider profile takes priority if available. To try your own selectors, turn off that switch, turn on Enable my rules and reconnect. This may change where your traffic goes.';

  @override
  String get helpImportQuestion => 'How do I transfer routing rules?';

  @override
  String get helpImportAnswer =>
      'Open Import routes and select a JSON file or paste a routing link. Before saving, check which destinations will connect directly, use the proxy or be blocked. Review your site groups under Selectors. Reconnect after changing the rules.';

  @override
  String get helpDnsQuestion =>
      'Can I change DNS while keeping my provider’s routes?';

  @override
  String get helpDnsAnswer =>
      'Leave Use rules from JSON enabled in routing. Turn off Use DNS from JSON in DNS settings. Choose a VPN DNS preset or enter one address per line. Reconnect. Selecting IPv4 or IPv6 for lookups does not block connections using the other address family.';

  @override
  String get helpAppsQuestion => 'How do I use the VPN for selected apps only?';

  @override
  String get helpAppsAnswer =>
      'In a mode with VPN, open VPN apps. Choose Selected only and check the apps you want. To reverse the rule, choose All except selected. Save and reconnect. This setting is unavailable in Proxy only mode.';

  @override
  String get helpLanQuestion =>
      'How do I reach my home printer while using the VPN?';

  @override
  String get helpLanAnswer =>
      'In a mode with VPN, open Excluded routes. For one device, add just its local IP and reconnect. Exclude local networks covers more addresses. These bypass the VPN and subscription rules. Android’s block on connections without VPN can disable exclusions.';

  @override
  String get helpProcessesQuestion => 'How do I exclude a program from TUN?';

  @override
  String get helpProcessesAnswer =>
      'In Bypass TUN, enter the executable names, one per line, and reconnect. Check the exact process name in Windows Task Manager. Excluded programs will be able to access the network directly.';

  @override
  String get helpTileQuestion => 'How do I add the VPN tile to Quick Settings?';

  @override
  String get helpTileAnswer =>
      'Connect successfully from the app first. Open Quick Settings tile and follow the Android prompt. On older versions, use the tile editor in the notification shade. You can hide the server name on the tile. After changing network rules, connect from the app again.';

  @override
  String get helpAutoTestQuestion =>
      'How do I turn off automatic latency tests on my phone?';

  @override
  String get helpAutoTestAnswer =>
      'Turn off Test latency on startup and Test latency after refresh. These tests use data when enabled. They run while the app is open and the VPN is off. Use the test button to stop a running check.';

  @override
  String get helpScreenQuestion =>
      'Why does VPN disconnect when the screen locks?';

  @override
  String get helpScreenAnswer =>
      'Check Disconnect VPN when the screen locks. Unlocking does not reconnect the VPN. Open System → Background activity to check battery limits, autostart and service status. Keeping the CPU awake lasts up to 10 minutes after connecting and uses more battery.';

  @override
  String get helpShareQuestion =>
      'How can another device use my phone’s proxy?';

  @override
  String get helpShareAnswer =>
      'Choose a mode with a proxy, connect and open Proxy access on the home screen. Use a trusted Wi-Fi network or your phone’s hotspot. Enter the other device’s IPv4 address and allow access for 15 minutes. On that device, enter the displayed address, external port, username and password. Close access when finished.';

  @override
  String get helpTaskerQuestion => 'How can I stop Tasker commands?';

  @override
  String get helpTaskerAnswer =>
      'Open Tasker commands without opening the app and tap Revoke access. Old links will stop working. To resume automation with a new key, copy the new commands into Tasker. Keep command links private because they grant control over your connection.';

  @override
  String get helpMemoryQuestion =>
      'What do the Xray memory and connection limits mean?';

  @override
  String get helpMemoryAnswer =>
      'Open Xray memory and connections. The memory limit applies to the core and may be exceeded. A very low value can slow the connection. When the TCP or UDP limit is reached, new connections are rejected until a slot opens. Zero removes a flow limit.';

  @override
  String get helpPinQuestion =>
      'How can I keep the connection panel above the server list?';

  @override
  String get helpPinAnswer =>
      'Turn on Servers on home screen. Then enable Pin connection and subscription so the server list scrolls on its own. On short screens the connection panel may scroll separately.';

  @override
  String get helpTunQuestion => 'Where can I check the TUN service?';

  @override
  String get helpTunAnswer =>
      'Disconnect and open Connection. The TUN service row shows its status. If it offers to install or update the service, approve the Windows prompt only for your trusted copy of PVPNASS. Check the service status again afterwards.';

  @override
  String get helpPortsQuestion =>
      'How can I use a proxy in one Windows program?';

  @override
  String get helpPortsAnswer =>
      'Choose Local ports. Leave the values at 0 for automatic assignment or set different SOCKS5 and HTTP ports from 1024 to 65535. Connect and open Proxy access on the home screen. In your program, enter 127.0.0.1, the port for the selected protocol and the credentials.';

  @override
  String get helpLaunchQuestion =>
      'Why does the app open when I sign in to Windows?';

  @override
  String get helpLaunchAnswer =>
      'Launch at Windows sign-in opens the app when you sign in. Connect on launch starts the selected connection when the app opens. You can leave the first option on and disable automatic connection.';

  @override
  String get helpThemeQuestion =>
      'How can I change the theme or reduce visual effects?';

  @override
  String get helpThemeAnswer =>
      'Choose a light, dark or system theme. Open Themes and buttons to customize the appearance. For fewer effects, set Glass effects to Low and turn off Animations. If your background disappears in dark mode, check AMOLED black.';

  @override
  String get helpBackupQuestion =>
      'How do I move subscriptions to another device?';

  @override
  String get helpBackupAnswer =>
      'Under Encrypted backup, select Create backup and set a password. Keep the password separate from the file. On the other device, select Restore, choose the file and enter the password. Review the contents before replacing local data. The standard JSON from Transfer settings does not include subscriptions.';

  @override
  String get helpResetQuestion =>
      'Will resetting settings remove my subscriptions?';

  @override
  String get helpResetAnswer =>
      'Reset settings restores the default connection and appearance preferences. It keeps subscriptions, favorites, folders, rules and saved themes. It clears latency results, backup subscription URLs and saved proxy passwords. Review the changes before confirming.';

  @override
  String get helpStatsQuestion =>
      'Why do session statistics differ from subscription usage?';

  @override
  String get helpStatsAnswer =>
      'Go back to About and open Session statistics. It shows speeds and totals for the current connection. Tap the graph to inspect a point in time. The graph clears when you disconnect. Your provider reports overall subscription usage.';

  @override
  String get helpLogsQuestion => 'How do I save the log or stop recording?';

  @override
  String get helpLogsAnswer =>
      'In About, open Application log. For connection events only, open Tunnel log. Search for part of a message. Review the report before saving it. In the shared log settings, select how long to keep entries or turn recording off. To remove existing entries, tap the trash icon and confirm.';

  @override
  String get helpReleaseQuestion => 'Where do I check for app updates?';

  @override
  String get helpReleaseAnswer =>
      'Open App updates and select Check for updates. This check needs internet access. Turn off Get beta versions to see stable releases only. Refresh your server list separately on the subscription card.';

  @override
  String get helpSeasonsQuestion =>
      'How can I choose seasonal and holiday decorations?';

  @override
  String get helpSeasonsAnswer =>
      'Open Seasons and holidays. Automatic follows the local date. Use Choose holidays to keep selected events or seasons only. Tap a card to preview it. Use My choice to keep one style or Off to hide decorations. Tap Apply to save.';

  @override
  String get pingMode => 'Mode';

  @override
  String get pingKeep => 'Keepalive';

  @override
  String get pingFresh => 'Default';

  @override
  String get pingWarmHint =>
      'Warm up once, then time requests on the same proxy connection.';

  @override
  String get pingFreshHint =>
      'Each measurement includes opening a new proxy connection.';

  @override
  String get pingHint =>
      'Results show the median. Changing these settings clears saved measurements.';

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
  String get sharedProfileLink =>
      'Several servers use the same link. If it fails, try Auto | JSON.';

  @override
  String get balancedProfile => 'Auto | JSON';

  @override
  String get balancedShort => 'Auto';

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
  String get statusNoReply => 'VPN on, waiting for a reply';

  @override
  String get tryBalanced => 'Switch to Auto (JSON)';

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
  String get nativeRoutes => 'Excluded routes';

  @override
  String get nativeLan => 'Exclude local networks';

  @override
  String get nativeLanHint =>
      'Private IPv4 networks and local IPv6 addresses connect directly. Internal VPN and DNS addresses stay in the tunnel.';

  @override
  String get nativeRouteHint =>
      'Enter one IP or subnet per line, up to 32 lines. For example, 192.168.1.0/24 or 2001:db8::/32.';

  @override
  String nativeRouteError(int line) {
    return 'Check line $line. Enter an IP or network address with a /8 or longer prefix. VPN service addresses cannot be excluded.';
  }

  @override
  String get nativeRouteLimit => 'Use up to 32 addresses or subnets.';

  @override
  String get nativeLegacyRoutes =>
      'This Android version cannot apply this many routes. Reduce the number of exclusions.';

  @override
  String get nativeRouteWarning =>
      'Excluded addresses bypass the VPN and subscription rules. PVPNASS disables exclusions when Android blocks connections without a VPN.';

  @override
  String nativeRouteCount(int count) {
    return 'Additional routes · $count';
  }

  @override
  String get nativeAndroid10 =>
      'Available on Android 10 or later, where the app can check VPN lockdown.';

  @override
  String get nativeMemory => 'Xray memory and connections';

  @override
  String get nativeMemoryDesc => 'Memory limit';

  @override
  String get nativeMemoryHint =>
      'Xray aims to stay within this amount and may exceed it. The limit excludes the app interface. Lower values can slow connections by making memory collection more frequent.';

  @override
  String nativeMiB(int size) {
    return '$size MiB';
  }

  @override
  String get nativeMiBRate => 'MiB/s';

  @override
  String get nativeGiBRate => 'GiB/s';

  @override
  String get nativeNoLimit => 'No limit';

  @override
  String get nativeTcp => 'TCP streams';

  @override
  String get nativeUdp => 'UDP flows';

  @override
  String get nativeFlowsHint =>
      'Enter 1 to 65,535 or zero for no limit. New connections are rejected while the limit is reached.';

  @override
  String get nativeFlowError => 'Enter a whole number from 0 to 65,535.';

  @override
  String nativeStats(int memory, int tcp, int udp) {
    return 'Current · $memory MiB · TCP $tcp · UDP $udp';
  }

  @override
  String get nativeWake => 'Keep the CPU awake for up to 10 minutes';

  @override
  String get nativeScreenStop => 'Disconnect VPN when the screen locks';

  @override
  String get nativeWakeHint =>
      'The CPU can stay awake with the screen off for the first 10 minutes after connecting. This uses more battery, and Android limits still apply.';

  @override
  String get nativeScreenWarning =>
      'After the screen locks, apps may connect without a VPN. Unlocking the screen does not reconnect automatically. Android Always-on VPN takes precedence.';

  @override
  String nativeExclusive(String other) {
    return 'Turning this on will turn off “$other”.';
  }

  @override
  String get nativeApplyNext => 'Changes take effect on the next connection.';

  @override
  String get nativeConfirm => 'Enable';

  @override
  String get nativeQuickTile => 'Quick Settings tile';

  @override
  String get nativeTileAdd => 'Add tile to Quick Settings';

  @override
  String get nativeTileManual =>
      'Open Android Quick Settings, tap Edit and drag PVPNASS to the active area.';

  @override
  String get nativeTileDone => 'PVPNASS tile added.';

  @override
  String get nativeTileExists => 'PVPNASS tile is already available.';

  @override
  String get nativeTileDetails => 'Show server and status on the tile';

  @override
  String get nativeTilePrivacy =>
      'Turn this off to display only the app name on the tile.';

  @override
  String get nativeSpeedIcon => 'Total speed on the notification icon';

  @override
  String nativeSingleEndpoint(String host, int socks) {
    return '$host\nSOCKS5 port · $socks';
  }

  @override
  String get nativeHotspot => 'Phone hotspot';

  @override
  String get nativeHotspotHint =>
      'Enable a password-protected Android hotspot and connect the other device. Find its gateway and IPv4 address in its Wi-Fi settings.';

  @override
  String get nativeGateway => 'Gateway address on the other device';

  @override
  String get nativeHotspotError =>
      'Check the hotspot, gateway address and internet connection on this phone. Access stays off if Android cannot verify the hotspot interface.';

  @override
  String nativeShareTime(String time) {
    return 'Time left · $time';
  }

  @override
  String get nativeShareKind => 'Share with another device';

  @override
  String get nativeAutomation => 'Tasker commands without opening the app';

  @override
  String get nativeAutomationHint =>
      'Start or stop the last successful VPN connection without a prompt.';

  @override
  String get nativeAutomationAllow => 'Allow Tasker commands';

  @override
  String get nativeAutomationWarning =>
      'Each link contains a secret token. Anyone with the link can run that command on your phone. Never share links. The clipboard and Android or Tasker logs may retain them.';

  @override
  String get nativeAutomationRequirements =>
      'Connect to the VPN in the app first and allow notifications. Commands require an unlocked phone. Always-on VPN and VPN lockdown prevent stopping. Android may restrict background launches.';

  @override
  String get nativeAutomationHow =>
      'In Tasker choose Send Intent. Set Action to android.intent.action.VIEW, Package to online.pvpnass.client and Target to Activity. Tap a command below, paste its link into Data and clear the clipboard.';

  @override
  String get nativeAutomationStart => 'Start VPN';

  @override
  String get nativeAutomationStop => 'Stop VPN';

  @override
  String get nativeAutomationToggle => 'Toggle VPN';

  @override
  String get nativeAutomationRotate => 'Replace key';

  @override
  String get nativeAutomationRotateHint =>
      'All existing links will stop working. Copy the new commands into Tasker.';

  @override
  String get nativeAutomationRevoke => 'Revoke access';

  @override
  String get nativeAutomationRevoked =>
      'Access revoked. Existing links no longer work.';

  @override
  String get nativeAutomationRotated =>
      'Key replaced. Update your Tasker links.';

  @override
  String get nativeAutomationError =>
      'Action failed. Check access to the keystore and clipboard.';

  @override
  String get nativeAutomationVpnOnly =>
      'Choose VPN or VPN with proxy to enable Tasker commands. You can still revoke existing access here.';

  @override
  String get okHttpLabel => 'OkHttp 4.12.1 compatibility mode';

  @override
  String get okHttpHint =>
      'Use HTTP/1.1 only for direct subscription downloads. When the VPN is on, the active profile controls routing.';

  @override
  String get nativeSocksEnabled => 'Enable SOCKS5 port';

  @override
  String get nativeKeepPort => 'Keep at least one proxy port enabled.';

  @override
  String get nativeMixedPort =>
      'The SOCKS5 port also accepts HTTP with the same password. Use the separate HTTP port for a different password.';

  @override
  String get nativeSeparateProxy => 'Separate credentials for each port';

  @override
  String get nativeSeparateProxyHint =>
      'Choose which ports need custom credentials. Other passwords are generated automatically. A password is always required.';

  @override
  String get nativeSocksManual => 'Custom SOCKS5 credentials';

  @override
  String get nativeHttpManual => 'Custom HTTP credentials';

  @override
  String get nativeCommonProxyReset =>
      'Saved credentials for both ports will be removed. A new shared username and password will be generated automatically each time you connect.';

  @override
  String nativeHttpEndpoint(String host, int http) {
    return '$host\nHTTP port · $http';
  }

  @override
  String get nativePinWidget => 'Add widget to home screen';

  @override
  String get nativeWidgetRequest =>
      'Android will ask you to confirm. The widget shows the last known status and opens the app without connecting.';

  @override
  String get nativeWidgetManual =>
      'Press and hold an empty spot on the home screen and select Widgets → PVPNASS.';

  @override
  String get networkFilterLabel => 'Network and data filters';

  @override
  String get networkFilterOff => 'Show all servers';

  @override
  String get networkFilterNetwork => 'Match the current network';

  @override
  String get networkFilterNetworkHint =>
      'In a name or tag, only WiFi includes Wi-Fi and Ethernet, and only Mobile means mobile data. If the network type is unknown, both remain visible.';

  @override
  String get networkFilterQuota => 'Hide servers with no data left';

  @override
  String get networkFilterQuotaShort => 'Remaining data';

  @override
  String get networkFilterQuotaHint =>
      'Uses the subscription’s data allowance at the last update. Unlimited plans and servers without usage data stay visible.';

  @override
  String get networkFilterSelection =>
      'Filters only affect the list. Your selection and connection stay the same.';

  @override
  String get networkFilterWifi => 'Wi-Fi';

  @override
  String get networkFilterMobile => 'Mobile data';

  @override
  String get networkFilterEthernet => 'Ethernet';

  @override
  String get networkFilterUnknown => 'Unknown network type';

  @override
  String get networkFilterMetered => 'Metered';

  @override
  String get networkFilterUnmetered => 'Unmetered in Android';

  @override
  String get networkFilterWifiWarning =>
      'The selected server is marked only WiFi. It may not work on this network.';

  @override
  String get networkFilterMobileWarning =>
      'The selected server is marked only Mobile. It may not work on this network.';

  @override
  String get networkFilterQuotaWarning =>
      'The provider reports no remaining data for the selected server’s subscription.';

  @override
  String get networkFilterPaused => 'Filtering paused';

  @override
  String networkFilterHidden(int count) {
    return 'Hidden by filters · $count';
  }

  @override
  String get networkFilterSelected => 'Selected server hidden by filters';

  @override
  String get networkFilterResume => 'Resume filtering';

  @override
  String get networkFilterShowAll => 'Show all servers';

  @override
  String get nativeActiveOutbounds => 'Active outbounds';

  @override
  String get nativeActiveOutboundsHint =>
      'Show each outbound’s position in the JSON and its open stream count. Several outbounds may be active at once.';

  @override
  String get nativeNoOutbounds => 'No active proxy streams';

  @override
  String nativeOutboundCount(int index, int count) {
    return 'Outbound $index · streams $count';
  }

  @override
  String nativeOutboundMore(int count) {
    return 'More outbounds · $count';
  }

  @override
  String get nativeStickerEmpty => 'No sticker selected';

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
  String sortForSubscription(String name) {
    return 'Server order for “$name”';
  }

  @override
  String get sortInherit => 'Use the general order';

  @override
  String get sortRecommended => 'Use the provider’s recommendation';

  @override
  String get measureAndPick => 'Measure and select';

  @override
  String get measureAndPickHint =>
      'Test compatible servers in this list and select the lowest latency without connecting.';

  @override
  String get pickRecentHint =>
      'Already connected. Use results from the last 5 minutes. Switching servers briefly interrupts the connection.';

  @override
  String get serverListChanged =>
      'The server list changed. Select a server again.';

  @override
  String get pickNoRecent =>
      'No recent results. Stop the current connection and tap “Measure and select”.';

  @override
  String get pickNoCompatible =>
      'No compatible servers with the same routing source. Reset the filter or select a profile manually.';

  @override
  String get pickOutdated =>
      'The list, connection or test conditions changed. Try selecting again.';

  @override
  String pickedServer(String name, int ms) {
    return 'Selected $name · $ms ms';
  }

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
  String get logsEmpty => 'No log entries yet';

  @override
  String get logsNoMatches => 'No matching log entries';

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
      'Use subscription JSON routes first. Choose the DNS source separately. Without JSON or when turned off, server parameters and app rules apply.';

  @override
  String get connectionSummary => 'Startup and server switching';

  @override
  String get routingProvider =>
      'This server has a JSON profile. Xray will use its routes on the next connection. DNS can be set independently in DNS settings. Turn this off to use app routing.';

  @override
  String get routingLink =>
      'The selected server only has a link. Xray will use its parameters and app rules. If a JSON profile becomes available, it takes priority.';

  @override
  String get routingManual =>
      'The next connection will use the primary server and app rules. Routing and DNS from JSON are disabled.';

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
      'Each subscription has its own update interval, HWID, User-Agent, latency, DNS and home screen options.';

  @override
  String get muxLabel => 'Multiplex streams (Mux)';

  @override
  String get muxHint =>
      'Shares one connection between multiple streams. TCP only by default. Requires server support. Applies to regular VMess and VLESS TCP links without Vision, REALITY or masks. JSON profiles and probes are unchanged. If downloads slow down, disable Mux and reconnect.';

  @override
  String get fragmentLabel => 'Split the TLS handshake (Fragment)';

  @override
  String get fragmentInactive => 'Fragment is unavailable for this server.';

  @override
  String get muxInactive => 'Mux is unavailable for this server.';

  @override
  String get linkOptionsSaved =>
      'Enabled options apply to other compatible servers. You can turn them off here.';

  @override
  String get fragmentHint =>
      'On the next connection, splits the first TLS message on the main server link. Limited to standard VLESS, VMess and Trojan over TCP with TLS. Skips JSON, masks, flow, ECH and REALITY. Turn it off if the connection fails.';

  @override
  String get portLabel => 'SOCKS port outside TUN (0 for automatic)';

  @override
  String get logLevel => 'Core log level';

  @override
  String get geoHint =>
      'Bundled geoip.dat and geosite.dat follow the core release.';

  @override
  String get releaseHint =>
      'PVPNASS will verify SHA-256, the APK signature and compatibility. After downloading, you can install the update or defer it.';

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
  String get failSubEncryptedTitle =>
      'Your provider sent an encrypted subscription';

  @override
  String get failSubRouteTitle =>
      'The subscription route changed or is unavailable';

  @override
  String get failSubRedirectTitle => 'Unsafe subscription redirect';

  @override
  String get failSubRedirectAction =>
      'The redirect would share your link or password with another site. Ask your provider for a direct link.';

  @override
  String get failSubActiveTitle => 'The update affects the active connection';

  @override
  String get failSubActiveAction =>
      'Your current profile is safe. Disconnect the VPN when ready and refresh the subscription again.';

  @override
  String get failSubRouteAction =>
      'Wait for the VPN to finish switching, then try again. An active profile requires a public HTTPS link.';

  @override
  String get failSubEncryptedAction =>
      'Ask your provider for a standard Xray link or an unencrypted JSON profile.';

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
  String importUnsupportedSchemes(String names) {
    return 'This version of Xray does not support $names. Ask your provider for a link using a supported protocol.';
  }

  @override
  String get importUnsupportedHysteria =>
      'Hysteria 2 requires a separate link from your provider.';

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

  @override
  String get androidProtectionUnknown =>
      'Check always-on VPN and Block connections without VPN in Android settings.';

  @override
  String get androidProtectionOff =>
      'Always-on VPN and Block connections without VPN are off.';

  @override
  String get androidProtectionAlways =>
      'Always-on VPN is on. Traffic can bypass the VPN if it disconnects.';

  @override
  String get androidProtectionLocked =>
      'Always-on VPN is on. Android blocks connections without VPN.';

  @override
  String get androidProtectionWarning =>
      'Apps excluded from the VPN may lose internet access.';

  @override
  String get prefsTransfer => 'Transfer settings';

  @override
  String get prefsScope =>
      'Text size, glass quality, animations, folder swipes, haptics, ping sample count and timeout. Excludes subscriptions and connection details.';

  @override
  String get prefsExport => 'Export to file';

  @override
  String get prefsImport => 'Import from file';

  @override
  String get prefsConfirm => 'Apply settings from file?';

  @override
  String get prefsChange =>
      'Only settings in the file will be updated. Changing ping conditions clears previous measurements.';

  @override
  String get prefsInvalid =>
      'This settings file is damaged, too large or incompatible with this version.';

  @override
  String get prefsRestored => 'Settings applied';

  @override
  String get linuxHelperProtocol => 'TUN helper protocol';

  @override
  String get linuxLicensesSummary =>
      'App and helper · GPL-3.0-or-later / Xray · MPL-2.0';

  @override
  String get linuxTunnelInfo =>
      'The system tunnel covers IPv4 and IPv6. Confirm the request from polkit to allow the helper to set up routes and DNS.';

  @override
  String get linuxProtectOnCrash => 'Block traffic if the core stops';

  @override
  String get linuxProtectHint =>
      'If Xray cannot restart, traffic stays blocked until you disconnect. Closing the app ends this protection.';

  @override
  String get linuxLaunch => 'Open at sign-in';

  @override
  String get linuxLaunchHint =>
      'PVPNASS opens when you sign in. Use the separate auto-connect switch to start a tunnel.';

  @override
  String get linuxTrayHint =>
      'Hiding the window keeps the tunnel running. Reopen PVPNASS from the tray or app menu. Closing the window or choosing Quit disconnects.';

  @override
  String get linuxNoTray =>
      'No system tray detected. Minimize to the taskbar and reopen from the app menu. Closing the window disconnects.';

  @override
  String get linuxPerAppInfo =>
      'Rules by app need access to other processes. Use site and IP rules instead.';

  @override
  String get linuxDnsInfo =>
      'Set DNS using IP addresses, including in HTTPS URLs. This avoids sending lookups back into the tunnel.';

  @override
  String get linuxMissing =>
      'TUN helper not found. Reinstall the PVPNASS package and polkit.';

  @override
  String get linuxDenied =>
      'Network permission was not granted. Check the polkit prompt and retry.';

  @override
  String get linuxBusy =>
      'A tunnel or network rule conflicts with this session. Check other VPNs before retrying.';

  @override
  String get linuxNoTun => 'TUN is unavailable. Check access to /dev/net/tun.';

  @override
  String get linuxNoDns =>
      'Cannot set up DNS. Check systemd-resolved and the profile DNS settings.';

  @override
  String get linuxCleanupFailed =>
      'The tunnel may still be active. Check routes and DNS before reconnecting.';

  @override
  String get linuxUnsupported =>
      'Some profile rules cannot be applied. Check the DNS and per-app rules or choose a different server.';

  @override
  String get linuxWaiting =>
      'No network. Waiting for the connection to return…';

  @override
  String get linuxRecovering => 'Restarting the VPN core…';

  @override
  String get linuxBlocked =>
      'Traffic blocked after a failure. Disconnect to release the tunnel.';

  @override
  String get linuxHelpTunnel => 'How do I enable the system tunnel?';

  @override
  String get linuxHelpWindow => 'What happens when I close the window?';

  @override
  String get linuxHelpRouting => 'Which rules can I use?';

  @override
  String get linuxSwitchHint =>
      'The VPN tunnel stays open while servers switch. Connections may pause briefly.';

  @override
  String get linuxConfirmSwitch =>
      'Ask before switching servers. The VPN tunnel stays open while the new server starts.';

  @override
  String get linuxRestoreSwitch =>
      'If the new server cannot start, try the previous one once. If neither server is running, traffic stays blocked until you disconnect.';

  @override
  String get linuxSwitchUnconfirmed =>
      'The helper did not confirm the switch. Disconnect before trying again.';
}
