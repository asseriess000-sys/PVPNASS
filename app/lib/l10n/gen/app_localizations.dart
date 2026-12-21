import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  /// Direct DNS value when Android uses system DNS for VPN endpoints
  ///
  /// In en, this message translates to:
  /// **'Automatic · Android resolves VPN server addresses'**
  String get androidDnsAutomatic;

  /// How to restore the default Android endpoint resolver after setting a custom DNS address
  ///
  /// In en, this message translates to:
  /// **'Clear the direct DNS field and save to restore automatic selection.'**
  String get androidDnsResetHint;

  /// Explicit action after the read-only check
  ///
  /// In en, this message translates to:
  /// **'Add missing JSON ({count})'**
  String fillProfiles(int count);

  /// Only adds missing profiles for exact matches
  ///
  /// In en, this message translates to:
  /// **'Original links are kept. Automatic server groups appear as a separate option. Select a profile and reconnect to use it.'**
  String get fillExplanation;

  /// Automatic format change needs manual review
  ///
  /// In en, this message translates to:
  /// **'The provider changed the format and server list. Your saved links were kept.'**
  String get formatChange;

  /// How to approve a new subscription format
  ///
  /// In en, this message translates to:
  /// **'Check the response before refreshing manually.'**
  String get reviewFormat;

  /// Read-only subscription check action
  ///
  /// In en, this message translates to:
  /// **'Check without saving'**
  String get inspectSubscription;

  /// Explains the read-only request before the user starts it
  ///
  /// In en, this message translates to:
  /// **'Uses your current settings to fetch the subscription. Saved servers and rules stay unchanged.'**
  String get inspectNote;

  /// Counts of stored servers and profiles with JSON or routing rules
  ///
  /// In en, this message translates to:
  /// **'On device • Servers {total} · JSON {profiles} · Rules {rules}'**
  String inspectStored(Object profiles, Object rules, Object total);

  /// Counts from the candidate subscription after merging responses
  ///
  /// In en, this message translates to:
  /// **'Panel response • Servers {total} · JSON {profiles} · Rules {rules}'**
  String inspectResponse(Object profiles, Object rules, Object total);

  /// Number of profiles in the secondary response
  ///
  /// In en, this message translates to:
  /// **'Additional request • {count} JSON'**
  String inspectSupplement(Object count);

  /// Guidance when the additional request produced no profiles
  ///
  /// In en, this message translates to:
  /// **'No JSON profiles in the additional response. Ask your provider to check the subscription URL and format for PVPNASS.'**
  String get inspectNotFound;

  /// Guidance when only links are available
  ///
  /// In en, this message translates to:
  /// **'Only links were received. Ask your provider for an Xray JSON subscription to get their routing rules.'**
  String get inspectLinks;

  /// Presence of the device limit and traffic reset headers
  ///
  /// In en, this message translates to:
  /// **'Active HWID in response — {hwid}. Traffic reset date — {refill}.'**
  String inspectMetadata(Object hwid, Object refill);

  /// Header is present in the response
  ///
  /// In en, this message translates to:
  /// **'present'**
  String get inspectYes;

  /// Header is missing from the response
  ///
  /// In en, this message translates to:
  /// **'absent'**
  String get inspectNo;

  /// Format detected before merging additional profiles
  ///
  /// In en, this message translates to:
  /// **'Primary response • {format}'**
  String inspectFormat(Object format);

  /// Plain subscription text containing share links
  ///
  /// In en, this message translates to:
  /// **'Link list'**
  String get inspectPlain;

  /// Routing preference prevents applying provider rules
  ///
  /// In en, this message translates to:
  /// **'JSON rules are disabled in routing settings.'**
  String get inspectRulesDisabled;

  /// How to use the result of a read-only check
  ///
  /// In en, this message translates to:
  /// **'To apply the new profiles, tap Refresh and reconnect.'**
  String get inspectChange;

  /// Empty search results in the Android app picker
  ///
  /// In en, this message translates to:
  /// **'No apps found. Change your search or show system apps.'**
  String get androidAppsNoMatches;

  /// Recovery after a failed package enumeration
  ///
  /// In en, this message translates to:
  /// **'Could not load the app list. Try refreshing it or go back to keep your settings.'**
  String get androidAppsUnavailable;

  /// Explanation for previously selected packages missing from Android
  ///
  /// In en, this message translates to:
  /// **'Android did not return some selected packages. Refresh the list or uncheck them to remove them from this rule.'**
  String get androidAppsMissing;

  /// Connection status during a queued profile change
  ///
  /// In en, this message translates to:
  /// **'Waiting to switch servers'**
  String get swapQueued;

  /// Current connection survives a rejected change
  ///
  /// In en, this message translates to:
  /// **'Profile validation failed. The current connection is unchanged.'**
  String get swapInvalid;

  /// Title for the prepared Xray configuration
  ///
  /// In en, this message translates to:
  /// **'Configuration for Xray'**
  String get preparedJson;

  /// Origin of DNS and routing in a profile built from a URL
  ///
  /// In en, this message translates to:
  /// **'The provider sent a link. DNS and routes come from your app settings.'**
  String get generatedFromLink;

  /// How a preview differs from the original profile
  ///
  /// In en, this message translates to:
  /// **'Preview for the next connection. The app supplies inbounds and service settings.'**
  String get preparedJsonInfo;

  /// Windows preview uses example port numbers
  ///
  /// In en, this message translates to:
  /// **'Example ports. The app picks available ports at connection time.'**
  String get previewPorts;

  /// Existing data retained after rejecting a damaged refresh
  ///
  /// In en, this message translates to:
  /// **'Some entries are invalid. Your previous subscription was kept.'**
  String get damagedRefresh;

  /// One-based positions of problematic entries in the subscription
  ///
  /// In en, this message translates to:
  /// **'Check entries numbered {positions}.'**
  String invalidEntries(Object positions);

  /// How to resolve a damaged update
  ///
  /// In en, this message translates to:
  /// **'Check the format with your provider, then refresh again.'**
  String get damagedAction;

  /// Warning after a partially successful first import
  ///
  /// In en, this message translates to:
  /// **'Some entries were skipped.'**
  String get partialProfile;

  /// Failure preparing a preview for Xray
  ///
  /// In en, this message translates to:
  /// **'Could not prepare the profile. Check routing settings and JSON format.'**
  String get previewFailed;

  /// Font size relative to system scale
  ///
  /// In en, this message translates to:
  /// **'Text size · {value}%'**
  String scalePercent(int value);

  /// Example rates for the Android notification preview
  ///
  /// In en, this message translates to:
  /// **'Speed ↓ 2456  ↑ 310 {unit}'**
  String sampleTransfer(String unit);

  /// Server folders
  ///
  /// In en, this message translates to:
  /// **'Server folders'**
  String get folderVisibility;

  /// Move up
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get moveTabUp;

  /// Move down
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get moveTabDown;

  /// Reorder
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get orderTabsAction;

  /// Light from
  ///
  /// In en, this message translates to:
  /// **'Light from'**
  String get dayStartAt;

  /// Dark from
  ///
  /// In en, this message translates to:
  /// **'Dark from'**
  String get nightStartAt;

  /// Choose different times for light and dark mode
  ///
  /// In en, this message translates to:
  /// **'Choose different times for light and dark mode'**
  String get differentTime;

  /// Text preview
  ///
  /// In en, this message translates to:
  /// **'Text preview'**
  String get sampleScale;

  /// Decrease text size
  ///
  /// In en, this message translates to:
  /// **'Decrease text size'**
  String get smallerText;

  /// Increase text size
  ///
  /// In en, this message translates to:
  /// **'Increase text size'**
  String get largerText;

  /// Interface
  ///
  /// In en, this message translates to:
  /// **'Interface'**
  String get settingsStyleTitle;

  /// System
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsSystemTitle;

  /// Show last measured latency
  ///
  /// In en, this message translates to:
  /// **'Show last measured latency'**
  String get alertLatency;

  /// Show switch server button
  ///
  /// In en, this message translates to:
  /// **'Show switch server button'**
  String get alertSwitch;

  /// When the widget is tapped
  ///
  /// In en, this message translates to:
  /// **'When the widget is tapped'**
  String get shortcutTarget;

  /// PVPNASS widget
  ///
  /// In en, this message translates to:
  /// **'PVPNASS widget'**
  String get widgetName;

  /// Notification preview
  ///
  /// In en, this message translates to:
  /// **'Notification preview'**
  String get alertSample;

  /// Swipe right to check latency. Hold a server to open its menu.
  ///
  /// In en, this message translates to:
  /// **'Swipe right to check latency. Hold a server to open its menu.'**
  String get gestureLegend;

  /// Wait for the current operation to finish
  ///
  /// In en, this message translates to:
  /// **'Wait for the current operation to finish'**
  String get swapBusy;

  /// Switch server
  ///
  /// In en, this message translates to:
  /// **'Switch server'**
  String get swapNow;

  /// Ask before switching servers
  ///
  /// In en, this message translates to:
  /// **'Ask before switching servers'**
  String get swapAsk;

  /// Switching briefly disconnects the VPN. Traffic may use the direct connection during this interval.
  ///
  /// In en, this message translates to:
  /// **'Switching briefly disconnects the VPN. Traffic may use the direct connection during this interval.'**
  String get swapHint;

  /// Return to the previous server if startup fails
  ///
  /// In en, this message translates to:
  /// **'Return to the previous server if startup fails'**
  String get swapRestore;

  /// The new server failed to start. Your previous connection was restored.
  ///
  /// In en, this message translates to:
  /// **'The new server failed to start. Your previous connection was restored.'**
  String get swapReturned;

  /// The switch did not finish. Check your connection status.
  ///
  /// In en, this message translates to:
  /// **'The switch did not finish. Check your connection status.'**
  String get swapError;

  /// This profile is unavailable. Your current connection was kept.
  ///
  /// In en, this message translates to:
  /// **'This profile is unavailable. Your current connection was kept.'**
  String get swapBad;

  /// Block ad domains with GeoSite
  ///
  /// In en, this message translates to:
  /// **'Block ad domains with GeoSite'**
  String get adFilter;

  /// Resolve IP addresses for routing
  ///
  /// In en, this message translates to:
  /// **'Resolve IP addresses for routing'**
  String get resolverMode;

  /// Automatic
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get resolverAuto;

  /// Domain only
  ///
  /// In en, this message translates to:
  /// **'Domain only'**
  String get resolverNone;

  /// If no match
  ///
  /// In en, this message translates to:
  /// **'If no match'**
  String get resolverMiss;

  /// On demand
  ///
  /// In en, this message translates to:
  /// **'On demand'**
  String get resolverDemand;

  /// Mark VPN as a metered network
  ///
  /// In en, this message translates to:
  /// **'Mark VPN as a metered network'**
  String get meteredVpn;

  /// Tunnel packet size (MTU)
  ///
  /// In en, this message translates to:
  /// **'Tunnel packet size (MTU)'**
  String get mobileMtu;

  /// Android installer
  ///
  /// In en, this message translates to:
  /// **'Android installer'**
  String get systemInstaller;

  /// Open installer
  ///
  /// In en, this message translates to:
  /// **'Open installer'**
  String get useInstaller;

  /// Automatic installation failed. Open the verified file in the Android installer? No new download is needed.
  ///
  /// In en, this message translates to:
  /// **'Automatic installation failed. Open the verified file in the Android installer? No new download is needed.'**
  String get installFallback;

  /// Remove subscription
  ///
  /// In en, this message translates to:
  /// **'Remove subscription'**
  String get forgetSub;

  /// Which subscription do you want to remove?
  ///
  /// In en, this message translates to:
  /// **'Which subscription do you want to remove?'**
  String get pickRemoval;

  /// This removes the subscription and its servers from this device. You’ll need the link to add it again. Your plan with the provider stays active.
  ///
  /// In en, this message translates to:
  /// **'This removes the subscription and its servers from this device. You’ll need the link to add it again. Your plan with the provider stays active.'**
  String get forgetWarning;

  /// Disconnect from this subscription’s server first.
  ///
  /// In en, this message translates to:
  /// **'Disconnect from this subscription’s server first.'**
  String get forgetActive;

  /// Subscription removed from this device
  ///
  /// In en, this message translates to:
  /// **'Subscription removed from this device'**
  String get forgetDone;

  /// Choose a subscription
  ///
  /// In en, this message translates to:
  /// **'Choose a subscription'**
  String get chooseSub;

  /// Subscription details
  ///
  /// In en, this message translates to:
  /// **'Subscription details'**
  String get subDetails;

  /// Add subscription
  ///
  /// In en, this message translates to:
  /// **'Add subscription'**
  String get subAdd;

  /// Selected
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get subCurrent;

  /// Keep
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get subKeep;

  /// The list of subscriptions has changed. Reopen the menu.
  ///
  /// In en, this message translates to:
  /// **'The list of subscriptions has changed. Reopen the menu.'**
  String get subGone;

  /// Subscription #{number}
  ///
  /// In en, this message translates to:
  /// **'Subscription #{number}'**
  String subNumber(String number);

  /// What’s new
  ///
  /// In en, this message translates to:
  /// **'What’s new'**
  String get releaseHistory;

  /// New
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get releaseNew;

  /// Improvements
  ///
  /// In en, this message translates to:
  /// **'Improvements'**
  String get releaseBetter;

  /// Fixes
  ///
  /// In en, this message translates to:
  /// **'Fixes'**
  String get releaseFixes;

  /// GitHub version tag
  ///
  /// In en, this message translates to:
  /// **'v{version}'**
  String releaseTag(String version);

  /// Published digest
  ///
  /// In en, this message translates to:
  /// **'SHA-256\n{checksum}'**
  String releaseHash(String checksum);

  /// Update to v{version}
  ///
  /// In en, this message translates to:
  /// **'Update to v{version}'**
  String releaseTo(String version);

  /// File and verification
  ///
  /// In en, this message translates to:
  /// **'File and verification'**
  String get releaseDetails;

  /// GitHub temporarily limited requests. Try again after {time}.
  ///
  /// In en, this message translates to:
  /// **'GitHub temporarily limited requests. Try again after {time}.'**
  String releaseLimited(String time);

  /// A new network invalidated the pending samples.
  ///
  /// In en, this message translates to:
  /// **'Network changed. Start a new latency test.'**
  String get pingNetworkChanged;

  /// Subscription link
  ///
  /// In en, this message translates to:
  /// **'Subscription link'**
  String get welcomeLink;

  /// Continue
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get welcomeContinue;

  /// Paste your provider’s link or use a QR code.
  ///
  /// In en, this message translates to:
  /// **'Paste your provider’s link or use a QR code.'**
  String get welcomeDescription;

  /// Verifying file…
  ///
  /// In en, this message translates to:
  /// **'Verifying file…'**
  String get releaseCheckFile;

  /// Download, verify and install
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get saveRelease;

  /// An active connection prevents installation
  ///
  /// In en, this message translates to:
  /// **'Disconnect the VPN in PVPNASS and try updating again.'**
  String get releaseBusy;

  /// Download error
  ///
  /// In en, this message translates to:
  /// **'Could not download the update. Check your connection and free space.'**
  String get releaseDownloadFailed;

  /// Installer error or cancellation
  ///
  /// In en, this message translates to:
  /// **'Installation did not finish. Check installation permissions or download the file from GitHub.'**
  String get releaseInstallFailed;

  /// Windows update confirmation
  ///
  /// In en, this message translates to:
  /// **'After verifying SHA-256, PVPNASS will close, update and reopen. The ZIP edition opens the setup wizard.'**
  String get releaseWindowsHint;

  /// The file could not be verified and was not saved.
  ///
  /// In en, this message translates to:
  /// **'The file could not be verified and was not saved.'**
  String get releaseMismatch;

  /// Downloading update…
  ///
  /// In en, this message translates to:
  /// **'Downloading update…'**
  String get releaseFetching;

  /// Waiting for installation
  ///
  /// In en, this message translates to:
  /// **'SHA-256 verified. Installing update…'**
  String get releaseVerified;

  /// Import theme
  ///
  /// In en, this message translates to:
  /// **'Import theme'**
  String get themePackIn;

  /// Export theme
  ///
  /// In en, this message translates to:
  /// **'Export theme'**
  String get themePackOut;

  /// The PVPNASS file includes the current style and selected images. Imports open in preview.
  ///
  /// In en, this message translates to:
  /// **'The PVPNASS file includes the current style and selected images. Imports open in preview.'**
  String get themePackInfo;

  /// Could not open this PVPNASS theme. Check its format and file size.
  ///
  /// In en, this message translates to:
  /// **'Could not open this PVPNASS theme. Check its format and file size.'**
  String get themePackError;

  /// Day and night
  ///
  /// In en, this message translates to:
  /// **'Day and night'**
  String get themeDayCycle;

  /// Examples include example.org, *.example.net, 192.0.2.0/24, geosite:youtube, geoip:ru
  ///
  /// In en, this message translates to:
  /// **'Examples include example.org, *.example.net, 192.0.2.0/24, geosite:youtube, geoip:ru'**
  String get selExamples;

  /// Emerald
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get scEmerald;

  /// Business
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get scBusiness;

  /// Dawn
  ///
  /// In en, this message translates to:
  /// **'Dawn'**
  String get scDawn;

  /// Titanium
  ///
  /// In en, this message translates to:
  /// **'Titanium'**
  String get scTitan;

  /// Terminal
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get scTerminal;

  /// Obsidian
  ///
  /// In en, this message translates to:
  /// **'Obsidian'**
  String get scObsidian;

  /// Liquid glass
  ///
  /// In en, this message translates to:
  /// **'Liquid glass'**
  String get scGlass;

  /// Midnight silk
  ///
  /// In en, this message translates to:
  /// **'Midnight silk'**
  String get scSilk;

  /// Golden silk
  ///
  /// In en, this message translates to:
  /// **'Golden silk'**
  String get scGold;

  /// Sapphire silk
  ///
  /// In en, this message translates to:
  /// **'Sapphire silk'**
  String get scSapphire;

  /// Teal aura
  ///
  /// In en, this message translates to:
  /// **'Teal aura'**
  String get scTeal;

  /// Esports
  ///
  /// In en, this message translates to:
  /// **'Esports'**
  String get scEsports;

  /// Alps
  ///
  /// In en, this message translates to:
  /// **'Alps'**
  String get scAlps;

  /// Winter tale
  ///
  /// In en, this message translates to:
  /// **'Winter tale'**
  String get scFrost;

  /// New Year
  ///
  /// In en, this message translates to:
  /// **'New Year'**
  String get scHoliday;

  /// Forest lake
  ///
  /// In en, this message translates to:
  /// **'Forest lake'**
  String get scForestLake;

  /// Fuji
  ///
  /// In en, this message translates to:
  /// **'Fuji'**
  String get scFuji;

  /// Dolphins
  ///
  /// In en, this message translates to:
  /// **'Dolphins'**
  String get scDolphin;

  /// Fluffy cat
  ///
  /// In en, this message translates to:
  /// **'Fluffy cat'**
  String get scKitten;

  /// Puppy
  ///
  /// In en, this message translates to:
  /// **'Puppy'**
  String get scDog;

  /// Owl
  ///
  /// In en, this message translates to:
  /// **'Owl'**
  String get scOwl;

  /// Cat eyes
  ///
  /// In en, this message translates to:
  /// **'Cat eyes'**
  String get scEyes;

  /// Light glass
  ///
  /// In en, this message translates to:
  /// **'Light glass'**
  String get scCloud;

  /// Scene button
  ///
  /// In en, this message translates to:
  /// **'Scene button'**
  String get studioDynamic;

  /// Day
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get studioDay;

  /// Night
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get studioNight;

  /// Custom files
  ///
  /// In en, this message translates to:
  /// **'Custom files'**
  String get studioCustom;

  /// Full screen
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get studioView;

  /// Change state
  ///
  /// In en, this message translates to:
  /// **'Change state'**
  String get studioPhase;

  /// Selectors
  ///
  /// In en, this message translates to:
  /// **'Selectors'**
  String get selTitle;

  /// Manage named local sets of selector rules
  ///
  /// In en, this message translates to:
  /// **'Routing profiles'**
  String get selProfiles;

  /// Save a snapshot of the current selectors
  ///
  /// In en, this message translates to:
  /// **'Save current rules as a profile'**
  String get selSaveSet;

  /// List of named local selector snapshots
  ///
  /// In en, this message translates to:
  /// **'Saved on this device'**
  String get selSavedSets;

  /// Name for a saved routing profile
  ///
  /// In en, this message translates to:
  /// **'Profile name'**
  String get selSetName;

  /// Confirm replacing a stored profile with the same name
  ///
  /// In en, this message translates to:
  /// **'Overwrite the saved profile?'**
  String get selOverwrite;

  /// Local selector snapshot was saved
  ///
  /// In en, this message translates to:
  /// **'Profile saved'**
  String get selSetSaved;

  /// Storage limits for local selector profiles
  ///
  /// In en, this message translates to:
  /// **'Save up to 12 profiles, 4 MB in total. Replace an existing profile or delete one.'**
  String get selSetLimit;

  /// Data included in a portable selectors file and privacy limits
  ///
  /// In en, this message translates to:
  /// **'The file includes site and IP lists, actions, order and enabled states. Profile names, group names and server details stay on this device. Choose separate servers again on import.'**
  String get selFileScope;

  /// Invalid, incompatible or oversized selector file
  ///
  /// In en, this message translates to:
  /// **'Choose a PVPNASS routing file up to 1 MB with 1–24 valid groups.'**
  String get selFileInvalid;

  /// Failure of the system file picker or file operations
  ///
  /// In en, this message translates to:
  /// **'Could not read or save the routing file.'**
  String get selFileError;

  /// Preview imported routing rules before applying them
  ///
  /// In en, this message translates to:
  /// **'Review imported rules'**
  String get selFileReview;

  /// Neutral name for an imported selector
  ///
  /// In en, this message translates to:
  /// **'Group {number}'**
  String selGroupNumber(int number);

  /// Server bindings required before applying a profile
  ///
  /// In en, this message translates to:
  /// **'Choose a server for each separate route, including disabled groups.'**
  String get selBind;

  /// Apply this routing profile after confirmation
  ///
  /// In en, this message translates to:
  /// **'Apply rules'**
  String get selApply;

  /// Confirmation prompt before replacing selectors
  ///
  /// In en, this message translates to:
  /// **'Replace the current rules?'**
  String get selReplace;

  /// Consequences and priority of activating new selectors
  ///
  /// In en, this message translates to:
  /// **'All current groups will be replaced, including disabled ones. Saved profiles stay intact. Direct routes bypass the VPN. The new rules apply on the next connection unless the server uses JSON rules.'**
  String get selReplaceHint;

  /// Routing selector replacement succeeded
  ///
  /// In en, this message translates to:
  /// **'Rules saved for the next connection'**
  String get selApplied;

  /// A server binding or the active rules changed during preview
  ///
  /// In en, this message translates to:
  /// **'Rules or servers changed. Reopen routing profiles and check your selections.'**
  String get selOutdated;

  /// Routing action dropdown label in the selector editor
  ///
  /// In en, this message translates to:
  /// **'Action for matching addresses'**
  String get selAction;

  /// Use the current primary proxy even if a routing preset would bypass it
  ///
  /// In en, this message translates to:
  /// **'Use the main VPN server'**
  String get selPrimary;

  /// Route matching traffic directly without the VPN
  ///
  /// In en, this message translates to:
  /// **'Connect directly'**
  String get selDirect;

  /// Block matching connections
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get selBlock;

  /// Choose an individual server link for matching traffic
  ///
  /// In en, this message translates to:
  /// **'Use a separate server'**
  String get selServer;

  /// Privacy notice for direct routing
  ///
  /// In en, this message translates to:
  /// **'Matching connections bypass the VPN. DNS settings stay the same.'**
  String get selDirectHint;

  /// Create selector
  ///
  /// In en, this message translates to:
  /// **'Create selector'**
  String get selNew;

  /// Group name
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get selName;

  /// When selector rules apply and which separate servers are supported
  ///
  /// In en, this message translates to:
  /// **'Rules for sites and IPs apply on the next connection. JSON profile rules take priority. A separate server requires an individual link without balancing.'**
  String get selHint;

  /// Group server
  ///
  /// In en, this message translates to:
  /// **'Group server'**
  String get selDest;

  /// Sites, domains, IPs and subnets
  ///
  /// In en, this message translates to:
  /// **'Sites, domains, IPs and subnets'**
  String get selSites;

  /// Server missing. Pick another or disable the group.
  ///
  /// In en, this message translates to:
  /// **'Server missing. Pick another or disable the group.'**
  String get selMissing;

  /// First matching rule wins.
  ///
  /// In en, this message translates to:
  /// **'First matching rule wins.'**
  String get selOrder;

  /// Check rules
  ///
  /// In en, this message translates to:
  /// **'Check rules'**
  String get selRuleTest;

  /// Limits of checking a single address against local selectors
  ///
  /// In en, this message translates to:
  /// **'Enter a domain or IP to check these groups offline. The preview skips DNS lookups, app exclusions and ad filters.'**
  String get selRuleHint;

  /// The core evaluates geographic rules
  ///
  /// In en, this message translates to:
  /// **'The core evaluates geographic rules'**
  String get selCore;

  /// No matching selectors
  ///
  /// In en, this message translates to:
  /// **'No matching selectors'**
  String get selNone;

  /// Move up
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get selUp;

  /// Move down
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get selDown;

  /// Paste list
  ///
  /// In en, this message translates to:
  /// **'Paste list'**
  String get selPaste;

  /// AI services
  ///
  /// In en, this message translates to:
  /// **'AI services'**
  String get selAi;

  /// Video
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get selVideo;

  /// Games
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get selGames;

  /// Music
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get selMusic;

  /// No individual server links available
  ///
  /// In en, this message translates to:
  /// **'No individual server links available'**
  String get selUnavailable;

  /// Check
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get selCheck;

  /// JSON rules are active for this server. Selectors will not apply.
  ///
  /// In en, this message translates to:
  /// **'JSON rules are active for this server. Selectors will not apply.'**
  String get selDormant;

  /// Themes
  ///
  /// In en, this message translates to:
  /// **'Themes'**
  String get studioGallery;

  /// Mine
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get studioMine;

  /// Style
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get studioStyle;

  /// Screen
  ///
  /// In en, this message translates to:
  /// **'Screen'**
  String get studioScreen;

  /// Colors
  ///
  /// In en, this message translates to:
  /// **'Colors'**
  String get studioPalette;

  /// Find themes
  ///
  /// In en, this message translates to:
  /// **'Find themes'**
  String get studioSearch;

  /// Buttons
  ///
  /// In en, this message translates to:
  /// **'Buttons'**
  String get studioButtons;

  /// Disconnected preview
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get previewOff;

  /// Connecting preview
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get previewBusy;

  /// Connected preview
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get previewOn;

  /// Preview
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get studioLive;

  /// Glass
  ///
  /// In en, this message translates to:
  /// **'Glass'**
  String get studioGlass;

  /// Minimal
  ///
  /// In en, this message translates to:
  /// **'Minimal'**
  String get studioMinimal;

  /// Solid
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get studioSolid;

  /// VPN button size
  ///
  /// In en, this message translates to:
  /// **'VPN button size'**
  String get studioButtonSize;

  /// Timer style
  ///
  /// In en, this message translates to:
  /// **'Timer style'**
  String get studioTimer;

  /// Thin
  ///
  /// In en, this message translates to:
  /// **'Thin'**
  String get studioThin;

  /// Digital
  ///
  /// In en, this message translates to:
  /// **'Digital'**
  String get studioDigital;

  /// Heart
  ///
  /// In en, this message translates to:
  /// **'Heart'**
  String get studioHeart;

  /// Lever
  ///
  /// In en, this message translates to:
  /// **'Lever'**
  String get studioSwitch;

  /// Torch
  ///
  /// In en, this message translates to:
  /// **'Torch'**
  String get studioTorch;

  /// Duck
  ///
  /// In en, this message translates to:
  /// **'Duck'**
  String get studioDuck;

  /// Ghost
  ///
  /// In en, this message translates to:
  /// **'Ghost'**
  String get studioGhost;

  /// Panda
  ///
  /// In en, this message translates to:
  /// **'Panda'**
  String get studioPanda;

  /// Peach
  ///
  /// In en, this message translates to:
  /// **'Peach'**
  String get studioCat;

  /// Connected color
  ///
  /// In en, this message translates to:
  /// **'Connected color'**
  String get studioSignal;

  /// Status color
  ///
  /// In en, this message translates to:
  /// **'Status color'**
  String get studioStatus;

  /// Card style
  ///
  /// In en, this message translates to:
  /// **'Card style'**
  String get studioPanel;

  /// Corner radius
  ///
  /// In en, this message translates to:
  /// **'Corner radius'**
  String get studioRounding;

  /// Glass transparency
  ///
  /// In en, this message translates to:
  /// **'Glass transparency'**
  String get studioOpacity;

  /// Outline
  ///
  /// In en, this message translates to:
  /// **'Outline'**
  String get studioBorder;

  /// Sharp
  ///
  /// In en, this message translates to:
  /// **'Sharp'**
  String get studioSquare;

  /// Round
  ///
  /// In en, this message translates to:
  /// **'Round'**
  String get studioRound;

  /// Reduced blur
  ///
  /// In en, this message translates to:
  /// **'Reduced blur'**
  String get studioBlur;

  /// Connection status
  ///
  /// In en, this message translates to:
  /// **'Connection status'**
  String get studioHidden;

  /// Backgrounds
  ///
  /// In en, this message translates to:
  /// **'Backgrounds'**
  String get studioScene;

  /// Favorite themes
  ///
  /// In en, this message translates to:
  /// **'Favorite themes'**
  String get studioFav;

  /// Hint when no themes are marked as favorites
  ///
  /// In en, this message translates to:
  /// **'Select the star on a theme to add it to your favorites.'**
  String get studioFavEmpty;

  /// Theme gallery empty after filtering
  ///
  /// In en, this message translates to:
  /// **'No matching themes. Try another search or filter.'**
  String get studioNoMatches;

  /// Theme studio — Snowy owl
  ///
  /// In en, this message translates to:
  /// **'Snowy owl'**
  String get scPolar;

  /// Theme studio — Woodland owl
  ///
  /// In en, this message translates to:
  /// **'Woodland owl'**
  String get scTawny;

  /// Theme studio — Scarlet carbon
  ///
  /// In en, this message translates to:
  /// **'Scarlet carbon'**
  String get scCarbon;

  /// Theme studio — Gold carbon
  ///
  /// In en, this message translates to:
  /// **'Gold carbon'**
  String get scCarbonGold;

  /// Theme studio — Northern lights
  ///
  /// In en, this message translates to:
  /// **'Northern lights'**
  String get scAurora;

  /// Theme studio — Kyoto
  ///
  /// In en, this message translates to:
  /// **'Kyoto'**
  String get scKyoto;

  /// Theme studio — Pixel night
  ///
  /// In en, this message translates to:
  /// **'Pixel night'**
  String get scPixel;

  /// Theme studio — Fireflies
  ///
  /// In en, this message translates to:
  /// **'Fireflies'**
  String get scFireflies;

  /// Theme studio — Twin lights
  ///
  /// In en, this message translates to:
  /// **'Twin lights'**
  String get studioBeams;

  /// Theme studio — Big grin
  ///
  /// In en, this message translates to:
  /// **'Big grin'**
  String get studioGrin;

  /// Theme studio — Cactus
  ///
  /// In en, this message translates to:
  /// **'Cactus'**
  String get studioBud;

  /// Theme studio — Pixel
  ///
  /// In en, this message translates to:
  /// **'Pixel'**
  String get studioSprite;

  /// Theme studio — Robot
  ///
  /// In en, this message translates to:
  /// **'Robot'**
  String get studioBot;

  /// Theme studio — Astronaut
  ///
  /// In en, this message translates to:
  /// **'Astronaut'**
  String get studioOrbit;

  /// Theme studio — Crystal
  ///
  /// In en, this message translates to:
  /// **'Crystal'**
  String get studioGem;

  /// Theme studio — Fox cub
  ///
  /// In en, this message translates to:
  /// **'Fox cub'**
  String get studioFox;

  /// Theme studio — Scenery
  ///
  /// In en, this message translates to:
  /// **'Scenery'**
  String get studioScenery;

  /// Theme studio — Characters
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get studioPals;

  /// Theme studio — Light and colour
  ///
  /// In en, this message translates to:
  /// **'Light and colour'**
  String get studioLighting;

  /// Theme studio — Layer motion
  ///
  /// In en, this message translates to:
  /// **'Layer motion'**
  String get studioDepth;

  /// Theme studio — Gently shift the background as you touch it or move the pointer
  ///
  /// In en, this message translates to:
  /// **'Gently shift the background as you touch it or move the pointer'**
  String get studioDepthHint;

  /// Gradient
  ///
  /// In en, this message translates to:
  /// **'Gradient'**
  String get scGradient;

  /// Flowing mesh
  ///
  /// In en, this message translates to:
  /// **'Flowing mesh'**
  String get scMesh;

  /// Cosmos
  ///
  /// In en, this message translates to:
  /// **'Cosmos'**
  String get scCosmos;

  /// Sakura
  ///
  /// In en, this message translates to:
  /// **'Sakura'**
  String get scSakura;

  /// Tide
  ///
  /// In en, this message translates to:
  /// **'Tide'**
  String get scTide;

  /// Mountains
  ///
  /// In en, this message translates to:
  /// **'Mountains'**
  String get scMountain;

  /// Lake
  ///
  /// In en, this message translates to:
  /// **'Lake'**
  String get scLake;

  /// Sunset
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get scSunset;

  /// Snowfall
  ///
  /// In en, this message translates to:
  /// **'Snowfall'**
  String get scSnow;

  /// Matrix
  ///
  /// In en, this message translates to:
  /// **'Matrix'**
  String get scMatrix;

  /// Misty forest
  ///
  /// In en, this message translates to:
  /// **'Misty forest'**
  String get scForest;

  /// Mountain river
  ///
  /// In en, this message translates to:
  /// **'Mountain river'**
  String get scRiver;

  /// Pine peaks
  ///
  /// In en, this message translates to:
  /// **'Pine peaks'**
  String get scPines;

  /// Winter forest
  ///
  /// In en, this message translates to:
  /// **'Winter forest'**
  String get scWinter;

  /// Neon city
  ///
  /// In en, this message translates to:
  /// **'Neon city'**
  String get scNeon;

  /// Paris
  ///
  /// In en, this message translates to:
  /// **'Paris'**
  String get scParis;

  /// Earth orbit
  ///
  /// In en, this message translates to:
  /// **'Earth orbit'**
  String get scOrbit;

  /// Tokyo at night
  ///
  /// In en, this message translates to:
  /// **'Tokyo at night'**
  String get scTokyo;

  /// Dubai
  ///
  /// In en, this message translates to:
  /// **'Dubai'**
  String get scDubai;

  /// Manhattan
  ///
  /// In en, this message translates to:
  /// **'Manhattan'**
  String get scCity;

  /// Night forest
  ///
  /// In en, this message translates to:
  /// **'Night forest'**
  String get scNight;

  /// Starry sky
  ///
  /// In en, this message translates to:
  /// **'Starry sky'**
  String get scStars;

  /// Retro
  ///
  /// In en, this message translates to:
  /// **'Retro'**
  String get scRetro;

  /// Cyberpunk
  ///
  /// In en, this message translates to:
  /// **'Cyberpunk'**
  String get scCyber;

  /// Digital rain
  ///
  /// In en, this message translates to:
  /// **'Digital rain'**
  String get scCyberRain;

  /// Cozy evening
  ///
  /// In en, this message translates to:
  /// **'Cozy evening'**
  String get scLoFi;

  /// Ocean
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get scOcean;

  /// Lava
  ///
  /// In en, this message translates to:
  /// **'Lava'**
  String get scLava;

  /// Altitude
  ///
  /// In en, this message translates to:
  /// **'Altitude'**
  String get scSky;

  /// Cotton candy
  ///
  /// In en, this message translates to:
  /// **'Cotton candy'**
  String get scPink;

  /// Portal
  ///
  /// In en, this message translates to:
  /// **'Portal'**
  String get scPortal;

  /// Auto
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get autoFolder;

  /// Mobile
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get mobileFolder;

  /// Row size
  ///
  /// In en, this message translates to:
  /// **'Row size'**
  String get listDensity;

  /// Compact
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get listCompact;

  /// Medium
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get listMedium;

  /// Standard
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get listRegular;

  /// Large
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get listLarge;

  /// View and sorting
  ///
  /// In en, this message translates to:
  /// **'View and sorting'**
  String get sortLayout;

  /// Use the heart to add servers
  ///
  /// In en, this message translates to:
  /// **'Use the heart to add servers'**
  String get selectFavorites;

  /// Manage subscription
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get accountLink;

  /// Bypass VPN for local networks
  ///
  /// In en, this message translates to:
  /// **'Bypass VPN for local networks'**
  String get lanRoute;

  /// Battery optimization
  ///
  /// In en, this message translates to:
  /// **'Battery optimization'**
  String get batteryPage;

  /// Open Android battery settings
  ///
  /// In en, this message translates to:
  /// **'Open Android battery settings'**
  String get batteryHelp;

  /// Plain UDP does not encrypt queries to the resolver.
  ///
  /// In en, this message translates to:
  /// **'Plain UDP does not encrypt queries to the resolver.'**
  String get dnsWarning;

  /// Text size
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get fontSizeLabel;

  /// Haptic feedback
  ///
  /// In en, this message translates to:
  /// **'Haptic feedback'**
  String get hapticLabel;

  /// Folder order and visibility
  ///
  /// In en, this message translates to:
  /// **'Folder order and visibility'**
  String get folderOrder;

  /// Swipe between folders
  ///
  /// In en, this message translates to:
  /// **'Swipe between folders'**
  String get swipeFolders;

  /// Other
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get moreNodes;

  /// Search
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get queryHint;

  /// Notifications and startup
  ///
  /// In en, this message translates to:
  /// **'Notifications and startup'**
  String get notifySettings;

  /// How to navigate server folders
  ///
  /// In en, this message translates to:
  /// **'Swipe the tabs to switch folders. Hold a server to open its menu.'**
  String get folderHint;

  /// Subscription header
  ///
  /// In en, this message translates to:
  /// **'Subscription · {name}'**
  String sourceName(String name);

  /// Added favorite
  ///
  /// In en, this message translates to:
  /// **'Added “{name}” to favorites'**
  String favoriteAdded(String name);

  /// Removed favorite
  ///
  /// In en, this message translates to:
  /// **'Removed “{name}” from favorites'**
  String favoriteRemoved(String name);

  /// Undo the previous action
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoAction;

  /// Review the selected log entries before sharing
  ///
  /// In en, this message translates to:
  /// **'Log preview'**
  String get logsPreview;

  /// Log privacy reminder
  ///
  /// In en, this message translates to:
  /// **'Check the text before sharing. Links and keys are masked, but names and addresses may still appear.'**
  String get logsReview;

  /// Server folder settings
  ///
  /// In en, this message translates to:
  /// **'Folder visibility and order'**
  String get folderChoices;

  /// Latency button
  ///
  /// In en, this message translates to:
  /// **'Measure latency for {name}'**
  String pingNode(String name);

  /// Announce the current latency and the action to measure it again
  ///
  /// In en, this message translates to:
  /// **'{name}, {ms} ms. Measure again'**
  String pingNodeAgain(String name, int ms);

  /// Open the full subscription announcement
  ///
  /// In en, this message translates to:
  /// **'Expand announcement'**
  String get showAnnouncement;

  /// Show a short announcement
  ///
  /// In en, this message translates to:
  /// **'Collapse announcement'**
  String get foldAnnouncement;

  /// Aura home screen
  ///
  /// In en, this message translates to:
  /// **'Aura home screen'**
  String get auraLayout;

  /// Aura
  ///
  /// In en, this message translates to:
  /// **'Aura'**
  String get auraStyle;

  /// Tap to connect
  ///
  /// In en, this message translates to:
  /// **'Tap to connect'**
  String get tapConnect;

  /// Tap to disconnect
  ///
  /// In en, this message translates to:
  /// **'Tap to disconnect'**
  String get tapStop;

  /// Expiration date title
  ///
  /// In en, this message translates to:
  /// **'Valid until'**
  String get expiryCaption;

  /// Expired date title
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get expiryEnded;

  /// Subscription
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get subCaption;

  /// Traffic
  ///
  /// In en, this message translates to:
  /// **'Traffic'**
  String get trafficCaption;

  /// Fast
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get fastTab;

  /// Home screen style
  ///
  /// In en, this message translates to:
  /// **'Home screen style'**
  String get auraMode;

  /// Panels
  ///
  /// In en, this message translates to:
  /// **'Panels'**
  String get flatLayout;

  /// Add locations
  ///
  /// In en, this message translates to:
  /// **'Add locations'**
  String get addLocations;

  /// Welcome to PVPNASS
  ///
  /// In en, this message translates to:
  /// **'Welcome to PVPNASS'**
  String get getStarted;

  /// Add your subscription link or scan a QR code from a compatible provider.
  ///
  /// In en, this message translates to:
  /// **'Add your subscription link or scan a QR code from a compatible provider.'**
  String get startHint;

  /// Interface
  ///
  /// In en, this message translates to:
  /// **'Interface'**
  String get editInterface;

  /// System
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemTitle;

  /// Updates and data
  ///
  /// In en, this message translates to:
  /// **'Updates and data'**
  String get updateData;

  /// Connection timer
  ///
  /// In en, this message translates to:
  /// **'Connection timer'**
  String get displayTimer;

  /// Connection hint
  ///
  /// In en, this message translates to:
  /// **'Connection hint'**
  String get displayInfo;

  /// Subscription card
  ///
  /// In en, this message translates to:
  /// **'Subscription card'**
  String get displaySub;

  /// Traffic usage
  ///
  /// In en, this message translates to:
  /// **'Traffic usage'**
  String get displayTraffic;

  /// Logo and version
  ///
  /// In en, this message translates to:
  /// **'Logo and version'**
  String get displayLogo;

  /// Connection and network
  ///
  /// In en, this message translates to:
  /// **'Connection and network'**
  String get connectionNetwork;

  /// DNS address families
  ///
  /// In en, this message translates to:
  /// **'DNS address families'**
  String get dnsQuery;

  /// IPv4 and IPv6
  ///
  /// In en, this message translates to:
  /// **'IPv4 and IPv6'**
  String get dnsBoth;

  /// IPv4 only
  ///
  /// In en, this message translates to:
  /// **'IPv4 only'**
  String get dnsV4;

  /// IPv6 only
  ///
  /// In en, this message translates to:
  /// **'IPv6 only'**
  String get dnsV6;

  /// Applies to app rules. Profile DNS takes priority. DNS queries do not block IP traffic.
  ///
  /// In en, this message translates to:
  /// **'Applies to app rules. Profile DNS takes priority. DNS queries do not block IP traffic.'**
  String get dnsScope;

  /// LTE
  ///
  /// In en, this message translates to:
  /// **'LTE'**
  String get folderLte;

  /// All folders
  ///
  /// In en, this message translates to:
  /// **'All folders'**
  String get folderMenu;

  /// Uses the last results in this folder. Press the power button to connect.
  ///
  /// In en, this message translates to:
  /// **'Uses the last results in this folder. Press the power button to connect.'**
  String get measuredHint;

  /// New folder
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get newFolder;

  /// Edit folder
  ///
  /// In en, this message translates to:
  /// **'Edit folder'**
  String get editFolder;

  /// Folder name
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get folderName;

  /// Delete folder only
  ///
  /// In en, this message translates to:
  /// **'Delete folder only'**
  String get removeFolder;

  /// Gaming
  ///
  /// In en, this message translates to:
  /// **'Gaming'**
  String get gameNodes;

  /// Torrents
  ///
  /// In en, this message translates to:
  /// **'Torrents'**
  String get torrentNodes;

  /// Select lowest latency
  ///
  /// In en, this message translates to:
  /// **'Select lowest latency'**
  String get bestMeasured;

  /// Quick menu
  ///
  /// In en, this message translates to:
  /// **'Quick menu'**
  String get quickMenu;

  /// Themes and buttons
  ///
  /// In en, this message translates to:
  /// **'Themes and buttons'**
  String get themeStudio;

  /// Accent colour
  ///
  /// In en, this message translates to:
  /// **'Accent colour'**
  String get themeAccent;

  /// Background
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get themeBackground;

  /// Power button
  ///
  /// In en, this message translates to:
  /// **'Power button'**
  String get themePower;

  /// Waves
  ///
  /// In en, this message translates to:
  /// **'Waves'**
  String get themeWaves;

  /// Orbits
  ///
  /// In en, this message translates to:
  /// **'Orbits'**
  String get themeOrbit;

  /// Glow
  ///
  /// In en, this message translates to:
  /// **'Glow'**
  String get themeGlow;

  /// Solid
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get themeFlat;

  /// Pure black (AMOLED)
  ///
  /// In en, this message translates to:
  /// **'Pure black (AMOLED)'**
  String get themeBlack;

  /// Custom colour (#RRGGBB)
  ///
  /// In en, this message translates to:
  /// **'Custom colour (#RRGGBB)'**
  String get themeCustom;

  /// Shield
  ///
  /// In en, this message translates to:
  /// **'Shield'**
  String get themeShield;

  /// Bolt
  ///
  /// In en, this message translates to:
  /// **'Bolt'**
  String get themeBolt;

  /// Classic
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get themeClassic;

  /// Custom image
  ///
  /// In en, this message translates to:
  /// **'Custom image'**
  String get themePhoto;

  /// Choose a PNG, JPEG or WebP up to 10 MB and 16 megapixels.
  ///
  /// In en, this message translates to:
  /// **'Choose a PNG, JPEG or WebP up to 10 MB and 16 megapixels.'**
  String get themeImageError;

  /// Berry
  ///
  /// In en, this message translates to:
  /// **'Berry'**
  String get themeRed;

  /// Azure color preset
  ///
  /// In en, this message translates to:
  /// **'Azure'**
  String get themeBlue;

  /// Mint
  ///
  /// In en, this message translates to:
  /// **'Mint'**
  String get themeMint;

  /// Amber
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get themeGold;

  /// Amethyst
  ///
  /// In en, this message translates to:
  /// **'Amethyst'**
  String get themePurple;

  /// Rose color preset
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get themeRose;

  /// Presets
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get themePreset;

  /// My themes
  ///
  /// In en, this message translates to:
  /// **'My themes'**
  String get themeSaved;

  /// Theme name
  ///
  /// In en, this message translates to:
  /// **'Theme name'**
  String get themeName;

  /// Save theme
  ///
  /// In en, this message translates to:
  /// **'Save theme'**
  String get themeSave;

  /// Customize
  ///
  /// In en, this message translates to:
  /// **'Customize'**
  String get themeCustomize;

  /// Theme preview
  ///
  /// In en, this message translates to:
  /// **'Theme preview'**
  String get themePreview;

  /// Wallpaper
  ///
  /// In en, this message translates to:
  /// **'Wallpaper'**
  String get themeWallpaper;

  /// System VPN settings
  ///
  /// In en, this message translates to:
  /// **'System VPN settings'**
  String get sysVpn;

  /// Open Android to configure always-on VPN and block connections without VPN.
  ///
  /// In en, this message translates to:
  /// **'Open Android to configure always-on VPN and block connections without VPN.'**
  String get sysVpnHint;

  /// Quick selection for VPN DNS
  ///
  /// In en, this message translates to:
  /// **'Quick selection for VPN DNS'**
  String get dnsPresets;

  /// VPN notification
  ///
  /// In en, this message translates to:
  /// **'VPN notification'**
  String get notificationTitle;

  /// Show server
  ///
  /// In en, this message translates to:
  /// **'Show server'**
  String get showServer;

  /// Show speed
  ///
  /// In en, this message translates to:
  /// **'Show speed'**
  String get showSpeed;

  /// GPL-3.0-or-later · MPL-2.0
  ///
  /// In en, this message translates to:
  /// **'App · GPL-3.0-or-later / Xray · MPL-2.0'**
  String get licensesSummary;

  /// Copy JSON
  ///
  /// In en, this message translates to:
  /// **'Copy JSON'**
  String get copyJson;

  /// Session
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get sessionTime;

  /// Download
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get rateDown;

  /// Upload
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get rateUp;

  /// KiB/s
  ///
  /// In en, this message translates to:
  /// **'KiB/s'**
  String get speedUnit;

  /// The configuration contains access keys. Only share it with people you trust.
  ///
  /// In en, this message translates to:
  /// **'The configuration contains access keys. Only share it with people you trust.'**
  String get linkPrivate;

  /// version build support email contact
  ///
  /// In en, this message translates to:
  /// **'version build support email contact'**
  String get versionSearch;

  /// Text input is limited to 5 MiB.
  ///
  /// In en, this message translates to:
  /// **'Text input is limited to 5 MiB.'**
  String get inputTooLarge;

  /// Keep your link private. It grants access to your subscription.
  ///
  /// In en, this message translates to:
  /// **'Keep your link private. It grants access to your subscription.'**
  String get privateLink;

  /// Paste link
  ///
  /// In en, this message translates to:
  /// **'Paste link'**
  String get pasteLink;

  /// QR from image
  ///
  /// In en, this message translates to:
  /// **'QR from image'**
  String get qrImage;

  /// Search settings
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get settingsSearch;

  /// No matching settings. Try another word.
  ///
  /// In en, this message translates to:
  /// **'No matching settings. Try another word.'**
  String get settingNone;

  /// Connection mode
  ///
  /// In en, this message translates to:
  /// **'Connection mode'**
  String get connectionMode;

  /// Default route
  ///
  /// In en, this message translates to:
  /// **'Default route'**
  String get routeDefault;

  /// Format for multiple DNS addresses
  ///
  /// In en, this message translates to:
  /// **'Enter one address per line.'**
  String get dnsHint;

  /// Toggle domain sniffing for local routes
  ///
  /// In en, this message translates to:
  /// **'Detect domains for routing'**
  String get detectDomains;

  /// Windows TUN uses a fixed sniffing policy
  ///
  /// In en, this message translates to:
  /// **'In TUN mode the Windows service always detects domains for routing.'**
  String get tunDetectDomains;

  /// Scope and effect of domain sniffing
  ///
  /// In en, this message translates to:
  /// **'Xray reads site names from HTTP, TLS and QUIC without replacing the destination IP. Turning this off may prevent domain rules from matching. Applies to app rules only.'**
  String get detectDomainsHint;

  /// Use default
  ///
  /// In en, this message translates to:
  /// **'Use default'**
  String get resetValue;

  /// No exceptions
  ///
  /// In en, this message translates to:
  /// **'No exceptions'**
  String get noneSet;

  /// Developer email
  ///
  /// In en, this message translates to:
  /// **'Developer email'**
  String get developerEmail;

  /// Copy version details
  ///
  /// In en, this message translates to:
  /// **'Copy version details'**
  String get copyVersions;

  /// Application build
  ///
  /// In en, this message translates to:
  /// **'Application build'**
  String get appBuild;

  /// Xray API · bundled with core
  ///
  /// In en, this message translates to:
  /// **'Xray API · bundled with core'**
  String get xrayApi;

  /// Android VPN
  ///
  /// In en, this message translates to:
  /// **'Android VPN'**
  String get androidMode;

  /// Android proxy mode: Proxy only
  ///
  /// In en, this message translates to:
  /// **'Proxy only'**
  String get proxyOnly;

  /// Port conflict in proxy-only mode
  ///
  /// In en, this message translates to:
  /// **'A port is busy. Choose different SOCKS5 and HTTP ports in Connection settings.'**
  String get proxyPortBusy;

  /// Proxy start failure on Android
  ///
  /// In en, this message translates to:
  /// **'Could not start the proxy. Check the ports and selected server settings.'**
  String get proxyFailed;

  /// Neither advanced transport option applies to this server
  ///
  /// In en, this message translates to:
  /// **'Fragment and Mux are unavailable for this connection.'**
  String get linkOptionsInactive;

  /// Transport overrides have no effect on provider JSON
  ///
  /// In en, this message translates to:
  /// **'The provider JSON controls Fragment and Mux. The app preserves these settings.'**
  String get linkOptionsProfile;

  /// Android proxy mode: Proxy access
  ///
  /// In en, this message translates to:
  /// **'Proxy access'**
  String get proxyDetails;

  /// Android proxy mode: Proxy on · no VPN
  ///
  /// In en, this message translates to:
  /// **'Proxy on · no VPN'**
  String get proxyRunning;

  /// Android proxy mode: Proxy only · off
  ///
  /// In en, this message translates to:
  /// **'Proxy only · off'**
  String get proxyStopped;

  /// Android proxy mode: Device traffic is not captured. Configure SOCKS5 or HTTP in the app you want to use. After starting, open Proxy access on the home screen. Each start creates a new password.
  ///
  /// In en, this message translates to:
  /// **'Device traffic is not captured. Configure SOCKS5 or HTTP in the app you want to use. After starting, open Proxy access on the home screen. Each start creates a new password.'**
  String get proxyHint;

  /// Android proxy mode: Use two different ports from 1024 through 65535. TCP connections are supported.
  ///
  /// In en, this message translates to:
  /// **'Use two different ports from 1024 through 65535. TCP connections are supported.'**
  String get proxyPortsHint;

  /// Explains why the active connection mode is locked
  ///
  /// In en, this message translates to:
  /// **'{mode} · Stop the connection to change mode or ports.'**
  String proxySwitch(String mode);

  /// Address and TCP ports of the active proxy
  ///
  /// In en, this message translates to:
  /// **'{host}\nSOCKS5 port · {socks}\nHTTP port · {http}'**
  String proxyEndpoint(String host, int socks, int http);

  /// Peer allowed to connect to the proxy
  ///
  /// In en, this message translates to:
  /// **'Trusted device IPv4 · {ip}'**
  String proxyTrustedPeer(String ip);

  /// Android proxy mode: SOCKS5 port
  ///
  /// In en, this message translates to:
  /// **'SOCKS5 port'**
  String get proxySocks;

  /// Android proxy mode: HTTP port
  ///
  /// In en, this message translates to:
  /// **'HTTP port'**
  String get proxyHttp;

  /// Android proxy mode: Username
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get proxyLogin;

  /// Android proxy mode: Password
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get proxyPassword;

  /// Android proxy mode: Show credentials
  ///
  /// In en, this message translates to:
  /// **'Show credentials'**
  String get proxySecret;

  /// Android proxy mode: Hide credentials
  ///
  /// In en, this message translates to:
  /// **'Hide credentials'**
  String get proxyMask;

  /// Android proxy mode: Proxy stopped. Credentials will change on the next start.
  ///
  /// In en, this message translates to:
  /// **'Proxy stopped. Credentials will change on the next start.'**
  String get proxyNotRunning;

  /// Android proxy mode: Wi-Fi access
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi access'**
  String get proxyWifi;

  /// Android proxy mode: On this device
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get proxyLocal;

  /// Android proxy mode: Trusted device IPv4
  ///
  /// In en, this message translates to:
  /// **'Trusted device IPv4'**
  String get proxyPeer;

  /// Android proxy mode: Enter the address of another device on this private Wi-Fi network.
  ///
  /// In en, this message translates to:
  /// **'Enter the address of another device on this private Wi-Fi network.'**
  String get proxyInvalidPeer;

  /// Android proxy mode: One IP address for 15 minutes. Use a trusted private network. SOCKS5 and HTTP do not encrypt the password. Changing the network or stopping the proxy closes access.
  ///
  /// In en, this message translates to:
  /// **'One IP address for 15 minutes. Use a trusted private network. SOCKS5 and HTTP do not encrypt the password. Changing the network or stopping the proxy closes access.'**
  String get proxyLimit;

  /// Android proxy mode: Stop sharing
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get proxyDisable;

  /// Android proxy mode: Allow for 15 minutes
  ///
  /// In en, this message translates to:
  /// **'Allow for 15 minutes'**
  String get proxyEnable;

  /// Android proxy mode: Sharing is off. Check your private Wi-Fi connection and try again.
  ///
  /// In en, this message translates to:
  /// **'Sharing is off. Check your private Wi-Fi connection and try again.'**
  String get proxyWifiError;

  /// Android proxy mode: The quick tile, start on boot, per-app routing and system lockdown apply to VPN mode.
  ///
  /// In en, this message translates to:
  /// **'The quick tile, start on boot, per-app routing and system lockdown apply to VPN mode.'**
  String get proxyInactiveVpn;

  /// Android proxy mode: No response through proxy yet
  ///
  /// In en, this message translates to:
  /// **'No response through proxy yet'**
  String get proxyNoReply;

  /// Android proxy mode: Could not read the status. Open this window again.
  ///
  /// In en, this message translates to:
  /// **'Could not read the status. Open this window again.'**
  String get proxyLoad;

  /// Android proxy mode: Switching servers changes the proxy password and closes Wi-Fi sharing.
  ///
  /// In en, this message translates to:
  /// **'Switching servers changes the proxy password and closes Wi-Fi sharing.'**
  String get proxySwap;

  /// Android proxy mode: Start proxy
  ///
  /// In en, this message translates to:
  /// **'Start proxy'**
  String get proxyStart;

  /// Android proxy mode: Stop proxy
  ///
  /// In en, this message translates to:
  /// **'Stop proxy'**
  String get proxyStop;

  /// Allow VPN access in the system prompt and try again.
  ///
  /// In en, this message translates to:
  /// **'Allow VPN access in the system prompt and try again.'**
  String get androidDenied;

  /// An app was removed. Update your VPN app selection.
  ///
  /// In en, this message translates to:
  /// **'An app was removed. Update your VPN app selection.'**
  String get androidMissing;

  /// VPN apps
  ///
  /// In en, this message translates to:
  /// **'VPN apps'**
  String get androidApps;

  /// All
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get androidAll;

  /// Selected only
  ///
  /// In en, this message translates to:
  /// **'Selected only'**
  String get androidOnly;

  /// All except selected
  ///
  /// In en, this message translates to:
  /// **'All except selected'**
  String get androidExcept;

  /// Name or package
  ///
  /// In en, this message translates to:
  /// **'Name or package'**
  String get androidSearch;

  /// Show system apps
  ///
  /// In en, this message translates to:
  /// **'Show system apps'**
  String get androidSystem;

  /// Restore active VPN after reboot
  ///
  /// In en, this message translates to:
  /// **'Restore active VPN after reboot'**
  String get androidBoot;

  /// Android asks for VPN access on first connection. Allow notifications to disconnect from the notification shade.
  ///
  /// In en, this message translates to:
  /// **'Android asks for VPN access on first connection. Allow notifications to disconnect from the notification shade.'**
  String get androidHint;

  /// Subscriptions refresh while the app is open and the VPN is off.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions refresh while the app is open and the VPN is off.'**
  String get androidRefresh;

  /// Select at least one app.
  ///
  /// In en, this message translates to:
  /// **'Select at least one app.'**
  String get androidEmpty;

  /// Could not start VPN. Check the profile, permission and selected apps.
  ///
  /// In en, this message translates to:
  /// **'Could not start VPN. Check the profile, permission and selected apps.'**
  String get androidFailure;

  /// Windows helper protocol
  ///
  /// In en, this message translates to:
  /// **'Windows helper protocol'**
  String get helperProtocol;

  /// Local database schema
  ///
  /// In en, this message translates to:
  /// **'Local database schema'**
  String get localSchema;

  /// Updates
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get distribution;

  /// No build data
  ///
  /// In en, this message translates to:
  /// **'No build data'**
  String get unknownVersion;

  /// Could not open the link. Check your default browser.
  ///
  /// In en, this message translates to:
  /// **'Could not open the link. Check your default browser.'**
  String get linkFailed;

  /// Could not read the clipboard. Paste your link in the field.
  ///
  /// In en, this message translates to:
  /// **'Could not read the clipboard. Paste your link in the field.'**
  String get clipboardError;

  /// Some subscriptions were saved. Only the remaining links are shown.
  ///
  /// In en, this message translates to:
  /// **'Some subscriptions were saved. Only the remaining links are shown.'**
  String get partialImport;

  /// Uploaded
  ///
  /// In en, this message translates to:
  /// **'Uploaded'**
  String get uploadLabel;

  /// Downloaded
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get downloadLabel;

  /// Remaining
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remainingLabel;

  /// Traffic details
  ///
  /// In en, this message translates to:
  /// **'Traffic details'**
  String get usageDetails;

  /// Empty state for favorites.
  ///
  /// In en, this message translates to:
  /// **'Servers you mark as favorites will appear here.'**
  String get emptyFavorites;

  /// Clear filters
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get resetFilters;

  /// File saved
  ///
  /// In en, this message translates to:
  /// **'File saved'**
  String get fileSaved;

  /// Cancel remaining tests
  ///
  /// In en, this message translates to:
  /// **'Stop · {done}/{total}'**
  String pingProgress(int done, int total);

  /// Server latency
  ///
  /// In en, this message translates to:
  /// **'Server latency'**
  String get pingSettings;

  /// Method
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get pingMethod;

  /// HTTPS service
  ///
  /// In en, this message translates to:
  /// **'HTTPS service'**
  String get pingService;

  /// Keep the exact English label Double in every language. Latency mode that measures the second request of a pair.
  ///
  /// In en, this message translates to:
  /// **'Double'**
  String get pingDouble;

  /// Open a new proxy connection per pair and time only the second request.
  ///
  /// In en, this message translates to:
  /// **'Open a new proxy connection per pair and time only the second request.'**
  String get pingDoubleHint;

  /// Tests the primary server address directly, without testing the proxy route. TCP checks the port. ICMP waits for an echo reply and may be blocked by the device or network. Use GET or HEAD for UDP-only servers.
  ///
  /// In en, this message translates to:
  /// **'Tests the primary server address directly, without testing the proxy route. TCP checks the port. ICMP waits for an echo reply and may be blocked by the device or network. Use GET or HEAD for UDP-only servers.'**
  String get pingDirectHint;

  /// Ping
  ///
  /// In en, this message translates to:
  /// **'Ping'**
  String get quickPing;

  /// View JSON
  ///
  /// In en, this message translates to:
  /// **'View JSON'**
  String get viewJson;

  /// Copy config
  ///
  /// In en, this message translates to:
  /// **'Copy config'**
  String get copyConfig;

  /// Link, QR and sharing
  ///
  /// In en, this message translates to:
  /// **'Link, QR and sharing'**
  String get nodeMore;

  /// Mbps
  ///
  /// In en, this message translates to:
  /// **'Mbps'**
  String get mbps;

  /// App updates
  ///
  /// In en, this message translates to:
  /// **'App updates'**
  String get appUpdates;

  /// Release notification preference
  ///
  /// In en, this message translates to:
  /// **'Notify me about new versions automatically'**
  String get updateAuto;

  /// Check for updates
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get updateCheck;

  /// Include beta versions
  ///
  /// In en, this message translates to:
  /// **'Include beta versions'**
  String get updateBeta;

  /// Could not check GitHub. Try again later.
  ///
  /// In en, this message translates to:
  /// **'Could not check GitHub. Try again later.'**
  String get updateFailed;

  /// You are up to date
  ///
  /// In en, this message translates to:
  /// **'You are up to date'**
  String get updateLatest;

  /// Update available
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateReady;

  /// Download from GitHub
  ///
  /// In en, this message translates to:
  /// **'Download from GitHub'**
  String get updateDownload;

  /// No compatible file with a SHA-256 digest was found.
  ///
  /// In en, this message translates to:
  /// **'No compatible file with a SHA-256 digest was found.'**
  String get updateInvalid;

  /// Google
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get serviceGoogle;

  /// Cloudflare
  ///
  /// In en, this message translates to:
  /// **'Cloudflare'**
  String get serviceCloudflare;

  /// Apple
  ///
  /// In en, this message translates to:
  /// **'Apple'**
  String get serviceApple;

  /// GET
  ///
  /// In en, this message translates to:
  /// **'GET'**
  String get methodGet;

  /// HEAD
  ///
  /// In en, this message translates to:
  /// **'HEAD'**
  String get methodHead;

  /// TCP
  ///
  /// In en, this message translates to:
  /// **'TCP'**
  String get methodTcp;

  /// ICMP
  ///
  /// In en, this message translates to:
  /// **'ICMP'**
  String get methodIcmp;

  /// Mode
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get pingMode;

  /// Keep the exact English label Keepalive in every language. Latency mode that reuses a warmed-up connection.
  ///
  /// In en, this message translates to:
  /// **'Keepalive'**
  String get pingKeep;

  /// Keep the exact English label Default in every language. Latency mode that opens a new connection per sample.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get pingFresh;

  /// Warm up once, then time requests on the same proxy connection.
  ///
  /// In en, this message translates to:
  /// **'Warm up once, then time requests on the same proxy connection.'**
  String get pingWarmHint;

  /// Each measurement includes opening a new proxy connection.
  ///
  /// In en, this message translates to:
  /// **'Each measurement includes opening a new proxy connection.'**
  String get pingFreshHint;

  /// Results show the median. Changing these settings clears saved measurements.
  ///
  /// In en, this message translates to:
  /// **'Results show the median. Changing these settings clears saved measurements.'**
  String get pingHint;

  /// Timed requests per server
  ///
  /// In en, this message translates to:
  /// **'Timed requests per server'**
  String get pingSamples;

  /// Time limit for the whole series
  ///
  /// In en, this message translates to:
  /// **'Time limit for the whole series'**
  String get pingTimeout;

  /// {count} s
  ///
  /// In en, this message translates to:
  /// **'{count} s'**
  String pingSeconds(int count);

  /// Test latency
  ///
  /// In en, this message translates to:
  /// **'Test latency'**
  String get pingButton;

  /// Test profiles in this list · {count}
  ///
  /// In en, this message translates to:
  /// **'Test profiles in this list · {count}'**
  String pingScope(int count);

  /// Stop
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get pingStop;

  /// Profiles responding · {ok} of {total}
  ///
  /// In en, this message translates to:
  /// **'Profiles responding · {ok} of {total}'**
  String pingSummary(int ok, int total);

  /// Testing…
  ///
  /// In en, this message translates to:
  /// **'Testing…'**
  String get pingRunning;

  /// No measurements. Check your connection or increase the time limit in Settings.
  ///
  /// In en, this message translates to:
  /// **'No measurements. Check your connection or increase the time limit in Settings.'**
  String get pingNone;

  /// Refresh subscription
  ///
  /// In en, this message translates to:
  /// **'Refresh subscription'**
  String get refreshSubscription;

  /// Refresh subscription “{name}”
  ///
  /// In en, this message translates to:
  /// **'Refresh subscription “{name}”'**
  String refreshNamed(String name);

  /// Subscription updated · {name}
  ///
  /// In en, this message translates to:
  /// **'Subscription updated · {name}'**
  String refreshDone(String name);

  /// Updating…
  ///
  /// In en, this message translates to:
  /// **'Updating…'**
  String get refreshBusy;

  /// Last update failed. Showing saved data.
  ///
  /// In en, this message translates to:
  /// **'Last update failed. Showing saved data.'**
  String get refreshWarning;

  /// Auto · {hours} h
  ///
  /// In en, this message translates to:
  /// **'Auto · {hours} h'**
  String autoInterval(int hours);

  /// Resets {date}
  ///
  /// In en, this message translates to:
  /// **'Resets {date}'**
  String trafficReset(String date);

  /// Used {amount}
  ///
  /// In en, this message translates to:
  /// **'Used {amount}'**
  String trafficSpent(String amount);

  /// Limit · {amount}
  ///
  /// In en, this message translates to:
  /// **'Limit · {amount}'**
  String trafficLimit(String amount);

  /// Traffic limit reached
  ///
  /// In en, this message translates to:
  /// **'Traffic limit reached'**
  String get trafficExhausted;

  /// {used} / {limit}
  ///
  /// In en, this message translates to:
  /// **'Used {used} of {limit}'**
  String trafficMeter(String used, String limit);

  /// B KiB MiB GiB TiB PiB EiB
  ///
  /// In en, this message translates to:
  /// **'B KiB MiB GiB TiB PiB EiB'**
  String get trafficUnits;

  /// Usage reported by the provider at the last update
  ///
  /// In en, this message translates to:
  /// **'Usage reported by the provider at the last update'**
  String get trafficSource;

  /// Sort servers
  ///
  /// In en, this message translates to:
  /// **'Sort servers'**
  String get sortTooltip;

  /// Filter by subscription
  ///
  /// In en, this message translates to:
  /// **'Filter by subscription'**
  String get sourceTooltip;

  /// Copied
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copiedNotice;

  /// Disconnect to switch servers.
  ///
  /// In en, this message translates to:
  /// **'Disconnect to switch servers.'**
  String get selectWhenIdle;

  /// Provider message
  ///
  /// In en, this message translates to:
  /// **'Provider message'**
  String get announcementTitle;

  /// Expired {date}
  ///
  /// In en, this message translates to:
  /// **'Expired {date}'**
  String expiredOn(String date);

  /// Best measured connections
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get recommendedTab;

  /// Empty recommendations
  ///
  /// In en, this message translates to:
  /// **'Test latency to see the fastest servers.'**
  String get noMeasurements;

  /// Choose a link or a separate balanced JSON profile
  ///
  /// In en, this message translates to:
  /// **'Connection options'**
  String get variantMenu;

  /// A provider reused the same link under different names
  ///
  /// In en, this message translates to:
  /// **'Several servers use the same link. If it fails, try Auto | JSON.'**
  String get sharedProfileLink;

  /// Auto | JSON
  ///
  /// In en, this message translates to:
  /// **'Auto | JSON'**
  String get balancedProfile;

  /// Automatically selected server in a pool
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get balancedShort;

  /// Saved connections
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favoritesTab;

  /// The built-in sample has no endpoint.
  ///
  /// In en, this message translates to:
  /// **'This sample is for preview. Import a working server to connect.'**
  String get sampleOffline;

  /// Test latency
  ///
  /// In en, this message translates to:
  /// **'Test latency'**
  String get measureLatency;

  /// Server did not respond
  ///
  /// In en, this message translates to:
  /// **'Test failed'**
  String get probeFailed;

  /// TUN service status and setup
  ///
  /// In en, this message translates to:
  /// **'Checking TUN service…'**
  String get helperChecking;

  /// TUN service status and setup
  ///
  /// In en, this message translates to:
  /// **'TUN service ready'**
  String get helperReady;

  /// TUN service status and setup
  ///
  /// In en, this message translates to:
  /// **'Update the TUN service in Connection settings. The installer is included.'**
  String get helperOutdated;

  /// TUN service status and setup
  ///
  /// In en, this message translates to:
  /// **'The installer is included. Windows will ask for administrator permission.'**
  String get helperSetupHint;

  /// TUN service status and setup
  ///
  /// In en, this message translates to:
  /// **'Installing TUN service…'**
  String get helperWorking;

  /// TUN service status and setup
  ///
  /// In en, this message translates to:
  /// **'Setup did not finish. Try again and approve the Windows prompt.'**
  String get helperFailed;

  /// TUN service status and setup
  ///
  /// In en, this message translates to:
  /// **'Repair TUN service'**
  String get helperStopped;

  /// TUN service status and setup
  ///
  /// In en, this message translates to:
  /// **'Check TUN service again'**
  String get helperRetry;

  /// TUN service unavailable. Install or update it in Connection settings.
  ///
  /// In en, this message translates to:
  /// **'TUN service unavailable. Check its status in Connection settings.'**
  String get helperUnavailable;

  /// This profile contains settings the TUN service cannot use. Choose System Proxy or another server.
  ///
  /// In en, this message translates to:
  /// **'This profile contains unsupported settings. Choose another server or switch connection mode.'**
  String get tunProfileUnsupported;

  /// Install TUN service
  ///
  /// In en, this message translates to:
  /// **'Install TUN service'**
  String get installHelper;

  /// Update TUN service
  ///
  /// In en, this message translates to:
  /// **'Update TUN service'**
  String get updateHelper;

  /// Bypass TUN · one process name per line
  ///
  /// In en, this message translates to:
  /// **'Bypass TUN · one process name per line'**
  String get directProcesses;

  /// Stage 3 interface: Demo mode · Traffic stays on your current connection
  ///
  /// In en, this message translates to:
  /// **'Demo mode · Traffic stays on your current connection'**
  String get demoHint;

  /// Stage 3 interface: Import servers
  ///
  /// In en, this message translates to:
  /// **'Import servers'**
  String get importTitle;

  /// Stage 3 interface: Subscription or server links
  ///
  /// In en, this message translates to:
  /// **'Subscription or server links'**
  String get inputLabel;

  /// Stage 3 interface: Paste
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get pasteAction;

  /// Stage 3 interface: Try a sample
  ///
  /// In en, this message translates to:
  /// **'Try a sample'**
  String get sampleAction;

  /// Stage 3 interface: Preview
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get previewAction;

  /// Stage 3 interface: Add
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addAction;

  /// Stage 3 interface: Servers found: {count}
  ///
  /// In en, this message translates to:
  /// **'Servers found: {count}'**
  String serverCount(int count);

  /// Stage 3 interface: Subscriptions to download: {count}
  ///
  /// In en, this message translates to:
  /// **'Subscriptions to download: {count}'**
  String linkCount(int count);

  /// Stage 3 interface: Servers
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get serverList;

  /// Stage 3 interface: Select a server
  ///
  /// In en, this message translates to:
  /// **'Select a server'**
  String get chooseServer;

  /// Stage 3 interface: Disconnected
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get statusOff;

  /// Stage 3 interface: Connecting…
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get statusBusy;

  /// The VPN is on but has not received any data after sending traffic.
  ///
  /// In en, this message translates to:
  /// **'VPN on, waiting for a reply'**
  String get statusNoReply;

  /// Use the matching automatic JSON profile from this subscription.
  ///
  /// In en, this message translates to:
  /// **'Switch to Auto (JSON)'**
  String get tryBalanced;

  /// Stage 3 interface: Connected
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get statusOn;

  /// Stage 3 interface: Disconnecting…
  ///
  /// In en, this message translates to:
  /// **'Disconnecting…'**
  String get statusStopping;

  /// Stage 3 interface: Connection failed
  ///
  /// In en, this message translates to:
  /// **'Connection failed'**
  String get statusFailed;

  /// Stage 3 interface: Connection interrupted
  ///
  /// In en, this message translates to:
  /// **'Connection interrupted'**
  String get statusLost;

  /// Stage 3 interface: Connect
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connectAction;

  /// Stage 3 interface: Disconnect
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnectAction;

  /// Elapsed time and current traffic rates
  ///
  /// In en, this message translates to:
  /// **'{elapsed}   ↓ {down} KiB/s   ↑ {up} KiB/s'**
  String trafficStats(String elapsed, int down, int up);

  /// Local proxy without system settings
  ///
  /// In en, this message translates to:
  /// **'Local ports'**
  String get portsMode;

  /// Stage 3 interface: Appearance
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// Stage 3 interface: This server configuration is unsupported.
  ///
  /// In en, this message translates to:
  /// **'This server configuration is unsupported.'**
  String get unsupportedServer;

  /// Stage 3 interface: Could not access local data. Please try again.
  ///
  /// In en, this message translates to:
  /// **'Could not access local data. Please try again.'**
  String get storageFailed;

  /// Stage 3 interface: Search servers
  ///
  /// In en, this message translates to:
  /// **'Search servers'**
  String get searchServers;

  /// Stage 3 interface: No matching servers
  ///
  /// In en, this message translates to:
  /// **'No matching servers'**
  String get noResults;

  /// Stage 3 interface: Favorite
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get favoriteAction;

  /// Stage 3 interface: Demo server
  ///
  /// In en, this message translates to:
  /// **'Demo server'**
  String get sampleName;

  /// Home
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTab;

  /// Subscriptions
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get subsTab;

  /// Settings
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTab;

  /// Open file
  ///
  /// In en, this message translates to:
  /// **'Open file'**
  String get filesAction;

  /// Scan QR code
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get qrAction;

  /// Could not read a QR code. Choose a clear image with one code.
  ///
  /// In en, this message translates to:
  /// **'Could not read a QR code. Choose a clear image with one code.'**
  String get qrError;

  /// Could not read the file. Choose a UTF-8 file up to 5 MiB.
  ///
  /// In en, this message translates to:
  /// **'Could not read the file. Choose a UTF-8 file up to 5 MiB.'**
  String get fileError;

  /// Import link from clipboard
  ///
  /// In en, this message translates to:
  /// **'Import link from clipboard'**
  String get clipboardFound;

  /// All
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allGroups;

  /// Manual
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get manualGroup;

  /// Provider order
  ///
  /// In en, this message translates to:
  /// **'Provider order'**
  String get sortOrder;

  /// By name
  ///
  /// In en, this message translates to:
  /// **'By name'**
  String get sortName;

  /// By latency
  ///
  /// In en, this message translates to:
  /// **'By latency'**
  String get sortPing;

  /// Sort order for a single subscription
  ///
  /// In en, this message translates to:
  /// **'Server order for “{name}”'**
  String sortForSubscription(String name);

  /// Follow the general server sort setting
  ///
  /// In en, this message translates to:
  /// **'Use the general order'**
  String get sortInherit;

  /// Explicit one-time automatic selection
  ///
  /// In en, this message translates to:
  /// **'Measure and select'**
  String get measureAndPick;

  /// Only the filtered list will be measured
  ///
  /// In en, this message translates to:
  /// **'Test compatible servers in this list and select the lowest latency without connecting.'**
  String get measureAndPickHint;

  /// Use recent results while connected
  ///
  /// In en, this message translates to:
  /// **'Already connected. Use results from the last 5 minutes. Switching servers briefly interrupts the connection.'**
  String get pickRecentHint;

  /// No fresh measurements while connected
  ///
  /// In en, this message translates to:
  /// **'No recent results. Stop the current connection and tap “Measure and select”.'**
  String get pickNoRecent;

  /// Cannot preserve the current route source
  ///
  /// In en, this message translates to:
  /// **'No compatible servers with the same routing source. Reset the filter or select a profile manually.'**
  String get pickNoCompatible;

  /// Discard an obsolete automatic selection
  ///
  /// In en, this message translates to:
  /// **'The list, connection or test conditions changed. Try selecting again.'**
  String get pickOutdated;

  /// Winning server and latency
  ///
  /// In en, this message translates to:
  /// **'Selected {name} · {ms} ms'**
  String pickedServer(String name, int ms);

  /// Test latency (demo)
  ///
  /// In en, this message translates to:
  /// **'Test latency (demo)'**
  String get demoPing;

  /// {ms} ms
  ///
  /// In en, this message translates to:
  /// **'{ms} ms'**
  String delayValue(int ms);

  /// Server details
  ///
  /// In en, this message translates to:
  /// **'Server details'**
  String get detailsAction;

  /// Edit
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editAction;

  /// Delete
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAction;

  /// Delete this item?
  ///
  /// In en, this message translates to:
  /// **'Delete this item?'**
  String get deletePrompt;

  /// Refresh
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refreshAction;

  /// Rename
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get renameAction;

  /// Support
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get supportAction;

  /// Provider website
  ///
  /// In en, this message translates to:
  /// **'Provider website'**
  String get pageAction;

  /// No expiry date
  ///
  /// In en, this message translates to:
  /// **'No expiry date'**
  String get neverExpires;

  /// Unlimited traffic
  ///
  /// In en, this message translates to:
  /// **'Unlimited traffic'**
  String get unlimitedData;

  /// Valid until {date}
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}'**
  String expiryDate(String date);

  /// Updated {date}
  ///
  /// In en, this message translates to:
  /// **'Updated {date}'**
  String updatedDate(String date);

  /// {used} of {total} MiB
  ///
  /// In en, this message translates to:
  /// **'{used} of {total} MiB'**
  String trafficUsage(String used, String total);

  /// Share
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareAction;

  /// Copy
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyAction;

  /// Show QR code
  ///
  /// In en, this message translates to:
  /// **'Show QR code'**
  String get showQr;

  /// Configuration
  ///
  /// In en, this message translates to:
  /// **'Configuration'**
  String get sourceLabel;

  /// Original share link in profile details
  ///
  /// In en, this message translates to:
  /// **'Connection link'**
  String get profileLink;

  /// Expandable provider profile in its original form
  ///
  /// In en, this message translates to:
  /// **'Original profile JSON'**
  String get profileJson;

  /// Routing source for a link without a provider profile
  ///
  /// In en, this message translates to:
  /// **'Only the link is saved. Connections use the app’s routing settings.'**
  String get profileLinkOnly;

  /// Save
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveAction;

  /// Glass effects
  ///
  /// In en, this message translates to:
  /// **'Glass effects'**
  String get qualityLabel;

  /// Automatic
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get qualityAuto;

  /// High
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get qualityHigh;

  /// Balanced
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get qualityBalanced;

  /// Low
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get qualityLow;

  /// Animations
  ///
  /// In en, this message translates to:
  /// **'Animations'**
  String get animationsLabel;

  /// Connection
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get connectionSettings;

  /// Routing
  ///
  /// In en, this message translates to:
  /// **'Routing'**
  String get routingSettings;

  /// DNS servers
  ///
  /// In en, this message translates to:
  /// **'DNS servers'**
  String get dnsSettings;

  /// Subscription updates
  ///
  /// In en, this message translates to:
  /// **'Subscription updates'**
  String get updateSettings;

  /// Advanced
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get advancedSettings;

  /// About
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutApp;

  /// Application log
  ///
  /// In en, this message translates to:
  /// **'Application log'**
  String get logsTitle;

  /// Export log
  ///
  /// In en, this message translates to:
  /// **'Export log'**
  String get logsExport;

  /// Empty application log
  ///
  /// In en, this message translates to:
  /// **'No log entries yet'**
  String get logsEmpty;

  /// No log entries match the active filters
  ///
  /// In en, this message translates to:
  /// **'No matching log entries'**
  String get logsNoMatches;

  /// Search log
  ///
  /// In en, this message translates to:
  /// **'Search log'**
  String get logsSearch;

  /// Licenses
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get licensesAction;

  /// Subscriptions and logs stay on this device. No telemetry is sent.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions and logs stay on this device. No telemetry is sent.'**
  String get privacyText;

  /// Launch at Windows sign-in
  ///
  /// In en, this message translates to:
  /// **'Launch at Windows sign-in'**
  String get startupLabel;

  /// Minimize to tray
  ///
  /// In en, this message translates to:
  /// **'Minimize to tray'**
  String get trayLabel;

  /// Open PVPNASS
  ///
  /// In en, this message translates to:
  /// **'Open PVPNASS'**
  String get showWindow;

  /// Quit
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get quitApp;

  /// All traffic
  ///
  /// In en, this message translates to:
  /// **'All traffic'**
  String get globalRoute;

  /// Bypass local and Russian domains
  ///
  /// In en, this message translates to:
  /// **'Bypass local and Russian domains'**
  String get bypassRoute;

  /// System proxy
  ///
  /// In en, this message translates to:
  /// **'System proxy'**
  String get systemProxyMode;

  /// TUN adapter
  ///
  /// In en, this message translates to:
  /// **'TUN adapter'**
  String get tunMode;

  /// Direct DNS
  ///
  /// In en, this message translates to:
  /// **'Direct DNS'**
  String get directDns;

  /// DNS through VPN
  ///
  /// In en, this message translates to:
  /// **'DNS through VPN'**
  String get vpnDns;

  /// Refresh interval
  ///
  /// In en, this message translates to:
  /// **'Refresh interval'**
  String get intervalLabel;

  /// Provider default
  ///
  /// In en, this message translates to:
  /// **'Provider default'**
  String get providerDefault;

  /// {hours} hours
  ///
  /// In en, this message translates to:
  /// **'{hours} hours'**
  String intervalHours(int hours);

  /// Send device identifier (HWID)
  ///
  /// In en, this message translates to:
  /// **'Send device identifier (HWID)'**
  String get hwidLabel;

  /// Your provider may reject requests without HWID.
  ///
  /// In en, this message translates to:
  /// **'Your provider may reject requests without HWID.'**
  String get hwidHint;

  /// User-Agent override
  ///
  /// In en, this message translates to:
  /// **'User-Agent override'**
  String get agentLabel;

  /// When connection settings take effect
  ///
  /// In en, this message translates to:
  /// **'Changes apply to the next connection.'**
  String get networkPrefsHint;

  /// How the app handles full JSON profiles
  ///
  /// In en, this message translates to:
  /// **'On the next connection, routing and DNS from the subscription JSON take priority. Without JSON or with this option off, the server settings and app rules apply.'**
  String get routingHint;

  /// Topics on the connection screen
  ///
  /// In en, this message translates to:
  /// **'Startup and server switching'**
  String get connectionSummary;

  /// Selected server has a full JSON profile
  ///
  /// In en, this message translates to:
  /// **'The selected server has a JSON profile. Xray will use its routing and DNS on the next connection. Turn this option off to use app rules.'**
  String get routingProvider;

  /// Selected server only has a link
  ///
  /// In en, this message translates to:
  /// **'The selected server only has a link. Xray will use its parameters and app rules. If a JSON profile becomes available, it takes priority.'**
  String get routingLink;

  /// Profile rules disabled by user
  ///
  /// In en, this message translates to:
  /// **'The next connection will use the primary server and app rules. Routing and DNS from JSON are disabled.'**
  String get routingManual;

  /// Prefer routing and DNS from full profiles
  ///
  /// In en, this message translates to:
  /// **'Use rules from JSON'**
  String get useProfileRules;

  /// Routing source on the connection card
  ///
  /// In en, this message translates to:
  /// **'Routing from JSON'**
  String get routeProfile;

  /// Routing source for a link or an overridden JSON profile
  ///
  /// In en, this message translates to:
  /// **'App routing'**
  String get routeApp;

  /// Disable periodic refresh
  ///
  /// In en, this message translates to:
  /// **'Manual only'**
  String get refreshOff;

  /// When automatic subscription refresh runs
  ///
  /// In en, this message translates to:
  /// **'While PVPNASS is open, including in the tray, subscriptions refresh between connections.'**
  String get refreshHint;

  /// Refresh would drop existing provider rules
  ///
  /// In en, this message translates to:
  /// **'The provider did not return the expected JSON profiles. The previous subscription was kept.'**
  String get failSubProfileTitle;

  /// Action after incomplete provider response
  ///
  /// In en, this message translates to:
  /// **'Try again later or ask the provider if the subscription format changed.'**
  String get failSubProfileAction;

  /// Failed to reserve a custom SOCKS port
  ///
  /// In en, this message translates to:
  /// **'SOCKS port unavailable. Choose another port in Advanced settings or set it to 0.'**
  String get portUnavailable;

  /// Failed to confirm helper shutdown
  ///
  /// In en, this message translates to:
  /// **'Could not confirm shutdown. Check Windows proxy settings and TUN status.'**
  String get cleanupFailed;

  /// User-mode helper unavailable
  ///
  /// In en, this message translates to:
  /// **'Windows helper missing or incompatible. Check that the PVPNASS installation is complete.'**
  String get coreUnavailable;

  /// Connect on launch
  ///
  /// In en, this message translates to:
  /// **'Connect on launch'**
  String get autoConnect;

  /// Xray version
  ///
  /// In en, this message translates to:
  /// **'Xray-core version'**
  String get coreVersion;

  /// Check for updates
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get updateAction;

  /// Welcome to PVPNASS
  ///
  /// In en, this message translates to:
  /// **'Welcome to PVPNASS'**
  String get introTitle;

  /// This configuration is too large for a QR code. Copy it instead.
  ///
  /// In en, this message translates to:
  /// **'This configuration is too large for a QR code. Copy it instead.'**
  String get qrTooLong;

  /// Take a screenshot with Win + Shift + S, then paste the image here.
  ///
  /// In en, this message translates to:
  /// **'Take a screenshot with Win + Shift + S, then paste the image here.'**
  String get qrScreenHint;

  /// Paste QR image
  ///
  /// In en, this message translates to:
  /// **'Paste QR image'**
  String get clipboardQr;

  /// All levels
  ///
  /// In en, this message translates to:
  /// **'All levels'**
  String get logAll;

  /// Warnings
  ///
  /// In en, this message translates to:
  /// **'Warnings'**
  String get logWarn;

  /// Errors
  ///
  /// In en, this message translates to:
  /// **'Errors'**
  String get logError;

  /// Information
  ///
  /// In en, this message translates to:
  /// **'Information'**
  String get logInfo;

  /// Debug
  ///
  /// In en, this message translates to:
  /// **'Debug'**
  String get logDebug;

  /// No subscriptions yet
  ///
  /// In en, this message translates to:
  /// **'No subscriptions yet'**
  String get noSubscription;

  /// Servers: {count}
  ///
  /// In en, this message translates to:
  /// **'Servers: {count}'**
  String rowCount(int count);

  /// An identical server already exists.
  ///
  /// In en, this message translates to:
  /// **'An identical server already exists.'**
  String get dupNode;

  /// Save as a manual server
  ///
  /// In en, this message translates to:
  /// **'Save as a manual server'**
  String get saveCopy;

  /// Enter a valid value and try again.
  ///
  /// In en, this message translates to:
  /// **'Check this value and try again.'**
  String get invalidSetting;

  /// Open pvpnass links with this copy of the app
  ///
  /// In en, this message translates to:
  /// **'Open pvpnass links with this copy of the app'**
  String get registerLinks;

  /// Link handler registered
  ///
  /// In en, this message translates to:
  /// **'Link handler registered'**
  String get linksReady;

  /// Per-app routing will be available on Android.
  ///
  /// In en, this message translates to:
  /// **'Per-app routing will be available on Android.'**
  String get perAppLater;

  /// Edit HWID and User-Agent in the subscription card.
  ///
  /// In en, this message translates to:
  /// **'Edit HWID and User-Agent in the subscription card.'**
  String get providerSettingsHint;

  /// Multiplex TCP streams
  ///
  /// In en, this message translates to:
  /// **'Multiplex streams (Mux)'**
  String get muxLabel;

  /// Compatibility limits for TCP multiplexing and how to disable it
  ///
  /// In en, this message translates to:
  /// **'On your next connection, several TCP streams can share one connection. Only for standard VMess and VLESS links over TCP without Vision, REALITY or custom masks. JSON profiles, UDP and latency tests are unchanged. Requires server support. If downloads slow down, turn Mux off and reconnect.'**
  String get muxHint;

  /// Optional TLS ClientHello fragmentation for compatible links
  ///
  /// In en, this message translates to:
  /// **'Split the TLS handshake (Fragment)'**
  String get fragmentLabel;

  /// Current server is incompatible with ClientHello fragmentation
  ///
  /// In en, this message translates to:
  /// **'Fragment is unavailable for this server.'**
  String get fragmentInactive;

  /// Current server is incompatible with stream multiplexing
  ///
  /// In en, this message translates to:
  /// **'Mux is unavailable for this server.'**
  String get muxInactive;

  /// Previously enabled link options can be disabled on an incompatible server
  ///
  /// In en, this message translates to:
  /// **'Enabled options apply to other compatible servers. You can turn them off here.'**
  String get linkOptionsSaved;

  /// Scope and limits of ClientHello fragmentation, disabled by default
  ///
  /// In en, this message translates to:
  /// **'On the next connection, splits the first TLS message on the main server link. Limited to standard VLESS, VMess and Trojan over TCP with TLS. Skips JSON, masks, flow, ECH and REALITY. Turn it off if the connection fails.'**
  String get fragmentHint;

  /// Local proxy port (0 for automatic)
  ///
  /// In en, this message translates to:
  /// **'SOCKS port outside TUN (0 for automatic)'**
  String get portLabel;

  /// Core log level
  ///
  /// In en, this message translates to:
  /// **'Core log level'**
  String get logLevel;

  /// Bundled geoip.dat and geosite.dat follow the core release.
  ///
  /// In en, this message translates to:
  /// **'Bundled geoip.dat and geosite.dat follow the core release.'**
  String get geoHint;

  /// Android update confirmation
  ///
  /// In en, this message translates to:
  /// **'PVPNASS will verify SHA-256 and the APK signature, then start installation. If prompted by Android, allow installs from PVPNASS and return to the app.'**
  String get releaseHint;

  /// Brand name. Not translated.
  ///
  /// In en, this message translates to:
  /// **'PVPNASS'**
  String get appTitle;

  /// Short tagline under the brand name.
  ///
  /// In en, this message translates to:
  /// **'Proxy client'**
  String get appSubtitle;

  /// Home screen empty state title (no subscriptions yet).
  ///
  /// In en, this message translates to:
  /// **'Add a subscription'**
  String get homeEmptyTitle;

  /// Home screen empty state explanation.
  ///
  /// In en, this message translates to:
  /// **'Copy a subscription link from your provider. You can also add a single server.'**
  String get homeEmptyBody;

  /// Settings: interface language selector label.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// Language option: follow the device language.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// Language option: Russian. Always written in Russian.
  ///
  /// In en, this message translates to:
  /// **'Русский'**
  String get languageRussian;

  /// Language option: English. Always written in English.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Settings: theme selector label.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// Theme option: dark (default).
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// Theme option: light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// Theme option: follow the system setting.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// Title of the fallback screen shown when a part of the UI crashed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorUnexpectedTitle;

  /// Body of the fallback error screen.
  ///
  /// In en, this message translates to:
  /// **'The error has been written to the log. Restart the app; if it repeats, send the log to support.'**
  String get errorUnexpectedBody;

  /// Shown when navigation goes to an unknown route.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get errorPageNotFound;

  /// App version shown in the footer.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String versionLabel(String version);

  /// Subscription error title: the text is not an http(s) subscription URL.
  ///
  /// In en, this message translates to:
  /// **'This doesn\'t look like a subscription link'**
  String get failSubInvalidUrlTitle;

  /// Subscription error hint for invalid URL.
  ///
  /// In en, this message translates to:
  /// **'Copy the whole link from your provider\'s personal account — it starts with https://'**
  String get failSubInvalidUrlAction;

  /// Subscription error title: network unreachable / connection refused.
  ///
  /// In en, this message translates to:
  /// **'No connection to the subscription server'**
  String get failSubNoConnectionTitle;

  /// Subscription error hint: no connection.
  ///
  /// In en, this message translates to:
  /// **'Check your internet connection and try again.'**
  String get failSubNoConnectionAction;

  /// Subscription error title: DNS lookup of the subscription host failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find the subscription server'**
  String get failSubDnsFailureTitle;

  /// Subscription error hint: DNS failure.
  ///
  /// In en, this message translates to:
  /// **'Check the link for typos. If it is correct, your network may be blocking the site — try another network.'**
  String get failSubDnsFailureAction;

  /// Subscription error title: request timed out.
  ///
  /// In en, this message translates to:
  /// **'The subscription server didn\'t respond in time'**
  String get failSubTimeoutTitle;

  /// Subscription error hint: timeout.
  ///
  /// In en, this message translates to:
  /// **'Try again a bit later or switch to another network.'**
  String get failSubTimeoutAction;

  /// Subscription error title: TLS handshake or certificate error.
  ///
  /// In en, this message translates to:
  /// **'Secure connection failed'**
  String get failSubTlsErrorTitle;

  /// Subscription error hint: TLS error.
  ///
  /// In en, this message translates to:
  /// **'Your network may be intercepting the connection. Try another network, for example mobile data.'**
  String get failSubTlsErrorAction;

  /// Subscription error title: HTTP 404/410.
  ///
  /// In en, this message translates to:
  /// **'Subscription not found'**
  String get failSubNotFoundTitle;

  /// Subscription error hint: not found.
  ///
  /// In en, this message translates to:
  /// **'The link may be outdated or deleted. Copy a fresh link from your provider.'**
  String get failSubNotFoundAction;

  /// Subscription error title: HTTP 401/403.
  ///
  /// In en, this message translates to:
  /// **'Access to the subscription is denied'**
  String get failSubForbiddenTitle;

  /// Subscription error hint: forbidden.
  ///
  /// In en, this message translates to:
  /// **'The subscription may be disabled. Contact your provider\'s support.'**
  String get failSubForbiddenAction;

  /// Subscription error title: HTTP 429.
  ///
  /// In en, this message translates to:
  /// **'Too many requests'**
  String get failSubRateLimitedTitle;

  /// Subscription error hint: rate limited.
  ///
  /// In en, this message translates to:
  /// **'Wait a few minutes and try again.'**
  String get failSubRateLimitedAction;

  /// Subscription error title: HTTP 5xx.
  ///
  /// In en, this message translates to:
  /// **'The provider\'s server is having problems'**
  String get failSubServerErrorTitle;

  /// Subscription error hint: server error.
  ///
  /// In en, this message translates to:
  /// **'This is on the provider\'s side. Try again later.'**
  String get failSubServerErrorAction;

  /// Subscription error title: other HTTP status codes.
  ///
  /// In en, this message translates to:
  /// **'Unexpected server response (code {code})'**
  String failSubHttpErrorTitle(int code);

  /// Subscription error hint: other HTTP status.
  ///
  /// In en, this message translates to:
  /// **'Try again later. If it repeats, contact your provider\'s support.'**
  String get failSubHttpErrorAction;

  /// Subscription error title: response exceeds the size limit.
  ///
  /// In en, this message translates to:
  /// **'The response is too large'**
  String get failSubTooLargeTitle;

  /// Subscription error hint: too large.
  ///
  /// In en, this message translates to:
  /// **'This doesn\'t look like a subscription. Check the link.'**
  String get failSubTooLargeAction;

  /// Subscription error title: empty response body.
  ///
  /// In en, this message translates to:
  /// **'The subscription is empty'**
  String get failSubEmptyResponseTitle;

  /// Subscription error hint: empty response.
  ///
  /// In en, this message translates to:
  /// **'The provider returned nothing. Contact support.'**
  String get failSubEmptyResponseAction;

  /// Subscription error title: HTML was returned.
  ///
  /// In en, this message translates to:
  /// **'A web page came instead of a subscription'**
  String get failSubHtmlPageTitle;

  /// Subscription error hint: HTML page.
  ///
  /// In en, this message translates to:
  /// **'Copy the subscription link itself (for VPN apps), not the address of the page.'**
  String get failSubHtmlPageAction;

  /// Subscription error title: response not recognized.
  ///
  /// In en, this message translates to:
  /// **'Unknown subscription format'**
  String get failSubUnknownFormatTitle;

  /// Subscription error hint: unknown format.
  ///
  /// In en, this message translates to:
  /// **'Make sure this is a subscription link for Xray/V2Ray apps.'**
  String get failSubUnknownFormatAction;

  /// Subscription error title: parsed but contains no servers.
  ///
  /// In en, this message translates to:
  /// **'No servers in the subscription'**
  String get failSubNoServersTitle;

  /// Subscription error hint: no servers.
  ///
  /// In en, this message translates to:
  /// **'Contact your provider\'s support.'**
  String get failSubNoServersAction;

  /// Subscription error title: subscription expired.
  ///
  /// In en, this message translates to:
  /// **'The subscription has expired'**
  String get failSubExpiredTitle;

  /// Subscription error hint: expired.
  ///
  /// In en, this message translates to:
  /// **'Renew it with your provider, then refresh the subscription.'**
  String get failSubExpiredAction;

  /// Subscription error title: panel requires HWID (stub 'app not supported').
  ///
  /// In en, this message translates to:
  /// **'The provider didn\'t accept the device ID'**
  String get failSubHwidNotSupportedTitle;

  /// Subscription error hint: HWID not supported.
  ///
  /// In en, this message translates to:
  /// **'Turn on “Send device ID (HWID)” in the subscription settings and refresh.'**
  String get failSubHwidNotSupportedAction;

  /// Subscription error title: HWID device limit reached.
  ///
  /// In en, this message translates to:
  /// **'Device limit reached'**
  String get failSubHwidLimitReachedTitle;

  /// Subscription error hint: device limit.
  ///
  /// In en, this message translates to:
  /// **'Remove an unused device in your provider\'s personal account or ask support to raise the limit.'**
  String get failSubHwidLimitReachedAction;

  /// Subscription error title: request cancelled by the user.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get failSubCancelledTitle;

  /// Subscription error hint: cancelled.
  ///
  /// In en, this message translates to:
  /// **'The request was cancelled.'**
  String get failSubCancelledAction;

  /// Node warning: removed transport (blocking).
  ///
  /// In en, this message translates to:
  /// **'This server uses HTTP/2 or QUIC, which the Xray core no longer supports. Ask your provider to switch it to XHTTP.'**
  String get nodeIssueRemovedTransport;

  /// Node warning: legacy XTLS (blocking).
  ///
  /// In en, this message translates to:
  /// **'This server uses outdated XTLS, which the core no longer supports.'**
  String get nodeIssueLegacyXtls;

  /// Node warning: Shadowsocks plugin (blocking).
  ///
  /// In en, this message translates to:
  /// **'Shadowsocks plugins aren\'t supported by Xray.'**
  String get nodeIssueShadowsocksPlugin;

  /// Node warning: VLESS/Trojan without TLS to a public address (blocking).
  ///
  /// In en, this message translates to:
  /// **'This server has no encryption (no TLS or REALITY). Xray refuses such connections to protect your data.'**
  String get nodeIssuePlaintextProhibited;

  /// Node warning: allowInsecure ignored (non-blocking).
  ///
  /// In en, this message translates to:
  /// **'The link asks to skip certificate checks. This is no longer supported: the server works only if its certificate is valid.'**
  String get nodeIssueInsecureIgnored;

  /// Node warning: VMess alterId > 0 (non-blocking).
  ///
  /// In en, this message translates to:
  /// **'Outdated VMess settings (alterId). The server may not work.'**
  String get nodeIssueVmessLegacyAlterId;

  /// Import error title: empty input.
  ///
  /// In en, this message translates to:
  /// **'Nothing to import'**
  String get failImportEmptyTitle;

  /// Import error hint: empty input.
  ///
  /// In en, this message translates to:
  /// **'Copy a subscription link or a server link and try again.'**
  String get failImportEmptyAction;

  /// Import error title: link of an unsupported protocol (tuic, ssr…).
  ///
  /// In en, this message translates to:
  /// **'This protocol isn\'t supported'**
  String get failImportUnsupportedLinkTitle;

  /// Import error hint: unsupported protocol. Protocol names are not translated.
  ///
  /// In en, this message translates to:
  /// **'Supported: VLESS, VMess, Trojan, Shadowsocks, Hysteria2, WireGuard, SOCKS.'**
  String get failImportUnsupportedLinkAction;

  /// Import error title: encrypted deep link of another client (e.g. Happ crypt).
  ///
  /// In en, this message translates to:
  /// **'Encrypted link of another app'**
  String get failImportEncryptedLinkTitle;

  /// Import error hint: encrypted link.
  ///
  /// In en, this message translates to:
  /// **'Only the app it was made for can open it. Ask your provider for a regular subscription link.'**
  String get failImportEncryptedLinkAction;

  /// Import error title: app deep link without a subscription URL.
  ///
  /// In en, this message translates to:
  /// **'The link contains no subscription address'**
  String get failImportInvalidDeepLinkTitle;

  /// Import error hint: invalid deep link.
  ///
  /// In en, this message translates to:
  /// **'Copy the subscription link directly from your provider.'**
  String get failImportInvalidDeepLinkAction;

  /// Import error title: data contains only separators/notices.
  ///
  /// In en, this message translates to:
  /// **'No servers found'**
  String get failImportNoServersTitle;

  /// Import error hint: no servers.
  ///
  /// In en, this message translates to:
  /// **'The data contains no servers. Check what you copied.'**
  String get failImportNoServersAction;

  /// Import error title: input not recognized.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t recognize the data'**
  String get failImportUnknownFormatTitle;

  /// Import error hint: unknown format.
  ///
  /// In en, this message translates to:
  /// **'Paste a subscription link (https://…), a server link (vless://…) or a configuration file.'**
  String get failImportUnknownFormatAction;

  /// Fallback when Android VPN settings cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Check always-on VPN and Block connections without VPN in Android settings.'**
  String get androidProtectionUnknown;

  /// Android reports that both VPN protection options are off.
  ///
  /// In en, this message translates to:
  /// **'Always-on VPN and Block connections without VPN are off.'**
  String get androidProtectionOff;

  /// Always-on VPN is enabled without lockdown.
  ///
  /// In en, this message translates to:
  /// **'Always-on VPN is on. Traffic can bypass the VPN if it disconnects.'**
  String get androidProtectionAlways;

  /// Always-on VPN is enabled with lockdown.
  ///
  /// In en, this message translates to:
  /// **'Always-on VPN is on. Android blocks connections without VPN.'**
  String get androidProtectionLocked;

  /// Warning about excluded apps when Android blocks non-VPN traffic.
  ///
  /// In en, this message translates to:
  /// **'Apps excluded from the VPN may lose internet access.'**
  String get androidProtectionWarning;

  /// Section for moving a small set of preferences between devices.
  ///
  /// In en, this message translates to:
  /// **'Transfer settings'**
  String get prefsTransfer;

  /// Complete list of settings that can be transferred.
  ///
  /// In en, this message translates to:
  /// **'Text size, glass quality, animations, folder swipes, haptics, ping sample count and timeout. Excludes subscriptions and connection details.'**
  String get prefsScope;

  /// Save settings to a JSON file.
  ///
  /// In en, this message translates to:
  /// **'Export to file'**
  String get prefsExport;

  /// Choose a settings file.
  ///
  /// In en, this message translates to:
  /// **'Import from file'**
  String get prefsImport;

  /// Ask before applying validated settings.
  ///
  /// In en, this message translates to:
  /// **'Apply settings from file?'**
  String get prefsConfirm;

  /// Consequence of applying settings.
  ///
  /// In en, this message translates to:
  /// **'Only settings in the file will be updated. Changing ping conditions clears previous measurements.'**
  String get prefsChange;

  /// Rejected settings import.
  ///
  /// In en, this message translates to:
  /// **'This settings file is damaged, too large or incompatible with this version.'**
  String get prefsInvalid;

  /// Import succeeded.
  ///
  /// In en, this message translates to:
  /// **'Settings applied'**
  String get prefsRestored;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
