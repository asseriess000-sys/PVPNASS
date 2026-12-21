// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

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
      'The PVPNASS file includes the current style and selected images. Imports open in preview.';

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
      'Applies to app rules. Profile DNS takes priority. DNS queries do not block IP traffic.';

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
      'Choose a PNG, JPEG or WebP up to 10 MB and 16 megapixels.';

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
  String get themeWallpaper => 'Wallpaper';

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
      'Xray reads site names from HTTP, TLS and QUIC without replacing the destination IP. Turning this off may prevent domain rules from matching. Applies to app rules only.';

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
      'A port is busy. Choose different SOCKS5 and HTTP ports in Connection settings.';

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
      'Device traffic is not captured. Configure SOCKS5 or HTTP in the app you want to use. After starting, open Proxy access on the home screen. Each start creates a new password.';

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
      'Proxy stopped. Credentials will change on the next start.';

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
      'On the next connection, routing and DNS from the subscription JSON take priority. Without JSON or with this option off, the server settings and app rules apply.';

  @override
  String get connectionSummary => 'Startup and server switching';

  @override
  String get routingProvider =>
      'The selected server has a JSON profile. Xray will use its routing and DNS on the next connection. Turn this option off to use app rules.';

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
      'Edit HWID and User-Agent in the subscription card.';

  @override
  String get muxLabel => 'Multiplex streams (Mux)';

  @override
  String get muxHint =>
      'On your next connection, several TCP streams can share one connection. Only for standard VMess and VLESS links over TCP without Vision, REALITY or custom masks. JSON profiles, UDP and latency tests are unchanged. Requires server support. If downloads slow down, turn Mux off and reconnect.';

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
