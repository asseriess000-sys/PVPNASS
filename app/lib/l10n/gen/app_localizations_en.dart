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
      'System notifications are off. Results will appear in the app.';

  @override
  String get providerOnStart => 'Refresh on startup';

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
      'Automatic installation failed. Open the verified file in the Android installer? No new download is needed.';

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
  String get releaseVerified => 'SHA-256 verified. Installing update…';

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
      'Switching servers changes the proxy password and closes Wi-Fi sharing.';

  @override
  String get proxyStart => 'Start proxy';

  @override
  String get proxyStop => 'Stop proxy';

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
  String get updateBeta => 'Include beta versions';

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
      'Some instructions were skipped. You can review up to 5 embedded profiles totaling 64 KiB. External links and requests to disable routing are ignored.';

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
      'Press and hold or right-click a server row and choose View JSON. When both versions are available, compare Original profile JSON and Configuration for Xray. The second shows settings for the next connection. The text may contain access keys.';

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
      'Check Disconnect VPN when the screen locks. Unlocking the screen does not restart the VPN after this stop. If it only happens in the background, check Battery optimization in System. Enabling Keep the CPU awake increases battery use.';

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
      'Go back to About and select Check for updates. This check needs internet access. Turn off Include beta versions to see stable releases only. Refreshing servers is a separate action on the subscription card.';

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
  String get nativeWake => 'Keep the CPU awake';

  @override
  String get nativeScreenStop => 'Disconnect VPN when the screen locks';

  @override
  String get nativeWakeHint =>
      'The screen can turn off while the CPU stays awake during a VPN session. This uses more battery. On Xiaomi, battery saver may still restrict the app.';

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
      'If a subscription fails to load, try the Android client with HTTP/1.1. This only changes direct downloads. Retries through the local proxy work as before.';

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
      'Android will ask you to confirm. The widget opens the app without connecting.';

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
      'Servers marked only WiFi or only Mobile in a name or tag are shown on matching networks. If the network is unknown, both remain visible.';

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
      'PVPNASS will verify SHA-256 and the APK signature, then start installation. If prompted by Android, allow installs from PVPNASS and return to the app.';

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
}
