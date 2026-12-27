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

  /// Routing update · choice
  ///
  /// In en, this message translates to:
  /// **'A profile named “{name}” already exists'**
  String routeUpdateChoice(String name);

  /// Routing update · copy
  ///
  /// In en, this message translates to:
  /// **'Create a copy'**
  String get routeUpdateCopy;

  /// Routing update · replace
  ///
  /// In en, this message translates to:
  /// **'Replace profile'**
  String get routeUpdateReplace;

  /// Routing update · reuse
  ///
  /// In en, this message translates to:
  /// **'Use saved profile'**
  String get routeUpdateReuse;

  /// Routing update · same
  ///
  /// In en, this message translates to:
  /// **'The rules and order match. Subscription assignments will stay in place.'**
  String get routeUpdateSame;

  /// Routing update · details
  ///
  /// In en, this message translates to:
  /// **'Changed rule positions in the saved profile · {count}'**
  String routeUpdateDetails(int count);

  /// Routing update · policy
  ///
  /// In en, this message translates to:
  /// **'The routing policy will change.'**
  String get routeUpdatePolicy;

  /// Routing update · before
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get routeUpdateBefore;

  /// Routing update · after
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get routeUpdateAfter;

  /// Routing update · store
  ///
  /// In en, this message translates to:
  /// **'Replace saved profile only'**
  String get routeUpdateStore;

  /// Routing update · apply
  ///
  /// In en, this message translates to:
  /// **'Replace and apply'**
  String get routeUpdateApply;

  /// Routing update · notice
  ///
  /// In en, this message translates to:
  /// **'The previous version of “{name}” will be replaced.'**
  String routeUpdateNotice(String name);

  /// Routing update · inactive
  ///
  /// In en, this message translates to:
  /// **'The global rules will stay the same.'**
  String get routeUpdateInactive;

  /// Pairing dialog for one server
  ///
  /// In en, this message translates to:
  /// **'Receive a server'**
  String get pairServerPrepare;

  /// Restricts the invitation to a single server
  ///
  /// In en, this message translates to:
  /// **'One server only'**
  String get pairServerOnly;

  /// How to start sending from the phone
  ///
  /// In en, this message translates to:
  /// **'On the phone, open the server menu and choose Link, QR and sharing → To a phone or Android TV.'**
  String get pairServerGuide;

  /// How to display a code for exactly one server
  ///
  /// In en, this message translates to:
  /// **'On the receiving device, open QR import, choose From another device and select One server only. Join the same network with VPN off on both devices.'**
  String get pairServerScan;

  /// Confirm sharing one server after verifying the code
  ///
  /// In en, this message translates to:
  /// **'Send the original server configuration to {address}? Compare the digits below the QR code. The recipient will get the access keys. The subscription link and separate provider settings stay on this device.'**
  String pairServerAllow(String address);

  /// Sender has received the transport receipt
  ///
  /// In en, this message translates to:
  /// **'Server transferred. Confirm adding it on the other device.'**
  String get pairServerSent;

  /// Receiver preview without server credentials
  ///
  /// In en, this message translates to:
  /// **'Received a {protocol} server. Add it only if you trust the sender. It will stay disconnected.'**
  String pairServerReceived(String protocol);

  /// Server does not meet transfer requirements
  ///
  /// In en, this message translates to:
  /// **'Use a supported link or JSON for one server up to 60 KiB. Profiles with multiple servers or inbound connections cannot be transferred.'**
  String get pairServerRejected;

  /// Scanned QR created for different data
  ///
  /// In en, this message translates to:
  /// **'The data type does not match. Choose server or subscription on the other device and show a new QR code.'**
  String get pairWrongKind;

  /// Consent for explicit clipboard copy
  ///
  /// In en, this message translates to:
  /// **'Other apps and synced devices may read the clipboard.'**
  String get nodeExportClipboard;

  /// Consent for system share sheet
  ///
  /// In en, this message translates to:
  /// **'The selected app will receive the original configuration and may save it.'**
  String get nodeExportSystem;

  /// Consent for displaying server credentials in a QR
  ///
  /// In en, this message translates to:
  /// **'Anyone who sees the code can copy the settings. It disappears after two minutes or when you leave the app.'**
  String get nodeExportQr;

  /// Android option for the separate INCY online service.
  ///
  /// In en, this message translates to:
  /// **'Send to INCY TV'**
  String get televisionAction;

  /// Entry point for the online TV transfer.
  ///
  /// In en, this message translates to:
  /// **'Use the code on your TV via a third-party service. Requires a PVPNASS connection.'**
  String get televisionHint;

  /// Where to obtain a temporary pairing code.
  ///
  /// In en, this message translates to:
  /// **'Connect PVPNASS on your phone. Enter the 8 characters shown in INCY on your TV. Use capital letters A–Z except I and O, and digits 2–9.'**
  String get televisionCodeInfo;

  /// Information visible to the relay when opening a session.
  ///
  /// In en, this message translates to:
  /// **'The third-party service check.incytv.com will see the code and your exit IP address. This step requests transfer details only. The link stays on your phone.'**
  String get televisionPrivacy;

  /// Code field, entered by the user.
  ///
  /// In en, this message translates to:
  /// **'TV code'**
  String get televisionCode;

  /// Manually request pairing details without the subscription link.
  ///
  /// In en, this message translates to:
  /// **'Get transfer details'**
  String get televisionOpen;

  /// Waiting for a reply to the first step.
  ///
  /// In en, this message translates to:
  /// **'Requesting transfer details…'**
  String get televisionOpening;

  /// Risk of sharing access and consuming an extra device slot.
  ///
  /// In en, this message translates to:
  /// **'The TV displaying the code will get access to this subscription and can save the link. Your provider may count the TV as a new device.'**
  String get televisionReview;

  /// Reminds the user of the relay trust boundary at confirmation.
  ///
  /// In en, this message translates to:
  /// **'Your encrypted primary link goes through check.incytv.com. Send it only if you trust this service. Never use someone else’s code.'**
  String get televisionPayload;

  /// One-session owner confirmation required before access to secure storage.
  ///
  /// In en, this message translates to:
  /// **'This is my TV. It still shows the code I entered.'**
  String get televisionConfirm;

  /// Explicit second action that reads and submits the primary URL.
  ///
  /// In en, this message translates to:
  /// **'Send subscription'**
  String get televisionSend;

  /// In-flight transfer cannot be recalled after submission.
  ///
  /// In en, this message translates to:
  /// **'Sending the link. If you cancel now, the link may still arrive.'**
  String get televisionSending;

  /// Relay accepted the request. This is not a delivery receipt.
  ///
  /// In en, this message translates to:
  /// **'The service accepted the transfer. Check whether the subscription appeared in INCY on your TV.'**
  String get televisionAccepted;

  /// The code or the link was rejected.
  ///
  /// In en, this message translates to:
  /// **'Check the code on the TV screen and the subscription link format.'**
  String get televisionInvalid;

  /// Session or pairing code expired.
  ///
  /// In en, this message translates to:
  /// **'The transfer expired. Get a new code on your TV.'**
  String get televisionExpired;

  /// The code was already redeemed.
  ///
  /// In en, this message translates to:
  /// **'This code was already used. Check the subscription on your TV.'**
  String get televisionUsed;

  /// Relay rate limit.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait and get a new code on your TV.'**
  String get televisionLimited;

  /// The route is unavailable or changed.
  ///
  /// In en, this message translates to:
  /// **'An active PVPNASS connection on your phone is required. Check the connection and start again.'**
  String get televisionChanged;

  /// The relay session was cancelled.
  ///
  /// In en, this message translates to:
  /// **'Transfer cancelled.'**
  String get televisionCancelled;

  /// A lost response must not trigger an automatic retry.
  ///
  /// In en, this message translates to:
  /// **'The transfer status is unknown. Check the subscription on your TV before sending again.'**
  String get televisionUnknown;

  /// Generic relay error that never displays details from native code.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the transfer.'**
  String get televisionFailed;

  /// Source row, private URL flag or credential reference changed.
  ///
  /// In en, this message translates to:
  /// **'The subscription changed or its link is hidden. Reopen the subscription.'**
  String get televisionSourceChanged;

  /// Validation rules for the link sent to INCY.
  ///
  /// In en, this message translates to:
  /// **'Use a primary HTTPS link with a public host, up to 8 KiB, without a username or password before the host.'**
  String get televisionInvalidLink;

  /// Explicit alternative to the relay, never selected automatically.
  ///
  /// In en, this message translates to:
  /// **'To transfer without this service, choose QR code in the subscription menu.'**
  String get televisionAlternative;

  /// Local transfer · pair receive
  ///
  /// In en, this message translates to:
  /// **'From another device'**
  String get pairReceive;

  /// Local transfer · pair send
  ///
  /// In en, this message translates to:
  /// **'To a phone or Android TV'**
  String get pairSend;

  /// Local transfer · pair send hint
  ///
  /// In en, this message translates to:
  /// **'Scan a one-time QR code from PVPNASS'**
  String get pairSendHint;

  /// Local transfer · pair prepare
  ///
  /// In en, this message translates to:
  /// **'Receive a subscription'**
  String get pairPrepare;

  /// Local transfer · pair prepare body
  ///
  /// In en, this message translates to:
  /// **'Turn off VPN on both devices and connect them to the same trusted Wi-Fi or Ethernet network. A local port will open for up to two minutes. Show the code only to the sender.'**
  String get pairPrepareBody;

  /// Local transfer · pair prepare action
  ///
  /// In en, this message translates to:
  /// **'Show code'**
  String get pairPrepareAction;

  /// Local transfer · pair screen guide
  ///
  /// In en, this message translates to:
  /// **'On the other device, open the subscription in PVPNASS. Choose Send to another device or TV → To a phone or Android TV.'**
  String get pairScreenGuide;

  /// Local transfer · pair count
  ///
  /// In en, this message translates to:
  /// **'Code expires in {time}'**
  String pairCount(String time);

  /// Local transfer · pair compare
  ///
  /// In en, this message translates to:
  /// **'Compare the code'**
  String get pairCompare;

  /// Local transfer · pair allow
  ///
  /// In en, this message translates to:
  /// **'Send the subscription link to {address}? Check that the digits match those below the QR code on your device. The recipient will be able to use the subscription.'**
  String pairAllow(String address);

  /// Local transfer · pair confirm
  ///
  /// In en, this message translates to:
  /// **'Codes match, send'**
  String get pairConfirm;

  /// Local transfer · pair sent
  ///
  /// In en, this message translates to:
  /// **'Link transferred. Confirm adding it on the other device.'**
  String get pairSent;

  /// Local transfer · pair received
  ///
  /// In en, this message translates to:
  /// **'Link received from another device. Check the address before adding it.'**
  String get pairReceived;

  /// Local transfer · pair network
  ///
  /// In en, this message translates to:
  /// **'Both devices need the same Wi-Fi or Ethernet network with a private IPv4 address. Turn off VPN on both devices.'**
  String get pairNetwork;

  /// Local transfer · pair changed
  ///
  /// In en, this message translates to:
  /// **'The network changed. Connect both devices to the same network and request a new code.'**
  String get pairChanged;

  /// Local transfer · pair invalid
  ///
  /// In en, this message translates to:
  /// **'Use a PVPNASS code. On the receiving device, open QR import and select From another device.'**
  String get pairInvalid;

  /// Local transfer · pair expired
  ///
  /// In en, this message translates to:
  /// **'Code expired. Check the time on both devices and show a new code.'**
  String get pairExpired;

  /// Local transfer · pair failed
  ///
  /// In en, this message translates to:
  /// **'Transfer not confirmed. Check the second device and make sure the network allows devices to reach one another.'**
  String get pairFailed;

  /// Local transfer · pair rejected
  ///
  /// In en, this message translates to:
  /// **'Transfer rejected. Use a new code and one HTTPS subscription link.'**
  String get pairRejected;

  /// Local transfer · pair not available
  ///
  /// In en, this message translates to:
  /// **'Screen capture protection is unavailable. Try again on a device with screen protection.'**
  String get pairNotAvailable;

  /// Local transfer · pair scan title
  ///
  /// In en, this message translates to:
  /// **'QR from another device'**
  String get pairScanTitle;

  /// Local transfer · pair scan intro
  ///
  /// In en, this message translates to:
  /// **'On the second device, open PVPNASS → QR code → From another device. Join the same Wi-Fi network and turn off VPN on both devices.'**
  String get pairScanIntro;

  /// Latency and reachability · filter
  ///
  /// In en, this message translates to:
  /// **'Filter by check result'**
  String get pingV2Filter;

  /// Latency and reachability · filter all
  ///
  /// In en, this message translates to:
  /// **'Any result'**
  String get pingV2FilterAll;

  /// Commands · commands status
  ///
  /// In en, this message translates to:
  /// **'Connection status'**
  String get commandsStatus;

  /// Commands · commands status local
  ///
  /// In en, this message translates to:
  /// **'Shown only on this device. The app that opened this link will not receive session details.'**
  String get commandsStatusLocal;

  /// Latency and reachability · check
  ///
  /// In en, this message translates to:
  /// **'Availability'**
  String get pingV2Check;

  /// Latency and reachability · reachable
  ///
  /// In en, this message translates to:
  /// **'Reachable'**
  String get pingV2Reachable;

  /// Latency and reachability · unreachable
  ///
  /// In en, this message translates to:
  /// **'No response'**
  String get pingV2Unreachable;

  /// Latency and reachability · unmeasured
  ///
  /// In en, this message translates to:
  /// **'Not yet checked'**
  String get pingV2Unmeasured;

  /// Latency and reachability · stale
  ///
  /// In en, this message translates to:
  /// **'Outdated result'**
  String get pingV2Stale;

  /// Latency and reachability · show time
  ///
  /// In en, this message translates to:
  /// **'Show check time'**
  String get pingV2ShowTime;

  /// Latency and reachability · at
  ///
  /// In en, this message translates to:
  /// **'Checked {date} at {time}'**
  String pingV2At(String date, String time);

  /// Latency and reachability · check hint
  ///
  /// In en, this message translates to:
  /// **'A check mark means the server responded, even with high latency. An exclamation mark means no response. A clock marks an outdated result.'**
  String get pingV2CheckHint;

  /// Latency and reachability · hint
  ///
  /// In en, this message translates to:
  /// **'After 5 minutes, a result expires and no longer affects fastest server selection. To see the date and exact time, press and hold or right-click the server row or the result on the main card.'**
  String get pingV2Hint;

  /// Check active profile · active check direct
  ///
  /// In en, this message translates to:
  /// **'Your profile routes this address directly. The request was stopped. Select a different target in latency settings.'**
  String get activeCheckDirect;

  /// Check active profile · active check blocked
  ///
  /// In en, this message translates to:
  /// **'Profile rules stopped the check. Choose a different latency target.'**
  String get activeCheckBlocked;

  /// Check active profile · active check timeout
  ///
  /// In en, this message translates to:
  /// **'The site did not reply in time. Retry or increase the latency timeout.'**
  String get activeCheckTimeout;

  /// Check active profile · active check inactive
  ///
  /// In en, this message translates to:
  /// **'The session changed. Try again once connected.'**
  String get activeCheckInactive;

  /// Check active profile · active check invalid
  ///
  /// In en, this message translates to:
  /// **'Check the target and timeout in latency settings.'**
  String get activeCheckInvalid;

  /// Check active profile · active check limit
  ///
  /// In en, this message translates to:
  /// **'TCP connection limit reached. Try again later.'**
  String get activeCheckLimit;

  /// Check active profile · active check no reply
  ///
  /// In en, this message translates to:
  /// **'The site did not give the expected response through the profile. Try another latency target.'**
  String get activeCheckNoReply;

  /// Brief connection check result on Android. The full explanation is available on tap and to screen readers.
  ///
  /// In en, this message translates to:
  /// **'Direct route'**
  String get activeCheckDirectShort;

  /// Brief connection check result on Android. The full explanation is available on tap and to screen readers.
  ///
  /// In en, this message translates to:
  /// **'Blocked by profile'**
  String get activeCheckBlockedShort;

  /// Brief connection check result on Android. The full explanation is available on tap and to screen readers.
  ///
  /// In en, this message translates to:
  /// **'Timed out'**
  String get activeCheckTimeoutShort;

  /// Brief connection check result on Android. The full explanation is available on tap and to screen readers.
  ///
  /// In en, this message translates to:
  /// **'Session changed'**
  String get activeCheckInactiveShort;

  /// Brief connection check result on Android. The full explanation is available on tap and to screen readers.
  ///
  /// In en, this message translates to:
  /// **'Invalid settings'**
  String get activeCheckInvalidShort;

  /// Brief connection check result on Android. The full explanation is available on tap and to screen readers.
  ///
  /// In en, this message translates to:
  /// **'TCP limit reached'**
  String get activeCheckLimitShort;

  /// Brief connection check result on Android. The full explanation is available on tap and to screen readers.
  ///
  /// In en, this message translates to:
  /// **'No matching reply'**
  String get activeCheckNoReplyShort;

  /// Collapse the detailed connection check result without sending another request.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get activeCheckCollapse;

  /// Brief connection check result on Android. The full explanation is available on tap and to screen readers.
  ///
  /// In en, this message translates to:
  /// **'Check failed'**
  String get activeCheckFailedShort;

  /// Replace subscription address · incomplete cleanup after cancellation
  ///
  /// In en, this message translates to:
  /// **'Your previous subscription was kept. Some new items could not be removed from secure storage.'**
  String get replaceCleanup;

  /// Appearance tools · studio color field
  ///
  /// In en, this message translates to:
  /// **'Hex colour'**
  String get studioColorField;

  /// Appearance tools · studio color hue
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get studioColorHue;

  /// Appearance tools · studio color sat
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get studioColorSat;

  /// Appearance tools · studio color light
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get studioColorLight;

  /// Appearance tools · studio color origin
  ///
  /// In en, this message translates to:
  /// **'Restore initial colour'**
  String get studioColorOrigin;

  /// Appearance tools · studio color exact
  ///
  /// In en, this message translates to:
  /// **'Fine adjustment'**
  String get studioColorExact;

  /// Appearance tools · studio color error
  ///
  /// In en, this message translates to:
  /// **'Use six digits or letters from A to F'**
  String get studioColorError;

  /// Appearance tools · studio color pick
  ///
  /// In en, this message translates to:
  /// **'Custom colour'**
  String get studioColorPick;

  /// Appearance tools · studio color mix
  ///
  /// In en, this message translates to:
  /// **'Palette'**
  String get studioColorMix;

  /// Appearance tools · studio color canvas
  ///
  /// In en, this message translates to:
  /// **'Drag right for saturation or down for a darker shade. Expand fine adjustment to use sliders.'**
  String get studioColorCanvas;

  /// Appearance tools · studio photo position
  ///
  /// In en, this message translates to:
  /// **'Background position'**
  String get studioPhotoPosition;

  /// Appearance tools · studio photo position hint
  ///
  /// In en, this message translates to:
  /// **'Drag to reposition the image. Pinch or use the sliders to zoom. The preview uses your screen proportions.'**
  String get studioPhotoPositionHint;

  /// Appearance tools · studio photo scale
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get studioPhotoScale;

  /// Appearance tools · studio photo horiz
  ///
  /// In en, this message translates to:
  /// **'Horizontal position'**
  String get studioPhotoHoriz;

  /// Appearance tools · studio photo vert
  ///
  /// In en, this message translates to:
  /// **'Vertical position'**
  String get studioPhotoVert;

  /// Appearance tools · studio custom gradient
  ///
  /// In en, this message translates to:
  /// **'Custom gradient'**
  String get studioCustomGradient;

  /// Appearance tools · studio gradient from
  ///
  /// In en, this message translates to:
  /// **'Start colour'**
  String get studioGradientFrom;

  /// Appearance tools · studio gradient to
  ///
  /// In en, this message translates to:
  /// **'End colour'**
  String get studioGradientTo;

  /// Appearance tools · studio gradient rotate
  ///
  /// In en, this message translates to:
  /// **'Rotation'**
  String get studioGradientRotate;

  /// Appearance tools · studio gradient swap
  ///
  /// In en, this message translates to:
  /// **'Swap colours'**
  String get studioGradientSwap;

  /// Appearance tools · studio gradient blend
  ///
  /// In en, this message translates to:
  /// **'Gradient intensity'**
  String get studioGradientBlend;

  /// Replace subscription address · paused
  ///
  /// In en, this message translates to:
  /// **'Subscriptions with affected routing targets · {count}. Their personal routing profiles will be unlinked and custom rules paused.'**
  String replacePaused(int count);

  /// Button artwork · studio button badge
  ///
  /// In en, this message translates to:
  /// **'Seasonal button decoration'**
  String get studioButtonBadge;

  /// Button artwork · studio frame
  ///
  /// In en, this message translates to:
  /// **'Sticker frame'**
  String get studioFrame;

  /// Button artwork · studio frame theme
  ///
  /// In en, this message translates to:
  /// **'Use theme'**
  String get studioFrameTheme;

  /// Button artwork · studio frame free
  ///
  /// In en, this message translates to:
  /// **'No frame'**
  String get studioFrameFree;

  /// Button artwork · studio frame circle
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get studioFrameCircle;

  /// Button artwork · studio frame tile
  ///
  /// In en, this message translates to:
  /// **'Rounded square'**
  String get studioFrameTile;

  /// Replace subscription address · address
  ///
  /// In en, this message translates to:
  /// **'Change subscription link'**
  String get replaceAddress;

  /// Replace subscription address · hint
  ///
  /// In en, this message translates to:
  /// **'Check a new link and compare server lists before replacing it.'**
  String get replaceHint;

  /// Replace subscription address · idle
  ///
  /// In en, this message translates to:
  /// **'Disconnect the PVPNASS VPN or proxy first. The current link will stay in place.'**
  String get replaceIdle;

  /// Replace subscription address · new
  ///
  /// In en, this message translates to:
  /// **'New HTTPS link'**
  String get replaceNew;

  /// Replace subscription address · invalid
  ///
  /// In en, this message translates to:
  /// **'Enter a complete HTTPS link without a username, password or # fragment. Redirects are blocked during the check.'**
  String get replaceInvalid;

  /// Replace subscription address · privacy
  ///
  /// In en, this message translates to:
  /// **'Use a link from your provider. PVPNASS will not insert the current link or its token.'**
  String get replacePrivacy;

  /// Replace subscription address · host
  ///
  /// In en, this message translates to:
  /// **'Request destination · {host}'**
  String replaceHost(String host);

  /// Replace subscription address · hwid
  ///
  /// In en, this message translates to:
  /// **'When you tap Check, this server will receive your HWID and device information. Verify the domain.'**
  String get replaceHwid;

  /// Replace subscription address · no hwid
  ///
  /// In en, this message translates to:
  /// **'HWID sharing is off for this subscription.'**
  String get replaceNoHwid;

  /// Replace subscription address · agent
  ///
  /// In en, this message translates to:
  /// **'The server will also receive this subscription’s custom User-Agent.'**
  String get replaceAgent;

  /// Replace subscription address · busy
  ///
  /// In en, this message translates to:
  /// **'A check or refresh is in progress. Try again when it finishes.'**
  String get replaceBusy;

  /// Replace subscription address · duplicate
  ///
  /// In en, this message translates to:
  /// **'Another subscription already uses this link.'**
  String get replaceDuplicate;

  /// Replace subscription address · unchanged
  ///
  /// In en, this message translates to:
  /// **'This is the current link. Enter a different one.'**
  String get replaceUnchanged;

  /// Replace subscription address · stale
  ///
  /// In en, this message translates to:
  /// **'The data changed during the check. Reopen the subscription card.'**
  String get replaceStale;

  /// Replace subscription address · preview
  ///
  /// In en, this message translates to:
  /// **'Replace the link and server list?'**
  String get replacePreview;

  /// Replace subscription address · summary
  ///
  /// In en, this message translates to:
  /// **'Kept · {kept}. Added · {added}. Removed · {removed}.'**
  String replaceSummary(int kept, int added, int removed);

  /// Replace subscription address · profiles
  ///
  /// In en, this message translates to:
  /// **'Changed among retained servers · {changed}. JSON profiles in the new list · {profiles}.'**
  String replaceProfiles(int changed, int profiles);

  /// Replace subscription address · lost
  ///
  /// In en, this message translates to:
  /// **'Removed from favorites · {count}.'**
  String replaceLost(int count);

  /// Replace subscription address · selection
  ///
  /// In en, this message translates to:
  /// **'Your current server is missing from this list. Choose another after the change.'**
  String get replaceSelection;

  /// Replace subscription address · fallback
  ///
  /// In en, this message translates to:
  /// **'The previous fallback address will be removed.'**
  String get replaceFallback;

  /// Replace subscription address · fallback new
  ///
  /// In en, this message translates to:
  /// **'The provider supplied a new fallback address on this domain and port.'**
  String get replaceFallbackNew;

  /// Replace subscription address · effects
  ///
  /// In en, this message translates to:
  /// **'Personal preferences and subscription order will stay in place. Provider profiles and JSON rules may change. Review them before connecting.'**
  String get replaceEffects;

  /// Replace subscription address · apply
  ///
  /// In en, this message translates to:
  /// **'Replace link'**
  String get replaceApply;

  /// Replace subscription address · done
  ///
  /// In en, this message translates to:
  /// **'Link and server list updated.'**
  String get replaceDone;

  /// Replace subscription address · interrupted
  ///
  /// In en, this message translates to:
  /// **'Check interrupted. The previous link was kept.'**
  String get replaceInterrupted;

  /// Advanced link preferences · mux tcp limit
  ///
  /// In en, this message translates to:
  /// **'TCP streams per connection'**
  String get muxTcpLimit;

  /// Advanced link preferences · mux tcp help
  ///
  /// In en, this message translates to:
  /// **'Between 128 and 1024. The core raises lower values to 128.'**
  String get muxTcpHelp;

  /// Advanced link preferences · mux udp mode
  ///
  /// In en, this message translates to:
  /// **'UDP streams (XUDP)'**
  String get muxUdpMode;

  /// Advanced link preferences · mux udp skip
  ///
  /// In en, this message translates to:
  /// **'No multiplexing'**
  String get muxUdpSkip;

  /// Advanced link preferences · mux udp share
  ///
  /// In en, this message translates to:
  /// **'Share with TCP'**
  String get muxUdpShare;

  /// Advanced link preferences · mux udp separate
  ///
  /// In en, this message translates to:
  /// **'Separate'**
  String get muxUdpSeparate;

  /// Advanced link preferences · mux udp limit
  ///
  /// In en, this message translates to:
  /// **'UDP streams per connection (1–1024)'**
  String get muxUdpLimit;

  /// Advanced link preferences · mux quic policy
  ///
  /// In en, this message translates to:
  /// **'QUIC and other UDP on port 443'**
  String get muxQuicPolicy;

  /// Advanced link preferences · mux quic skip
  ///
  /// In en, this message translates to:
  /// **'Skip Mux'**
  String get muxQuicSkip;

  /// Advanced link preferences · mux quic allow
  ///
  /// In en, this message translates to:
  /// **'Follow UDP mode'**
  String get muxQuicAllow;

  /// Advanced link preferences · mux quic reject
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get muxQuicReject;

  /// Advanced link preferences · mux udp inactive
  ///
  /// In en, this message translates to:
  /// **'XUDP options are saved. UDP blocking is currently enabled.'**
  String get muxUdpInactive;

  /// Advanced link preferences · fragment bytes
  ///
  /// In en, this message translates to:
  /// **'Fragment length in bytes'**
  String get fragmentBytes;

  /// Advanced link preferences · fragment delay
  ///
  /// In en, this message translates to:
  /// **'Delay between fragments in ms'**
  String get fragmentDelay;

  /// Advanced link preferences · fragment format
  ///
  /// In en, this message translates to:
  /// **'Enter a number or a range separated by a hyphen. Length can be 1 to 16384 bytes and delay can be 0 to 1000 ms. Long delays may prevent connection.'**
  String get fragmentFormat;

  /// Offline appearance preview · studio demo tip
  ///
  /// In en, this message translates to:
  /// **'Tap the button to cycle through states. The VPN will stay unchanged.'**
  String get studioDemoTip;

  /// Offline appearance preview · studio demo plan
  ///
  /// In en, this message translates to:
  /// **'Sample subscription'**
  String get studioDemoPlan;

  /// Offline appearance preview · studio demo traffic
  ///
  /// In en, this message translates to:
  /// **'12.4 of 50 GiB'**
  String get studioDemoTraffic;

  /// Offline appearance preview · studio demo mode
  ///
  /// In en, this message translates to:
  /// **'Interface preview'**
  String get studioDemoMode;

  /// Subscription schedule · title
  ///
  /// In en, this message translates to:
  /// **'Subscription schedule'**
  String get scheduleTitle;

  /// Subscription schedule · hint
  ///
  /// In en, this message translates to:
  /// **'See upcoming updates and retries, or refresh several subscriptions at once.'**
  String get scheduleHint;

  /// Subscription schedule · due
  ///
  /// In en, this message translates to:
  /// **'Due now'**
  String get scheduleDue;

  /// Subscription schedule · background
  ///
  /// In en, this message translates to:
  /// **'Refresh in the background on Android'**
  String get scheduleBackground;

  /// Subscription schedule · background hint
  ///
  /// In en, this message translates to:
  /// **'Android can refresh subscriptions while the app is closed and PVPNASS is disconnected. Timing depends on the network, battery and system limits.'**
  String get scheduleBackgroundHint;

  /// Subscription schedule · consent
  ///
  /// In en, this message translates to:
  /// **'Providers will receive normal subscription requests, including any enabled device headers. Mobile data charges may apply. Background updates never start the VPN or run latency tests. Manual subscriptions are skipped.'**
  String get scheduleConsent;

  /// Subscription schedule · unmetered
  ///
  /// In en, this message translates to:
  /// **'Unmetered networks only'**
  String get scheduleUnmetered;

  /// Subscription schedule · unmetered hint
  ///
  /// In en, this message translates to:
  /// **'Applies only to Android background jobs. The system determines which networks are metered.'**
  String get scheduleUnmeteredHint;

  /// Subscription schedule · unavailable
  ///
  /// In en, this message translates to:
  /// **'Android did not accept the schedule. Check the app’s battery settings and try again.'**
  String get scheduleUnavailable;

  /// Subscription schedule · delayed
  ///
  /// In en, this message translates to:
  /// **'Automatic updates wait for the connection to end.'**
  String get scheduleDelayed;

  /// Subscription schedule · next
  ///
  /// In en, this message translates to:
  /// **'Next update · {value}'**
  String scheduleNext(String value);

  /// Subscription schedule · retry
  ///
  /// In en, this message translates to:
  /// **'Retry from {value}'**
  String scheduleRetry(String value);

  /// Subscription schedule · last
  ///
  /// In en, this message translates to:
  /// **'Last success · {value}'**
  String scheduleLast(String value);

  /// Subscription schedule · attempt
  ///
  /// In en, this message translates to:
  /// **'Last attempt · {value}'**
  String scheduleAttempt(String value);

  /// Subscription schedule · pending
  ///
  /// In en, this message translates to:
  /// **'No successful updates yet'**
  String get schedulePending;

  /// Subscription schedule · from provider
  ///
  /// In en, this message translates to:
  /// **'Provider interval'**
  String get scheduleFromProvider;

  /// Subscription schedule · from personal
  ///
  /// In en, this message translates to:
  /// **'Custom interval'**
  String get scheduleFromPersonal;

  /// Subscription schedule · from global
  ///
  /// In en, this message translates to:
  /// **'App interval'**
  String get scheduleFromGlobal;

  /// Subscription schedule · empty
  ///
  /// In en, this message translates to:
  /// **'Add a subscription to see its schedule here.'**
  String get scheduleEmpty;

  /// Subscription schedule · all
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get scheduleAll;

  /// Subscription schedule · clear
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get scheduleClear;

  /// Subscription schedule · errors
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get scheduleErrors;

  /// Subscription schedule · refresh
  ///
  /// In en, this message translates to:
  /// **'Refresh selected · {count}'**
  String scheduleRefresh(int count);

  /// Subscription schedule · confirm
  ///
  /// In en, this message translates to:
  /// **'Refresh the selected subscriptions now?'**
  String get scheduleConfirm;

  /// Subscription schedule · details
  ///
  /// In en, this message translates to:
  /// **'Selected subscriptions · {count}. The app will request current lists from the providers. If a request fails, the previous list stays available. A successful refresh starts a new interval.'**
  String scheduleDetails(int count);

  /// Subscription schedule · progress
  ///
  /// In en, this message translates to:
  /// **'Completed {done} of {total}'**
  String scheduleProgress(int done, int total);

  /// Subscription schedule · results
  ///
  /// In en, this message translates to:
  /// **'Updated · {ok}. Failed · {failed}. Skipped · {skipped}.'**
  String scheduleResults(int ok, int failed, int skipped);

  /// Subscription schedule · stopped
  ///
  /// In en, this message translates to:
  /// **'Refresh stopped. Completed updates are saved.'**
  String get scheduleStopped;

  /// Subscription schedule · active
  ///
  /// In en, this message translates to:
  /// **'Disconnect the PVPNASS VPN or proxy before a batch refresh.'**
  String get scheduleActive;

  /// Subscription schedule · source
  ///
  /// In en, this message translates to:
  /// **'Settings for {name}'**
  String scheduleSource(String name);

  /// Subscription schedule · recheck
  ///
  /// In en, this message translates to:
  /// **'Reload schedule'**
  String get scheduleRecheck;

  /// Subscription schedule · stop
  ///
  /// In en, this message translates to:
  /// **'Stop refreshing'**
  String get scheduleStop;

  /// Manual connection check · active check
  ///
  /// In en, this message translates to:
  /// **'Check connection'**
  String get activeCheck;

  /// Manual connection check · active check title
  ///
  /// In en, this message translates to:
  /// **'Check the active connection'**
  String get activeCheckTitle;

  /// Manual connection check · active check note
  ///
  /// In en, this message translates to:
  /// **'Show a button on Home to send one HTTPS request through the active profile. It uses the ping address and timeout and only verifies that destination.'**
  String get activeCheckNote;

  /// Manual connection check · active checked
  ///
  /// In en, this message translates to:
  /// **'Response · {ms} ms'**
  String activeChecked(int ms);

  /// Manual connection check · active check failed
  ///
  /// In en, this message translates to:
  /// **'No response via this profile. Check the ping address and routing rules.'**
  String get activeCheckFailed;

  /// Manual connection check · active check again
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get activeCheckAgain;

  /// Manual connection check · active check cancel
  ///
  /// In en, this message translates to:
  /// **'Cancel check'**
  String get activeCheckCancel;

  /// Manual connection check · active check waiting
  ///
  /// In en, this message translates to:
  /// **'Checking connection…'**
  String get activeCheckWaiting;

  /// Subscription overrides · profile editor
  ///
  /// In en, this message translates to:
  /// **'You are editing shared rules. The selected subscription has its own routing settings.'**
  String get providerOptionsProfileEditor;

  /// Subscription overrides · profile active
  ///
  /// In en, this message translates to:
  /// **'Custom rules are on for this subscription'**
  String get providerOptionsProfileActive;

  /// Subscription overrides · profile inactive
  ///
  /// In en, this message translates to:
  /// **'Custom rules are paused for this subscription'**
  String get providerOptionsProfileInactive;

  /// Home screen shortcuts · studio earlier
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get studioEarlier;

  /// Home screen shortcuts · studio folders help
  ///
  /// In en, this message translates to:
  /// **'Jump to a server folder from Home. With the inline list the folders appear above it.'**
  String get studioFoldersHelp;

  /// Warning about provider-hidden subscription links before encrypted export
  ///
  /// In en, this message translates to:
  /// **'Hidden subscription links included · {count}. Anyone with the file and password can access them. After restoring, the app keeps them hidden until it receives new settings from the provider.'**
  String backupHiddenUrls(int count);

  /// Theme studio · studio matte
  ///
  /// In en, this message translates to:
  /// **'Matte'**
  String get studioMatte;

  /// Theme studio · studio name notice
  ///
  /// In en, this message translates to:
  /// **'Draft “{name}”'**
  String studioNameNotice(String name);

  /// Theme studio · studio leave edit
  ///
  /// In en, this message translates to:
  /// **'Keep as an unnamed theme'**
  String get studioLeaveEdit;

  /// Local Xray geodata · unknown rule
  ///
  /// In en, this message translates to:
  /// **'This geodata version does not contain the category. Choose an available category or remove the unknown tag.'**
  String get geoDataUnknownRule;

  /// Theme studio · studio pair
  ///
  /// In en, this message translates to:
  /// **'Different day and night themes'**
  String get studioPair;

  /// Theme studio · studio pair hint
  ///
  /// In en, this message translates to:
  /// **'Switch the preview between day and night and edit each separately. Choose System or a schedule in Appearance for automatic changes.'**
  String get studioPairHint;

  /// Theme studio · studio pair active
  ///
  /// In en, this message translates to:
  /// **'Editing the {mode} appearance.'**
  String studioPairActive(String mode);

  /// Theme studio · studio pair ready
  ///
  /// In en, this message translates to:
  /// **'Both versions will be saved together'**
  String get studioPairReady;

  /// Theme studio · studio pair mirror
  ///
  /// In en, this message translates to:
  /// **'Copy to the other mode'**
  String get studioPairMirror;

  /// Theme studio · studio pinned theme
  ///
  /// In en, this message translates to:
  /// **'Selected theme “{name}”'**
  String studioPinnedTheme(String name);

  /// Theme studio · studio button hint
  ///
  /// In en, this message translates to:
  /// **'Choose an image or animation for each state.'**
  String get studioButtonHint;

  /// Theme studio · studio quick ping
  ///
  /// In en, this message translates to:
  /// **'Ping server'**
  String get studioQuickPing;

  /// Theme studio · studio quick routes
  ///
  /// In en, this message translates to:
  /// **'Routing profiles'**
  String get studioQuickRoutes;

  /// Theme studio · studio quick folders
  ///
  /// In en, this message translates to:
  /// **'Folder shortcuts'**
  String get studioQuickFolders;

  /// Theme studio · studio grid
  ///
  /// In en, this message translates to:
  /// **'Button library'**
  String get studioGrid;

  /// Local Xray geodata · networks
  ///
  /// In en, this message translates to:
  /// **'GeoIP networks'**
  String get geoDataNetworks;

  /// Local Xray geodata · domains
  ///
  /// In en, this message translates to:
  /// **'GeoSite domains'**
  String get geoDataDomains;

  /// Local Xray geodata · help
  ///
  /// In en, this message translates to:
  /// **'Geodata updates ship with the app. Use PVPNASS updates to check for and install new versions.'**
  String get geoDataHelp;

  /// Android geodata · Title
  ///
  /// In en, this message translates to:
  /// **'Update GeoIP and GeoSite'**
  String get geoOnlineTitle;

  /// Android geodata · Source
  ///
  /// In en, this message translates to:
  /// **'Source — XTLS/Xray-rules-dat on GitHub. GeoIP Lite and GeoSite Standard are downloaded together.'**
  String get geoOnlineSource;

  /// Android geodata · Help
  ///
  /// In en, this message translates to:
  /// **'GeoIP and GeoSite help route traffic for networks and sites. The app verifies file sizes, SHA-256 and the presence of all built-in categories.'**
  String get geoOnlineHelp;

  /// Android geodata · Hint
  ///
  /// In en, this message translates to:
  /// **'Check the latest XTLS release, update both files or restore an earlier pair.'**
  String get geoOnlineHint;

  /// Android geodata · CheckHint
  ///
  /// In en, this message translates to:
  /// **'The check compares sizes and SHA-256 digests against the app bundle for built-in files and the selected release for working copies. Your connection stays open.'**
  String get geoOnlineCheckHint;

  /// Android geodata · Mismatch
  ///
  /// In en, this message translates to:
  /// **'This file differs from the selected release'**
  String get geoOnlineMismatch;

  /// Android geodata · App
  ///
  /// In en, this message translates to:
  /// **'The built-in pair changes when you update the app.'**
  String get geoOnlineApp;

  /// Android geodata · Bundled
  ///
  /// In en, this message translates to:
  /// **'Using the built-in pair'**
  String get geoOnlineBundled;

  /// Android geodata · Selected
  ///
  /// In en, this message translates to:
  /// **'Selected release'**
  String get geoOnlineSelected;

  /// Android geodata · Previous
  ///
  /// In en, this message translates to:
  /// **'Previous release'**
  String get geoOnlinePrevious;

  /// Android geodata · Offered
  ///
  /// In en, this message translates to:
  /// **'Available release'**
  String get geoOnlineOffered;

  /// Android geodata · Check
  ///
  /// In en, this message translates to:
  /// **'Check GitHub for geodata'**
  String get geoOnlineCheck;

  /// Android geodata · Checking
  ///
  /// In en, this message translates to:
  /// **'Checking the XTLS release…'**
  String get geoOnlineChecking;

  /// Android geodata · Installing
  ///
  /// In en, this message translates to:
  /// **'Downloading and verifying both files…'**
  String get geoOnlineInstalling;

  /// Android geodata · Install
  ///
  /// In en, this message translates to:
  /// **'Download and select'**
  String get geoOnlineInstall;

  /// Android geodata · Approve
  ///
  /// In en, this message translates to:
  /// **'An update can change how sites and networks are routed. While connected, downloads use your current profile. The new pair takes effect on your next connection.'**
  String get geoOnlineApprove;

  /// Android geodata · Restore
  ///
  /// In en, this message translates to:
  /// **'Restore previous pair'**
  String get geoOnlineRestore;

  /// Android geodata · Reset
  ///
  /// In en, this message translates to:
  /// **'Restore built-in files'**
  String get geoOnlineReset;

  /// Android geodata · UndoHint
  ///
  /// In en, this message translates to:
  /// **'Both files will change on your next connection. Your current session will stay open. Restoring a pair turns off scheduled geodata updates.'**
  String get geoOnlineUndoHint;

  /// Android geodata · Pending
  ///
  /// In en, this message translates to:
  /// **'Your current session still uses the previous files. Reconnect when ready.'**
  String get geoOnlinePending;

  /// Android geodata · Fallback
  ///
  /// In en, this message translates to:
  /// **'The selected pair failed verification. The app switched to the fallback pair.'**
  String get geoOnlineFallback;

  /// Android geodata · Saved
  ///
  /// In en, this message translates to:
  /// **'Selection saved'**
  String get geoOnlineSaved;

  /// Android geodata · Current
  ///
  /// In en, this message translates to:
  /// **'No newer compatible release'**
  String get geoOnlineCurrent;

  /// Android geodata · Cancelled
  ///
  /// In en, this message translates to:
  /// **'Cancelled. Your selection is unchanged.'**
  String get geoOnlineCancelled;

  /// Android geodata · Busy
  ///
  /// In en, this message translates to:
  /// **'The connection or release changed. Wait for switching to finish, then check again.'**
  String get geoOnlineBusy;

  /// Android geodata · Invalid
  ///
  /// In en, this message translates to:
  /// **'The release or files could not be verified. Your previous pair is unchanged.'**
  String get geoOnlineInvalid;

  /// Android geodata · Incompatible
  ///
  /// In en, this message translates to:
  /// **'A category from the built-in catalog is missing. Your previous pair is unchanged.'**
  String get geoOnlineIncompatible;

  /// Android geodata · Network
  ///
  /// In en, this message translates to:
  /// **'The check could not finish. Check your connection and try again.'**
  String get geoOnlineNetwork;

  /// Android geodata · Storage
  ///
  /// In en, this message translates to:
  /// **'Could not save both files. Check your free space and try again.'**
  String get geoOnlineStorage;

  /// Android automatic geodata update interval
  ///
  /// In en, this message translates to:
  /// **'Automatic geodata updates'**
  String get geoSchedule;

  /// How Android schedules geodata checks
  ///
  /// In en, this message translates to:
  /// **'Android can defer updates to save battery or wait for a suitable network. Restoring an earlier pair turns off geodata updates and leaves subscription settings unchanged.'**
  String get geoScheduleHelp;

  /// No scheduled geodata updates
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get geoScheduleOff;

  /// Daily geodata schedule
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get geoScheduleDay;

  /// Three-day geodata schedule
  ///
  /// In en, this message translates to:
  /// **'Every 3 days'**
  String get geoScheduleThree;

  /// Seven-day geodata schedule
  ///
  /// In en, this message translates to:
  /// **'Every 7 days'**
  String get geoScheduleWeek;

  /// Thirty-day geodata schedule
  ///
  /// In en, this message translates to:
  /// **'Every 30 days'**
  String get geoScheduleMonth;

  /// Consent to background downloads and changes to routing data
  ///
  /// In en, this message translates to:
  /// **'PVPNASS will check GitHub and automatically select verified XTLS updates on an unmetered network. Requests use the active profile while connected. With the VPN off, the app contacts GitHub directly. New routing rules take effect on your next connection.'**
  String get geoSchedulePrompt;

  /// Confirm scheduled geodata updates
  ///
  /// In en, this message translates to:
  /// **'Turn on schedule'**
  String get geoScheduleAccept;

  /// Most recent automatic geodata check time
  ///
  /// In en, this message translates to:
  /// **'Last scheduled check'**
  String get geoScheduleLast;

  /// An automatic geodata check is running
  ///
  /// In en, this message translates to:
  /// **'Checking geodata in the background'**
  String get geoScheduleBusy;

  /// System rejected geodata schedule or header change
  ///
  /// In en, this message translates to:
  /// **'Could not save this setting. Reopen this page to verify the schedule.'**
  String get geoScheduleError;

  /// Send the shorter geodata User-Agent header
  ///
  /// In en, this message translates to:
  /// **'Short User-Agent'**
  String get geoAgent;

  /// Explain the two geodata User-Agent presets
  ///
  /// In en, this message translates to:
  /// **'The shorter header omits your operating system when contacting GitHub. Both options exclude your device ID, phone model and subscription data.'**
  String get geoAgentHelp;

  /// Local Xray geodata · title
  ///
  /// In en, this message translates to:
  /// **'Xray geodata'**
  String get geoDataTitle;

  /// Local Xray geodata · summary
  ///
  /// In en, this message translates to:
  /// **'Check GeoIP and GeoSite and find routing categories'**
  String get geoDataSummary;

  /// Local Xray geodata · intro
  ///
  /// In en, this message translates to:
  /// **'GeoIP groups IP networks and GeoSite groups domains. Add a category to a selector instead of listing each address.'**
  String get geoDataIntro;

  /// Local Xray geodata · version
  ///
  /// In en, this message translates to:
  /// **'Xray bundle {version} · version checked on {date}'**
  String geoDataVersion(String version, String date);

  /// Local Xray geodata · count
  ///
  /// In en, this message translates to:
  /// **'Categories · {count}'**
  String geoDataCount(int count);

  /// Local Xray geodata · rows
  ///
  /// In en, this message translates to:
  /// **'Entries · {count}'**
  String geoDataRows(int count);

  /// Local Xray geodata · size
  ///
  /// In en, this message translates to:
  /// **'Expected size · {value} bytes'**
  String geoDataSize(String value);

  /// Local Xray geodata · current
  ///
  /// In en, this message translates to:
  /// **'File size · {value} bytes'**
  String geoDataCurrent(String value);

  /// Local Xray geodata · expected
  ///
  /// In en, this message translates to:
  /// **'Expected SHA-256'**
  String get geoDataExpected;

  /// Local Xray geodata · actual
  ///
  /// In en, this message translates to:
  /// **'Actual SHA-256'**
  String get geoDataActual;

  /// Local Xray geodata · status
  ///
  /// In en, this message translates to:
  /// **'Check files'**
  String get geoDataStatus;

  /// Local Xray geodata · bundle
  ///
  /// In en, this message translates to:
  /// **'Bundled files'**
  String get geoDataBundle;

  /// Local Xray geodata · working
  ///
  /// In en, this message translates to:
  /// **'Android working copy'**
  String get geoDataWorking;

  /// Local Xray geodata · check
  ///
  /// In en, this message translates to:
  /// **'Verify files'**
  String get geoDataCheck;

  /// Local Xray geodata · check hint
  ///
  /// In en, this message translates to:
  /// **'Checks file size and SHA-256 against the app bundle. Files and your connection remain unchanged.'**
  String get geoDataCheckHint;

  /// Local Xray geodata · not checked
  ///
  /// In en, this message translates to:
  /// **'Not checked yet'**
  String get geoDataNotChecked;

  /// Local Xray geodata · checking
  ///
  /// In en, this message translates to:
  /// **'Reading file'**
  String get geoDataChecking;

  /// Local Xray geodata · good
  ///
  /// In en, this message translates to:
  /// **'Size and SHA-256 match'**
  String get geoDataGood;

  /// Local Xray geodata · invalid
  ///
  /// In en, this message translates to:
  /// **'File differs from the app bundle'**
  String get geoDataInvalid;

  /// Local Xray geodata · failed
  ///
  /// In en, this message translates to:
  /// **'Could not verify the file'**
  String get geoDataFailed;

  /// Local Xray geodata · pending
  ///
  /// In en, this message translates to:
  /// **'The working copy for this version will be prepared when the core starts.'**
  String get geoDataPending;

  /// Local Xray geodata · warning
  ///
  /// In en, this message translates to:
  /// **'Check for an app update or reinstall a trusted release. Back up your data first.'**
  String get geoDataWarning;

  /// Local Xray geodata · updates
  ///
  /// In en, this message translates to:
  /// **'Geodata updates'**
  String get geoDataUpdates;

  /// Local Xray geodata · updates hint
  ///
  /// In en, this message translates to:
  /// **'New databases are bundled with app updates. Files from third-party URLs are never downloaded.'**
  String get geoDataUpdatesHint;

  /// Local Xray geodata · choose
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get geoDataChoose;

  /// Local Xray geodata · find
  ///
  /// In en, this message translates to:
  /// **'Find categories'**
  String get geoDataFind;

  /// Local Xray geodata · find hint
  ///
  /// In en, this message translates to:
  /// **'Enter a name or part of a tag such as google or geoip:ru. Search works offline.'**
  String get geoDataFindHint;

  /// Local Xray geodata · all
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get geoDataAll;

  /// Local Xray geodata · unknown
  ///
  /// In en, this message translates to:
  /// **'No match in this version. Check the category name.'**
  String get geoDataUnknown;

  /// Local Xray geodata · tag hint
  ///
  /// In en, this message translates to:
  /// **'A tag with @ identifies a subset of domains. Entry counts refer to the bundled database.'**
  String get geoDataTagHint;

  /// Local Xray geodata · empty
  ///
  /// In en, this message translates to:
  /// **'These files are available on Android and Windows builds only.'**
  String get geoDataEmpty;

  /// Local Xray geodata · progress
  ///
  /// In en, this message translates to:
  /// **'Checking · {progress}%'**
  String geoDataProgress(int progress);

  /// Local Xray geodata · cancel
  ///
  /// In en, this message translates to:
  /// **'Stop checking'**
  String get geoDataCancel;

  /// Local Xray geodata · stopped
  ///
  /// In en, this message translates to:
  /// **'Verification stopped'**
  String get geoDataStopped;

  /// Local Xray geodata · complete
  ///
  /// In en, this message translates to:
  /// **'Verification complete'**
  String get geoDataComplete;

  /// Local Xray geodata · tag limit
  ///
  /// In en, this message translates to:
  /// **'A group holds up to 256 addresses or categories. Shorten this list or add another group.'**
  String get geoDataTagLimit;

  /// Theme studio · studio telegram
  ///
  /// In en, this message translates to:
  /// **'Stickers from Telegram'**
  String get studioTelegram;

  /// Theme studio · studio telegram note
  ///
  /// In en, this message translates to:
  /// **'Open a pack in Telegram, tap Share and copy its link. Emoji packs work too.'**
  String get studioTelegramNote;

  /// Theme studio · studio telegram privacy
  ///
  /// In en, this message translates to:
  /// **'Loading shares the pack name and requested file IDs with a third-party service, stickerapi.sbs. No account or chat access is needed. You can also pick a file offline.'**
  String get studioTelegramPrivacy;

  /// Theme studio · studio telegram input
  ///
  /// In en, this message translates to:
  /// **'Link or pack name'**
  String get studioTelegramInput;

  /// Theme studio · studio telegram example
  ///
  /// In en, this message translates to:
  /// **'For example, t.me/addstickers/…'**
  String get studioTelegramExample;

  /// Theme studio · studio telegram fetch
  ///
  /// In en, this message translates to:
  /// **'Load pack'**
  String get studioTelegramFetch;

  /// Theme studio · studio telegram link error
  ///
  /// In en, this message translates to:
  /// **'Enter a link to a Telegram sticker or emoji pack.'**
  String get studioTelegramLinkError;

  /// Theme studio · studio telegram missing
  ///
  /// In en, this message translates to:
  /// **'This pack was not found or has no available stickers.'**
  String get studioTelegramMissing;

  /// Theme studio · studio telegram network
  ///
  /// In en, this message translates to:
  /// **'The sticker service is unavailable. Try again later or choose a file.'**
  String get studioTelegramNetwork;

  /// Theme studio · studio telegram rate
  ///
  /// In en, this message translates to:
  /// **'The service is busy. Please try again in a minute.'**
  String get studioTelegramRate;

  /// Theme studio · studio telegram oversize
  ///
  /// In en, this message translates to:
  /// **'This pack or sticker is too large. Try a different one.'**
  String get studioTelegramOversize;

  /// Theme studio · studio telegram pick
  ///
  /// In en, this message translates to:
  /// **'Choose a button state, then tap a sticker. Connecting can keep its default animation.'**
  String get studioTelegramPick;

  /// Theme studio · studio telegram count
  ///
  /// In en, this message translates to:
  /// **'Stickers in pack · {count}'**
  String studioTelegramCount(int count);

  /// Theme studio · studio telegram item
  ///
  /// In en, this message translates to:
  /// **'Sticker {number} · {format}'**
  String studioTelegramItem(int number, String format);

  /// Theme studio · studio telegram still
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get studioTelegramStill;

  /// Theme studio · studio telegram vector
  ///
  /// In en, this message translates to:
  /// **'TGS animation'**
  String get studioTelegramVector;

  /// Theme studio · studio telegram video
  ///
  /// In en, this message translates to:
  /// **'WebM video'**
  String get studioTelegramVideo;

  /// Theme studio · studio telegram choose
  ///
  /// In en, this message translates to:
  /// **'Use on button'**
  String get studioTelegramChoose;

  /// Theme studio · studio telegram another
  ///
  /// In en, this message translates to:
  /// **'Change pack'**
  String get studioTelegramAnother;

  /// Theme studio · studio telegram shared
  ///
  /// In en, this message translates to:
  /// **'Sticker from file'**
  String get studioTelegramShared;

  /// Theme studio · studio telegram share hint
  ///
  /// In en, this message translates to:
  /// **'Choose when to show the sticker. You’ll see the changes in the preview.'**
  String get studioTelegramShareHint;

  /// Theme studio · studio telegram every
  ///
  /// In en, this message translates to:
  /// **'All states'**
  String get studioTelegramEvery;

  /// Theme studio · studio telegram local
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get studioTelegramLocal;

  /// Theme studio · studio telegram clear
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get studioTelegramClear;

  /// Theme studio · studio telegram selected
  ///
  /// In en, this message translates to:
  /// **'Sticker selected'**
  String get studioTelegramSelected;

  /// Theme studio · studio telegram try
  ///
  /// In en, this message translates to:
  /// **'Try loading again'**
  String get studioTelegramTry;

  /// Theme studio · studio telegram loading
  ///
  /// In en, this message translates to:
  /// **'Preparing sticker…'**
  String get studioTelegramLoading;

  /// Theme studio · studio media help
  ///
  /// In en, this message translates to:
  /// **'Photos and WebP up to 10 MB, video or GIF up to 25 MB. Backgrounds use the first 6 seconds, buttons use 4. Audio is discarded.'**
  String get studioMediaHelp;

  /// Theme studio · studio dimming
  ///
  /// In en, this message translates to:
  /// **'Background shade'**
  String get studioDimming;

  /// Theme studio · studio photo motion
  ///
  /// In en, this message translates to:
  /// **'Animate background'**
  String get studioPhotoMotion;

  /// Theme studio · studio button motion
  ///
  /// In en, this message translates to:
  /// **'Animate stickers'**
  String get studioButtonMotion;

  /// Theme studio · studio art scale
  ///
  /// In en, this message translates to:
  /// **'Sticker size'**
  String get studioArtScale;

  /// Theme studio · studio my buttons
  ///
  /// In en, this message translates to:
  /// **'My buttons'**
  String get studioMyButtons;

  /// Theme studio · studio button save
  ///
  /// In en, this message translates to:
  /// **'Save button'**
  String get studioButtonSave;

  /// Theme studio · studio button name
  ///
  /// In en, this message translates to:
  /// **'Button name'**
  String get studioButtonName;

  /// Theme studio · studio button reuse
  ///
  /// In en, this message translates to:
  /// **'Saves the style, size and all three states for use in any theme.'**
  String get studioButtonReuse;

  /// Theme studio · studio button empty
  ///
  /// In en, this message translates to:
  /// **'Your saved buttons will appear here.'**
  String get studioButtonEmpty;

  /// Theme studio · studio copy
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get studioCopy;

  /// Theme studio · studio update
  ///
  /// In en, this message translates to:
  /// **'Update from preview'**
  String get studioUpdate;

  /// Theme studio · studio replace
  ///
  /// In en, this message translates to:
  /// **'Replace “{name}” with the current preview?'**
  String studioReplace(String name);

  /// Theme studio · studio new
  ///
  /// In en, this message translates to:
  /// **'Create theme'**
  String get studioNew;

  /// Theme studio · studio new hint
  ///
  /// In en, this message translates to:
  /// **'Start from the current appearance. The named copy will stay in My themes.'**
  String get studioNewHint;

  /// Theme studio · studio my hint
  ///
  /// In en, this message translates to:
  /// **'Tap a style to preview it. Use Save at the top to apply.'**
  String get studioMyHint;

  /// Theme studio · studio compare
  ///
  /// In en, this message translates to:
  /// **'Compare day and night'**
  String get studioCompare;

  /// Theme studio · studio compare help
  ///
  /// In en, this message translates to:
  /// **'Drag the divider to compare brightness.'**
  String get studioCompareHelp;

  /// Theme studio · studio compare slide
  ///
  /// In en, this message translates to:
  /// **'Day and night divider'**
  String get studioCompareSlide;

  /// Theme studio · studio expand preview
  ///
  /// In en, this message translates to:
  /// **'Expand preview'**
  String get studioExpandPreview;

  /// Theme studio · studio shrink preview
  ///
  /// In en, this message translates to:
  /// **'Collapse preview'**
  String get studioShrinkPreview;

  /// Theme studio · studio shortcuts
  ///
  /// In en, this message translates to:
  /// **'Quick actions on Home'**
  String get studioShortcuts;

  /// Theme studio · studio folders
  ///
  /// In en, this message translates to:
  /// **'Folders on Home'**
  String get studioFolders;

  /// Theme studio · studio shortcut hint
  ///
  /// In en, this message translates to:
  /// **'Jump to search, ping and settings from the main screen.'**
  String get studioShortcutHint;

  /// Theme studio · studio all buttons
  ///
  /// In en, this message translates to:
  /// **'All buttons'**
  String get studioAllButtons;

  /// Theme studio · studio button effects
  ///
  /// In en, this message translates to:
  /// **'Lights and shapes'**
  String get studioButtonEffects;

  /// Theme studio · studio button faces
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get studioButtonFaces;

  /// Theme studio · studio local only
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get studioLocalOnly;

  /// Theme studio · studio button added
  ///
  /// In en, this message translates to:
  /// **'Button saved to My buttons'**
  String get studioButtonAdded;

  /// Theme studio · studio theme added
  ///
  /// In en, this message translates to:
  /// **'Theme saved to My themes'**
  String get studioThemeAdded;

  /// Theme studio · studio confirm back
  ///
  /// In en, this message translates to:
  /// **'Discard unsaved changes?'**
  String get studioConfirmBack;

  /// Theme studio · studio keep editing
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get studioKeepEditing;

  /// Theme studio · studio discard
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get studioDiscard;

  /// Subscription overrides · profile
  ///
  /// In en, this message translates to:
  /// **'Routing profile'**
  String get providerOptionsProfile;

  /// Subscription overrides · profile shared
  ///
  /// In en, this message translates to:
  /// **'App routing rules'**
  String get providerOptionsProfileShared;

  /// Subscription overrides · profile help
  ///
  /// In en, this message translates to:
  /// **'Choose a saved profile. Its groups, their order and the default route apply to this subscription only.'**
  String get providerOptionsProfileHelp;

  /// Subscription overrides · profile none
  ///
  /// In en, this message translates to:
  /// **'First save or import a profile under Selectors.'**
  String get providerOptionsProfileNone;

  /// Subscription overrides · profile use
  ///
  /// In en, this message translates to:
  /// **'Apply “{name}” to this subscription?'**
  String providerOptionsProfileUse(String name);

  /// Subscription overrides · profile leave
  ///
  /// In en, this message translates to:
  /// **'Use the app routing rules?'**
  String get providerOptionsProfileLeave;

  /// Subscription overrides · profile leave hint
  ///
  /// In en, this message translates to:
  /// **'This subscription will use the shared groups and default route. The saved profile will remain in the app.'**
  String get providerOptionsProfileLeaveHint;

  /// Subscription overrides · profile stale
  ///
  /// In en, this message translates to:
  /// **'The profile or one of its servers could not be verified. Open Selectors and check each destination.'**
  String get providerOptionsProfileStale;

  /// Subscription overrides · profile bound
  ///
  /// In en, this message translates to:
  /// **'Routing · {name}'**
  String providerOptionsProfileBound(String name);

  /// Subscription overrides · profile paused
  ///
  /// In en, this message translates to:
  /// **'Paused · {name}'**
  String providerOptionsProfilePaused(String name);

  /// Subscription overrides · profile detached
  ///
  /// In en, this message translates to:
  /// **'The profile or one of its servers changed. The profile was unlinked and your rules are paused. Review routing in subscription settings.'**
  String get providerOptionsProfileDetached;

  /// Subscription overrides · profile confirm
  ///
  /// In en, this message translates to:
  /// **'Subscriptions using this profile · {count}. Deleting or changing it unlinks the profile and pauses custom rules on these subscriptions. Choose new rules manually.'**
  String providerOptionsProfileConfirm(int count);

  /// Subscription overrides · profile enable
  ///
  /// In en, this message translates to:
  /// **'Custom rules will be enabled for this subscription. Other subscriptions and shared rules will stay unchanged.'**
  String get providerOptionsProfileEnable;

  /// Subscription overrides · profile direct
  ///
  /// In en, this message translates to:
  /// **'The profile contains direct routes. Sites in those groups may see your real IP.'**
  String get providerOptionsProfileDirect;

  /// Android VPN · always managed
  ///
  /// In en, this message translates to:
  /// **'Android controls always-on VPN. To disconnect, open system VPN settings.'**
  String get alwaysManaged;

  /// Android VPN · always open
  ///
  /// In en, this message translates to:
  /// **'Always-on VPN · Android settings'**
  String get alwaysOpen;

  /// Network preferences · policy udp
  ///
  /// In en, this message translates to:
  /// **'Block UDP'**
  String get policyUdp;

  /// Network preferences · policy udp hint
  ///
  /// In en, this message translates to:
  /// **'Blocks UDP from the tunnel and local inputs except DNS on port 53. Also applies to subscription JSON. Games, calls and video may stop working.'**
  String get policyUdpHint;

  /// Network preferences · policy sniff
  ///
  /// In en, this message translates to:
  /// **'Use detected names for routing only'**
  String get policySniff;

  /// Network preferences · policy sniff hint
  ///
  /// In en, this message translates to:
  /// **'Xray normally keeps the original IP. Turning this off lets it connect using the detected host name. This may change the destination.'**
  String get policySniffHint;

  /// Network preferences · policy lan
  ///
  /// In en, this message translates to:
  /// **'Local network route'**
  String get policyLan;

  /// Network preferences · policy lan auto
  ///
  /// In en, this message translates to:
  /// **'Follow preset'**
  String get policyLanAuto;

  /// Network preferences · policy lan proxy
  ///
  /// In en, this message translates to:
  /// **'Use proxy'**
  String get policyLanProxy;

  /// Network preferences · policy lan direct
  ///
  /// In en, this message translates to:
  /// **'Connect directly'**
  String get policyLanDirect;

  /// Network preferences · policy lan hint
  ///
  /// In en, this message translates to:
  /// **'Overrides the preset for private addresses and local domain names. Applies after selectors when using app routing. Direct connections to these addresses bypass the proxy.'**
  String get policyLanHint;

  /// Network preferences · policy lan excluded
  ///
  /// In en, this message translates to:
  /// **'Android excludes local network traffic from the VPN. To send it through the proxy, turn off local network bypass in IP exclusions.'**
  String get policyLanExcluded;

  /// Network preferences · policy server ip
  ///
  /// In en, this message translates to:
  /// **'Server IP preference'**
  String get policyServerIp;

  /// Network preferences · policy ip auto
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get policyIpAuto;

  /// Network preferences · policy ip4
  ///
  /// In en, this message translates to:
  /// **'Prefer IPv4'**
  String get policyIp4;

  /// Network preferences · policy ip6
  ///
  /// In en, this message translates to:
  /// **'Prefer IPv6'**
  String get policyIp6;

  /// Network preferences · policy ip help
  ///
  /// In en, this message translates to:
  /// **'When the server is a domain name, Xray tries the preferred address family first. Literal IPs and explicit JSON strategies are preserved. Allow both address families in DNS to use both.'**
  String get policyIpHelp;

  /// Network preferences · policy ip resolution
  ///
  /// In en, this message translates to:
  /// **'With a manual IP preference, Xray resolves the server address.'**
  String get policyIpResolution;

  /// Network preferences · policy app only
  ///
  /// In en, this message translates to:
  /// **'Local network routing, name detection and selectors are configured for app rules. This server currently uses JSON routing.'**
  String get policyAppOnly;

  /// Appearance · decor student
  ///
  /// In en, this message translates to:
  /// **'Students’ Day'**
  String get decorStudent;

  /// Appearance · decor student date
  ///
  /// In en, this message translates to:
  /// **'January 25'**
  String get decorStudentDate;

  /// Appearance · decor youth
  ///
  /// In en, this message translates to:
  /// **'Youth Day'**
  String get decorYouth;

  /// Appearance · decor father
  ///
  /// In en, this message translates to:
  /// **'Father’s Day'**
  String get decorFather;

  /// Appearance · style live rates
  ///
  /// In en, this message translates to:
  /// **'Speed on the home screen'**
  String get styleLiveRates;

  /// Appearance · style live rates hint
  ///
  /// In en, this message translates to:
  /// **'Show download and upload speeds while connected. This does not change statistics or notifications.'**
  String get styleLiveRatesHint;

  /// Subscription overrides · order
  ///
  /// In en, this message translates to:
  /// **'Subscription order'**
  String get providerOptionsOrder;

  /// Subscription overrides · position
  ///
  /// In en, this message translates to:
  /// **'Position {position} of {total}'**
  String providerOptionsPosition(int position, int total);

  /// Subscription overrides · move
  ///
  /// In en, this message translates to:
  /// **'Move “{name}”'**
  String providerOptionsMove(String name);

  /// Subscription overrides · move first
  ///
  /// In en, this message translates to:
  /// **'Move to top'**
  String get providerOptionsMoveFirst;

  /// Subscription overrides · move up
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get providerOptionsMoveUp;

  /// Subscription overrides · move down
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get providerOptionsMoveDown;

  /// Subscription overrides · move last
  ///
  /// In en, this message translates to:
  /// **'Move to bottom'**
  String get providerOptionsMoveLast;

  /// Subscription overrides · share
  ///
  /// In en, this message translates to:
  /// **'Send to another device or TV'**
  String get providerOptionsShare;

  /// Subscription overrides · share hint
  ///
  /// In en, this message translates to:
  /// **'View or copy your URL, or share it by QR code or the system share sheet.'**
  String get providerOptionsShareHint;

  /// Subscription overrides · share privacy
  ///
  /// In en, this message translates to:
  /// **'The link grants access to your subscription. Only send it to your own devices. Check the recipient. The app or device you select can save the link.'**
  String get providerOptionsSharePrivacy;

  /// Subscription overrides · share menu
  ///
  /// In en, this message translates to:
  /// **'Open system share sheet'**
  String get providerOptionsShareMenu;

  /// Subscription overrides · share target
  ///
  /// In en, this message translates to:
  /// **'Choose a device or app that accepts text links. TV support depends on the available receivers.'**
  String get providerOptionsShareTarget;

  /// Subscription overrides · share qr
  ///
  /// In en, this message translates to:
  /// **'Scan the code on your device. Anyone who sees it can get the link.'**
  String get providerOptionsShareQr;

  /// Subscription overrides · share no menu
  ///
  /// In en, this message translates to:
  /// **'This device supports sharing by QR code.'**
  String get providerOptionsShareNoMenu;

  /// Subscription overrides · share failed
  ///
  /// In en, this message translates to:
  /// **'Could not open the system share sheet. Try the QR code.'**
  String get providerOptionsShareFailed;

  /// Subscription overrides · share no url
  ///
  /// In en, this message translates to:
  /// **'The subscription link is unavailable.'**
  String get providerOptionsShareNoUrl;

  /// Subscription overrides · share qr failed
  ///
  /// In en, this message translates to:
  /// **'The link is too long for a QR code or the code could not be created.'**
  String get providerOptionsShareQrFailed;

  /// Subscription overrides · compact
  ///
  /// In en, this message translates to:
  /// **'Compact connection button'**
  String get providerOptionsCompact;

  /// Subscription overrides · dns preset
  ///
  /// In en, this message translates to:
  /// **'Cloudflare and Google · DoH'**
  String get providerOptionsDnsPreset;

  /// Subscription overrides · common
  ///
  /// In en, this message translates to:
  /// **'Global'**
  String get providerOptionsCommon;

  /// Subscription overrides · title
  ///
  /// In en, this message translates to:
  /// **'Subscription settings'**
  String get providerOptionsTitle;

  /// Subscription overrides · hint
  ///
  /// In en, this message translates to:
  /// **'Choose how this subscription refreshes, checks latency, resolves DNS, routes traffic and appears on Home.'**
  String get providerOptionsHint;

  /// Subscription overrides · inherited
  ///
  /// In en, this message translates to:
  /// **'Global setting · {value}'**
  String providerOptionsInherited(String value);

  /// Subscription overrides · local
  ///
  /// In en, this message translates to:
  /// **'For this subscription · {value}'**
  String providerOptionsLocal(String value);

  /// Subscription overrides · help
  ///
  /// In en, this message translates to:
  /// **'Changes save immediately. Inherited values follow the app settings.'**
  String get providerOptionsHelp;

  /// Subscription overrides · count
  ///
  /// In en, this message translates to:
  /// **'Overrides · {count}'**
  String providerOptionsCount(int count);

  /// Subscription overrides · reset
  ///
  /// In en, this message translates to:
  /// **'Restore global settings'**
  String get providerOptionsReset;

  /// Subscription overrides · reset hint
  ///
  /// In en, this message translates to:
  /// **'The overrides for this subscription will be removed. Global startup, DNS, latency and routing settings will apply again. Servers, HWID and User-Agent will stay unchanged.'**
  String get providerOptionsResetHint;

  /// Subscription overrides · conflict
  ///
  /// In en, this message translates to:
  /// **'The subscription or settings changed. Check the current values and try again.'**
  String get providerOptionsConflict;

  /// Subscription overrides · damaged
  ///
  /// In en, this message translates to:
  /// **'The subscription settings are damaged. Your rules are paused. Reset the subscription settings to continue.'**
  String get providerOptionsDamaged;

  /// Subscription overrides · half
  ///
  /// In en, this message translates to:
  /// **'30 minutes'**
  String get providerOptionsHalf;

  /// Subscription overrides · half schedule
  ///
  /// In en, this message translates to:
  /// **'Auto refresh · 30 min'**
  String get providerOptionsHalfSchedule;

  /// Subscription overrides · by hours
  ///
  /// In en, this message translates to:
  /// **'Custom interval in hours'**
  String get providerOptionsByHours;

  /// Subscription overrides · interval
  ///
  /// In en, this message translates to:
  /// **'Interval from 1 to 730 hours'**
  String get providerOptionsInterval;

  /// Subscription overrides · interval help
  ///
  /// In en, this message translates to:
  /// **'The schedule runs while the app is running and disconnected. Manual mode also disables refresh at launch.'**
  String get providerOptionsIntervalHelp;

  /// Subscription overrides · timeout default
  ///
  /// In en, this message translates to:
  /// **'10 s to connect and 20 s to receive data'**
  String get providerOptionsTimeoutDefault;

  /// Subscription overrides · timeout
  ///
  /// In en, this message translates to:
  /// **'Timeout from 5 to 60 seconds'**
  String get providerOptionsTimeout;

  /// Subscription overrides · hide
  ///
  /// In en, this message translates to:
  /// **'Hide on Home'**
  String get providerOptionsHide;

  /// Subscription overrides · hide hint
  ///
  /// In en, this message translates to:
  /// **'Hide the card and inline server list. The connection button and selected server remain visible. All nodes are still available under Servers.'**
  String get providerOptionsHideHint;

  /// Subscription overrides · expand
  ///
  /// In en, this message translates to:
  /// **'Keep summary expanded'**
  String get providerOptionsExpand;

  /// Subscription overrides · expand hint
  ///
  /// In en, this message translates to:
  /// **'Keep the summary open wherever the layout includes one.'**
  String get providerOptionsExpandHint;

  /// Subscription overrides · remote
  ///
  /// In en, this message translates to:
  /// **'DNS and routing'**
  String get providerOptionsRemote;

  /// Subscription overrides · remote hint
  ///
  /// In en, this message translates to:
  /// **'When enabled, DNS and rules from the subscription JSON still take priority. Overrides take effect on the next connection.'**
  String get providerOptionsRemoteHint;

  /// Subscription overrides · dns title
  ///
  /// In en, this message translates to:
  /// **'DNS or DoH, one address per line'**
  String get providerOptionsDnsTitle;

  /// Subscription overrides · dns hint
  ///
  /// In en, this message translates to:
  /// **'Enter up to 16 addresses. Leave this blank to return to global DNS settings.'**
  String get providerOptionsDnsHint;

  /// Subscription overrides · start confirm
  ///
  /// In en, this message translates to:
  /// **'Allow automatic connection at launch?'**
  String get providerOptionsStartConfirm;

  /// Subscription overrides · start hint
  ///
  /// In en, this message translates to:
  /// **'If a server from this subscription is selected, the app will try to connect the next time it starts.'**
  String get providerOptionsStartHint;

  /// Subscription overrides · host
  ///
  /// In en, this message translates to:
  /// **'Custom address · {host}'**
  String providerOptionsHost(String host);

  /// Subscription overrides · custom dns
  ///
  /// In en, this message translates to:
  /// **'Custom DNS servers'**
  String get providerOptionsCustomDns;

  /// Subscription overrides · dns count
  ///
  /// In en, this message translates to:
  /// **'DNS servers · {count}'**
  String providerOptionsDnsCount(int count);

  /// Subscription overrides · custom timeout
  ///
  /// In en, this message translates to:
  /// **'Custom timeout'**
  String get providerOptionsCustomTimeout;

  /// Subscription overrides · reset done
  ///
  /// In en, this message translates to:
  /// **'This subscription now follows global settings.'**
  String get providerOptionsResetDone;

  /// Android start choice with fresh results
  ///
  /// In en, this message translates to:
  /// **'Random and fastest use successful checks from the last 5 minutes in the current subscription. If none qualify, the current server stays selected.'**
  String get androidChoiceHint;

  /// Android start choice · scope and timing
  ///
  /// In en, this message translates to:
  /// **'Keep the last server or choose a random server or the fastest one at startup. The app uses existing successful tests from the last 5 minutes for compatible servers in this subscription.'**
  String get androidChoiceHelp;

  /// Selected provider · start choice
  ///
  /// In en, this message translates to:
  /// **'Server on launch'**
  String get startChoice;

  /// Selected provider · start last
  ///
  /// In en, this message translates to:
  /// **'Last selected'**
  String get startLast;

  /// Selected provider · start fastest
  ///
  /// In en, this message translates to:
  /// **'Lowest latency'**
  String get startFastest;

  /// Selected provider · start random
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get startRandom;

  /// Selected provider · start choice hint
  ///
  /// In en, this message translates to:
  /// **'Only servers in the active subscription are considered. Lowest latency uses recent successful tests. Without one, the selected server stays in use.'**
  String get startChoiceHint;

  /// Selected provider · start rules hint
  ///
  /// In en, this message translates to:
  /// **'The subscription’s launch preferences apply when one of its servers is selected at launch.'**
  String get startRulesHint;

  /// Selected provider · timeout request
  ///
  /// In en, this message translates to:
  /// **'Subscription request timeout'**
  String get timeoutRequest;

  /// Selected provider · timeout request hint
  ///
  /// In en, this message translates to:
  /// **'From 5 to 60 seconds. Leave blank for the default timeouts.'**
  String get timeoutRequestHint;

  /// Season calendar · decor title
  ///
  /// In en, this message translates to:
  /// **'Seasons and holidays'**
  String get decorTitle;

  /// Season calendar · decor auto
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get decorAuto;

  /// Season calendar · decor manual
  ///
  /// In en, this message translates to:
  /// **'My choice'**
  String get decorManual;

  /// Season calendar · decor off
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get decorOff;

  /// Season calendar · decor team
  ///
  /// In en, this message translates to:
  /// **'Today · {date}'**
  String decorTeam(String date);

  /// Season calendar · decor none
  ///
  /// In en, this message translates to:
  /// **'No decorations'**
  String get decorNone;

  /// Season calendar · decor note
  ///
  /// In en, this message translates to:
  /// **'Decorations follow your local date. Holidays take precedence over seasonal details.'**
  String get decorNote;

  /// Season calendar · decor pinned
  ///
  /// In en, this message translates to:
  /// **'This style stays in place until you change it.'**
  String get decorPinned;

  /// Season calendar · decor off note
  ///
  /// In en, this message translates to:
  /// **'Your theme’s colours and effects stay in place.'**
  String get decorOffNote;

  /// Season calendar · decor level
  ///
  /// In en, this message translates to:
  /// **'Detail level'**
  String get decorLevel;

  /// Season calendar · decor quiet
  ///
  /// In en, this message translates to:
  /// **'Subtle'**
  String get decorQuiet;

  /// Season calendar · decor normal
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get decorNormal;

  /// Season calendar · decor rich
  ///
  /// In en, this message translates to:
  /// **'Vivid'**
  String get decorRich;

  /// Season calendar · decor moving
  ///
  /// In en, this message translates to:
  /// **'Motion and shimmer'**
  String get decorMoving;

  /// Season calendar · decor paused
  ///
  /// In en, this message translates to:
  /// **'Decorations are currently still. Check animation, effect quality and your system’s reduced motion setting.'**
  String get decorPaused;

  /// Season calendar · decor seasons
  ///
  /// In en, this message translates to:
  /// **'Seasons'**
  String get decorSeasons;

  /// Season calendar · decor holidays
  ///
  /// In en, this message translates to:
  /// **'Holidays'**
  String get decorHolidays;

  /// Season calendar · decor browse
  ///
  /// In en, this message translates to:
  /// **'Tap a card to preview it. Save to apply your changes across the app.'**
  String get decorBrowse;

  /// Season calendar · decor customize
  ///
  /// In en, this message translates to:
  /// **'Choose holidays'**
  String get decorCustomize;

  /// Season calendar · decor all
  ///
  /// In en, this message translates to:
  /// **'All holidays'**
  String get decorAll;

  /// Season calendar · decor only seasons
  ///
  /// In en, this message translates to:
  /// **'Seasons only'**
  String get decorOnlySeasons;

  /// Season calendar · decor skip hint
  ///
  /// In en, this message translates to:
  /// **'Uncheck dates to keep seasonal decorations. If two holidays coincide, the next enabled one can still appear.'**
  String get decorSkipHint;

  /// Season calendar · decor count
  ///
  /// In en, this message translates to:
  /// **'Holidays enabled · {count} of {total}'**
  String decorCount(int count, int total);

  /// Season calendar · decor viewing
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get decorViewing;

  /// Season calendar · decor show
  ///
  /// In en, this message translates to:
  /// **'Keep · {name}'**
  String decorShow(String name);

  /// Season calendar · decor active
  ///
  /// In en, this message translates to:
  /// **'Active · {name}'**
  String decorActive(String name);

  /// Season calendar · decor customizing
  ///
  /// In en, this message translates to:
  /// **'Preview all styles'**
  String get decorCustomizing;

  /// Season calendar · decor skip disabled
  ///
  /// In en, this message translates to:
  /// **'Disabled in calendar'**
  String get decorSkipDisabled;

  /// Season calendar · decor saved
  ///
  /// In en, this message translates to:
  /// **'Decorations saved'**
  String get decorSaved;

  /// Season calendar · decor save
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get decorSave;

  /// Season calendar · decor winter
  ///
  /// In en, this message translates to:
  /// **'Winter'**
  String get decorWinter;

  /// Season calendar · decor winter date
  ///
  /// In en, this message translates to:
  /// **'December – February'**
  String get decorWinterDate;

  /// Season calendar · decor spring
  ///
  /// In en, this message translates to:
  /// **'Spring'**
  String get decorSpring;

  /// Season calendar · decor spring date
  ///
  /// In en, this message translates to:
  /// **'March – May'**
  String get decorSpringDate;

  /// Season calendar · decor summer
  ///
  /// In en, this message translates to:
  /// **'Summer'**
  String get decorSummer;

  /// Season calendar · decor summer date
  ///
  /// In en, this message translates to:
  /// **'June – August'**
  String get decorSummerDate;

  /// Season calendar · decor autumn
  ///
  /// In en, this message translates to:
  /// **'Autumn'**
  String get decorAutumn;

  /// Season calendar · decor autumn date
  ///
  /// In en, this message translates to:
  /// **'September – November'**
  String get decorAutumnDate;

  /// Season calendar · decor new year
  ///
  /// In en, this message translates to:
  /// **'New Year'**
  String get decorNewYear;

  /// Season calendar · decor new year date
  ///
  /// In en, this message translates to:
  /// **'10 December – 14 January'**
  String get decorNewYearDate;

  /// Season calendar · decor christmas
  ///
  /// In en, this message translates to:
  /// **'Christmas'**
  String get decorChristmas;

  /// Season calendar · decor christmas date
  ///
  /// In en, this message translates to:
  /// **'6–7 January'**
  String get decorChristmasDate;

  /// Season calendar · decor old new year
  ///
  /// In en, this message translates to:
  /// **'Old New Year'**
  String get decorOldNewYear;

  /// Season calendar · decor old new year date
  ///
  /// In en, this message translates to:
  /// **'13–14 January'**
  String get decorOldNewYearDate;

  /// Season calendar · decor hearts
  ///
  /// In en, this message translates to:
  /// **'Valentine’s Day'**
  String get decorHearts;

  /// Season calendar · decor hearts date
  ///
  /// In en, this message translates to:
  /// **'14 February'**
  String get decorHeartsDate;

  /// Season calendar · decor defender
  ///
  /// In en, this message translates to:
  /// **'Defender of the Fatherland Day'**
  String get decorDefender;

  /// Season calendar · decor defender date
  ///
  /// In en, this message translates to:
  /// **'23 February'**
  String get decorDefenderDate;

  /// Season calendar · decor maslenitsa
  ///
  /// In en, this message translates to:
  /// **'Maslenitsa'**
  String get decorMaslenitsa;

  /// Season calendar · decor tulips
  ///
  /// In en, this message translates to:
  /// **'International Women’s Day'**
  String get decorTulips;

  /// Season calendar · decor tulips date
  ///
  /// In en, this message translates to:
  /// **'8 March'**
  String get decorTulipsDate;

  /// Season calendar · decor space
  ///
  /// In en, this message translates to:
  /// **'Cosmonautics Day'**
  String get decorSpace;

  /// Season calendar · decor space date
  ///
  /// In en, this message translates to:
  /// **'12 April'**
  String get decorSpaceDate;

  /// Season calendar · decor easter
  ///
  /// In en, this message translates to:
  /// **'Orthodox Easter'**
  String get decorEaster;

  /// Season calendar · decor may day
  ///
  /// In en, this message translates to:
  /// **'Spring and Labour Day'**
  String get decorMayDay;

  /// Season calendar · decor may day date
  ///
  /// In en, this message translates to:
  /// **'1 May'**
  String get decorMayDayDate;

  /// Season calendar · decor victory
  ///
  /// In en, this message translates to:
  /// **'Victory Day'**
  String get decorVictory;

  /// Season calendar · decor victory date
  ///
  /// In en, this message translates to:
  /// **'9 May'**
  String get decorVictoryDate;

  /// Season calendar · decor childhood
  ///
  /// In en, this message translates to:
  /// **'Children’s Day'**
  String get decorChildhood;

  /// Season calendar · decor childhood date
  ///
  /// In en, this message translates to:
  /// **'1 June'**
  String get decorChildhoodDate;

  /// Season calendar · decor russia
  ///
  /// In en, this message translates to:
  /// **'Russia Day'**
  String get decorRussia;

  /// Season calendar · decor russia date
  ///
  /// In en, this message translates to:
  /// **'12 June'**
  String get decorRussiaDate;

  /// Season calendar · decor family
  ///
  /// In en, this message translates to:
  /// **'Family, Love and Fidelity Day'**
  String get decorFamily;

  /// Season calendar · decor family date
  ///
  /// In en, this message translates to:
  /// **'8 July'**
  String get decorFamilyDate;

  /// Season calendar · decor school
  ///
  /// In en, this message translates to:
  /// **'Knowledge Day'**
  String get decorSchool;

  /// Season calendar · decor school date
  ///
  /// In en, this message translates to:
  /// **'1 September'**
  String get decorSchoolDate;

  /// Season calendar · decor unity
  ///
  /// In en, this message translates to:
  /// **'National Unity Day'**
  String get decorUnity;

  /// Season calendar · decor unity date
  ///
  /// In en, this message translates to:
  /// **'4 November'**
  String get decorUnityDate;

  /// Season calendar · decor mother
  ///
  /// In en, this message translates to:
  /// **'Mother’s Day'**
  String get decorMother;

  /// Windows loopback proxy · win ports help
  ///
  /// In en, this message translates to:
  /// **'Apps on this PC can use the ports at 127.0.0.1. The Windows system proxy stays unchanged. After starting, open Proxy access on the home screen.'**
  String get winPortsHelp;

  /// Windows loopback proxy · win ports auto
  ///
  /// In en, this message translates to:
  /// **'Enter 0 for automatic assignment or choose different ports from 1024 to 65535.'**
  String get winPortsAuto;

  /// Local backup and preferences · reset phone
  ///
  /// In en, this message translates to:
  /// **'Android will restore the default icon and turn off background subscription refresh. Existing Tasker commands will lose access.'**
  String get backupResetPhone;

  /// Local backup and preferences · restore phone
  ///
  /// In en, this message translates to:
  /// **'Existing Tasker commands will lose access when the data is replaced. You will need to enable background refresh again for the new subscriptions.'**
  String get backupRestorePhone;

  /// Local backup and preferences · phone incomplete
  ///
  /// In en, this message translates to:
  /// **'Data changed. Check Tasker access and the app icon. Android could not confirm all system changes.'**
  String get backupPhoneIncomplete;

  /// Routing profiles · import old group
  ///
  /// In en, this message translates to:
  /// **'Group {number} · {name} · {option}'**
  String routingImportOldGroup(int number, String name, String option);

  /// Routing profiles · import old list
  ///
  /// In en, this message translates to:
  /// **'Groups to replace · {count}'**
  String routingImportOldList(int count);

  /// Routing profiles · import names
  ///
  /// In en, this message translates to:
  /// **'Bare domains, domain: and *. include subdomains. The full: prefix matches exactly.'**
  String get routingImportNames;

  /// Routing profiles · import order
  ///
  /// In en, this message translates to:
  /// **'Rule order · {count}'**
  String routingImportOrder(int count);

  /// Routing profiles · import enable
  ///
  /// In en, this message translates to:
  /// **'Applying will enable your local rules again.'**
  String get routingImportEnable;

  /// Routing profiles · import save title
  ///
  /// In en, this message translates to:
  /// **'Save profile?'**
  String get routingImportSaveTitle;

  /// Routing profiles · import no selection
  ///
  /// In en, this message translates to:
  /// **'Choose a file or paste text.'**
  String get routingImportNoSelection;

  /// Routing profiles · export warning
  ///
  /// In en, this message translates to:
  /// **'Open the link only in the intended app. That app may activate the first profile immediately.'**
  String get routingExportWarning;

  /// Android network controls · proxy create access
  ///
  /// In en, this message translates to:
  /// **'Generate username and password'**
  String get proxyCreateAccess;

  /// Android network controls · proxy reveal
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get proxyReveal;

  /// Android network controls · proxy conceal
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get proxyConceal;

  /// Android network controls · proxy port conflict
  ///
  /// In en, this message translates to:
  /// **'SOCKS5, HTTP and local DNS need different ports. Change the DNS or proxy port.'**
  String get proxyPortConflict;

  /// Android network controls · dynamic mtu
  ///
  /// In en, this message translates to:
  /// **'Auto by network'**
  String get dynamicMtu;

  /// Android network controls · dynamic mtu hint
  ///
  /// In en, this message translates to:
  /// **'The packet size is selected at connection time using the phone’s network settings.'**
  String get dynamicMtuHint;

  /// Android network controls · proxy access where
  ///
  /// In en, this message translates to:
  /// **'How to share with another device'**
  String get proxyAccessWhere;

  /// Android network controls · proxy access steps
  ///
  /// In en, this message translates to:
  /// **'Connect in a mode with a proxy, then open Proxy access on the home screen. You can allow one device over a trusted Wi-Fi network or your phone’s hotspot.'**
  String get proxyAccessSteps;

  /// Routing profiles · import title
  ///
  /// In en, this message translates to:
  /// **'Import routes'**
  String get routingImportTitle;

  /// Routing import · HTTPS option
  ///
  /// In en, this message translates to:
  /// **'You can paste an HTTPS link to a .json or .deeplink file. Confirm the site before downloading.'**
  String get routingSourceHint;

  /// Routing import · destination site
  ///
  /// In en, this message translates to:
  /// **'Download rules from {host}?'**
  String routingSourceAsk(String host);

  /// Routing import · direct fetch consent
  ///
  /// In en, this message translates to:
  /// **'This is a direct request with VPN off. The site will see your IP address. Only continue if you trust it. You can review the rules before saving.'**
  String get routingSourceNotice;

  /// Routing import · confirm fetching a file
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get routingSourceDownload;

  /// Routing import · protected sessions
  ///
  /// In en, this message translates to:
  /// **'Direct download is only available in the foreground with VPN off. If protection is enabled, choose a local file.'**
  String get routingSourceBlocked;

  /// Routing import · neutral failure message
  ///
  /// In en, this message translates to:
  /// **'Could not load rules. Check the HTTPS address and file format. Redirects are blocked.'**
  String get routingSourceFailed;

  /// Routing import · opt-in checks
  ///
  /// In en, this message translates to:
  /// **'Check for changes'**
  String get routingSourceWatch;

  /// Routing import · schedule explanation
  ///
  /// In en, this message translates to:
  /// **'By default the app checks the site only while open with VPN off. You can allow background checks or unlink the site on the import screen. New rules require your approval.'**
  String get routingSourceHelp;

  /// Routing source background checks toggle
  ///
  /// In en, this message translates to:
  /// **'Check in the background'**
  String get routingBackground;

  /// Conditions for checking a routing source in the background
  ///
  /// In en, this message translates to:
  /// **'Background checks contact the site directly with VPN off on a network Android considers unmetered. The site sees your IP. Android may delay the check. Replacing rules requires your approval.'**
  String get routingBackgroundHelp;

  /// Confirm one specific routing source for background checks
  ///
  /// In en, this message translates to:
  /// **'Allow checks at {host} every {period}, even when the app is closed?'**
  String routingBackgroundConsent(String host, String period);

  /// A routing background schedule could not be saved
  ///
  /// In en, this message translates to:
  /// **'Could not enable background checks. Verify the source and try again.'**
  String get routingBackgroundFailed;

  /// Routing import · consent to source checks
  ///
  /// In en, this message translates to:
  /// **'Allow a direct check at {host} every {period} while the app is open with VPN off. This replaces any previous source for this set.'**
  String routingSourceConsent(String host, String period);

  /// Routing import · following named profiles
  ///
  /// In en, this message translates to:
  /// **'Checks require a named profile. If the name is already in use, select the existing set.'**
  String get routingSourceName;

  /// Routing import · remove source
  ///
  /// In en, this message translates to:
  /// **'Unlink source'**
  String get routingSourceRemove;

  /// Routing import · preserve rules while unlinking
  ///
  /// In en, this message translates to:
  /// **'Checks for “{name}” will stop. Saved rules will remain on this device.'**
  String routingSourceKeep(String name);

  /// Routing import · changed source
  ///
  /// In en, this message translates to:
  /// **'Changes found. Review the new rules.'**
  String get routingSourceChanged;

  /// Routing import · unchanged source
  ///
  /// In en, this message translates to:
  /// **'No changes'**
  String get routingSourceSame;

  /// Routing import · check timestamp
  ///
  /// In en, this message translates to:
  /// **'Last checked {date}'**
  String routingSourceChecked(String date);

  /// Routing import · no implicit autorouting
  ///
  /// In en, this message translates to:
  /// **'This source suggests scheduled checks. Choose an interval to enable them.'**
  String get routingSourceAuto;

  /// Routing profiles · import hint
  ///
  /// In en, this message translates to:
  /// **'Paste a Happ, INCY or PVPNASS link, or open a JSON file. Review all rules before saving.'**
  String get routingImportHint;

  /// Routing profiles · import input
  ///
  /// In en, this message translates to:
  /// **'Link or JSON text'**
  String get routingImportInput;

  /// Routing profiles · import invalid
  ///
  /// In en, this message translates to:
  /// **'Check the link and JSON content. Files must use UTF-8.'**
  String get routingImportInvalid;

  /// Routing profiles · import unsupported
  ///
  /// In en, this message translates to:
  /// **'This profile contains unknown rules or an unsupported order. Nothing was imported.'**
  String get routingImportUnsupported;

  /// Routing profiles · import large
  ///
  /// In en, this message translates to:
  /// **'Open up to 1 MB of JSON or a link up to 2 MB long. A profile holds up to 24 groups of 256 addresses each.'**
  String get routingImportLarge;

  /// Routing profiles · import empty
  ///
  /// In en, this message translates to:
  /// **'This profile has no website or IP rules.'**
  String get routingImportEmpty;

  /// Routing profiles · import geo error
  ///
  /// In en, this message translates to:
  /// **'The local geo databases lack a category used by this profile. Nothing was imported.'**
  String get routingImportGeoError;

  /// Routing profiles · import geo
  ///
  /// In en, this message translates to:
  /// **'GeoSite and GeoIP categories were checked against the bundled databases. No other databases will be downloaded.'**
  String get routingImportGeo;

  /// Routing profiles · import ignored
  ///
  /// In en, this message translates to:
  /// **'Skipped third-party fields · {fields}'**
  String routingImportIgnored(String fields);

  /// Routing profiles · import on add
  ///
  /// In en, this message translates to:
  /// **'The link requests immediate activation. You choose whether to enable the rules.'**
  String get routingImportOnAdd;

  /// Routing profiles · import default
  ///
  /// In en, this message translates to:
  /// **'Imported routes'**
  String get routingImportDefault;

  /// Routing profiles · import previous
  ///
  /// In en, this message translates to:
  /// **'Before import'**
  String get routingImportPrevious;

  /// Routing profiles · import review
  ///
  /// In en, this message translates to:
  /// **'Review rules'**
  String get routingImportReview;

  /// Routing profiles · import review name
  ///
  /// In en, this message translates to:
  /// **'New profile “{name}”'**
  String routingImportReviewName(String name);

  /// Routing profiles · import group
  ///
  /// In en, this message translates to:
  /// **'{number}. {label} · {count} addresses'**
  String routingImportGroup(int number, String label, int count);

  /// Routing profiles · import policy
  ///
  /// In en, this message translates to:
  /// **'Unmatched addresses · {destination}\nIP resolution · {strategy}'**
  String routingImportPolicy(String destination, String strategy);

  /// Routing profiles · import bypass
  ///
  /// In en, this message translates to:
  /// **'Warning! All unmatched connections will bypass the VPN. Websites may see your real IP address.'**
  String get routingImportBypass;

  /// Routing profiles · import preserve
  ///
  /// In en, this message translates to:
  /// **'The previous groups will be saved as “{previous}”.'**
  String routingImportPreserve(String previous);

  /// Routing profiles · import changes
  ///
  /// In en, this message translates to:
  /// **'Applying will replace all current groups ({oldCount}) and enable your rules on the next connection.'**
  String routingImportChanges(int oldCount);

  /// Routing profiles · import priority
  ///
  /// In en, this message translates to:
  /// **'DNS, exclusions and filters stay unchanged. Subscription JSON rules still take priority.'**
  String get routingImportPriority;

  /// Routing profiles · import manual
  ///
  /// In en, this message translates to:
  /// **'DNS, exclusions and filters stay unchanged. Subscription JSON rules will stay off.'**
  String get routingImportManual;

  /// Routing profiles · import filters
  ///
  /// In en, this message translates to:
  /// **'Ad filter before groups · {option}\nAfter groups · {preset}'**
  String routingImportFilters(String option, String preset);

  /// Routing profiles · import no preset
  ///
  /// In en, this message translates to:
  /// **'No extra exclusions'**
  String get routingImportNoPreset;

  /// Routing profiles · import current
  ///
  /// In en, this message translates to:
  /// **'Current rules'**
  String get routingImportCurrent;

  /// Routing profiles · import next
  ///
  /// In en, this message translates to:
  /// **'After applying'**
  String get routingImportNext;

  /// Routing profiles · import replace
  ///
  /// In en, this message translates to:
  /// **'Apply “{name}”?'**
  String routingImportReplace(String name);

  /// Routing profiles · import store
  ///
  /// In en, this message translates to:
  /// **'Save only'**
  String get routingImportStore;

  /// Routing profiles · import store detail
  ///
  /// In en, this message translates to:
  /// **'“{name}” will appear in the list. Current routes will stay unchanged.'**
  String routingImportStoreDetail(String name);

  /// Routing profiles · import apply
  ///
  /// In en, this message translates to:
  /// **'Save and apply'**
  String get routingImportApply;

  /// Routing profiles · import another
  ///
  /// In en, this message translates to:
  /// **'Choose another profile'**
  String get routingImportAnother;

  /// Routing profiles · import profiles
  ///
  /// In en, this message translates to:
  /// **'Share with Happ and INCY'**
  String get routingImportProfiles;

  /// Routing profiles · export title
  ///
  /// In en, this message translates to:
  /// **'Export routes'**
  String get routingExportTitle;

  /// Routing profiles · export what
  ///
  /// In en, this message translates to:
  /// **'The file or link reveals website names, IP addresses, rule order, IP resolution and the default route. Links are unencrypted.'**
  String get routingExportWhat;

  /// Routing profiles · export without
  ///
  /// In en, this message translates to:
  /// **'Group names, server details, DNS, subscription rules, filters and exclusions stay in the app.'**
  String get routingExportWithout;

  /// Routing profiles · export not supported
  ///
  /// In en, this message translates to:
  /// **'Happ and INCY cannot preserve specific servers, disabled groups or interleaved actions. Use a PVPNASS file for this set.'**
  String get routingExportNotSupported;

  /// Routing profiles · export link
  ///
  /// In en, this message translates to:
  /// **'Copy link for {app}'**
  String routingExportLink(String app);

  /// Routing profiles · export file
  ///
  /// In en, this message translates to:
  /// **'Save JSON file'**
  String get routingExportFile;

  /// Routing profiles · export link limit
  ///
  /// In en, this message translates to:
  /// **'Large profiles can only be shared as JSON files.'**
  String get routingExportLinkLimit;

  /// Routing profiles · export format
  ///
  /// In en, this message translates to:
  /// **'Happ and INCY format'**
  String get routingExportFormat;

  /// Routing profiles · import missing policy
  ///
  /// In en, this message translates to:
  /// **'This older set has no default route. Unmatched connections will use the main VPN server.'**
  String get routingImportMissingPolicy;

  /// App links and routing · routing enable local
  ///
  /// In en, this message translates to:
  /// **'Enable my rules'**
  String get routingEnableLocal;

  /// App links and routing · routing default direct
  ///
  /// In en, this message translates to:
  /// **'Send unmatched traffic directly'**
  String get routingDefaultDirect;

  /// App links and routing · routing default hint
  ///
  /// In en, this message translates to:
  /// **'Unmatched traffic will bypass the VPN. Add destinations for the proxy in selectors. Subscription JSON still takes priority.'**
  String get routingDefaultHint;

  /// App links and routing · routing confirm direct
  ///
  /// In en, this message translates to:
  /// **'Allow unmatched traffic to bypass the VPN?'**
  String get routingConfirmDirect;

  /// App links and routing · routing paused
  ///
  /// In en, this message translates to:
  /// **'Selectors and the direct fallback are paused. Saved profiles remain on this device.'**
  String get routingPaused;

  /// App links and routing · commands title
  ///
  /// In en, this message translates to:
  /// **'URL schemes and commands'**
  String get commandsTitle;

  /// App links and routing · commands hint
  ///
  /// In en, this message translates to:
  /// **'Tap a link to copy it. Connection or settings changes require confirmation. The status command only displays the current state.'**
  String get commandsHint;

  /// App links and routing · commands start
  ///
  /// In en, this message translates to:
  /// **'Start the selected connection'**
  String get commandsStart;

  /// App links and routing · commands stop
  ///
  /// In en, this message translates to:
  /// **'Stop the connection'**
  String get commandsStop;

  /// App links and routing · commands toggle
  ///
  /// In en, this message translates to:
  /// **'Toggle the connection'**
  String get commandsToggle;

  /// App links and routing · commands import
  ///
  /// In en, this message translates to:
  /// **'Add a subscription'**
  String get commandsImport;

  /// App links and routing · commands import code
  ///
  /// In en, this message translates to:
  /// **'Import a Base64 configuration'**
  String get commandsImportCode;

  /// App links and routing · commands route
  ///
  /// In en, this message translates to:
  /// **'Import routing rules'**
  String get commandsRoute;

  /// App links and routing · commands pause
  ///
  /// In en, this message translates to:
  /// **'Pause my rules'**
  String get commandsPause;

  /// App links and routing · commands confirm
  ///
  /// In en, this message translates to:
  /// **'External app command'**
  String get commandsConfirm;

  /// App links and routing · commands need server
  ///
  /// In en, this message translates to:
  /// **'Select a server in the app first.'**
  String get commandsNeedServer;

  /// App links and routing · commands in use
  ///
  /// In en, this message translates to:
  /// **'The state has changed. Check the home screen.'**
  String get commandsInUse;

  /// App links and routing · commands example
  ///
  /// In en, this message translates to:
  /// **'Replace URL_ENCODED with the encoded URL and BASE64 with the Base64 profile.'**
  String get commandsExample;

  /// App links and routing · commands copied
  ///
  /// In en, this message translates to:
  /// **'Command copied'**
  String get commandsCopied;

  /// App links and routing · commands off note
  ///
  /// In en, this message translates to:
  /// **'Profiles stay on this device. Personal rules stop applying on the next connection. Subscription JSON rules keep priority.'**
  String get commandsOffNote;

  /// Local backup and preferences · title
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup'**
  String get backupTitle;

  /// Local backup and preferences · hint
  ///
  /// In en, this message translates to:
  /// **'Move subscriptions, servers, rules and appearance to another device. A password is required to open the file.'**
  String get backupHint;

  /// Local backup and preferences · export
  ///
  /// In en, this message translates to:
  /// **'Create backup'**
  String get backupExport;

  /// Local backup and preferences · restore
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get backupRestore;

  /// Local backup and preferences · import
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get backupImport;

  /// Local backup and preferences · short
  ///
  /// In en, this message translates to:
  /// **'From backup'**
  String get backupShort;

  /// Android transfer · export a password protected file
  ///
  /// In en, this message translates to:
  /// **'Servers without a subscription link'**
  String get profileFileAction;

  /// Android transfer · share menu
  ///
  /// In en, this message translates to:
  /// **'Save a password-protected file to open on another Android device.'**
  String get profileFileHint;

  /// Android transfer · count before export
  ///
  /// In en, this message translates to:
  /// **'Servers to transfer · {count}. Full Xray profiles · {profiles}.'**
  String profileFileSummary(int count, int profiles);

  /// Android transfer · scope and credentials
  ///
  /// In en, this message translates to:
  /// **'The file includes server credentials and routing rules. Anyone with the file and password can use them. Keep the password separate. On the other device, choose Import servers → Open file.'**
  String get profileFileWarning;

  /// Android transfer · effect of confirming import
  ///
  /// In en, this message translates to:
  /// **'Added servers are local. They will not refresh automatically. Your subscriptions and settings stay unchanged.'**
  String get profileFileLocal;

  /// Android transfer · password field
  ///
  /// In en, this message translates to:
  /// **'File password'**
  String get profileFilePassword;

  /// Android transfer · opening dialog
  ///
  /// In en, this message translates to:
  /// **'Open server file'**
  String get profileFileOpen;

  /// Android transfer · decrypt for preview only
  ///
  /// In en, this message translates to:
  /// **'Preview servers'**
  String get profileFilePreview;

  /// Android transfer · content cannot be exported
  ///
  /// In en, this message translates to:
  /// **'The file cannot be saved safely. Check the profiles for embedded links, subscription credentials or unsupported settings.'**
  String get profileFileBlocked;

  /// Android transfer · file and count limits
  ///
  /// In en, this message translates to:
  /// **'The file can contain up to 4,096 servers and must be smaller than 5 MiB.'**
  String get profileFileLarge;

  /// Android transfer · invalid archive
  ///
  /// In en, this message translates to:
  /// **'This file does not contain a valid set of servers. Choose a server file saved by PVPNASS.'**
  String get profileFileInvalid;

  /// Android local ZIP · invalid archive
  ///
  /// In en, this message translates to:
  /// **'Unable to open the ZIP. Use up to 64 configuration files without folders or passwords. Keep HTTPS links separate from server profiles. Limit the archive to 5 MiB and its contents to 10 MiB.'**
  String get configZipInvalid;

  /// Local backup and preferences · password
  ///
  /// In en, this message translates to:
  /// **'Backup password'**
  String get backupPassword;

  /// Local backup and preferences · confirm
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get backupConfirm;

  /// Local backup and preferences · required
  ///
  /// In en, this message translates to:
  /// **'Use 12 to 256 characters. Keep your password safe. It cannot be recovered.'**
  String get backupRequired;

  /// Local backup and preferences · mismatch
  ///
  /// In en, this message translates to:
  /// **'Passwords differ. Confirm your password again.'**
  String get backupMismatch;

  /// Local backup and preferences · bad password
  ///
  /// In en, this message translates to:
  /// **'Enter 12 to 256 characters. Outer spaces do not count toward the minimum.'**
  String get backupBadPassword;

  /// Local backup and preferences · save
  ///
  /// In en, this message translates to:
  /// **'Encrypt and save'**
  String get backupSave;

  /// Local backup and preferences · open
  ///
  /// In en, this message translates to:
  /// **'Open backup'**
  String get backupOpen;

  /// Local backup and preferences · open hint
  ///
  /// In en, this message translates to:
  /// **'Use only your own PVPNASS backup. Enter its password to review the contents before deciding whether to replace your data.'**
  String get backupOpenHint;

  /// Local backup and preferences · at
  ///
  /// In en, this message translates to:
  /// **'{date} at {clock} · {bytes} bytes'**
  String backupAt(String date, String clock, String bytes);

  /// Local backup and preferences · counts
  ///
  /// In en, this message translates to:
  /// **'Subscriptions {subs} · Servers {servers} · JSON profiles {profiles}'**
  String backupCounts(int subs, int servers, int profiles);

  /// Local backup and preferences · items
  ///
  /// In en, this message translates to:
  /// **'Favorites {stars} · Folders {folders} · Rules and sets {routes}'**
  String backupItems(int stars, int folders, int routes);

  /// Local backup and preferences · more
  ///
  /// In en, this message translates to:
  /// **'Settings {settings} · Images {pictures}'**
  String backupMore(int settings, int pictures);

  /// Local backup and preferences · private
  ///
  /// In en, this message translates to:
  /// **'Subscription links and server credentials are included. Keep the file and password separate.'**
  String get backupPrivate;

  /// Local backup and preferences · local
  ///
  /// In en, this message translates to:
  /// **'Review restored routes before connecting. Profiles can include direct routes. Device ID, launch settings, local proxy settings and Android permissions stay on this device. Fallback links and custom per-subscription latency and DNS addresses are excluded.'**
  String get backupLocal;

  /// Local backup and preferences · will replace
  ///
  /// In en, this message translates to:
  /// **'This device currently has {subs} subscriptions and {servers} servers. Restoring will replace them along with folders, rules, DNS and appearance. This cannot be undone. While open, PVPNASS may immediately request updates from providers for any subscriptions that are due, using their HWID settings.'**
  String backupWillReplace(int subs, int servers);

  /// Local backup and preferences · replace
  ///
  /// In en, this message translates to:
  /// **'Replace data'**
  String get backupReplace;

  /// Local backup and preferences · preparing
  ///
  /// In en, this message translates to:
  /// **'Preparing backup…'**
  String get backupPreparing;

  /// Local backup and preferences · checking
  ///
  /// In en, this message translates to:
  /// **'Checking backup…'**
  String get backupChecking;

  /// Local backup and preferences · writing
  ///
  /// In en, this message translates to:
  /// **'Saving data…'**
  String get backupWriting;

  /// Local backup and preferences · complete
  ///
  /// In en, this message translates to:
  /// **'Data restored. Check rules and apps before connecting.'**
  String get backupComplete;

  /// Local backup and preferences · cleanup
  ///
  /// In en, this message translates to:
  /// **'Data updated. Some old secrets could not be removed from device storage.'**
  String get backupCleanup;

  /// Local backup and preferences · restart
  ///
  /// In en, this message translates to:
  /// **'Data updated. Restart the app to refresh its appearance.'**
  String get backupRestart;

  /// Local backup and preferences · invalid
  ///
  /// In en, this message translates to:
  /// **'Backup contents could not be verified. Check the file, rule bindings and settings.'**
  String get backupInvalid;

  /// Local backup and preferences · unsupported
  ///
  /// In en, this message translates to:
  /// **'Unsupported backup version. Check for PVPNASS updates.'**
  String get backupUnsupported;

  /// Local backup and preferences · large
  ///
  /// In en, this message translates to:
  /// **'Backup size cannot exceed 32 MiB.'**
  String get backupLarge;

  /// Local backup and preferences · locked
  ///
  /// In en, this message translates to:
  /// **'Wrong password or damaged file. Check the password and backup.'**
  String get backupLocked;

  /// Local backup and preferences · empty
  ///
  /// In en, this message translates to:
  /// **'Add a subscription or server first.'**
  String get backupEmpty;

  /// Local backup and preferences · missing
  ///
  /// In en, this message translates to:
  /// **'A subscription link could not be read. No partial backup was saved.'**
  String get backupMissing;

  /// Local backup and preferences · changed
  ///
  /// In en, this message translates to:
  /// **'Data changed during the review. Open the preview again.'**
  String get backupChanged;

  /// Local backup and preferences · active
  ///
  /// In en, this message translates to:
  /// **'Disconnect VPN and proxy, then try again.'**
  String get backupActive;

  /// Local backup and preferences · storage
  ///
  /// In en, this message translates to:
  /// **'Could not read or save data. Check storage access and available space.'**
  String get backupStorage;

  /// Local backup and preferences · reset
  ///
  /// In en, this message translates to:
  /// **'Reset settings'**
  String get backupReset;

  /// Local backup and preferences · reset hint
  ///
  /// In en, this message translates to:
  /// **'Restore the default appearance, connection settings and latency tests.'**
  String get backupResetHint;

  /// Local backup and preferences · reset count
  ///
  /// In en, this message translates to:
  /// **'App preferences ({count}), including subscription overrides, will be reset. Fallback links, latency results and custom proxy passwords will be removed.'**
  String backupResetCount(int count);

  /// Local backup and preferences · reset keep
  ///
  /// In en, this message translates to:
  /// **'Language, subscriptions, profiles, servers, labels, favorites, folders, rules, saved themes and device ID will be kept. System startup, permissions, notifications and log settings will stay as they are.'**
  String get backupResetKeep;

  /// Local backup and preferences · reset done
  ///
  /// In en, this message translates to:
  /// **'Default settings restored.'**
  String get backupResetDone;

  /// Local backup and preferences · defaults
  ///
  /// In en, this message translates to:
  /// **'Default settings are already in use.'**
  String get backupDefaults;

  /// Appearance · style amoled
  ///
  /// In en, this message translates to:
  /// **'AMOLED black'**
  String get styleAmoled;

  /// Appearance · style amoled note
  ///
  /// In en, this message translates to:
  /// **'Hides the background artwork in dark mode. Your scene and effects stay saved with the theme.'**
  String get styleAmoledNote;

  /// Appearance · style dynamic
  ///
  /// In en, this message translates to:
  /// **'Android wallpaper colors'**
  String get styleDynamic;

  /// Appearance · style holiday
  ///
  /// In en, this message translates to:
  /// **'Festive lights'**
  String get styleHoliday;

  /// Appearance · style power
  ///
  /// In en, this message translates to:
  /// **'Connection button'**
  String get stylePower;

  /// Appearance · style power classic
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get stylePowerClassic;

  /// Appearance · style power small
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get stylePowerSmall;

  /// Appearance · style one page
  ///
  /// In en, this message translates to:
  /// **'Servers on home screen'**
  String get styleOnePage;

  /// Appearance · style pin
  ///
  /// In en, this message translates to:
  /// **'Pin connection and subscription'**
  String get stylePin;

  /// Appearance · style pin hint
  ///
  /// In en, this message translates to:
  /// **'Only the list scrolls. On short screens the connection panel can scroll separately.'**
  String get stylePinHint;

  /// Appearance · style icon
  ///
  /// In en, this message translates to:
  /// **'App icon'**
  String get styleIcon;

  /// Appearance · style icon note
  ///
  /// In en, this message translates to:
  /// **'Launcher updates may take a few seconds. Some devices may require adding the shortcut to your home screen again.'**
  String get styleIconNote;

  /// Appearance · style icon base
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get styleIconBase;

  /// Appearance · style icon aurora
  ///
  /// In en, this message translates to:
  /// **'Amethyst'**
  String get styleIconAurora;

  /// Appearance · style icon mint
  ///
  /// In en, this message translates to:
  /// **'Mint'**
  String get styleIconMint;

  /// Appearance · provider disabled alerts
  ///
  /// In en, this message translates to:
  /// **'Results appear in the app. To receive notifications, allow them in Android settings.'**
  String get providerDisabledAlerts;

  /// Subscription settings · provider on start
  ///
  /// In en, this message translates to:
  /// **'Refresh on startup'**
  String get providerOnStart;

  /// Android local reminder consent.
  ///
  /// In en, this message translates to:
  /// **'Remind me when subscriptions expire'**
  String get expiryReminderSetting;

  /// Anonymous local reminder and approximate timing.
  ///
  /// In en, this message translates to:
  /// **'About three days before the saved expiry date, Android shows a reminder without the provider name or address. It works offline and delivery time depends on your phone settings.'**
  String get expiryReminderHint;

  /// Subscription settings · provider notice
  ///
  /// In en, this message translates to:
  /// **'Notify when subscriptions refresh'**
  String get providerNotice;

  /// Subscription settings · provider test start
  ///
  /// In en, this message translates to:
  /// **'Test latency on startup'**
  String get providerTestStart;

  /// Subscription settings · provider test refresh
  ///
  /// In en, this message translates to:
  /// **'Test latency after refresh'**
  String get providerTestRefresh;

  /// Subscription settings · provider test help
  ///
  /// In en, this message translates to:
  /// **'Tests send requests and use data. They only run on the phone with the app open and VPN off. Tap the test button to stop.'**
  String get providerTestHelp;

  /// Subscription settings · provider refresh done
  ///
  /// In en, this message translates to:
  /// **'Subscriptions updated · {count}'**
  String providerRefreshDone(int count);

  /// Subscription settings · provider new defaults
  ///
  /// In en, this message translates to:
  /// **'For new subscriptions'**
  String get providerNewDefaults;

  /// Subscription settings · provider new help
  ///
  /// In en, this message translates to:
  /// **'Existing subscriptions keep their own values. You can change them in each subscription’s settings.'**
  String get providerNewHelp;

  /// Subscription settings · provider allow copies
  ///
  /// In en, this message translates to:
  /// **'Allow duplicate subscriptions'**
  String get providerAllowCopies;

  /// Subscription settings · provider copies help
  ///
  /// In en, this message translates to:
  /// **'When disabled, importing the same URL refreshes the existing subscription. Copies refresh independently.'**
  String get providerCopiesHelp;

  /// Subscription settings · provider sort
  ///
  /// In en, this message translates to:
  /// **'Default server order'**
  String get providerSort;

  /// Subscription settings · provider per row
  ///
  /// In en, this message translates to:
  /// **'Individual subscription settings'**
  String get providerPerRow;

  /// Subscription settings · provider reminder
  ///
  /// In en, this message translates to:
  /// **'Subscription updates'**
  String get providerReminder;

  /// Connection and DNS · combined mode
  ///
  /// In en, this message translates to:
  /// **'VPN and proxy'**
  String get combinedMode;

  /// Connection and DNS · combined hint
  ///
  /// In en, this message translates to:
  /// **'VPN covers selected apps. Local ports accept authenticated connections on this device. Sharing is a separate action.'**
  String get combinedHint;

  /// Connection and DNS · http enabled
  ///
  /// In en, this message translates to:
  /// **'Separate HTTP port'**
  String get httpEnabled;

  /// Connection and DNS · manual access
  ///
  /// In en, this message translates to:
  /// **'Custom username and password'**
  String get manualAccess;

  /// Connection and DNS · manual hint
  ///
  /// In en, this message translates to:
  /// **'Use 3 to 48 letters A–Z, digits, dots, hyphens or underscores for the username. Use 12 to 96 printable ASCII characters without spaces for the password.'**
  String get manualHint;

  /// Connection and DNS · auto access
  ///
  /// In en, this message translates to:
  /// **'New credentials for every session'**
  String get autoAccess;

  /// Connection and DNS · proxy username
  ///
  /// In en, this message translates to:
  /// **'Proxy username'**
  String get proxyUsername;

  /// Connection and DNS · proxy passcode
  ///
  /// In en, this message translates to:
  /// **'Proxy password'**
  String get proxyPasscode;

  /// Connection and DNS · proxy change auth
  ///
  /// In en, this message translates to:
  /// **'Change username and password'**
  String get proxyChangeAuth;

  /// Connection and DNS · dns from profile
  ///
  /// In en, this message translates to:
  /// **'Use DNS from JSON'**
  String get dnsFromProfile;

  /// Connection and DNS · dns from profile hint
  ///
  /// In en, this message translates to:
  /// **'Applies with provider rules. Turn this off to keep provider routing while using DNS from this section.'**
  String get dnsFromProfileHint;

  /// Connection and DNS · dns endpoint
  ///
  /// In en, this message translates to:
  /// **'Resolve the server address with Xray'**
  String get dnsEndpoint;

  /// Connection and DNS · dns endpoint hint
  ///
  /// In en, this message translates to:
  /// **'Automatic in VPN and TUN modes. Server names use direct DNS to avoid a routing loop.'**
  String get dnsEndpointHint;

  /// Connection and DNS · dns loopback
  ///
  /// In en, this message translates to:
  /// **'Local DNS on this phone'**
  String get dnsLoopback;

  /// Connection and DNS · dns loopback hint
  ///
  /// In en, this message translates to:
  /// **'With VPN connected, apps on this device can send DNS requests over TCP and UDP to 127.0.0.1. Choose an available port from 1024 to 65535.'**
  String get dnsLoopbackHint;

  /// Connection and DNS · dns listen port
  ///
  /// In en, this message translates to:
  /// **'Local DNS port'**
  String get dnsListenPort;

  /// Connection and DNS · core idle
  ///
  /// In en, this message translates to:
  /// **'Connection idle timeout, s'**
  String get coreIdle;

  /// Connection and DNS · core idle hint
  ///
  /// In en, this message translates to:
  /// **'From 30 to 3600 seconds without data. Leave empty to use the Xray default. Applies on next connection.'**
  String get coreIdleHint;

  /// Connection and DNS · tunnel memory
  ///
  /// In en, this message translates to:
  /// **'Show core memory on home screen'**
  String get tunnelMemory;

  /// Connection and DNS · tunnel memory value
  ///
  /// In en, this message translates to:
  /// **'Core · {value} MiB'**
  String tunnelMemoryValue(int value);

  /// Latency test · ping display
  ///
  /// In en, this message translates to:
  /// **'Result display'**
  String get pingDisplay;

  /// Latency test · ping digits
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get pingDigits;

  /// Latency test · ping bars
  ///
  /// In en, this message translates to:
  /// **'Bars'**
  String get pingBars;

  /// Latency test · ping combined
  ///
  /// In en, this message translates to:
  /// **'Bars and time'**
  String get pingCombined;

  /// Latency test · ping dot
  ///
  /// In en, this message translates to:
  /// **'Dot'**
  String get pingDot;

  /// Latency test · ping address
  ///
  /// In en, this message translates to:
  /// **'Custom test URL'**
  String get pingAddress;

  /// Latency test · ping address hint
  ///
  /// In en, this message translates to:
  /// **'Use a small HTTPS resource without parameters or personal data. A 2xx response up to 64 KiB with no redirects counts as a success.'**
  String get pingAddressHint;

  /// Latency test · ping exact
  ///
  /// In en, this message translates to:
  /// **'Custom timeout in seconds (1–20)'**
  String get pingExact;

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

  /// Result of a partially successful import, without any credentials
  ///
  /// In en, this message translates to:
  /// **'{accepted} servers saved, {rejected} entries skipped.'**
  String importAccepted(int accepted, int rejected);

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

  /// Setting help for wallpaper.
  ///
  /// In en, this message translates to:
  /// **'The app takes its accent color from your wallpaper. Changing your wallpaper can change the accent too.'**
  String get tipWallpaper;

  /// Setting help for haptic.
  ///
  /// In en, this message translates to:
  /// **'Your phone vibrates lightly when you press key controls. Turn this off if the feedback distracts you.'**
  String get tipHaptic;

  /// Setting help for folders.
  ///
  /// In en, this message translates to:
  /// **'Choose the folders shown above the server list and arrange them in a convenient order. This leaves your servers intact.'**
  String get tipFolders;

  /// Setting help for filter.
  ///
  /// In en, this message translates to:
  /// **'Hide servers that do not match your filters. The current connection stays active.'**
  String get tipFilter;

  /// Setting help for swipe folders.
  ///
  /// In en, this message translates to:
  /// **'Swipe left or right across the server list to switch folders.'**
  String get tipSwipeFolders;

  /// Setting help for power size.
  ///
  /// In en, this message translates to:
  /// **'The smaller power button leaves more room for connection details and the server list.'**
  String get tipPowerSize;

  /// Setting help for expanded.
  ///
  /// In en, this message translates to:
  /// **'Keep the subscription summary open to see the quota and expiration date when the provider supplies them.'**
  String get tipExpanded;

  /// Setting help for inline.
  ///
  /// In en, this message translates to:
  /// **'Tap a subscription to collapse its list or tap a flag or server name to select a server. Tap the lightning bolt or response time on the right to measure latency.'**
  String get tipInline;

  /// Setting help for glass.
  ///
  /// In en, this message translates to:
  /// **'Higher quality uses more graphics power. Lower the quality or use automatic adjustment if scrolling slows down.'**
  String get tipGlass;

  /// Setting help for motion.
  ///
  /// In en, this message translates to:
  /// **'Smooth transitions when you open a panel or change screens. Turn this off to reduce motion.'**
  String get tipMotion;

  /// Setting help for android mode.
  ///
  /// In en, this message translates to:
  /// **'VPN routes selected apps through the tunnel. In proxy-only mode, only apps you configure to use the proxy send traffic through it.'**
  String get tipAndroidMode;

  /// Setting help for windows mode.
  ///
  /// In en, this message translates to:
  /// **'The system proxy works with apps that follow system settings. Use TUN to route other apps or choose ports to configure each app yourself.'**
  String get tipWindowsMode;

  /// Setting help for socks.
  ///
  /// In en, this message translates to:
  /// **'Enable a local SOCKS5 proxy on this device. Enter its address, port and password in the app that needs it.'**
  String get tipSocks;

  /// Setting help for http.
  ///
  /// In en, this message translates to:
  /// **'Enable a separate HTTP port for apps that only support HTTP proxies. You can give it a different password.'**
  String get tipHttp;

  /// Setting help for socks port.
  ///
  /// In en, this message translates to:
  /// **'Apps use this port to reach the SOCKS5 proxy. Choose an available port different from the HTTP port.'**
  String get tipSocksPort;

  /// Setting help for http port.
  ///
  /// In en, this message translates to:
  /// **'Enter this port in apps that support HTTP proxies. Use an available port different from the SOCKS5 port.'**
  String get tipHttpPort;

  /// Setting help for auto connect.
  ///
  /// In en, this message translates to:
  /// **'The app will try to connect when it opens. Check which server will be used before turning this on.'**
  String get tipAutoConnect;

  /// Setting help for start choice.
  ///
  /// In en, this message translates to:
  /// **'Keep the last server or pick a random or fast server in the selected subscription at startup. The fastest option keeps your current server if no recent result is available.'**
  String get tipStartChoice;

  /// Setting help for confirm switch.
  ///
  /// In en, this message translates to:
  /// **'The app will ask before switching an active server. Traffic can go directly while the connection changes.'**
  String get tipConfirmSwitch;

  /// Setting help for restore switch.
  ///
  /// In en, this message translates to:
  /// **'If the new server fails to start, the app will try to reconnect to the previous one. That attempt may also fail.'**
  String get tipRestoreSwitch;

  /// Setting help for mtu.
  ///
  /// In en, this message translates to:
  /// **'This limits the packet size in the tunnel. If some pages fail to load, try automatic selection or a smaller value.'**
  String get tipMtu;

  /// Setting help for metered.
  ///
  /// In en, this message translates to:
  /// **'Android will tell apps that data is limited. Some apps may sync less often in the background.'**
  String get tipMetered;

  /// Setting help for startup.
  ///
  /// In en, this message translates to:
  /// **'Open the app when you sign in to Windows. Turn on automatic connection separately if you want to connect then.'**
  String get tipStartup;

  /// Setting help for tray.
  ///
  /// In en, this message translates to:
  /// **'Keep the connection running and hide the window in the system tray. Select the app icon to bring it back.'**
  String get tipTray;

  /// Setting help for register links.
  ///
  /// In en, this message translates to:
  /// **'Let Windows open PVPNASS links in this app. Check the source of each link before importing.'**
  String get tipRegisterLinks;

  /// Setting help for helper.
  ///
  /// In en, this message translates to:
  /// **'TUN on Windows requires a system service. Windows will ask for administrator approval during installation.'**
  String get tipHelper;

  /// Setting help for ping method.
  ///
  /// In en, this message translates to:
  /// **'GET and HEAD check a site through the server. TCP and ICMP test the server itself and cannot tell whether sites will load.'**
  String get tipPingMethod;

  /// Brief explanation of the latency methods available on Android, including the display-only estimate.
  ///
  /// In en, this message translates to:
  /// **'GET and HEAD check a site through the server, while TCP and ICMP test the server itself. An HTTP estimate (≈) shows the GET time divided by 3.3.'**
  String get tipAndroidPingMethod;

  /// Setting help for ping service.
  ///
  /// In en, this message translates to:
  /// **'Choose a site to use when comparing servers. If the site is unavailable, the test may fail even on a working server.'**
  String get tipPingService;

  /// Setting help for ping mode.
  ///
  /// In en, this message translates to:
  /// **'Choose when to open a new connection during the test. Reusing an existing connection measures latency without startup time.'**
  String get tipPingMode;

  /// Setting help for ping samples.
  ///
  /// In en, this message translates to:
  /// **'Multiple samples smooth out spikes in latency. More requests take longer and use more data.'**
  String get tipPingSamples;

  /// Setting help for ping timeout.
  ///
  /// In en, this message translates to:
  /// **'This is the time allowed for all samples on one server. Too little time can make slow servers appear unavailable.'**
  String get tipPingTimeout;

  /// Setting help for ping display.
  ///
  /// In en, this message translates to:
  /// **'Choose how the list shows latency and availability. This leaves the test method unchanged.'**
  String get tipPingDisplay;

  /// Setting help for ping time.
  ///
  /// In en, this message translates to:
  /// **'Show when a result was measured so you can spot older tests.'**
  String get tipPingTime;

  /// Setting help for active check.
  ///
  /// In en, this message translates to:
  /// **'Add a button to check one site through the active connection. Pressing it sends a request and uses data.'**
  String get tipActiveCheck;

  /// Setting help for profile rules.
  ///
  /// In en, this message translates to:
  /// **'Rules in the profile JSON decide which sites use the VPN, connect directly or are blocked. Use them if your provider set up your routes.'**
  String get tipProfileRules;

  /// Setting help for local rules.
  ///
  /// In en, this message translates to:
  /// **'Use your rules for matching traffic. You can turn them off temporarily without deleting them.'**
  String get tipLocalRules;

  /// Setting help for default direct.
  ///
  /// In en, this message translates to:
  /// **'With your rules active, unmatched connections will bypass the VPN. Add the sites that need the proxy before enabling this.'**
  String get tipDefaultDirect;

  /// Setting help for selectors.
  ///
  /// In en, this message translates to:
  /// **'Choose which sites to proxy, connect to directly or block. A wrong rule can send traffic outside the VPN.'**
  String get tipSelectors;

  /// Setting help for block ads.
  ///
  /// In en, this message translates to:
  /// **'Block known advertising domains from the GeoSite list. Some sites may stop working correctly.'**
  String get tipBlockAds;

  /// Setting help for block udp.
  ///
  /// In en, this message translates to:
  /// **'Block UDP except DNS on port 53, even with subscription rules. Calls, video and games may stop working.'**
  String get tipBlockUdp;

  /// Setting help for route only.
  ///
  /// In en, this message translates to:
  /// **'Xray uses the detected site name for routing while keeping its original IP. Turning this off may change the destination address.'**
  String get tipRouteOnly;

  /// Setting help for resolve routes.
  ///
  /// In en, this message translates to:
  /// **'Choose when to look up a site’s IP for matching rules. Extra DNS requests may slow page loading.'**
  String get tipResolveRoutes;

  /// Setting help for default routes.
  ///
  /// In en, this message translates to:
  /// **'Choose which destinations may connect directly when using app rules. Direct traffic bypasses the VPN.'**
  String get tipDefaultRoutes;

  /// Setting help for lan.
  ///
  /// In en, this message translates to:
  /// **'Choose how to reach your home or work network. Direct access bypasses the proxy and can help you reach a printer or router.'**
  String get tipLan;

  /// Setting help for direct processes.
  ///
  /// In en, this message translates to:
  /// **'Enter one Windows process name per line. Its connections will bypass the VPN.'**
  String get tipDirectProcesses;

  /// Setting help for server ip.
  ///
  /// In en, this message translates to:
  /// **'Xray will try the preferred address type first when looking up a server name. Keep the automatic setting if you are unsure which type your network supports.'**
  String get tipServerIp;

  /// Setting help for resolve server.
  ///
  /// In en, this message translates to:
  /// **'Xray will look up the server address using direct DNS. Try this if your device has trouble resolving the server name.'**
  String get tipResolveServer;

  /// Setting help for dns port.
  ///
  /// In en, this message translates to:
  /// **'Apps will send DNS requests to this local port. Choose an available number different from the proxy ports.'**
  String get tipDnsPort;

  /// Setting help for dns query.
  ///
  /// In en, this message translates to:
  /// **'Choose which address types to request from DNS. Using only one type may make some sites unreachable.'**
  String get tipDnsQuery;

  /// Setting help for dns presets.
  ///
  /// In en, this message translates to:
  /// **'Replace the VPN DNS list with the selected preset. Plain UDP leaves DNS queries unencrypted.'**
  String get tipDnsPresets;

  /// Setting help for direct dns.
  ///
  /// In en, this message translates to:
  /// **'This DNS server handles direct lookups, including the VPN server address. Choose a service you trust.'**
  String get tipDirectDns;

  /// Setting help for remote dns.
  ///
  /// In en, this message translates to:
  /// **'Enter one DNS server for the tunnel per line. Sites may fail to load by name if these servers are unreachable.'**
  String get tipRemoteDns;

  /// Setting help for widget.
  ///
  /// In en, this message translates to:
  /// **'The widget opens your chosen screen without connecting. The button on the right stops VPN or proxy when the phone is unlocked, and Android manages always-on VPN.'**
  String get tipWidget;

  /// Setting help for notification server.
  ///
  /// In en, this message translates to:
  /// **'Show the server name in the notification. Turn this off to keep it off the lock screen.'**
  String get tipNotificationServer;

  /// Setting help for notification speed.
  ///
  /// In en, this message translates to:
  /// **'See current download and upload rates in the notification. This lets you check activity without opening the app.'**
  String get tipNotificationSpeed;

  /// Setting help for speed icon.
  ///
  /// In en, this message translates to:
  /// **'See the combined transfer rate on the status bar icon. The digits may be hard to read on small screens.'**
  String get tipSpeedIcon;

  /// Setting help for notification delay.
  ///
  /// In en, this message translates to:
  /// **'See the last measured latency in the notification. Turning this on does not start a new test.'**
  String get tipNotificationDelay;

  /// Setting help for notification switch.
  ///
  /// In en, this message translates to:
  /// **'Add a server switch action to the notification. Switching may briefly interrupt your connection.'**
  String get tipNotificationSwitch;

  /// Setting help for boot.
  ///
  /// In en, this message translates to:
  /// **'After a reboot, the app will try to restore the VPN. Android must allow background activity.'**
  String get tipBoot;

  /// Setting help for interval.
  ///
  /// In en, this message translates to:
  /// **'The app checks for changes and updates the server list automatically. More frequent checks use more data.'**
  String get tipInterval;

  /// Setting help for timeout.
  ///
  /// In en, this message translates to:
  /// **'Choose how long to wait for a subscription download, in seconds. Allow more time on slow networks.'**
  String get tipTimeout;

  /// Setting help for refresh start.
  ///
  /// In en, this message translates to:
  /// **'Check the server list when the app opens. This uses data even when the VPN is off.'**
  String get tipRefreshStart;

  /// Setting help for subscription notices.
  ///
  /// In en, this message translates to:
  /// **'See the outcome of background subscription updates so you can spot changes or download failures.'**
  String get tipSubscriptionNotices;

  /// Setting help for test start.
  ///
  /// In en, this message translates to:
  /// **'Test server latency when the app opens if the VPN is off. This uses data.'**
  String get tipTestStart;

  /// Setting help for test refresh.
  ///
  /// In en, this message translates to:
  /// **'Test server latency after a refresh when the VPN is off. This uses data.'**
  String get tipTestRefresh;

  /// Setting help for sort.
  ///
  /// In en, this message translates to:
  /// **'Sort by name, latency or provider order. Reordering the list keeps your current server selected.'**
  String get tipSort;

  /// Setting help for hwid.
  ///
  /// In en, this message translates to:
  /// **'Share a device identifier with the subscription provider. Some providers reject requests without it.'**
  String get tipHwid;

  /// Setting help for agent.
  ///
  /// In en, this message translates to:
  /// **'This identifies the app in subscription requests. Change it only as directed by your provider to get the right list format.'**
  String get tipAgent;

  /// Setting help for idle.
  ///
  /// In en, this message translates to:
  /// **'Xray closes idle connections after this many seconds. Very short limits may interrupt apps.'**
  String get tipIdle;

  /// Setting help for memory.
  ///
  /// In en, this message translates to:
  /// **'See how much memory the running core uses. This can help you spot changes during a session.'**
  String get tipMemory;

  /// Setting help for port.
  ///
  /// In en, this message translates to:
  /// **'Windows will use this local proxy port. Enter zero to let the app choose an available port.'**
  String get tipPort;

  /// Setting help for fragment.
  ///
  /// In en, this message translates to:
  /// **'Xray splits the start of a secure connection into parts on supported servers. If connections get worse, turn this off and reconnect.'**
  String get tipFragment;

  /// Setting help for fragment bytes.
  ///
  /// In en, this message translates to:
  /// **'Enter the fragment size as a number or range. Very small pieces may slow down connections.'**
  String get tipFragmentBytes;

  /// Setting help for fragment delay.
  ///
  /// In en, this message translates to:
  /// **'Set the pause between fragments in milliseconds. A longer pause increases connection time.'**
  String get tipFragmentDelay;

  /// Setting help for mux.
  ///
  /// In en, this message translates to:
  /// **'Share one connection between multiple streams on supported servers. If downloads slow down, turn this off and reconnect.'**
  String get tipMux;

  /// Setting help for mux tcp.
  ///
  /// In en, this message translates to:
  /// **'Limit how many TCP streams share a connection. Under heavy load they can slow each other down.'**
  String get tipMuxTcp;

  /// Setting help for mux udp.
  ///
  /// In en, this message translates to:
  /// **'Group UDP streams with TCP, use a separate connection or leave UDP ungrouped. If calls break up, try leaving UDP ungrouped.'**
  String get tipMuxUdp;

  /// Setting help for mux udp limit.
  ///
  /// In en, this message translates to:
  /// **'Limit how many UDP streams share one connection. If it drops, all streams on it are affected.'**
  String get tipMuxUdpLimit;

  /// Setting help for mux quic.
  ///
  /// In en, this message translates to:
  /// **'Choose how to handle UDP on port 443, often used by browsers. Blocking it can slow down or interrupt page loads.'**
  String get tipMuxQuic;

  /// Setting help for log.
  ///
  /// In en, this message translates to:
  /// **'Detailed logs help diagnose failures but may contain addresses. Restore the normal level after troubleshooting.'**
  String get tipLog;

  /// Network group heading in advanced settings.
  ///
  /// In en, this message translates to:
  /// **'Network and testing'**
  String get settingsNetworkGroup;

  /// Setting help for advanced network.
  ///
  /// In en, this message translates to:
  /// **'Adjust latency tests, routing rules and DNS. Changes to network rules take effect on the next connection.'**
  String get tipAdvancedNetwork;

  /// Setting help for ok http.
  ///
  /// In en, this message translates to:
  /// **'Try HTTP/1.1 if direct downloads fail. When the VPN is on, requests use the active profile.'**
  String get tipOkHttp;

  /// Setting help for android apps.
  ///
  /// In en, this message translates to:
  /// **'Choose which apps use the VPN. Apps outside its coverage can send data directly.'**
  String get tipAndroidApps;

  /// Setting help for android apps mode.
  ///
  /// In en, this message translates to:
  /// **'Route all apps, only selected apps or everything except the selected apps through the VPN. Check the mode before saving.'**
  String get tipAndroidAppsMode;

  /// Setting help for android system.
  ///
  /// In en, this message translates to:
  /// **'Include Android system apps in the list. Changing their routes can affect phone services.'**
  String get tipAndroidSystem;

  /// Setting help for native limits.
  ///
  /// In en, this message translates to:
  /// **'Limit core memory and open connections on a busy phone. Low limits may slow down the connection.'**
  String get tipNativeLimits;

  /// Setting help for memory limit.
  ///
  /// In en, this message translates to:
  /// **'The core will try to stay within this memory budget. It can exceed the limit, and low values can slow it down.'**
  String get tipMemoryLimit;

  /// Setting help for flow limit.
  ///
  /// In en, this message translates to:
  /// **'New connections of this type may be rejected when the limit is reached. Enter zero to remove the limit.'**
  String get tipFlowLimit;

  /// Setting help for screen stop.
  ///
  /// In en, this message translates to:
  /// **'When you lock the screen, the VPN disconnects and traffic may go directly. Reconnect manually after unlocking.'**
  String get tipScreenStop;

  /// Setting help for tile.
  ///
  /// In en, this message translates to:
  /// **'Use the Quick Settings tile to control the VPN without opening the app. If Android does not add it, drag it into place in the Quick Settings editor.'**
  String get tipTile;

  /// Setting help for tile details.
  ///
  /// In en, this message translates to:
  /// **'Show the server name and connection state in Quick Settings. Turn this off to keep them private.'**
  String get tipTileDetails;

  /// Setting help for pin widget.
  ///
  /// In en, this message translates to:
  /// **'Place VPN controls on the home screen. If the launcher shows no prompt, use its widget menu to add the widget.'**
  String get tipPinWidget;

  /// Setting help for automation.
  ///
  /// In en, this message translates to:
  /// **'Allow Tasker to connect and disconnect the VPN without confirmation. Command links include a secret key, so keep them private.'**
  String get tipAutomation;

  /// Setting help for separate auth.
  ///
  /// In en, this message translates to:
  /// **'Use separate credentials for SOCKS5 and HTTP. The app creates a password automatically for ports without custom credentials.'**
  String get tipSeparateAuth;

  /// Setting help for manual auth.
  ///
  /// In en, this message translates to:
  /// **'Choose your own proxy username and password. Avoid reusing a password from another account.'**
  String get tipManualAuth;

  /// Setting help for proxy user.
  ///
  /// In en, this message translates to:
  /// **'Enter this username in the app that uses the proxy. The username must match the one saved here.'**
  String get tipProxyUser;

  /// Setting help for proxy password.
  ///
  /// In en, this message translates to:
  /// **'Apps will need this password to use the proxy. Use the generator to create a new password.'**
  String get tipProxyPassword;

  /// Setting help for schedule.
  ///
  /// In en, this message translates to:
  /// **'See when your subscriptions are due and which retries are pending. Refresh selected subscriptions now if needed.'**
  String get tipSchedule;

  /// Setting help for refresh background.
  ///
  /// In en, this message translates to:
  /// **'Allow Android to check subscriptions while the app is closed. Power restrictions can delay checks.'**
  String get tipRefreshBackground;

  /// Setting help for density.
  ///
  /// In en, this message translates to:
  /// **'Change row height to show more servers or make them easier to tap.'**
  String get tipDensity;

  /// Setting help for season.
  ///
  /// In en, this message translates to:
  /// **'Follow the calendar or keep a favorite scene all year. Turn scenes off to use only your base theme.'**
  String get tipSeason;

  /// Setting help for season level.
  ///
  /// In en, this message translates to:
  /// **'Choose how much detail to show in the scene. Lower it if scrolling slows down.'**
  String get tipSeasonLevel;

  /// Setting help for season motion.
  ///
  /// In en, this message translates to:
  /// **'Let elements in the scene move. Turn this off or reduce motion in system settings for a still background.'**
  String get tipSeasonMotion;

  /// Setting help for record.
  ///
  /// In en, this message translates to:
  /// **'Choose which events the app records. Detailed logs may include addresses, so review them before sharing.'**
  String get tipRecord;

  /// Setting help for retention.
  ///
  /// In en, this message translates to:
  /// **'Choose how long to keep event history. If you shorten the period, older records are deleted after confirmation.'**
  String get tipRetention;

  /// Setting help for fallback.
  ///
  /// In en, this message translates to:
  /// **'If a download fails temporarily, the app can retry at another address. Use an address provided by your subscription service.'**
  String get tipFallback;

  /// Setting help for order.
  ///
  /// In en, this message translates to:
  /// **'Move the subscription in the list. Your current server and connection stay the same.'**
  String get tipOrder;

  /// Setting help for hidden home.
  ///
  /// In en, this message translates to:
  /// **'Hide this subscription’s summary and inline list. Its servers remain available in the full list.'**
  String get tipHiddenHome;

  /// Setting help for selector enabled.
  ///
  /// In en, this message translates to:
  /// **'Enable or pause this group without losing its addresses or action. Group order matters when multiple rules match.'**
  String get tipSelectorEnabled;

  /// Setting help for selector name.
  ///
  /// In en, this message translates to:
  /// **'Name the group so you can find it among other rules. Its name is only for display.'**
  String get tipSelectorName;

  /// Setting help for selector action.
  ///
  /// In en, this message translates to:
  /// **'Choose what to do with addresses in this group. A direct connection sends traffic outside the VPN.'**
  String get tipSelectorAction;

  /// Setting help for selector target.
  ///
  /// In en, this message translates to:
  /// **'Use the selected server for these destinations. Review this rule if that server disappears from the subscription.'**
  String get tipSelectorTarget;

  /// Setting help for selector sites.
  ///
  /// In en, this message translates to:
  /// **'Enter one site, IP or category per line. Test a sample address before connecting.'**
  String get tipSelectorSites;

  /// Setting help for selector profile.
  ///
  /// In en, this message translates to:
  /// **'Choose a rule set for this subscription. Profile rules take priority when JSON routing is enabled.'**
  String get tipSelectorProfile;

  /// Setting help for proxy peer.
  ///
  /// In en, this message translates to:
  /// **'Enter a trusted device’s IPv4 address to grant access for 15 minutes. Use a protected network because the proxy password travels unencrypted.'**
  String get tipProxyPeer;

  /// Setting help for gateway.
  ///
  /// In en, this message translates to:
  /// **'Find the gateway in Wi-Fi details on the other device. A wrong address can prevent hotspot access.'**
  String get tipGateway;

  /// Setting help for route update.
  ///
  /// In en, this message translates to:
  /// **'Save a copy to try new rules first. Replacing the set affects subscriptions that use it.'**
  String get tipRouteUpdate;

  /// Setting help for preferences.
  ///
  /// In en, this message translates to:
  /// **'Save interface and test preferences or move them to another device. This file excludes subscriptions and server addresses.'**
  String get tipPreferences;

  /// Setting help for locked profile.
  ///
  /// In en, this message translates to:
  /// **'Disconnect before editing or removing this profile.'**
  String get tipLockedProfile;

  /// Setting help for busy ping.
  ///
  /// In en, this message translates to:
  /// **'Testing will be available when the current test or refresh finishes.'**
  String get tipBusyPing;

  /// Accessible label and tooltip for a setting's help button.
  ///
  /// In en, this message translates to:
  /// **'Help with {title}'**
  String optionHelpTitle(String title);

  /// Retry a failed operation on the home screen.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get connectionRetry;

  /// Open the profile editor or recovery settings.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get connectionFix;

  /// Explain a previous profile error after choosing a different server on Android.
  ///
  /// In en, this message translates to:
  /// **'The previous server uses unsupported settings. Retry with the selected server.'**
  String get androidPreviousUnsupported;

  /// Measurement age limit above the Android live switch explanation.
  ///
  /// In en, this message translates to:
  /// **'The app uses results from the last 5 minutes.'**
  String get androidRecentResults;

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
  /// **'Android could not start the installation. Open the verified file in the system installer? No new download is needed.'**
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
  /// **'File verified. Waiting for the installer…'**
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
  /// **'The file includes the design and selected images. If you use separate day and night themes, both are saved. Review the preview after importing.'**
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

  /// Android background activity · WorkTitle
  ///
  /// In en, this message translates to:
  /// **'Background activity'**
  String get backgroundWorkTitle;

  /// Android background activity · WorkHint
  ///
  /// In en, this message translates to:
  /// **'Permissions, battery and service status'**
  String get backgroundWorkHint;

  /// Android background activity · WorkHelp
  ///
  /// In en, this message translates to:
  /// **'If VPN disconnects when the screen locks, check whether your phone allows the app to run in the background.'**
  String get backgroundWorkHelp;

  /// Android background activity · Vpn
  ///
  /// In en, this message translates to:
  /// **'VPN permission'**
  String get backgroundVpn;

  /// Android background activity · VpnHelp
  ///
  /// In en, this message translates to:
  /// **'When connecting, Android may ask for permission and replace another VPN. Tap here to open VPN settings.'**
  String get backgroundVpnHelp;

  /// Android background activity · VpnActive
  ///
  /// In en, this message translates to:
  /// **'Granted for this tunnel'**
  String get backgroundVpnActive;

  /// Android background activity · VpnDenied
  ///
  /// In en, this message translates to:
  /// **'The last request was denied or access was revoked. Reconnect to try again.'**
  String get backgroundVpnDenied;

  /// Android background activity · VpnPending
  ///
  /// In en, this message translates to:
  /// **'Android will check access when you connect'**
  String get backgroundVpnPending;

  /// Android background activity · NotificationsHelp
  ///
  /// In en, this message translates to:
  /// **'The notification lets you disconnect from the notification shade. The service can keep running even when the notification is hidden.'**
  String get backgroundNotificationsHelp;

  /// Android background activity · NotificationsOff
  ///
  /// In en, this message translates to:
  /// **'App notifications are off'**
  String get backgroundNotificationsOff;

  /// Android background activity · NotificationsOn
  ///
  /// In en, this message translates to:
  /// **'Notifications allowed'**
  String get backgroundNotificationsOn;

  /// Android background activity · ChannelOff
  ///
  /// In en, this message translates to:
  /// **'VPN notification channel is off'**
  String get backgroundChannelOff;

  /// Android background activity · BatteryHelp
  ///
  /// In en, this message translates to:
  /// **'Battery saving can interrupt VPN while the phone sleeps. Removing limits increases battery use.'**
  String get backgroundBatteryHelp;

  /// Android background activity · Optimized
  ///
  /// In en, this message translates to:
  /// **'Android battery optimization is on'**
  String get backgroundOptimized;

  /// Android background activity · Restricted
  ///
  /// In en, this message translates to:
  /// **'Android restricts background activity'**
  String get backgroundRestricted;

  /// Android background activity · Exempt
  ///
  /// In en, this message translates to:
  /// **'Exempt from Android battery optimization'**
  String get backgroundExempt;

  /// Android background activity · BatteryXiaomi
  ///
  /// In en, this message translates to:
  /// **'On Xiaomi, open Power → Battery details → Battery saver and check No restrictions.'**
  String get backgroundBatteryXiaomi;

  /// Android background activity · PowerSaving
  ///
  /// In en, this message translates to:
  /// **'Battery saver is on'**
  String get backgroundPowerSaving;

  /// Android background activity · Autostart
  ///
  /// In en, this message translates to:
  /// **'Autostart'**
  String get backgroundAutostart;

  /// Android background activity · AutostartHelp
  ///
  /// In en, this message translates to:
  /// **'Your phone may block the app from starting in the background. To restore VPN after a reboot, also turn on that setting in PVPNASS.'**
  String get backgroundAutostartHelp;

  /// Android background activity · XiaomiStart
  ///
  /// In en, this message translates to:
  /// **'On Xiaomi, look for PVPNASS in Background autostart.'**
  String get backgroundXiaomiStart;

  /// Android background activity · CheckSettings
  ///
  /// In en, this message translates to:
  /// **'Check in settings'**
  String get backgroundCheckSettings;

  /// Android background activity · Fallback
  ///
  /// In en, this message translates to:
  /// **'PVPNASS app info opened. Check the setting manually.'**
  String get backgroundFallback;

  /// Android background activity · Unavailable
  ///
  /// In en, this message translates to:
  /// **'Android did not return status information. Refresh or open the setting directly.'**
  String get backgroundUnavailable;

  /// Android background activity · Loading
  ///
  /// In en, this message translates to:
  /// **'Reading Android settings…'**
  String get backgroundLoading;

  /// Android background activity · Diagnostics
  ///
  /// In en, this message translates to:
  /// **'VPN diagnostics'**
  String get backgroundDiagnostics;

  /// Time of the local VPN diagnostic snapshot
  ///
  /// In en, this message translates to:
  /// **'Measured at'**
  String get backgroundSampled;

  /// Android Wi-Fi handover prompt title
  ///
  /// In en, this message translates to:
  /// **'Suggest switching servers on Wi-Fi'**
  String get backgroundWifiTitle;

  /// Explain that switching servers always requires user action
  ///
  /// In en, this message translates to:
  /// **'When your phone switches from mobile data to Wi-Fi during a VPN session, tap the notification to see the server list. You decide whether to switch.'**
  String get backgroundWifiHelp;

  /// Wi-Fi notification only
  ///
  /// In en, this message translates to:
  /// **'Only sends a notification when mobile data changes to Wi-Fi'**
  String get backgroundWifiHint;

  /// Wi-Fi notification permission is missing
  ///
  /// In en, this message translates to:
  /// **'Allow VPN notifications to get suggestions'**
  String get backgroundWifiDenied;

  /// Android one-time switch for the active VPN
  ///
  /// In en, this message translates to:
  /// **'Backup server'**
  String get reserveTitle;

  /// Scope and cancellation of Android session switch
  ///
  /// In en, this message translates to:
  /// **'Choose one server from the same subscription for your current VPN. Stopping the VPN or switching manually cancels this choice.'**
  String get reserveHelp;

  /// Session switch prerequisites
  ///
  /// In en, this message translates to:
  /// **'Off. Connect a VPN from a subscription with local ports off.'**
  String get reserveDisabled;

  /// Session switch default state
  ///
  /// In en, this message translates to:
  /// **'Off. Choose for this session'**
  String get reserveOff;

  /// No eligible backup target
  ///
  /// In en, this message translates to:
  /// **'This subscription has no other eligible server.'**
  String get reserveEmpty;

  /// Open Wi-Fi trigger
  ///
  /// In en, this message translates to:
  /// **'Switch on stable Wi-Fi'**
  String get reserveWifi;

  /// Wi-Fi delay and reset
  ///
  /// In en, this message translates to:
  /// **'The timer starts when Android confirms internet access over Wi-Fi, including an existing connection. Changing or losing the network resets it.'**
  String get reserveWifiHelp;

  /// Delay before Wi-Fi switch
  ///
  /// In en, this message translates to:
  /// **'Wait on Wi-Fi'**
  String get reserveDelay;

  /// Delay selector instructions
  ///
  /// In en, this message translates to:
  /// **'Choose 1 to 20 minutes of continuous Wi-Fi. Android may delay the check while the screen is off.'**
  String get reserveDelayHelp;

  /// Open core recovery trigger
  ///
  /// In en, this message translates to:
  /// **'Switch if Xray fails'**
  String get reserveRecovery;

  /// Local core recovery scope
  ///
  /// In en, this message translates to:
  /// **'Switches after four unsuccessful attempts to restore Xray with a working network. A slow site or a lost signal alone never triggers this.'**
  String get reserveRecoveryHelp;

  /// Request explicit consent for one attempt
  ///
  /// In en, this message translates to:
  /// **'Allow one automatic attempt'**
  String get reserveConsent;

  /// Explain routing and recovery before consent
  ///
  /// In en, this message translates to:
  /// **'The chosen profile’s rules will apply. If the switch fails, the app will try to restore the working server or keep VPN traffic blocked.'**
  String get reserveEffect;

  /// No saved backup server or automatic return
  ///
  /// In en, this message translates to:
  /// **'Permission lasts until the first attempt or until you stop the VPN. Your original selection stays in place for the next connection.'**
  String get reserveDuration;

  /// Consent action
  ///
  /// In en, this message translates to:
  /// **'Allow once'**
  String get reserveArm;

  /// Revoke one-time consent
  ///
  /// In en, this message translates to:
  /// **'Cancel automatic switch'**
  String get reserveCancel;

  /// Automatic switch failure record
  ///
  /// In en, this message translates to:
  /// **'Automatic switch failed. Check VPN status.'**
  String get reserveFailed;

  /// Switch event using Wi-Fi
  ///
  /// In en, this message translates to:
  /// **'Switched to the backup server on Wi-Fi'**
  String get reserveUsedWifi;

  /// Switch event after local core failure
  ///
  /// In en, this message translates to:
  /// **'Xray started with the backup server'**
  String get reserveUsedRecovery;

  /// Recovery unavailable for Wi-Fi-only server
  ///
  /// In en, this message translates to:
  /// **'This server is for Wi-Fi only.'**
  String get reserveWifiOnly;

  /// Status for active consent
  ///
  /// In en, this message translates to:
  /// **'Automatic switch is pending'**
  String get reservePending;

  /// Open separate consent for a one-time reserve check
  ///
  /// In en, this message translates to:
  /// **'Check for failure now'**
  String get reserveCheckAction;

  /// Conditions for a user-initiated reserve check
  ///
  /// In en, this message translates to:
  /// **'Allow one switch if VPN traffic gets no replies and two checks fail. Keep this screen open on Wi-Fi.'**
  String get reserveCheckHelp;

  /// Confirm one foreground check and possible switch
  ///
  /// In en, this message translates to:
  /// **'Allow a check and a switch?'**
  String get reserveCheckTitle;

  /// Describe the two independent signals and automatic action
  ///
  /// In en, this message translates to:
  /// **'If the VPN sends data repeatedly without a reply on working Wi-Fi, the app checks two sites over HTTPS through the VPN. If both checks fail on the same route, it automatically tries the selected server once.'**
  String get reserveCheckConsent;

  /// Conditions cancelling this one-time permission
  ///
  /// In en, this message translates to:
  /// **'This applies only to the current session. A reply, a network change or leaving the screen cancels the check.'**
  String get reserveCheckLimits;

  /// Confirm this reserve check only
  ///
  /// In en, this message translates to:
  /// **'Allow once'**
  String get reserveCheckConfirm;

  /// Foreground reserve check in progress
  ///
  /// In en, this message translates to:
  /// **'Keep this screen open. The app watches VPN traffic for up to 12 seconds, then checks two sites if needed.'**
  String get reserveCheckWaiting;

  /// Traffic or a successful check prevented the switch
  ///
  /// In en, this message translates to:
  /// **'Received a reply. Kept the current server.'**
  String get reserveCheckReply;

  /// Not enough passive evidence to run checks
  ///
  /// In en, this message translates to:
  /// **'Too little outgoing traffic to check. Kept the current server.'**
  String get reserveCheckNoTraffic;

  /// Unavailable or inconclusive check
  ///
  /// In en, this message translates to:
  /// **'Could not confirm a failure. Both checks need working Wi-Fi and the same VPN route.'**
  String get reserveCheckUnknown;

  /// Check cancelled without a reserve switch
  ///
  /// In en, this message translates to:
  /// **'Check cancelled. Kept the current server.'**
  String get reserveCheckCancelled;

  /// Confirmed switch for this session only
  ///
  /// In en, this message translates to:
  /// **'VPN switched to the reserve server for this session.'**
  String get reserveCheckSwitched;

  /// Android per-app exclusions and lockdown limitations
  ///
  /// In en, this message translates to:
  /// **'Excluded apps connect directly and may go offline while Android blocks connections without a VPN.'**
  String get backgroundExcludedHelp;

  /// Android could not confirm VPN or local proxy shutdown
  ///
  /// In en, this message translates to:
  /// **'Could not confirm shutdown. Open PVPNASS app info, tap Force stop, then reopen the app.'**
  String get androidCleanupFailed;

  /// Android refuses to replace an active or unverified VPN.
  ///
  /// In en, this message translates to:
  /// **'Check whether another VPN is connected. PVPNASS won’t turn it off automatically.'**
  String get androidOtherVpn;

  /// Changing an established Android VPN policy requires explicit reconnection.
  ///
  /// In en, this message translates to:
  /// **'The connection settings changed. Stop the VPN or proxy manually, then reconnect to apply them.'**
  String get androidSwitchIncompatible;

  /// No confirmed status after an Android server switch.
  ///
  /// In en, this message translates to:
  /// **'Android did not confirm the server switch. Check the VPN status before trying again.'**
  String get androidSwitchUnconfirmed;

  /// Android background activity · DiagnosticHelp
  ///
  /// In en, this message translates to:
  /// **'For a website response through this profile, use Check connection on Home. If the button is hidden, enable it under Server latency.'**
  String get backgroundDiagnosticHelp;

  /// Android background activity · Service
  ///
  /// In en, this message translates to:
  /// **'VPN service'**
  String get backgroundService;

  /// Android background activity · Core
  ///
  /// In en, this message translates to:
  /// **'Xray core'**
  String get backgroundCore;

  /// Android background activity · Tunnel
  ///
  /// In en, this message translates to:
  /// **'TUN interface'**
  String get backgroundTunnel;

  /// Android background activity · Network
  ///
  /// In en, this message translates to:
  /// **'Tunnel network'**
  String get backgroundNetwork;

  /// Android background activity · Notification
  ///
  /// In en, this message translates to:
  /// **'Notification in Android'**
  String get backgroundNotification;

  /// Android background activity · Running
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get backgroundRunning;

  /// Android background activity · Stopped
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get backgroundStopped;

  /// Android background activity · Open
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get backgroundOpen;

  /// Android background activity · Closed
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get backgroundClosed;

  /// Android background activity · Ready
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get backgroundReady;

  /// Android background activity · Waiting
  ///
  /// In en, this message translates to:
  /// **'Waiting for network'**
  String get backgroundWaiting;

  /// Android background activity · Posted
  ///
  /// In en, this message translates to:
  /// **'Posted'**
  String get backgroundPosted;

  /// Android background activity · NotPosted
  ///
  /// In en, this message translates to:
  /// **'Not posted'**
  String get backgroundNotPosted;

  /// Android background activity · Unknown
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get backgroundUnknown;

  /// Android background activity · Events
  ///
  /// In en, this message translates to:
  /// **'Events in the last hour'**
  String get backgroundEvents;

  /// Android background activity · EventsHelp
  ///
  /// In en, this message translates to:
  /// **'Up to 16 events remain here while the app process is running. Links and addresses are never recorded.'**
  String get backgroundEventsHelp;

  /// Android background activity · LastExit
  ///
  /// In en, this message translates to:
  /// **'Last app exit reported by Android'**
  String get backgroundLastExit;

  /// Android background activity · Started
  ///
  /// In en, this message translates to:
  /// **'Tunnel and Xray started'**
  String get backgroundStarted;

  /// Android background activity · Offline
  ///
  /// In en, this message translates to:
  /// **'Network lost or unavailable at startup'**
  String get backgroundOffline;

  /// Android background activity · Retry
  ///
  /// In en, this message translates to:
  /// **'Restarting Xray'**
  String get backgroundRetry;

  /// Android background activity · CoreLost
  ///
  /// In en, this message translates to:
  /// **'Xray did not respond'**
  String get backgroundCoreLost;

  /// Android background activity · TunLost
  ///
  /// In en, this message translates to:
  /// **'TUN interface lost'**
  String get backgroundTunLost;

  /// Android background activity · Revoked
  ///
  /// In en, this message translates to:
  /// **'Android revoked VPN access'**
  String get backgroundRevoked;

  /// Android background activity · ManualStop
  ///
  /// In en, this message translates to:
  /// **'VPN stop requested'**
  String get backgroundManualStop;

  /// Android background activity · ScreenStop
  ///
  /// In en, this message translates to:
  /// **'Stopped when the screen locked'**
  String get backgroundScreenStop;

  /// Android background activity · Removed
  ///
  /// In en, this message translates to:
  /// **'Window removed from recent apps'**
  String get backgroundRemoved;

  /// Android background activity · Destroyed
  ///
  /// In en, this message translates to:
  /// **'Android stopped the service'**
  String get backgroundDestroyed;

  /// Android background activity · NotifyFailed
  ///
  /// In en, this message translates to:
  /// **'Notification update failed'**
  String get backgroundNotifyFailed;

  /// Android background activity · StartFailed
  ///
  /// In en, this message translates to:
  /// **'Service failed to start'**
  String get backgroundStartFailed;

  /// Android background activity · CheckOk
  ///
  /// In en, this message translates to:
  /// **'Site responded to a manual check'**
  String get backgroundCheckOk;

  /// Android background activity · CheckFailed
  ///
  /// In en, this message translates to:
  /// **'Manual check could not confirm a response'**
  String get backgroundCheckFailed;

  /// Android background activity · CheckDirect
  ///
  /// In en, this message translates to:
  /// **'Manual check stopped at a direct route'**
  String get backgroundCheckDirect;

  /// Android background activity · CheckBlocked
  ///
  /// In en, this message translates to:
  /// **'Routing rules blocked the manual check'**
  String get backgroundCheckBlocked;

  /// Android background activity · RestoreSkipped
  ///
  /// In en, this message translates to:
  /// **'Automatic recovery skipped'**
  String get backgroundRestoreSkipped;

  /// Android background activity · ExitMemory
  ///
  /// In en, this message translates to:
  /// **'Android reclaimed memory'**
  String get backgroundExitMemory;

  /// Android background activity · ExitCrash
  ///
  /// In en, this message translates to:
  /// **'App crash'**
  String get backgroundExitCrash;

  /// Android background activity · ExitHang
  ///
  /// In en, this message translates to:
  /// **'App was unresponsive'**
  String get backgroundExitHang;

  /// Android background activity · ExitPermission
  ///
  /// In en, this message translates to:
  /// **'Permissions changed'**
  String get backgroundExitPermission;

  /// Android background activity · ExitUpdate
  ///
  /// In en, this message translates to:
  /// **'App update'**
  String get backgroundExitUpdate;

  /// Android background activity · ExitUser
  ///
  /// In en, this message translates to:
  /// **'User request or app replacement'**
  String get backgroundExitUser;

  /// Android background activity · ExitOther
  ///
  /// In en, this message translates to:
  /// **'Other or unknown reason'**
  String get backgroundExitOther;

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

  /// Separate DNS for the VPN server itself on Android.
  ///
  /// In en, this message translates to:
  /// **'DNS for VPN server names'**
  String get androidDnsBootstrap;

  /// How to select the bootstrap resolver.
  ///
  /// In en, this message translates to:
  /// **'Enter a public IP or a DoH URL with an IP and the path /dns-query. This lookup runs directly before the tunnel starts, and clearing the field restores the usual resolver.'**
  String get androidDnsBootstrapHint;

  /// Split DNS toggle for Android.
  ///
  /// In en, this message translates to:
  /// **'Direct DNS for direct sites'**
  String get androidDnsSplit;

  /// Privacy implications of direct DNS rules.
  ///
  /// In en, this message translates to:
  /// **'Explicit direct domains use the direct DNS server, 77.88.8.8 by default. DNS requests stay in the tunnel when proxy or blocking rules might overlap.'**
  String get androidDnsSplitHint;

  /// User supplied exact DNS records on Android.
  ///
  /// In en, this message translates to:
  /// **'Local DNS records'**
  String get androidDnsHosts;

  /// DNS hosts format, limit and exclusions.
  ///
  /// In en, this message translates to:
  /// **'Enter an exact site name and public IP separated by a space on each of up to 32 lines. Leave out the VPN server name.'**
  String get androidDnsHostsHint;

  /// Android FakeDNS option.
  ///
  /// In en, this message translates to:
  /// **'Virtual addresses with FakeDNS'**
  String get androidDnsFake;

  /// Scope and cache risk for temporary addresses.
  ///
  /// In en, this message translates to:
  /// **'In VPN mode without local proxy or DNS ports, Xray uses temporary addresses to identify domains. Some sites may be unavailable after disconnecting until the DNS cache clears.'**
  String get androidDnsFakeHint;

  /// Temporary DNS is unavailable with open local listeners.
  ///
  /// In en, this message translates to:
  /// **'FakeDNS only runs in VPN mode without local ports.'**
  String get androidDnsFakeOff;

  /// Explains why personal options may not affect a panel JSON.
  ///
  /// In en, this message translates to:
  /// **'Split DNS and FakeDNS use local rules. A full subscription JSON keeps its own DNS and routing by default.'**
  String get androidDnsLocalHint;

  /// Revoke the DNS consent for the active Android routing set.
  ///
  /// In en, this message translates to:
  /// **'Remove imported DNS'**
  String get androidDnsImported;

  /// Scope and revocation of imported addresses.
  ///
  /// In en, this message translates to:
  /// **'Imported DNS only applies to the approved set of rules. Editing your own DNS addresses also revokes this approval.'**
  String get androidDnsImportedHint;

  /// Optional import of DNS settings for Android.
  ///
  /// In en, this message translates to:
  /// **'Apply DNS with these rules'**
  String get androidDnsApprove;

  /// Warning for opt-in DNS import.
  ///
  /// In en, this message translates to:
  /// **'The selected resolvers see the names you request, and local records can change site addresses. Review the values before applying, especially the direct resolver.'**
  String get androidDnsConsent;

  /// User must explicitly activate DNS on import.
  ///
  /// In en, this message translates to:
  /// **'DNS only applies to these rules when activated. Saving a copy alone does not import DNS.'**
  String get androidDnsOnlyApply;

  /// Warn that previous DNS approval is removed during apply.
  ///
  /// In en, this message translates to:
  /// **'Applying this set removes the previous imported DNS approval.'**
  String get androidDnsRevoke;

  /// Applies to app rules. Profile DNS takes priority. DNS queries do not block IP traffic.
  ///
  /// In en, this message translates to:
  /// **'These settings control how website addresses are looked up. Choosing IPv4 or IPv6 for DNS does not block other IP connections.'**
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
  /// **'Could not read the file. Choose PNG, JPEG, WebP, TGS, GIF, MP4 or WebM and check its size and format.'**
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

  /// Appearance · hue help
  ///
  /// In en, this message translates to:
  /// **'Pick a hue from the colour bar. For an exact match, enter six digits or letters from A to F in the HEX field.'**
  String get appearanceHueHelp;

  /// Appearance · saturation help
  ///
  /// In en, this message translates to:
  /// **'Lower saturation for a greyer colour. Increase it for a more vivid colour.'**
  String get appearanceSaturationHelp;

  /// Appearance · lightness help
  ///
  /// In en, this message translates to:
  /// **'Lower values bring the colour closer to black. For white choose 100% brightness and 0% saturation.'**
  String get appearanceLightnessHelp;

  /// Appearance · position help
  ///
  /// In en, this message translates to:
  /// **'Use the sliders to move the crop. At 50% it is centred. Zoom in first if the edges are already visible.'**
  String get appearancePositionHelp;

  /// Appearance · reduce transparency
  ///
  /// In en, this message translates to:
  /// **'Reduce transparency'**
  String get reduceTransparency;

  /// Appearance · opaque surface help
  ///
  /// In en, this message translates to:
  /// **'Cards, help and menus become solid for easier reading. Turn this off to restore the transparency of your theme.'**
  String get opaqueSurfaceHelp;

  /// Appearance · reset appearance
  ///
  /// In en, this message translates to:
  /// **'Reset appearance'**
  String get resetAppearance;

  /// Appearance · reset appearance confirm
  ///
  /// In en, this message translates to:
  /// **'Restore the dark Aura theme, default text size and effects? Your language, app icon, subscriptions, rules and theme library will be kept.'**
  String get resetAppearanceConfirm;

  /// Appearance · reset appearance done
  ///
  /// In en, this message translates to:
  /// **'Default appearance restored'**
  String get resetAppearanceDone;

  /// Appearance · language help
  ///
  /// In en, this message translates to:
  /// **'Choose the language of the app. System mode follows the device language.'**
  String get appearanceLanguageHelp;

  /// Appearance · brightness help
  ///
  /// In en, this message translates to:
  /// **'Choose a fixed appearance, follow your device or set a schedule. You can design separate day and night themes in the studio.'**
  String get appearanceBrightnessHelp;

  /// Appearance · schedule help
  ///
  /// In en, this message translates to:
  /// **'Set when each theme starts, using local time. Day and night must start at different times.'**
  String get appearanceScheduleHelp;

  /// Appearance · size help
  ///
  /// In en, this message translates to:
  /// **'This changes the text size in this app and respects your system text scale. Larger labels may wrap on small screens.'**
  String get appearanceSizeHelp;

  /// Appearance · studio help
  ///
  /// In en, this message translates to:
  /// **'Compare themes on a sample Home screen. Changes take effect when you save.'**
  String get appearanceStudioHelp;

  /// Appearance · accent help
  ///
  /// In en, this message translates to:
  /// **'Pick the colour of controls and highlights. Text may use a lighter or darker shade to stay readable.'**
  String get appearanceAccentHelp;

  /// Appearance · accent override
  ///
  /// In en, this message translates to:
  /// **'Your device accent is active. Turn off the system accent in Appearance to use this colour in the app.'**
  String get appearanceAccentOverride;

  /// Appearance · opacity override
  ///
  /// In en, this message translates to:
  /// **'Cards stay solid while Reduce transparency is on or the lowest effects level is selected.'**
  String get appearanceOpacityOverride;

  /// Appearance · motion override
  ///
  /// In en, this message translates to:
  /// **'Motion is off. Check your device animation settings and the effects level in the app.'**
  String get appearanceMotionOverride;

  /// Appearance · color help
  ///
  /// In en, this message translates to:
  /// **'Set the connected colour or status text colour. Check it against both light and dark backgrounds.'**
  String get appearanceColorHelp;

  /// Appearance · black help
  ///
  /// In en, this message translates to:
  /// **'Use black as the base of the dark theme. To also hide the artwork, enable the black background in Appearance.'**
  String get appearanceBlackHelp;

  /// Appearance · cards help
  ///
  /// In en, this message translates to:
  /// **'Choose the material for cards and menus. Matte surfaces stay opaque even on bright wallpapers.'**
  String get appearanceCardsHelp;

  /// Appearance · radius help
  ///
  /// In en, this message translates to:
  /// **'Adjust the corners of cards, menus and dialogs. Button sizes stay the same.'**
  String get appearanceRadiusHelp;

  /// Appearance · blur help
  ///
  /// In en, this message translates to:
  /// **'Simplified blur replaces glass with solid surfaces. Try it if scrolling feels slow.'**
  String get appearanceBlurHelp;

  /// Appearance · glass help
  ///
  /// In en, this message translates to:
  /// **'Higher values reveal more of the background behind cards. Reduce transparency if text is hard to read.'**
  String get appearanceGlassHelp;

  /// Appearance · image help
  ///
  /// In en, this message translates to:
  /// **'Choose a wallpaper or a built-in scene. Check the labels and power button in the full-screen preview.'**
  String get appearanceImageHelp;

  /// Appearance · gradient help
  ///
  /// In en, this message translates to:
  /// **'Choose two colours, direction and intensity. The background is softened in light mode.'**
  String get appearanceGradientHelp;

  /// Appearance · picture help
  ///
  /// In en, this message translates to:
  /// **'Adjust the crop and zoom, or use dimming to improve readability. The original picture is kept.'**
  String get appearancePictureHelp;

  /// Appearance · animation help
  ///
  /// In en, this message translates to:
  /// **'Motion plays while you interact with the app. Artwork stays still when idle or when animations are disabled.'**
  String get appearanceAnimationHelp;

  /// Android appearance · foreground motion
  ///
  /// In en, this message translates to:
  /// **'Animations keep playing while the app is open, even without touch. They pause when you leave the app or lock the screen.'**
  String get appearanceAnimationHelpAndroid;

  /// Appearance · power help
  ///
  /// In en, this message translates to:
  /// **'Choose a style and size for the power button. Tapping the preview never starts a VPN.'**
  String get appearancePowerHelp;

  /// Appearance · frame help
  ///
  /// In en, this message translates to:
  /// **'Choose a frame and scale for the button image. Preview all three states before saving.'**
  String get appearanceFrameHelp;

  /// Appearance · badge help
  ///
  /// In en, this message translates to:
  /// **'Seasonal decorations can appear on the button. Turn this off if the decoration covers your artwork.'**
  String get appearanceBadgeHelp;

  /// Appearance · dynamic help
  ///
  /// In en, this message translates to:
  /// **'The character is grey while the VPN is off. Its colour returns as you connect.'**
  String get appearanceDynamicHelp;

  /// Appearance · layout help
  ///
  /// In en, this message translates to:
  /// **'Choose a large power button or a panel layout for Home. You can switch back at any time.'**
  String get appearanceLayoutHelp;

  /// Appearance · home help
  ///
  /// In en, this message translates to:
  /// **'Show this item on Home. Hiding it only changes what you see and does not affect the connection.'**
  String get appearanceHomeHelp;

  /// Appearance · timer help
  ///
  /// In en, this message translates to:
  /// **'Choose how digits look on the session timer. This does not change the connection time.'**
  String get appearanceTimerHelp;

  /// Appearance · pair help
  ///
  /// In en, this message translates to:
  /// **'Design separate day and night themes. For automatic changes choose a schedule or follow your device.'**
  String get appearancePairHelp;

  /// Appearance · theme previous
  ///
  /// In en, this message translates to:
  /// **'Previous theme'**
  String get appearanceThemePrevious;

  /// Appearance · theme next
  ///
  /// In en, this message translates to:
  /// **'Next theme'**
  String get appearanceThemeNext;

  /// Appearance · theme draft
  ///
  /// In en, this message translates to:
  /// **'Custom style'**
  String get appearanceThemeDraft;

  /// Appearance · theme labels
  ///
  /// In en, this message translates to:
  /// **'{scene} background, {power} button'**
  String appearanceThemeLabels(String scene, String power);

  /// Wallpaper
  ///
  /// In en, this message translates to:
  /// **'Background photo or video'**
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
  /// **'Xray detects website names in HTTP, TLS and QUIC for app rules. Some domain rules may fail when detection is off.'**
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
  /// **'A port is busy. Check the proxy ports in Connection and your local DNS port.'**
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
  /// **'Only apps you configure will use this proxy. After starting, open Proxy access on the home screen.'**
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
  /// **'Proxy stopped. Credentials are only available during a connection.'**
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

  /// Effect of switching servers on proxy access and automatic passwords.
  ///
  /// In en, this message translates to:
  /// **'Switching servers stops Wi-Fi proxy sharing. An automatically generated password will change.'**
  String get proxySwap;

  /// Confirmation setting for Android in proxy-only mode.
  ///
  /// In en, this message translates to:
  /// **'The app asks before switching servers. This helps prevent accidental interruptions to proxy access.'**
  String get androidProxyConfirm;

  /// Android FAQ on switching an active server, retry and incompatible settings.
  ///
  /// In en, this message translates to:
  /// **'The VPN tunnel stays open while switching between compatible servers, though data may pause briefly. Enable confirmation to avoid accidental switches. You can allow one attempt to return to the previous server if startup fails. When system VPN settings change, the app may ask you to disconnect and reconnect. Proxy only mode has no VPN tunnel.'**
  String get androidSwitchFaq;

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

  /// Android revoked a running VPN, for example after another VPN was selected
  ///
  /// In en, this message translates to:
  /// **'Android revoked VPN access. Check other VPN apps or system settings, then reconnect.'**
  String get androidRevoked;

  /// An app was removed. Update your VPN app selection.
  ///
  /// In en, this message translates to:
  /// **'An app was removed. Update your VPN app selection.'**
  String get androidMissing;

  /// App routing · list import
  ///
  /// In en, this message translates to:
  /// **'Import app list'**
  String get androidListImport;

  /// App routing · accepted package list formats
  ///
  /// In en, this message translates to:
  /// **'Enter package names separated by commas or new lines. Use TXT, CSV, Base64 with a base64: prefix or an HTTPS link to a TXT or CSV file.'**
  String get androidListHint;

  /// App routing · preview actions
  ///
  /// In en, this message translates to:
  /// **'Add keeps your current selection, and Replace selects only the listed apps. Invert selects all available apps outside the list, including system apps, without changing your VPN mode.'**
  String get androidListHelp;

  /// App routing · invalid package input
  ///
  /// In en, this message translates to:
  /// **'Check the package names and VPN mode. The limit is 512 entries and 64 KiB. The entire list was rejected.'**
  String get androidListBad;

  /// App routing · incomplete package list
  ///
  /// In en, this message translates to:
  /// **'Some packages are unavailable to Android. The list was not applied. Check the installed apps and try again.'**
  String get androidListMissing;

  /// App routing · allow mode disclosure
  ///
  /// In en, this message translates to:
  /// **'Only selected apps will use VPN. All others will be outside the tunnel.'**
  String get androidListAllow;

  /// App routing · bypass mode disclosure
  ///
  /// In en, this message translates to:
  /// **'Selected apps will be outside the tunnel. All others will use VPN.'**
  String get androidListDeny;

  /// App routing · replace the draft
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get androidListSet;

  /// App routing · invert the visible app universe
  ///
  /// In en, this message translates to:
  /// **'Invert'**
  String get androidListInvert;

  /// App routing · update the draft
  ///
  /// In en, this message translates to:
  /// **'Use selection'**
  String get androidListChange;

  /// App routing · save after preview
  ///
  /// In en, this message translates to:
  /// **'Review the selection and tap Save. Changes take effect on the next connection.'**
  String get androidListDraft;

  /// App routing · approve host
  ///
  /// In en, this message translates to:
  /// **'Download app list from {host}?'**
  String androidListDownload(String host);

  /// App routing · added count
  ///
  /// In en, this message translates to:
  /// **'New selections ({count})'**
  String androidListAddCount(String count);

  /// App routing · removed count
  ///
  /// In en, this message translates to:
  /// **'Deselected apps ({count})'**
  String androidListRemoveCount(String count);

  /// App routing · resulting selection
  ///
  /// In en, this message translates to:
  /// **'Selected {count}, including {system} system apps'**
  String androidListTotal(String count, String system);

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

  /// Direct access warning for excluded apps
  ///
  /// In en, this message translates to:
  /// **'On the next connection, selected apps may access the internet directly. If Android blocks connections without VPN, they may lose internet access.'**
  String get androidAppsOutsideSelected;

  /// Direct access warning for apps outside the VPN allowlist
  ///
  /// In en, this message translates to:
  /// **'On the next connection, unselected apps may access the internet directly. If Android blocks connections without VPN, they may lose internet access.'**
  String get androidAppsOutsideOthers;

  /// Inspect active Android VPN app rules and system settings
  ///
  /// In en, this message translates to:
  /// **'Check Android protection'**
  String get androidAppsProtection;

  /// Heading above app rules used to establish the current VPN
  ///
  /// In en, this message translates to:
  /// **'When the current VPN started'**
  String get androidAppsActive;

  /// Draft differs from the active VPN app selection
  ///
  /// In en, this message translates to:
  /// **'Your current selection is different. Save and reconnect to apply it.'**
  String get androidAppsChanged;

  /// Draft matches the original VPN package list
  ///
  /// In en, this message translates to:
  /// **'The mode and app list match your current selection.'**
  String get androidAppsMatched;

  /// No usable VPN service snapshot
  ///
  /// In en, this message translates to:
  /// **'The active app list is unavailable. Connect in VPN mode and check again.'**
  String get androidAppsNoSession;

  /// Scope of the Android system option and effect of disabling it
  ///
  /// In en, this message translates to:
  /// **'In Always-on VPN settings, you can turn on “Block connections without VPN” for the whole Android profile. Turning it off may let excluded apps connect directly again.'**
  String get androidAppsLockHint;

  /// Shared UID and reinstallation caveats for Android app routing
  ///
  /// In en, this message translates to:
  /// **'Apps that share a system user ID may use the same route. Reconnect the VPN after reinstalling an app.'**
  String get androidAppsShared;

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

  /// Availability of scheduled refresh on Android
  ///
  /// In en, this message translates to:
  /// **'Subscriptions refresh between connections. Enable background refresh in the schedule to update them while the app is closed.'**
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

  /// Opt in to pre-release updates
  ///
  /// In en, this message translates to:
  /// **'Get beta versions'**
  String get updateBeta;

  /// Try new features sooner. Test versions can have more bugs.
  ///
  /// In en, this message translates to:
  /// **'Try new features sooner. Test versions can have more bugs.'**
  String get updateBetaHelp;

  /// PVPNASS checks GitHub for new versions periodically. You decide when to download and install them.
  ///
  /// In en, this message translates to:
  /// **'PVPNASS checks GitHub for new versions periodically. You decide when to download and install them.'**
  String get updateAutoHelp;

  /// Stable release
  ///
  /// In en, this message translates to:
  /// **'Stable release'**
  String get releaseStable;

  /// Preview release
  ///
  /// In en, this message translates to:
  /// **'Preview release'**
  String get releasePreview;

  /// You have a preview build. It will stay installed until a newer compatible stable release is available.
  ///
  /// In en, this message translates to:
  /// **'You have a preview build. It will stay installed until a newer compatible stable release is available.'**
  String get releaseAwaitStable;

  /// {size} MB
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String releaseSize(String size);

  /// Later
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get releaseLater;

  /// Install update?
  ///
  /// In en, this message translates to:
  /// **'Install update?'**
  String get releaseConfirm;

  /// APK signature, version and SHA-256 verified. Confirm the installation in Android.
  ///
  /// In en, this message translates to:
  /// **'APK signature, version and SHA-256 verified. Confirm the installation in Android.'**
  String get releaseConfirmed;

  /// Allow installs from PVPNASS in Android settings, then return to the app.
  ///
  /// In en, this message translates to:
  /// **'Allow installs from PVPNASS in Android settings, then return to the app.'**
  String get releasePermission;

  /// Android may interrupt the VPN while replacing this app. Traffic could go directly until you reconnect. Choose Later if you need continuous protection.
  ///
  /// In en, this message translates to:
  /// **'Android may interrupt the VPN while replacing this app. Traffic could go directly until you reconnect. Choose Later if you need continuous protection.'**
  String get releaseInterruption;

  /// You may temporarily lose your connection during the update. Android will still block traffic without VPN.
  ///
  /// In en, this message translates to:
  /// **'You may temporarily lose your connection during the update. Android will still block traffic without VPN.'**
  String get releaseProtected;

  /// Updating may stop the proxy. Check the connection in apps that use it, or choose Later.
  ///
  /// In en, this message translates to:
  /// **'Updating may stop the proxy. Check the connection in apps that use it, or choose Later.'**
  String get releaseProxyInterruption;

  /// The VPN is off and will stay off after the update.
  ///
  /// In en, this message translates to:
  /// **'The VPN is off and will stay off after the update.'**
  String get releaseDisconnected;

  /// The channel or package changed. Check for updates again.
  ///
  /// In en, this message translates to:
  /// **'The channel or package changed. Check for updates again.'**
  String get releaseChannelChanged;

  /// The VPN state changed. Wait for the switch to finish, then try again.
  ///
  /// In en, this message translates to:
  /// **'The VPN state changed. Wait for the switch to finish, then try again.'**
  String get releaseStateChanged;

  /// Not enough storage for the update. Free some space and try again.
  ///
  /// In en, this message translates to:
  /// **'Not enough storage for the update. Free some space and try again.'**
  String get releaseSpace;

  /// The APK signature does not match this app. Do not install the file.
  ///
  /// In en, this message translates to:
  /// **'The APK signature does not match this app. Do not install the file.'**
  String get releaseSigner;

  /// This package is not compatible with your installed version of PVPNASS. Check for updates again.
  ///
  /// In en, this message translates to:
  /// **'This package is not compatible with your installed version of PVPNASS. Check for updates again.'**
  String get releasePackage;

  /// The system installer is unavailable. Check your app installation settings.
  ///
  /// In en, this message translates to:
  /// **'The system installer is unavailable. Check your app installation settings.'**
  String get releaseSystem;

  /// Android did not allow installation from PVPNASS. You can change this permission in app settings.
  ///
  /// In en, this message translates to:
  /// **'Android did not allow installation from PVPNASS. You can change this permission in app settings.'**
  String get releaseNoAccess;

  /// Installation cancelled. You can try again later.
  ///
  /// In en, this message translates to:
  /// **'Installation cancelled. You can try again later.'**
  String get releaseCancelled;

  /// Installation was not confirmed. Check your version before trying again.
  ///
  /// In en, this message translates to:
  /// **'Installation was not confirmed. Check your version before trying again.'**
  String get releaseResultUnknown;

  /// Update installed. Profiles, routes, appearance and update channel verified.
  ///
  /// In en, this message translates to:
  /// **'Update installed. Profiles, routes, appearance and update channel verified.'**
  String get releaseRestored;

  /// Settings or profiles changed during the update. Check your server, routes, appearance and update channel before reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Settings or profiles changed during the update. Check your server, routes, appearance and update channel before reconnecting.'**
  String get releaseChanged;

  /// Reconnect
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get releaseReconnect;

  /// The connection was interrupted during the update. Reconnect to your previous server?
  ///
  /// In en, this message translates to:
  /// **'The connection was interrupted during the update. Reconnect to your previous server?'**
  String get releaseStopped;

  /// PVPNASS will verify SHA-256 and open the DEB package in your system app. Finish installing it there.
  ///
  /// In en, this message translates to:
  /// **'PVPNASS will verify SHA-256 and open the DEB package in your system app. Finish the installation there and restart PVPNASS.'**
  String get releaseLinuxHint;

  /// Warn that opening the package installer disconnects the active VPN. Explain when PVPNASS may restore the session.
  ///
  /// In en, this message translates to:
  /// **'PVPNASS will disconnect the VPN before opening the package. Traffic could go directly. If the package cannot be opened, the app will try to restore your connection. Choose Later if you need continuous protection.'**
  String get releaseLinuxInstall;

  /// Could not open the DEB package. Install a package manager or download it from GitHub.
  ///
  /// In en, this message translates to:
  /// **'Could not open the DEB package. Install a package manager or download it from GitHub.'**
  String get releaseLinuxUnavailable;

  /// Explain why an active or protected session could not be interrupted safely.
  ///
  /// In en, this message translates to:
  /// **'The VPN session could not be stopped safely. Check your connection and crash protection. Installation has been postponed.'**
  String get releaseLinuxActive;

  /// Check and retry
  ///
  /// In en, this message translates to:
  /// **'Check and retry'**
  String get releaseAndroidRetry;

  /// Download update
  ///
  /// In en, this message translates to:
  /// **'Download update'**
  String get releaseTransfer;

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

  /// Optional display of the measured HTTP GET duration divided by 3.3 on Android.
  ///
  /// In en, this message translates to:
  /// **'HTTP estimate'**
  String get methodHttpEstimate;

  /// Explanation of the estimate and the unchanged source measurement.
  ///
  /// In en, this message translates to:
  /// **'GET time through the selected server is divided by 3.3. The ≈ symbol marks an estimate. Sorting, automatic selection and statistics use the full response time. After a restart, the full time is shown until the next check.'**
  String get pingEstimateHint;

  /// Approximate latency, distinct from a measured duration.
  ///
  /// In en, this message translates to:
  /// **'≈{ms} ms'**
  String pingEstimateValue(int ms);

  /// Both durations for screen readers and server details.
  ///
  /// In en, this message translates to:
  /// **'HTTP estimate {estimate}. Full GET time {measured}'**
  String pingEstimateDetails(String estimate, String measured);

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

  /// Subscription card entry for embedded routing profiles
  ///
  /// In en, this message translates to:
  /// **'Subscription routing rules'**
  String get providerDetailsRoutes;

  /// Local routing preview without automatic activation
  ///
  /// In en, this message translates to:
  /// **'Review the rules, then choose whether to save or apply them.'**
  String get providerDetailsReview;

  /// Position of an embedded routing profile in the subscription
  ///
  /// In en, this message translates to:
  /// **'Profile {number}'**
  String providerDetailsProfile(int number);

  /// Why routing proposals could not be cached
  ///
  /// In en, this message translates to:
  /// **'Some instructions were skipped. You can review up to 5 proposals totaling 64 KiB. Downloads require confirmation. Requests to disable routing are ignored.'**
  String get providerDetailsSkipped;

  /// Unread in-app provider notice
  ///
  /// In en, this message translates to:
  /// **'New provider message'**
  String get providerBannerNew;

  /// Open the provider message kept on this device
  ///
  /// In en, this message translates to:
  /// **'Read message'**
  String get providerBannerOpen;

  /// Explicitly approve visiting a reviewed provider URL
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get providerBannerAction;

  /// Extra warning when a provider contact uses plain HTTP
  ///
  /// In en, this message translates to:
  /// **'This site uses HTTP. Data is sent without encryption.'**
  String get providerHttpWarning;

  /// Explains the optional external link in a provider notice
  ///
  /// In en, this message translates to:
  /// **'This link from your provider opens in an external browser. Check the address first.'**
  String get providerBannerWarning;

  /// Title of an expiry notice
  ///
  /// In en, this message translates to:
  /// **'Subscription expiry reminder'**
  String get providerBannerExpiry;

  /// Local server order offered by a direct HTTPS response.
  ///
  /// In en, this message translates to:
  /// **'Suggested server order'**
  String get providerProposalOrder;

  /// Local subscription interval from a direct HTTPS response.
  ///
  /// In en, this message translates to:
  /// **'Suggested refresh interval'**
  String get providerProposalInterval;

  /// Description of a local sort override.
  ///
  /// In en, this message translates to:
  /// **'Pin the suggested order for this subscription only. You can change it later in the server list sorting menu.'**
  String get providerProposalOrderHelp;

  /// Effects of accepting an interval.
  ///
  /// In en, this message translates to:
  /// **'Pin the proposed interval for this subscription only and change how often it requests updates. To follow future changes, select the provider default.'**
  String get providerProposalIntervalHelp;

  /// Review one suggested change before saving.
  ///
  /// In en, this message translates to:
  /// **'Current value is {current}. Pin “{proposed}” for this subscription?'**
  String providerProposalReview(String current, String proposed);

  /// Pin a local setting after review.
  ///
  /// In en, this message translates to:
  /// **'Pin value'**
  String get providerProposalPin;

  /// Do not enable scheduling from a suggestion.
  ///
  /// In en, this message translates to:
  /// **'In manual mode the suggested interval does not apply.'**
  String get providerProposalManual;

  /// Disclose that local history is not inherited on replacement.
  ///
  /// In en, this message translates to:
  /// **'The old address’s message history will be deleted. You can enable history separately for the new address.'**
  String get replaceMessages;

  /// Success after pinning a single suggested setting.
  ///
  /// In en, this message translates to:
  /// **'Saved for this subscription'**
  String get providerProposalSaved;

  /// Android local history for one subscription.
  ///
  /// In en, this message translates to:
  /// **'Message history'**
  String get providerHistoryTitle;

  /// Local history consent and privacy.
  ///
  /// In en, this message translates to:
  /// **'Starting with the next update, save up to ten messages from the main HTTPS subscription on this device? Only text is kept, without links or buttons.'**
  String get providerHistoryHint;

  /// Explicitly enable local provider message history.
  ///
  /// In en, this message translates to:
  /// **'Start saving'**
  String get providerHistoryEnable;

  /// Ask to remove local provider text history.
  ///
  /// In en, this message translates to:
  /// **'Turn off and clear'**
  String get providerHistoryOff;

  /// Confirm irreversible local history removal.
  ///
  /// In en, this message translates to:
  /// **'Delete saved messages for this subscription and stop recording new ones? The current banner will remain on the subscription card.'**
  String get providerHistoryRemove;

  /// No messages recorded yet.
  ///
  /// In en, this message translates to:
  /// **'No eligible messages yet. New messages can be added when you refresh the subscription.'**
  String get providerHistoryEmpty;

  /// A history command is no longer available.
  ///
  /// In en, this message translates to:
  /// **'The subscription changed or did not use HTTPS. Close this window and check the source.'**
  String get providerHistoryChanged;

  /// Provider information and optional contacts
  ///
  /// In en, this message translates to:
  /// **'Provider information'**
  String get providerDetailsInfo;

  /// Compose a new message to the provider
  ///
  /// In en, this message translates to:
  /// **'Email support'**
  String get providerDetailsEmail;

  /// No automatic email or attachments
  ///
  /// In en, this message translates to:
  /// **'Your mail app will open a blank draft. You decide whether to send it.'**
  String get providerDetailsEmailHint;

  /// Open the provider announcement in a browser
  ///
  /// In en, this message translates to:
  /// **'Open announcement'**
  String get providerDetailsAnnouncement;

  /// Stale provider information or invalid secure storage entry
  ///
  /// In en, this message translates to:
  /// **'Details changed or are unavailable. Refresh the subscription and reopen its card.'**
  String get providerDetailsChanged;

  /// No system acknowledgment of private display protection
  ///
  /// In en, this message translates to:
  /// **'Screen capture protection is unavailable. Make sure only you can see your screen.'**
  String get privateDisplayUnavailable;

  /// View the current subscription URL locally
  ///
  /// In en, this message translates to:
  /// **'View my subscription URL'**
  String get providerLinkView;

  /// A time and foreground limit for revealing the personal URL
  ///
  /// In en, this message translates to:
  /// **'The URL closes after a minute or when you leave this window. Only copy it on your own device.'**
  String get providerLinkDuration;

  /// Stale source or failed explicit copy
  ///
  /// In en, this message translates to:
  /// **'The URL is unavailable or could not be copied. Reopen the subscription card.'**
  String get providerLinkCopyFailed;

  /// FAQ provider metadata question
  ///
  /// In en, this message translates to:
  /// **'How can I find provider contacts and subscription routing rules?'**
  String get helpProviderQuestion;

  /// FAQ optional provider information and routing review
  ///
  /// In en, this message translates to:
  /// **'Open Provider information on the subscription card. If an email address is available, you can open a blank draft and send it yourself. In Subscription routing rules, review the embedded profiles and choose whether to save or apply them. These options appear when the provider supplies the data. External routing files are never downloaded automatically.'**
  String get helpProviderAnswer;

  /// Title for unsupported WireGuard configuration
  ///
  /// In en, this message translates to:
  /// **'Could not read the WireGuard profile'**
  String get wireguardInvalid;

  /// Preview of multiple complete WireGuard profiles in one file
  ///
  /// In en, this message translates to:
  /// **'Each WireGuard profile adds a separate server. AllowedIPs limits addresses within its tunnel. Each server uses the DNS addresses from its own profile or the core defaults.'**
  String get wireguardBatchPreview;

  /// Supported .conf syntax and size limits
  ///
  /// In en, this message translates to:
  /// **'Use a standard .conf file up to 64 KiB with one Interface and one Peer. Check the keys, Address, Endpoint and AllowedIPs. Commands, unknown or duplicate fields, AmneziaWG and multiple peers are unsupported.'**
  String get wireguardCorrect;

  /// Scope of WireGuard settings before manual import
  ///
  /// In en, this message translates to:
  /// **'WireGuard · one server. AllowedIPs limits addresses within the tunnel. WireGuard uses the DNS IPs in the file or the core defaults. System settings from the file are ignored.'**
  String get wireguardPreview;

  /// FAQ about WireGuard configuration files
  ///
  /// In en, this message translates to:
  /// **'How do I import a WireGuard .conf file?'**
  String get helpWireguardQuestion;

  /// Supported fields, limits and DNS for WireGuard profiles
  ///
  /// In en, this message translates to:
  /// **'In the import dialog, choose Open file, select a .conf file and review the result before adding it. Use one Interface and one Peer. Include both keys, Address, Endpoint and AllowedIPs networks. You can specify up to four IP addresses for DNS within WireGuard. Otherwise Xray uses its own Cloudflare defaults. Commands, routing tables, unknown fields and AmneziaWG are rejected. Keep the file private as it contains your private key.'**
  String get helpWireguardAnswer;

  /// FAQ about per-link Hysteria2 and fragmentation
  ///
  /// In en, this message translates to:
  /// **'Which server parameters are read from a link?'**
  String get helpTransportQuestion;

  /// Transport options and precedence of user settings
  ///
  /// In en, this message translates to:
  /// **'Hysteria2 accepts a port list in mport, a mportHopInt interval of at least 5 seconds and up/down values in Mbps. The server may limit the rate. Profile settings take precedence. Fragment length and interval from the link only apply to compatible TLS servers when fragmentation is enabled. Your own choices take priority.'**
  String get helpTransportAnswer;

  /// Manual server setup. Set up manually
  ///
  /// In en, this message translates to:
  /// **'Set up manually'**
  String get wizardCreate;

  /// Manual server setup. Server protocol
  ///
  /// In en, this message translates to:
  /// **'Server protocol'**
  String get wizardProtocol;

  /// Manual server setup. Choose the protocol specified by your provider.
  ///
  /// In en, this message translates to:
  /// **'Choose the protocol specified by your provider.'**
  String get wizardProtocolHint;

  /// Manual server setup. Server endpoint
  ///
  /// In en, this message translates to:
  /// **'Server endpoint'**
  String get wizardEndpoint;

  /// Manual server setup. Name
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get wizardName;

  /// Manual server setup. Domain or IP address
  ///
  /// In en, this message translates to:
  /// **'Domain or IP address'**
  String get wizardAddress;

  /// Manual server setup. Port
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get wizardPort;

  /// Manual server setup. UUID
  ///
  /// In en, this message translates to:
  /// **'UUID'**
  String get wizardID;

  /// Manual server setup. Username
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get wizardUser;

  /// Manual server setup. Password
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get wizardPassword;

  /// Manual server setup. Cipher
  ///
  /// In en, this message translates to:
  /// **'Cipher'**
  String get wizardMethod;

  /// Manual server setup. Flow
  ///
  /// In en, this message translates to:
  /// **'Flow'**
  String get wizardFlow;

  /// Manual server setup. Transport
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get wizardNetwork;

  /// Manual server setup. Transport security
  ///
  /// In en, this message translates to:
  /// **'Transport security'**
  String get wizardSecurity;

  /// Manual server setup. Server name (SNI)
  ///
  /// In en, this message translates to:
  /// **'Server name (SNI)'**
  String get wizardSni;

  /// Manual server setup. TLS fingerprint
  ///
  /// In en, this message translates to:
  /// **'TLS fingerprint'**
  String get wizardFingerprint;

  /// Manual server setup. ALPN protocols, comma-separated
  ///
  /// In en, this message translates to:
  /// **'ALPN protocols, comma-separated'**
  String get wizardAlpn;

  /// Manual server setup. REALITY public key
  ///
  /// In en, this message translates to:
  /// **'REALITY public key'**
  String get wizardPublicKey;

  /// Manual server setup. Short ID
  ///
  /// In en, this message translates to:
  /// **'Short ID'**
  String get wizardShortId;

  /// Manual server setup. SpiderX path
  ///
  /// In en, this message translates to:
  /// **'SpiderX path'**
  String get wizardSpiderX;

  /// Manual server setup. Request path
  ///
  /// In en, this message translates to:
  /// **'Request path'**
  String get wizardPath;

  /// Manual server setup. Host header
  ///
  /// In en, this message translates to:
  /// **'Host header'**
  String get wizardHost;

  /// Manual server setup. gRPC service name
  ///
  /// In en, this message translates to:
  /// **'gRPC service name'**
  String get wizardService;

  /// Manual server setup. Authority
  ///
  /// In en, this message translates to:
  /// **'Authority'**
  String get wizardAuthority;

  /// Manual server setup. Transport mode
  ///
  /// In en, this message translates to:
  /// **'Transport mode'**
  String get wizardMode;

  /// Manual server setup. mKCP seed
  ///
  /// In en, this message translates to:
  /// **'mKCP seed'**
  String get wizardSeed;

  /// Manual server setup. Header type
  ///
  /// In en, this message translates to:
  /// **'Header type'**
  String get wizardHeader;

  /// Manual server setup. Salamander password
  ///
  /// In en, this message translates to:
  /// **'Salamander password'**
  String get wizardObfsPassword;

  /// Manual server setup. Ports and ranges, comma-separated
  ///
  /// In en, this message translates to:
  /// **'Ports and ranges, comma-separated'**
  String get wizardHopPorts;

  /// Manual server setup. Port hopping interval in seconds
  ///
  /// In en, this message translates to:
  /// **'Port hopping interval in seconds'**
  String get wizardHopInterval;

  /// Manual server setup. Upload, Mbps
  ///
  /// In en, this message translates to:
  /// **'Upload, Mbps'**
  String get wizardUp;

  /// Manual server setup. Download, Mbps
  ///
  /// In en, this message translates to:
  /// **'Download, Mbps'**
  String get wizardDown;

  /// Manual server setup. Device private key
  ///
  /// In en, this message translates to:
  /// **'Device private key'**
  String get wizardPrivateKey;

  /// Manual server setup. Peer public key
  ///
  /// In en, this message translates to:
  /// **'Peer public key'**
  String get wizardPeerKey;

  /// Manual server setup. Pre-shared key
  ///
  /// In en, this message translates to:
  /// **'Pre-shared key'**
  String get wizardSharedKey;

  /// Manual server setup. Interface addresses in CIDR notation
  ///
  /// In en, this message translates to:
  /// **'Interface addresses in CIDR notation'**
  String get wizardAddresses;

  /// Manual server setup. Allowed networks (AllowedIPs)
  ///
  /// In en, this message translates to:
  /// **'Allowed networks (AllowedIPs)'**
  String get wizardAllowedIPs;

  /// Manual server setup. DNS server IPs, comma-separated
  ///
  /// In en, this message translates to:
  /// **'DNS server IPs, comma-separated'**
  String get wizardDns;

  /// Manual server setup. MTU
  ///
  /// In en, this message translates to:
  /// **'MTU'**
  String get wizardMtu;

  /// Manual server setup. Keepalive interval in seconds
  ///
  /// In en, this message translates to:
  /// **'Keepalive interval in seconds'**
  String get wizardKeepAlive;

  /// Manual server setup. Reserved bytes, comma-separated
  ///
  /// In en, this message translates to:
  /// **'Reserved bytes, comma-separated'**
  String get wizardReserved;

  /// Manual server setup. Connection details
  ///
  /// In en, this message translates to:
  /// **'Connection details'**
  String get wizardDetails;

  /// Manual server setup. Default
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get wizardChoiceDefault;

  /// Manual server setup. Unencrypted
  ///
  /// In en, this message translates to:
  /// **'Unencrypted'**
  String get wizardPlain;

  /// Manual server setup. Credentials
  ///
  /// In en, this message translates to:
  /// **'Credentials'**
  String get wizardSecrets;

  /// Manual server setup. Show value
  ///
  /// In en, this message translates to:
  /// **'Show value'**
  String get wizardShow;

  /// Manual server setup. Hide value
  ///
  /// In en, this message translates to:
  /// **'Hide value'**
  String get wizardHide;

  /// Manual server setup. Hide source
  ///
  /// In en, this message translates to:
  /// **'Hide source'**
  String get wizardHideSource;

  /// Manual server setup. Edit source
  ///
  /// In en, this message translates to:
  /// **'Edit source'**
  String get wizardSource;

  /// Edit existing numeric transport fields in a local Xray JSON
  ///
  /// In en, this message translates to:
  /// **'Transport settings'**
  String get manualTransport;

  /// Scope of the local transport editor
  ///
  /// In en, this message translates to:
  /// **'Choose an outbound by its position in the JSON. Only existing transport options are shown. Changes stay in the draft until you review and save.'**
  String get manualTransportIntro;

  /// Existing fragment mask
  ///
  /// In en, this message translates to:
  /// **'Outbound {index} · TCP fragmentation'**
  String manualTransportTcp(int index);

  /// Timing for an existing noise entry
  ///
  /// In en, this message translates to:
  /// **'Outbound {index} · UDP noise'**
  String manualTransportUdp(int index);

  /// Accepted input in the transport editor
  ///
  /// In en, this message translates to:
  /// **'Enter a number or a range separated by a hyphen. Leave an unset field empty to keep it unchanged.'**
  String get manualTransportRange;

  /// Limit on splitting in a local JSON
  ///
  /// In en, this message translates to:
  /// **'Maximum parts (1–256)'**
  String get manualSplitLimit;

  /// Existing UDP noise timing
  ///
  /// In en, this message translates to:
  /// **'Delay in ms (0–1000)'**
  String get manualNoiseDelay;

  /// Existing positive reset interval
  ///
  /// In en, this message translates to:
  /// **'Reset interval in seconds (1–86400)'**
  String get manualNoiseReset;

  /// UDP editor scope
  ///
  /// In en, this message translates to:
  /// **'Only timing can be changed. Packet contents and the number of entries stay as configured.'**
  String get manualNoiseHint;

  /// Unsupported and missing settings in the local transport editor
  ///
  /// In en, this message translates to:
  /// **'Only single TCP fragment settings for TLS and timing for a single numeric UDP noise entry in FinalMask can be edited here. Other entries stay unchanged.'**
  String get manualTransportOther;

  /// Attempt to submit an unchanged local draft
  ///
  /// In en, this message translates to:
  /// **'No changes yet. Edit a value or cancel.'**
  String get manualTransportUnchanged;

  /// Inline validation message for numeric fields
  ///
  /// In en, this message translates to:
  /// **'Check the limits. Enter whole numbers in ascending order without spaces.'**
  String get manualTransportInvalid;

  /// An omitted field in the source JSON
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get manualTransportUnset;

  /// Reject a conflicting local change without unlinking routing
  ///
  /// In en, this message translates to:
  /// **'The routing rules may use this server. Check the linked routing profiles before editing. Nothing was saved.'**
  String get manualTransportBound;

  /// Manual server setup. The source may contain passwords and keys. Open it when only you can see your screen.
  ///
  /// In en, this message translates to:
  /// **'The source may contain passwords and keys. Open it when only you can see your screen.'**
  String get wizardSourceHint;

  /// Manual server setup. Edit this profile in its original format to keep provider rules and custom fields.
  ///
  /// In en, this message translates to:
  /// **'Edit this profile in its original format to keep provider rules and custom fields.'**
  String get wizardOnlySource;

  /// Manual server setup. The form and source keep separate drafts until this window closes. Only the draft you confirm will be saved.
  ///
  /// In en, this message translates to:
  /// **'The form and source keep separate drafts until this window closes. Only the draft you confirm will be saved.'**
  String get wizardSourceConflict;

  /// Manual server setup. Back to fields
  ///
  /// In en, this message translates to:
  /// **'Back to fields'**
  String get wizardToForm;

  /// Manual server setup. Fill in the starred fields. Leave other fields blank unless provided.
  ///
  /// In en, this message translates to:
  /// **'Fill in the starred fields. Leave other fields blank unless provided.'**
  String get wizardRequired;

  /// Manual server setup. Use the source to change transport, header type or security in this profile.
  ///
  /// In en, this message translates to:
  /// **'Use the source to change locked settings that depend on other profile fields.'**
  String get wizardLocked;

  /// Manual server setup. Fill in this field.
  ///
  /// In en, this message translates to:
  /// **'Fill in this field.'**
  String get wizardMissing;

  /// Manual server setup. Check the value and format.
  ///
  /// In en, this message translates to:
  /// **'Check the value and format.'**
  String get wizardInvalid;

  /// Manual server setup. Enter a domain or IP without a scheme, path or port.
  ///
  /// In en, this message translates to:
  /// **'Enter a domain or IP without a scheme, path or port.'**
  String get wizardBadAddress;

  /// Manual server setup. Enter a whole number between 1 and 65535.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number between 1 and 65535.'**
  String get wizardBadPort;

  /// Manual server setup. Check the key or credential format. Remove leading or trailing spaces.
  ///
  /// In en, this message translates to:
  /// **'Check the key or credential format. Remove leading or trailing spaces.'**
  String get wizardBadCredential;

  /// Manual server setup. Check the keys, CIDR networks, DNS server IPs and WireGuard options.
  ///
  /// In en, this message translates to:
  /// **'Check the keys, CIDR networks, DNS server IPs and WireGuard options.'**
  String get wizardBadWireguard;

  /// Manual server setup. Enter one server without extra entries or errors.
  ///
  /// In en, this message translates to:
  /// **'Enter one server without extra entries or errors.'**
  String get wizardBadSource;

  /// Manual server setup. Some settings could not be preserved. Check the fields or edit the source. Your saved profile is unchanged.
  ///
  /// In en, this message translates to:
  /// **'Some settings could not be preserved. Check the fields or edit the source. Your saved profile is unchanged.'**
  String get wizardRoundTrip;

  /// Manual server setup. Review profile
  ///
  /// In en, this message translates to:
  /// **'Review profile'**
  String get wizardReview;

  /// Manual server setup. The server will be saved on this device. Connect later from the home screen.
  ///
  /// In en, this message translates to:
  /// **'The server will be saved on this device. Connect later from the home screen.'**
  String get wizardNoConnection;

  /// Manual server setup. The proxy connection has no TLS. Credentials may be visible on this network.
  ///
  /// In en, this message translates to:
  /// **'The proxy connection has no TLS. Credentials may be visible on this network.'**
  String get wizardPlainWarning;

  /// Manual server setup. HTTP proxies use TCP. This profile will be saved as Xray JSON.
  ///
  /// In en, this message translates to:
  /// **'HTTP proxies use TCP. This profile will be saved as Xray JSON.'**
  String get wizardHttpHint;

  /// Manual server setup. Leave both fields empty to use the proxy without credentials.
  ///
  /// In en, this message translates to:
  /// **'Leave both fields empty to use the proxy without credentials.'**
  String get wizardAuthHint;

  /// Manual server setup. For example, enter 443,2000-2010. Set an interval of 5 to 86400 seconds.
  ///
  /// In en, this message translates to:
  /// **'For example, enter 443,2000-2010. Set an interval of 5 to 86400 seconds.'**
  String get wizardHydraHint;

  /// Manual server setup. Separate networks and addresses with commas. AllowedIPs limits addresses inside the tunnel. DNS settings apply only inside WireGuard.
  ///
  /// In en, this message translates to:
  /// **'Separate networks and addresses with commas. AllowedIPs limits addresses inside the tunnel. DNS settings apply only inside WireGuard.'**
  String get wizardWireHint;

  /// Manual server setup. Review
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get wizardCheck;

  /// Manual server setup. This profile changed. Open it again.
  ///
  /// In en, this message translates to:
  /// **'This profile changed. Open it again.'**
  String get wizardChanged;

  /// Manual server setup. Your changes will be saved as a separate server. The original subscription entry stays unchanged.
  ///
  /// In en, this message translates to:
  /// **'Your changes will be saved as a separate server. The original subscription entry stays unchanged.'**
  String get wizardCopyHint;

  /// Manual server setup. How do I add a server manually?
  ///
  /// In en, this message translates to:
  /// **'How do I add a server manually?'**
  String get wizardManualQuestion;

  /// Manual server setup. Open Import servers and choose Set up manually. Pick the protocol and complete the starred fields using your provider’s instructions. Review the endpoint and confirm. To edit an existing server, choose Edit from its menu. Subscription entries are saved as separate copies. Use the source editor for full JSON profiles. The first launch screen offers a subscription link and a QR code.
  ///
  /// In en, this message translates to:
  /// **'Open Import servers and choose Set up manually. Pick the protocol and complete the starred fields using your provider’s instructions. Review the endpoint and confirm. To edit an existing server, choose Edit from its menu. Subscription entries are saved as separate copies. Use the source editor for full JSON profiles. The first launch screen offers a subscription link and a QR code.'**
  String get wizardManualAnswer;

  /// FAQ subscription URL disclosure question
  ///
  /// In en, this message translates to:
  /// **'How can I view my own subscription URL?'**
  String get helpAddressQuestion;

  /// FAQ owner URL viewing and scope of one-time consent
  ///
  /// In en, this message translates to:
  /// **'On the subscription card, select Send to another device or TV, then View my subscription URL. For a hidden URL, select the row with the lock and confirm one-time access. The window closes after a minute or when you switch apps. Keep this URL private because it grants access to the subscription.'**
  String get helpAddressAnswer;

  /// Title for a subscription whose provider requests private sharing
  ///
  /// In en, this message translates to:
  /// **'URL hidden at the provider’s request'**
  String get providerPrivateTitle;

  /// Why a hidden subscription URL requires confirmation
  ///
  /// In en, this message translates to:
  /// **'Confirm before viewing your URL or QR code or sharing the URL'**
  String get providerPrivateHint;

  /// Warning before accessing a hidden subscription URL
  ///
  /// In en, this message translates to:
  /// **'Your provider asks you to keep this URL private. Anyone who receives it could use your subscription. Only continue to view it yourself or transfer it to your own device. Permission applies once.'**
  String get providerPrivateBody;

  /// Confirm one transfer without changing privacy settings
  ///
  /// In en, this message translates to:
  /// **'Continue once'**
  String get providerPrivateOnce;

  /// Backup URL requirements for Android.
  ///
  /// In en, this message translates to:
  /// **'Enter the full HTTPS URL. Another domain is only used when the VPN is off. Certificate errors and access denials do not trigger another request.'**
  String get fallbackAndroidScope;

  /// Invalid Android backup URL.
  ///
  /// In en, this message translates to:
  /// **'Enter a complete HTTPS URL without credentials or a fragment after #. For another domain use a public DNS name and port 443.'**
  String get fallbackAndroidInvalid;

  /// Approved backup domain heading.
  ///
  /// In en, this message translates to:
  /// **'Backup domain'**
  String get fallbackOtherHost;

  /// Consent title for Android cross-domain backups.
  ///
  /// In en, this message translates to:
  /// **'Trust another domain?'**
  String get fallbackApproveTitle;

  /// Explains the scope of persistent backup consent.
  ///
  /// In en, this message translates to:
  /// **'If the main site is temporarily unavailable, the app may request the URL you entered, even during automatic updates. The other site sees the entire URL and can replace your servers and their rules. Verify the address with your provider.'**
  String get fallbackApproveText;

  /// Explains data separation and how to revoke consent.
  ///
  /// In en, this message translates to:
  /// **'The main URL, device identifier and personal headers stay private. This backup works only when the VPN is off. You can revoke access here.'**
  String get fallbackApprovePrivacy;

  /// Approve this one backup domain for this subscription.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get fallbackAllow;

  /// Per-subscription fallback URL dialog
  ///
  /// In en, this message translates to:
  /// **'Backup subscription URL'**
  String get fallbackTitle;

  /// Summary under the fallback setting
  ///
  /// In en, this message translates to:
  /// **'One additional attempt after a temporary error'**
  String get fallbackTile;

  /// Restrictions on the alternative subscription endpoint
  ///
  /// In en, this message translates to:
  /// **'Use a full HTTPS URL with the same domain and port. The app will not retry certificate errors or access denials. The URL stays on this device.'**
  String get fallbackScope;

  /// Label for the visible authority with no private URL components
  ///
  /// In en, this message translates to:
  /// **'Subscription domain'**
  String get fallbackHost;

  /// Current backup URL came from the provider
  ///
  /// In en, this message translates to:
  /// **'URL supplied by the subscription'**
  String get fallbackProvider;

  /// A future subscription update may supply an endpoint
  ///
  /// In en, this message translates to:
  /// **'No backup URL yet'**
  String get fallbackAutomatic;

  /// The active backup endpoint was set by the user
  ///
  /// In en, this message translates to:
  /// **'Your own URL is saved'**
  String get fallbackPersonal;

  /// The user opted out of alternative requests
  ///
  /// In en, this message translates to:
  /// **'Backup URL disabled'**
  String get fallbackInactive;

  /// The primary endpoint cannot provide a matching HTTPS origin
  ///
  /// In en, this message translates to:
  /// **'The primary subscription needs to use HTTPS before a backup URL is available.'**
  String get fallbackUnavailable;

  /// Input field for replacing a private subscription fallback
  ///
  /// In en, this message translates to:
  /// **'New HTTPS URL'**
  String get fallbackInput;

  /// Enter an alternative endpoint manually
  ///
  /// In en, this message translates to:
  /// **'Custom URL'**
  String get fallbackManual;

  /// Ignore automatic fallback addresses
  ///
  /// In en, this message translates to:
  /// **'Do not use'**
  String get fallbackDisable;

  /// Reset backup address to provider control
  ///
  /// In en, this message translates to:
  /// **'From subscription'**
  String get fallbackReset;

  /// Confirmation before reverting a custom endpoint
  ///
  /// In en, this message translates to:
  /// **'Your current backup URL will be deleted. The primary server can provide a new one on the next refresh.'**
  String get fallbackResetHint;

  /// Confirmation before disabling backup requests
  ///
  /// In en, this message translates to:
  /// **'The saved URL will be deleted. Backup URLs supplied by the subscription will be ignored.'**
  String get fallbackDisableHint;

  /// Invalid alternative URL without echoing any part of the input
  ///
  /// In en, this message translates to:
  /// **'Use a different path on the same HTTPS domain and port. Omit credentials and any fragment after #.'**
  String get fallbackInvalid;

  /// Private URL setting saved locally
  ///
  /// In en, this message translates to:
  /// **'Backup URL settings saved'**
  String get fallbackSaved;

  /// A temporary failure was recovered via the secondary address
  ///
  /// In en, this message translates to:
  /// **'Response received from the backup URL'**
  String get fallbackUsed;

  /// Connection events screen title
  ///
  /// In en, this message translates to:
  /// **'Tunnel log'**
  String get statsTunnelTitle;

  /// Summary under the tunnel log menu item
  ///
  /// In en, this message translates to:
  /// **'Connections, recovery and errors'**
  String get statsTunnelHint;

  /// Scope of the local connection event log
  ///
  /// In en, this message translates to:
  /// **'Only connection events appear here. Addresses and traffic content are excluded. Recording level and retention are shared with the application log.'**
  String get statsTunnelScope;

  /// Confirm clearing tunnel events only
  ///
  /// In en, this message translates to:
  /// **'Delete all tunnel events?'**
  String get statsTunnelClear;

  /// Explain which log entries survive clearing the tunnel log
  ///
  /// In en, this message translates to:
  /// **'Events hidden by filters will also be deleted. Other application log entries will be kept.'**
  String get statsTunnelKeep;

  /// Resuming the current tunnel session
  ///
  /// In en, this message translates to:
  /// **'Restoring the connection'**
  String get statsTunnelRecovery;

  /// No reply after initial outbound traffic
  ///
  /// In en, this message translates to:
  /// **'Connected, waiting for a response'**
  String get statsTunnelWaiting;

  /// First reply after a period without responses
  ///
  /// In en, this message translates to:
  /// **'Response received'**
  String get statsTunnelResponse;

  /// Title of the local connection statistics screen
  ///
  /// In en, this message translates to:
  /// **'Session statistics'**
  String get statsTitle;

  /// About page shortcut to connection statistics
  ///
  /// In en, this message translates to:
  /// **'Speed, duration and data transferred'**
  String get statsSubtitle;

  /// Local time at which the current session began
  ///
  /// In en, this message translates to:
  /// **'Session started'**
  String get statsStart;

  /// Elapsed session time
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get statsDuration;

  /// No active connection
  ///
  /// In en, this message translates to:
  /// **'Connect to see transfer speeds and data usage here.'**
  String get statsInactive;

  /// A counter is unavailable, rather than zero
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get statsNoData;

  /// Heading for the time series chart
  ///
  /// In en, this message translates to:
  /// **'Transfer speed'**
  String get statsActivity;

  /// Current point on the time axis
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get statsCurrent;

  /// Chart window length in minutes
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String statsMinutes(int count);

  /// Instructions for selecting a historical sample
  ///
  /// In en, this message translates to:
  /// **'Select a point to see its speed. Gaps indicate missing samples.'**
  String get statsChartHint;

  /// Clear the selected point on the chart
  ///
  /// In en, this message translates to:
  /// **'Back to live values'**
  String get statsResetPoint;

  /// Explain the source and lifetime of the chart data
  ///
  /// In en, this message translates to:
  /// **'Only this session is shown. The graph stays in memory and clears when you disconnect. Subscription usage comes from your provider.'**
  String get statsLocal;

  /// Minimum severity of new app log records
  ///
  /// In en, this message translates to:
  /// **'Log recording'**
  String get statsRecording;

  /// Disable application log recording
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get statsLogOff;

  /// Only record errors
  ///
  /// In en, this message translates to:
  /// **'Errors only'**
  String get statsLogErrors;

  /// Record warnings and errors
  ///
  /// In en, this message translates to:
  /// **'Errors and warnings'**
  String get statsLogWarnings;

  /// Record informational messages and higher levels
  ///
  /// In en, this message translates to:
  /// **'Info, warnings and errors'**
  String get statsLogInfo;

  /// Record every supported severity
  ///
  /// In en, this message translates to:
  /// **'All events including debug'**
  String get statsLogDebug;

  /// Maximum log age
  ///
  /// In en, this message translates to:
  /// **'Keep entries for'**
  String get statsRetention;

  /// One-hour log retention
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get statsOneHour;

  /// Six-hour log retention
  ///
  /// In en, this message translates to:
  /// **'6 hours'**
  String get statsSixHours;

  /// One day of log retention
  ///
  /// In en, this message translates to:
  /// **'24 hours'**
  String get statsOneDay;

  /// One week of log retention
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get statsOneWeek;

  /// No age limit with file rotation still enabled
  ///
  /// In en, this message translates to:
  /// **'Until the size limit'**
  String get statsAllEntries;

  /// Explain the file rotation limit
  ///
  /// In en, this message translates to:
  /// **'The log holds up to 3 MiB. New entries replace the oldest ones when full.'**
  String get statsLimit;

  /// Disabling recording does not erase older records
  ///
  /// In en, this message translates to:
  /// **'Recording is off. Existing entries follow the selected retention period.'**
  String get statsRecordingOff;

  /// Confirm a shorter log retention period
  ///
  /// In en, this message translates to:
  /// **'Shorten the retention period?'**
  String get statsShorter;

  /// Shortening retention permanently removes older records
  ///
  /// In en, this message translates to:
  /// **'Older entries will be deleted immediately. This cannot be undone.'**
  String get statsPurgeHint;

  /// Button to delete application log entries
  ///
  /// In en, this message translates to:
  /// **'Clear log'**
  String get statsClear;

  /// Confirmation title before clearing all log files
  ///
  /// In en, this message translates to:
  /// **'Delete all log entries?'**
  String get statsClearPrompt;

  /// Clarify that the whole log is deleted
  ///
  /// In en, this message translates to:
  /// **'This also deletes tunnel events and entries hidden by filters. Settings and subscriptions will be kept.'**
  String get statsClearHint;

  /// Success notice after removing all log records
  ///
  /// In en, this message translates to:
  /// **'Log cleared'**
  String get statsCleared;

  /// Record count after applying search and severity filters
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total}'**
  String statsCount(int shown, int total);

  /// Action opening settings for log recording and retention
  ///
  /// In en, this message translates to:
  /// **'Log settings'**
  String get statsSettings;

  /// Filter for already recorded entries
  ///
  /// In en, this message translates to:
  /// **'Show in log'**
  String get statsLogFilters;

  /// Offline FAQ title
  ///
  /// In en, this message translates to:
  /// **'Frequently asked questions'**
  String get helpTitle;

  /// FAQ shortcut under About
  ///
  /// In en, this message translates to:
  /// **'Offline guides and shortcuts to settings'**
  String get helpSubtitle;

  /// Android offline help entry point.
  ///
  /// In en, this message translates to:
  /// **'Ask a question in your own words. Get offline answers and links to settings.'**
  String get androidHelpIntro;

  /// Match a natural language question to an existing help topic.
  ///
  /// In en, this message translates to:
  /// **'Find an offline answer'**
  String get androidHelpAsk;

  /// Android help search field.
  ///
  /// In en, this message translates to:
  /// **'Ask or search'**
  String get androidHelpSearch;

  /// Identifies an answer provided by local app help.
  ///
  /// In en, this message translates to:
  /// **'Answer from on-device help'**
  String get androidHelpAnswer;

  /// Disambiguation for multiple local help topics.
  ///
  /// In en, this message translates to:
  /// **'Several topics match. Choose one.'**
  String get androidHelpClarify;

  /// Search all offline help text
  ///
  /// In en, this message translates to:
  /// **'Search questions and answers'**
  String get helpSearch;

  /// No matching help articles
  ///
  /// In en, this message translates to:
  /// **'No matches. Try another word.'**
  String get helpNoResults;

  /// Reset the help search
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get helpClear;

  /// Scroll back to the search field
  ///
  /// In en, this message translates to:
  /// **'Back to top'**
  String get helpHome;

  /// Number of matches in the FAQ
  ///
  /// In en, this message translates to:
  /// **'Answers found · {count}'**
  String helpCount(int count);

  /// Help topic for connection and timing
  ///
  /// In en, this message translates to:
  /// **'Connection and speed'**
  String get helpConnect;

  /// Help topic for subscription and server options
  ///
  /// In en, this message translates to:
  /// **'Subscriptions and servers'**
  String get helpSources;

  /// Help topic for traffic and name resolution
  ///
  /// In en, this message translates to:
  /// **'Routing and DNS'**
  String get helpRules;

  /// Help topic for Android features
  ///
  /// In en, this message translates to:
  /// **'Android features'**
  String get helpPhone;

  /// Help topic for Windows features
  ///
  /// In en, this message translates to:
  /// **'Windows features'**
  String get helpDesktop;

  /// Help topic for interface and local data
  ///
  /// In en, this message translates to:
  /// **'App and data'**
  String get helpApp;

  /// Accessibility label for a settings shortcut
  ///
  /// In en, this message translates to:
  /// **'Open {title} settings'**
  String helpOpen(String title);

  /// FAQ question about how do i connect for the first time
  ///
  /// In en, this message translates to:
  /// **'How do I connect for the first time?'**
  String get helpStartQuestion;

  /// Offline guidance: How do I connect for the first time?
  ///
  /// In en, this message translates to:
  /// **'Paste your provider’s personal link on the welcome screen or add the subscription with a QR code. Select a server and press the main connection button. To use the selected server whenever the app starts, turn on Connect on launch.'**
  String get helpStartAnswer;

  /// FAQ question about which connection mode should i use on my phone
  ///
  /// In en, this message translates to:
  /// **'Which connection mode should I use on my phone?'**
  String get helpPhoneModesQuestion;

  /// Offline guidance: Which connection mode should I use on my phone?
  ///
  /// In en, this message translates to:
  /// **'Android VPN routes the selected apps through the VPN service. Android asks for permission the first time. In Proxy only mode, enter the proxy address and port in each app that needs it. VPN and proxy combines both options. Disconnect before switching modes.'**
  String get helpPhoneModesAnswer;

  /// FAQ question about which connection mode should i use in windows
  ///
  /// In en, this message translates to:
  /// **'Which connection mode should I use in Windows?'**
  String get helpDesktopModesQuestion;

  /// Offline guidance: Which connection mode should I use in Windows?
  ///
  /// In en, this message translates to:
  /// **'System proxy works with programs that follow Windows proxy settings. If a program ignores them, consider the TUN adapter. It requires the TUN service. Choose Local ports to set up a proxy inside a single program.'**
  String get helpDesktopModesAnswer;

  /// FAQ question about why do pages fail to load while connected
  ///
  /// In en, this message translates to:
  /// **'Why do pages fail to load while connected?'**
  String get helpNoReplyQuestion;

  /// Offline guidance: Why do pages fail to load while connected?
  ///
  /// In en, this message translates to:
  /// **'Try several sites and check the network on your device. Check the subscription card for expiry and remaining data. If your provider changed server addresses, disconnect, refresh the subscription and try a different server. If it keeps happening, check the application log.'**
  String get helpNoReplyAnswer;

  /// FAQ question about what happens when i switch servers
  ///
  /// In en, this message translates to:
  /// **'What happens when I switch servers?'**
  String get helpSwitchQuestion;

  /// Offline guidance: What happens when I switch servers?
  ///
  /// In en, this message translates to:
  /// **'The VPN disconnects briefly. Traffic may go directly to the network during this gap. Turn on Ask before switching servers to avoid accidental changes. Enable Return to the previous server if startup fails to let the app try the previous connection again.'**
  String get helpSwitchAnswer;

  /// FAQ question about why can a server respond to a ping while a site is unreachable
  ///
  /// In en, this message translates to:
  /// **'Why can a server respond to a ping while a site is unreachable?'**
  String get helpPingQuestion;

  /// Offline guidance: Why can a server respond to a ping while a site is unreachable?
  ///
  /// In en, this message translates to:
  /// **'TCP checks the server port and ICMP waits for a reply from its address. Both tests are direct. To check the route through the proxy, choose GET or HEAD and an HTTPS service. The list shows the median result. Low latency alone does not guarantee fast downloads.'**
  String get helpPingAnswer;

  /// FAQ question about how do keepalive, default and double differ
  ///
  /// In en, this message translates to:
  /// **'How do Keepalive, Default and Double differ?'**
  String get helpTestsQuestion;

  /// Offline guidance: How do Keepalive, Default and Double differ?
  ///
  /// In en, this message translates to:
  /// **'Keepalive warms up one connection and then reuses it. Default includes opening a new connection in every measurement. Double sends two requests and times the second one. If tests time out, check the time limit for the full series or reduce the number of requests.'**
  String get helpTestsAnswer;

  /// FAQ question about how do i refresh the server list automatically
  ///
  /// In en, this message translates to:
  /// **'How do I refresh the server list automatically?'**
  String get helpRefreshQuestion;

  /// Offline guidance: How do I refresh the server list automatically?
  ///
  /// In en, this message translates to:
  /// **'Choose a refresh interval or Provider default. Turn on Refresh on startup to check when you open the app. Scheduled refreshes run between connections. On Windows, keep PVPNASS open or minimize it to the tray. On Android, enable background refresh in Subscription schedule to allow updates while the app is closed. With Manual only, refresh from a subscription card or select several subscriptions in the schedule.'**
  String get helpRefreshAnswer;

  /// FAQ question about a backup subscription URL
  ///
  /// In en, this message translates to:
  /// **'How do I add a backup URL for subscription updates?'**
  String get helpFallbackQuestion;

  /// Steps for setting or removing a backup subscription URL
  ///
  /// In en, this message translates to:
  /// **'Open Backup subscription URL on the subscription card and choose Custom URL. Paste a full HTTPS URL with the same host and port. If an update fails temporarily, the app tries this address once. Choose Do not use to remove it. Choose From subscription to let the provider supply a new address on the next update. Backup URLs stay on this device and are excluded from backup files.'**
  String get helpFallbackAnswer;

  /// FAQ question about hidden servers
  ///
  /// In en, this message translates to:
  /// **'Why are some servers hidden by filters?'**
  String get helpFilterQuestion;

  /// How data limits and provider preferences affect the list
  ///
  /// In en, this message translates to:
  /// **'Open Network and data filters and check whether servers with no data left are hidden. The app reads data usage when the subscription refreshes. The provider can disable filtering for its subscription. Filtering keeps your current selection.'**
  String get helpFilterAnswer;

  /// Additional information about network filters on Android
  ///
  /// In en, this message translates to:
  /// **'With network filtering enabled, servers marked only WiFi or only Mobile appear on the corresponding network. Both groups are visible if the network type is unknown.'**
  String get helpFilterPhone;

  /// FAQ question about why does my provider say the app is unsupported
  ///
  /// In en, this message translates to:
  /// **'Why does my provider say the app is unsupported?'**
  String get helpIdentityQuestion;

  /// Offline guidance: Why does my provider say the app is unsupported?
  ///
  /// In en, this message translates to:
  /// **'Some providers check your device identifier (HWID) and client name (User-Agent). For an existing subscription, check those fields on its card and refresh the list. The “For new subscriptions” section sets the initial values. Keep your personal link and HWID private.'**
  String get helpIdentityAnswer;

  /// FAQ question about where can i see the server json
  ///
  /// In en, this message translates to:
  /// **'Where can I see the server JSON?'**
  String get helpJsonQuestion;

  /// Offline guidance: Where can I see the server JSON?
  ///
  /// In en, this message translates to:
  /// **'Tap the info icon in a server row or press and hold the row, then choose View JSON. When both versions are available, compare Original profile JSON and Configuration for Xray. The second shows settings for the next connection. The text may contain access keys.'**
  String get helpJsonAnswer;

  /// FAQ question about how do i bring back a missing server folder
  ///
  /// In en, this message translates to:
  /// **'How do I bring back a missing server folder?'**
  String get helpFoldersQuestion;

  /// Offline guidance: How do I bring back a missing server folder?
  ///
  /// In en, this message translates to:
  /// **'Open Folder visibility and order, enable the folder and check its position. If the servers are still missing, clear the search and check the subscription filter. The default server order is in the subscription refresh settings.'**
  String get helpFoldersAnswer;

  /// FAQ question about why are my routing rules not taking effect
  ///
  /// In en, this message translates to:
  /// **'Why are my routing rules not taking effect?'**
  String get helpPriorityQuestion;

  /// Offline guidance: Why are my routing rules not taking effect?
  ///
  /// In en, this message translates to:
  /// **'When Use rules from JSON is enabled, a provider profile takes priority if available. To try your own selectors, turn off that switch, turn on Enable my rules and reconnect. This may change where your traffic goes.'**
  String get helpPriorityAnswer;

  /// FAQ question about how do i transfer routing rules
  ///
  /// In en, this message translates to:
  /// **'How do I transfer routing rules?'**
  String get helpImportQuestion;

  /// Offline guidance: How do I transfer routing rules?
  ///
  /// In en, this message translates to:
  /// **'Open Import routes and select a JSON file or paste a routing link. Before saving, check which destinations will connect directly, use the proxy or be blocked. Review your site groups under Selectors. Reconnect after changing the rules.'**
  String get helpImportAnswer;

  /// FAQ question about can i change dns while keeping my provider’s routes
  ///
  /// In en, this message translates to:
  /// **'Can I change DNS while keeping my provider’s routes?'**
  String get helpDnsQuestion;

  /// Offline guidance: Can I change DNS while keeping my provider’s routes?
  ///
  /// In en, this message translates to:
  /// **'Leave Use rules from JSON enabled in routing. Turn off Use DNS from JSON in DNS settings. Choose a VPN DNS preset or enter one address per line. Reconnect. Selecting IPv4 or IPv6 for lookups does not block connections using the other address family.'**
  String get helpDnsAnswer;

  /// FAQ question about how do i use the vpn for selected apps only
  ///
  /// In en, this message translates to:
  /// **'How do I use the VPN for selected apps only?'**
  String get helpAppsQuestion;

  /// Offline guidance: How do I use the VPN for selected apps only?
  ///
  /// In en, this message translates to:
  /// **'In a mode with VPN, open VPN apps. Choose Selected only and check the apps you want. To reverse the rule, choose All except selected. Save and reconnect. This setting is unavailable in Proxy only mode.'**
  String get helpAppsAnswer;

  /// FAQ question about how do i reach my home printer while using the vpn
  ///
  /// In en, this message translates to:
  /// **'How do I reach my home printer while using the VPN?'**
  String get helpLanQuestion;

  /// Offline guidance: How do I reach my home printer while using the VPN?
  ///
  /// In en, this message translates to:
  /// **'In a mode with VPN, open Excluded routes. For one device, add just its local IP and reconnect. Exclude local networks covers more addresses. These bypass the VPN and subscription rules. Android’s block on connections without VPN can disable exclusions.'**
  String get helpLanAnswer;

  /// FAQ question about how do i exclude a program from tun
  ///
  /// In en, this message translates to:
  /// **'How do I exclude a program from TUN?'**
  String get helpProcessesQuestion;

  /// Offline guidance: How do I exclude a program from TUN?
  ///
  /// In en, this message translates to:
  /// **'In Bypass TUN, enter the executable names, one per line, and reconnect. Check the exact process name in Windows Task Manager. Excluded programs will be able to access the network directly.'**
  String get helpProcessesAnswer;

  /// FAQ question about how do i add the vpn tile to quick settings
  ///
  /// In en, this message translates to:
  /// **'How do I add the VPN tile to Quick Settings?'**
  String get helpTileQuestion;

  /// Offline guidance: How do I add the VPN tile to Quick Settings?
  ///
  /// In en, this message translates to:
  /// **'Connect successfully from the app first. Open Quick Settings tile and follow the Android prompt. On older versions, use the tile editor in the notification shade. You can hide the server name on the tile. After changing network rules, connect from the app again.'**
  String get helpTileAnswer;

  /// FAQ question about how do i turn off automatic latency tests on my phone
  ///
  /// In en, this message translates to:
  /// **'How do I turn off automatic latency tests on my phone?'**
  String get helpAutoTestQuestion;

  /// Offline guidance: How do I turn off automatic latency tests on my phone?
  ///
  /// In en, this message translates to:
  /// **'Turn off Test latency on startup and Test latency after refresh. These tests use data when enabled. They run while the app is open and the VPN is off. Use the test button to stop a running check.'**
  String get helpAutoTestAnswer;

  /// FAQ question about why does vpn disconnect when the screen locks
  ///
  /// In en, this message translates to:
  /// **'Why does VPN disconnect when the screen locks?'**
  String get helpScreenQuestion;

  /// Offline guidance: Why does VPN disconnect when the screen locks?
  ///
  /// In en, this message translates to:
  /// **'Check Disconnect VPN when the screen locks. Unlocking does not reconnect the VPN. Open System → Background activity to check battery limits, autostart and service status. Keeping the CPU awake lasts up to 10 minutes after connecting and uses more battery.'**
  String get helpScreenAnswer;

  /// FAQ question about how can another device use my phone’s proxy
  ///
  /// In en, this message translates to:
  /// **'How can another device use my phone’s proxy?'**
  String get helpShareQuestion;

  /// Offline guidance: How can another device use my phone’s proxy?
  ///
  /// In en, this message translates to:
  /// **'Choose a mode with a proxy, connect and open Proxy access on the home screen. Use a trusted Wi-Fi network or your phone’s hotspot. Enter the other device’s IPv4 address and allow access for 15 minutes. On that device, enter the displayed address, external port, username and password. Close access when finished.'**
  String get helpShareAnswer;

  /// FAQ question about how can i stop tasker commands
  ///
  /// In en, this message translates to:
  /// **'How can I stop Tasker commands?'**
  String get helpTaskerQuestion;

  /// Offline guidance: How can I stop Tasker commands?
  ///
  /// In en, this message translates to:
  /// **'Open Tasker commands without opening the app and tap Revoke access. Old links will stop working. To resume automation with a new key, copy the new commands into Tasker. Keep command links private because they grant control over your connection.'**
  String get helpTaskerAnswer;

  /// FAQ question about what do the xray memory and connection limits mean
  ///
  /// In en, this message translates to:
  /// **'What do the Xray memory and connection limits mean?'**
  String get helpMemoryQuestion;

  /// Offline guidance: What do the Xray memory and connection limits mean?
  ///
  /// In en, this message translates to:
  /// **'Open Xray memory and connections. The memory limit applies to the core and may be exceeded. A very low value can slow the connection. When the TCP or UDP limit is reached, new connections are rejected until a slot opens. Zero removes a flow limit.'**
  String get helpMemoryAnswer;

  /// FAQ question about how can i keep the connection panel above the server list
  ///
  /// In en, this message translates to:
  /// **'How can I keep the connection panel above the server list?'**
  String get helpPinQuestion;

  /// Offline guidance: How can I keep the connection panel above the server list?
  ///
  /// In en, this message translates to:
  /// **'Turn on Servers on home screen. Then enable Pin connection and subscription so the server list scrolls on its own. On short screens the connection panel may scroll separately.'**
  String get helpPinAnswer;

  /// FAQ question about where can i check the tun service
  ///
  /// In en, this message translates to:
  /// **'Where can I check the TUN service?'**
  String get helpTunQuestion;

  /// Offline guidance: Where can I check the TUN service?
  ///
  /// In en, this message translates to:
  /// **'Disconnect and open Connection. The TUN service row shows its status. If it offers to install or update the service, approve the Windows prompt only for your trusted copy of PVPNASS. Check the service status again afterwards.'**
  String get helpTunAnswer;

  /// FAQ question about how can i use a proxy in one windows program
  ///
  /// In en, this message translates to:
  /// **'How can I use a proxy in one Windows program?'**
  String get helpPortsQuestion;

  /// Offline guidance: How can I use a proxy in one Windows program?
  ///
  /// In en, this message translates to:
  /// **'Choose Local ports. Leave the values at 0 for automatic assignment or set different SOCKS5 and HTTP ports from 1024 to 65535. Connect and open Proxy access on the home screen. In your program, enter 127.0.0.1, the port for the selected protocol and the credentials.'**
  String get helpPortsAnswer;

  /// FAQ question about why does the app open when i sign in to windows
  ///
  /// In en, this message translates to:
  /// **'Why does the app open when I sign in to Windows?'**
  String get helpLaunchQuestion;

  /// Offline guidance: Why does the app open when I sign in to Windows?
  ///
  /// In en, this message translates to:
  /// **'Launch at Windows sign-in opens the app when you sign in. Connect on launch starts the selected connection when the app opens. You can leave the first option on and disable automatic connection.'**
  String get helpLaunchAnswer;

  /// FAQ question about how can i change the theme or reduce visual effects
  ///
  /// In en, this message translates to:
  /// **'How can I change the theme or reduce visual effects?'**
  String get helpThemeQuestion;

  /// Offline guidance: How can I change the theme or reduce visual effects?
  ///
  /// In en, this message translates to:
  /// **'Choose a light, dark or system theme. Open Themes and buttons to customize the appearance. For fewer effects, set Glass effects to Low and turn off Animations. If your background disappears in dark mode, check AMOLED black.'**
  String get helpThemeAnswer;

  /// FAQ question about how do i move subscriptions to another device
  ///
  /// In en, this message translates to:
  /// **'How do I move subscriptions to another device?'**
  String get helpBackupQuestion;

  /// Offline guidance: How do I move subscriptions to another device?
  ///
  /// In en, this message translates to:
  /// **'Under Encrypted backup, select Create backup and set a password. Keep the password separate from the file. On the other device, select Restore, choose the file and enter the password. Review the contents before replacing local data. The standard JSON from Transfer settings does not include subscriptions.'**
  String get helpBackupAnswer;

  /// FAQ question about will resetting settings remove my subscriptions
  ///
  /// In en, this message translates to:
  /// **'Will resetting settings remove my subscriptions?'**
  String get helpResetQuestion;

  /// Offline guidance: Will resetting settings remove my subscriptions?
  ///
  /// In en, this message translates to:
  /// **'Reset settings restores the default connection and appearance preferences. It keeps subscriptions, favorites, folders, rules and saved themes. It clears latency results, backup subscription URLs and saved proxy passwords. Review the changes before confirming.'**
  String get helpResetAnswer;

  /// FAQ question about why do session statistics differ from subscription usage
  ///
  /// In en, this message translates to:
  /// **'Why do session statistics differ from subscription usage?'**
  String get helpStatsQuestion;

  /// Offline guidance: Why do session statistics differ from subscription usage?
  ///
  /// In en, this message translates to:
  /// **'Go back to About and open Session statistics. It shows speeds and totals for the current connection. Tap the graph to inspect a point in time. The graph clears when you disconnect. Your provider reports overall subscription usage.'**
  String get helpStatsAnswer;

  /// FAQ question about how do i save the log or stop recording
  ///
  /// In en, this message translates to:
  /// **'How do I save the log or stop recording?'**
  String get helpLogsQuestion;

  /// Offline guidance: How do I save the log or stop recording?
  ///
  /// In en, this message translates to:
  /// **'In About, open Application log. For connection events only, open Tunnel log. Search for part of a message. Review the report before saving it. In the shared log settings, select how long to keep entries or turn recording off. To remove existing entries, tap the trash icon and confirm.'**
  String get helpLogsAnswer;

  /// FAQ question about where do i check for app updates
  ///
  /// In en, this message translates to:
  /// **'Where do I check for app updates?'**
  String get helpReleaseQuestion;

  /// Offline guidance: Where do I check for app updates?
  ///
  /// In en, this message translates to:
  /// **'Open App updates and select Check for updates. This check needs internet access. Turn off Get beta versions to see stable releases only. Refresh your server list separately on the subscription card.'**
  String get helpReleaseAnswer;

  /// FAQ question on seasonal decorations
  ///
  /// In en, this message translates to:
  /// **'How can I choose seasonal and holiday decorations?'**
  String get helpSeasonsQuestion;

  /// How to preview and select seasonal decorations
  ///
  /// In en, this message translates to:
  /// **'Open Seasons and holidays. Automatic follows the local date. Use Choose holidays to keep selected events or seasons only. Tap a card to preview it. Use My choice to keep one style or Off to hide decorations. Tap Apply to save.'**
  String get helpSeasonsAnswer;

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

  /// Android settings. Excluded routes
  ///
  /// In en, this message translates to:
  /// **'Excluded routes'**
  String get nativeRoutes;

  /// Android settings. Exclude local networks
  ///
  /// In en, this message translates to:
  /// **'Exclude local networks'**
  String get nativeLan;

  /// Android settings. Private IPv4 networks and local IPv6 addresses connect directly. Internal VPN and DNS addresses stay in the tunnel.
  ///
  /// In en, this message translates to:
  /// **'Private IPv4 networks and local IPv6 addresses connect directly. Internal VPN and DNS addresses stay in the tunnel.'**
  String get nativeLanHint;

  /// Android settings. Enter one IP or subnet per line, up to 32 lines. For example, 192.168.1.0/24 or 2001:db8::/32.
  ///
  /// In en, this message translates to:
  /// **'Enter one IP or subnet per line, up to 32 lines. For example, 192.168.1.0/24 or 2001:db8::/32.'**
  String get nativeRouteHint;

  /// Android settings. Check line {line}. Enter an IP or network address with a /8 or longer prefix. VPN service addresses cannot be excluded.
  ///
  /// In en, this message translates to:
  /// **'Check line {line}. Enter an IP or network address with a /8 or longer prefix. VPN service addresses cannot be excluded.'**
  String nativeRouteError(int line);

  /// Android settings. Use up to 32 addresses or subnets.
  ///
  /// In en, this message translates to:
  /// **'Use up to 32 addresses or subnets.'**
  String get nativeRouteLimit;

  /// Android settings. This Android version cannot apply this many routes. Reduce the number of exclusions.
  ///
  /// In en, this message translates to:
  /// **'This Android version cannot apply this many routes. Reduce the number of exclusions.'**
  String get nativeLegacyRoutes;

  /// Android settings. Route exclusions and VPN lockdown.
  ///
  /// In en, this message translates to:
  /// **'Excluded addresses bypass the VPN and subscription rules. PVPNASS disables exclusions when Android blocks connections without a VPN.'**
  String get nativeRouteWarning;

  /// Android settings. Additional routes · {count}
  ///
  /// In en, this message translates to:
  /// **'Additional routes · {count}'**
  String nativeRouteCount(int count);

  /// Android settings. Available on Android 10 or later, where the app can check VPN lockdown.
  ///
  /// In en, this message translates to:
  /// **'Available on Android 10 or later, where the app can check VPN lockdown.'**
  String get nativeAndroid10;

  /// Android settings. Xray memory and connections
  ///
  /// In en, this message translates to:
  /// **'Xray memory and connections'**
  String get nativeMemory;

  /// Android settings. Memory limit
  ///
  /// In en, this message translates to:
  /// **'Memory limit'**
  String get nativeMemoryDesc;

  /// Android settings. Xray aims to stay within this amount and may exceed it. The limit excludes the app interface. Lower values can slow connections by making memory collection more frequent.
  ///
  /// In en, this message translates to:
  /// **'Xray aims to stay within this amount and may exceed it. The limit excludes the app interface. Lower values can slow connections by making memory collection more frequent.'**
  String get nativeMemoryHint;

  /// Android settings. {size} MiB
  ///
  /// In en, this message translates to:
  /// **'{size} MiB'**
  String nativeMiB(int size);

  /// Android settings. MiB/s
  ///
  /// In en, this message translates to:
  /// **'MiB/s'**
  String get nativeMiBRate;

  /// Android settings. GiB/s
  ///
  /// In en, this message translates to:
  /// **'GiB/s'**
  String get nativeGiBRate;

  /// Android settings. No limit
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get nativeNoLimit;

  /// Android settings. TCP streams
  ///
  /// In en, this message translates to:
  /// **'TCP streams'**
  String get nativeTcp;

  /// Android settings. UDP flows
  ///
  /// In en, this message translates to:
  /// **'UDP flows'**
  String get nativeUdp;

  /// Android settings. Enter 1 to 65,535 or zero for no limit. New connections are rejected while the limit is reached.
  ///
  /// In en, this message translates to:
  /// **'Enter 1 to 65,535 or zero for no limit. New connections are rejected while the limit is reached.'**
  String get nativeFlowsHint;

  /// Android settings. Enter a whole number from 0 to 65,535.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 0 to 65,535.'**
  String get nativeFlowError;

  /// Android settings. Current · {memory} MiB · TCP {tcp} · UDP {udp}
  ///
  /// In en, this message translates to:
  /// **'Current · {memory} MiB · TCP {tcp} · UDP {udp}'**
  String nativeStats(int memory, int tcp, int udp);

  /// Android settings. Keep the CPU awake
  ///
  /// In en, this message translates to:
  /// **'Keep the CPU awake for up to 10 minutes'**
  String get nativeWake;

  /// Android settings. Disconnect VPN when the screen locks
  ///
  /// In en, this message translates to:
  /// **'Disconnect VPN when the screen locks'**
  String get nativeScreenStop;

  /// Android settings. Bounded wake lock warning.
  ///
  /// In en, this message translates to:
  /// **'The CPU can stay awake with the screen off for the first 10 minutes after connecting. This uses more battery, and Android limits still apply.'**
  String get nativeWakeHint;

  /// Android settings. After the screen locks, apps may connect without a VPN. Unlocking the screen does not reconnect automatically. Android Always-on VPN takes precedence.
  ///
  /// In en, this message translates to:
  /// **'After the screen locks, apps may connect without a VPN. Unlocking the screen does not reconnect automatically. Android Always-on VPN takes precedence.'**
  String get nativeScreenWarning;

  /// Android settings. Turning this on will turn off “{other}”.
  ///
  /// In en, this message translates to:
  /// **'Turning this on will turn off “{other}”.'**
  String nativeExclusive(String other);

  /// Android settings. Changes take effect on the next connection.
  ///
  /// In en, this message translates to:
  /// **'Changes take effect on the next connection.'**
  String get nativeApplyNext;

  /// Android settings. Enable
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get nativeConfirm;

  /// Android settings. Quick Settings tile
  ///
  /// In en, this message translates to:
  /// **'Quick Settings tile'**
  String get nativeQuickTile;

  /// Android settings. Add tile to Quick Settings
  ///
  /// In en, this message translates to:
  /// **'Add tile to Quick Settings'**
  String get nativeTileAdd;

  /// Android settings. Open Android Quick Settings, tap Edit and drag PVPNASS to the active area.
  ///
  /// In en, this message translates to:
  /// **'Open Android Quick Settings, tap Edit and drag PVPNASS to the active area.'**
  String get nativeTileManual;

  /// Android settings. PVPNASS tile added.
  ///
  /// In en, this message translates to:
  /// **'PVPNASS tile added.'**
  String get nativeTileDone;

  /// Android settings. PVPNASS tile is already available.
  ///
  /// In en, this message translates to:
  /// **'PVPNASS tile is already available.'**
  String get nativeTileExists;

  /// Android settings. Show server and status on the tile
  ///
  /// In en, this message translates to:
  /// **'Show server and status on the tile'**
  String get nativeTileDetails;

  /// Android settings. Turn this off to display only the app name on the tile.
  ///
  /// In en, this message translates to:
  /// **'Turn this off to display only the app name on the tile.'**
  String get nativeTilePrivacy;

  /// Android settings. Total speed on the notification icon
  ///
  /// In en, this message translates to:
  /// **'Total speed on the notification icon'**
  String get nativeSpeedIcon;

  /// Android settings. {host} SOCKS5 port · {socks}
  ///
  /// In en, this message translates to:
  /// **'{host}\nSOCKS5 port · {socks}'**
  String nativeSingleEndpoint(String host, int socks);

  /// Android settings. Phone hotspot
  ///
  /// In en, this message translates to:
  /// **'Phone hotspot'**
  String get nativeHotspot;

  /// Android settings. Enable a password-protected Android hotspot and connect the other device. Find its gateway and IPv4 address in its Wi-Fi settings.
  ///
  /// In en, this message translates to:
  /// **'Enable a password-protected Android hotspot and connect the other device. Find its gateway and IPv4 address in its Wi-Fi settings.'**
  String get nativeHotspotHint;

  /// Android settings. Gateway address on the other device
  ///
  /// In en, this message translates to:
  /// **'Gateway address on the other device'**
  String get nativeGateway;

  /// Android settings. Check the hotspot, gateway address and internet connection on this phone. Access stays off if Android cannot verify the hotspot interface.
  ///
  /// In en, this message translates to:
  /// **'Check the hotspot, gateway address and internet connection on this phone. Access stays off if Android cannot verify the hotspot interface.'**
  String get nativeHotspotError;

  /// Android settings. Time left · {time}
  ///
  /// In en, this message translates to:
  /// **'Time left · {time}'**
  String nativeShareTime(String time);

  /// Android settings. Share with another device
  ///
  /// In en, this message translates to:
  /// **'Share with another device'**
  String get nativeShareKind;

  /// Android Tasker · title
  ///
  /// In en, this message translates to:
  /// **'Tasker commands without opening the app'**
  String get nativeAutomation;

  /// Android Tasker · hint
  ///
  /// In en, this message translates to:
  /// **'Start or stop the last successful VPN connection without a prompt.'**
  String get nativeAutomationHint;

  /// Android Tasker · allow
  ///
  /// In en, this message translates to:
  /// **'Allow Tasker commands'**
  String get nativeAutomationAllow;

  /// Android Tasker · warning
  ///
  /// In en, this message translates to:
  /// **'Each link contains a secret token. Anyone with the link can run that command on your phone. Never share links. The clipboard and Android or Tasker logs may retain them.'**
  String get nativeAutomationWarning;

  /// Android Tasker · requirements
  ///
  /// In en, this message translates to:
  /// **'Connect to the VPN in the app first and allow notifications. Commands require an unlocked phone. Always-on VPN and VPN lockdown prevent stopping. Android may restrict background launches.'**
  String get nativeAutomationRequirements;

  /// Android Tasker · how
  ///
  /// In en, this message translates to:
  /// **'In Tasker choose Send Intent. Set Action to android.intent.action.VIEW, Package to online.pvpnass.client and Target to Activity. Tap a command below, paste its link into Data and clear the clipboard.'**
  String get nativeAutomationHow;

  /// Android Tasker · start
  ///
  /// In en, this message translates to:
  /// **'Start VPN'**
  String get nativeAutomationStart;

  /// Android Tasker · stop
  ///
  /// In en, this message translates to:
  /// **'Stop VPN'**
  String get nativeAutomationStop;

  /// Android Tasker · toggle
  ///
  /// In en, this message translates to:
  /// **'Toggle VPN'**
  String get nativeAutomationToggle;

  /// Android Tasker · rotate
  ///
  /// In en, this message translates to:
  /// **'Replace key'**
  String get nativeAutomationRotate;

  /// Android Tasker · rotate hint
  ///
  /// In en, this message translates to:
  /// **'All existing links will stop working. Copy the new commands into Tasker.'**
  String get nativeAutomationRotateHint;

  /// Android Tasker · revoke
  ///
  /// In en, this message translates to:
  /// **'Revoke access'**
  String get nativeAutomationRevoke;

  /// Android Tasker · revoked
  ///
  /// In en, this message translates to:
  /// **'Access revoked. Existing links no longer work.'**
  String get nativeAutomationRevoked;

  /// Android Tasker · rotated
  ///
  /// In en, this message translates to:
  /// **'Key replaced. Update your Tasker links.'**
  String get nativeAutomationRotated;

  /// Android Tasker · error
  ///
  /// In en, this message translates to:
  /// **'Action failed. Check access to the keystore and clipboard.'**
  String get nativeAutomationError;

  /// Android Tasker access in proxy-only mode
  ///
  /// In en, this message translates to:
  /// **'Choose VPN or VPN with proxy to enable Tasker commands. You can still revoke existing access here.'**
  String get nativeAutomationVpnOnly;

  /// Android direct subscription download switch
  ///
  /// In en, this message translates to:
  /// **'OkHttp 4.12.1 compatibility mode'**
  String get okHttpLabel;

  /// Scope of the optional OkHttp adapter
  ///
  /// In en, this message translates to:
  /// **'Use HTTP/1.1 only for direct subscription downloads. When the VPN is on, the active profile controls routing.'**
  String get okHttpHint;

  /// Android SOCKS port toggle
  ///
  /// In en, this message translates to:
  /// **'Enable SOCKS5 port'**
  String get nativeSocksEnabled;

  /// Port conflict in proxy or combined mode
  ///
  /// In en, this message translates to:
  /// **'Keep at least one proxy port enabled.'**
  String get nativeKeepPort;

  /// Xray mixed SOCKS and HTTP listener
  ///
  /// In en, this message translates to:
  /// **'The SOCKS5 port also accepts HTTP with the same password. Use the separate HTTP port for a different password.'**
  String get nativeMixedPort;

  /// Android local proxy account preferences
  ///
  /// In en, this message translates to:
  /// **'Separate credentials for each port'**
  String get nativeSeparateProxy;

  /// Automatic and custom credentials
  ///
  /// In en, this message translates to:
  /// **'Choose which ports need custom credentials. Other passwords are generated automatically. A password is always required.'**
  String get nativeSeparateProxyHint;

  /// Choose a custom login for the SOCKS port
  ///
  /// In en, this message translates to:
  /// **'Custom SOCKS5 credentials'**
  String get nativeSocksManual;

  /// Choose a custom login for the HTTP port
  ///
  /// In en, this message translates to:
  /// **'Custom HTTP credentials'**
  String get nativeHttpManual;

  /// Confirm switching back to a shared random account
  ///
  /// In en, this message translates to:
  /// **'Saved credentials for both ports will be removed. A new shared username and password will be generated automatically each time you connect.'**
  String get nativeCommonProxyReset;

  /// Only the HTTP port is enabled
  ///
  /// In en, this message translates to:
  /// **'{host}\nHTTP port · {http}'**
  String nativeHttpEndpoint(String host, int http);

  /// Android launcher widget action
  ///
  /// In en, this message translates to:
  /// **'Add widget to home screen'**
  String get nativePinWidget;

  /// Android pin widget confirmation
  ///
  /// In en, this message translates to:
  /// **'Android will ask you to confirm. The widget shows the last known status and opens the app without connecting.'**
  String get nativeWidgetRequest;

  /// Fallback for launchers without widget pinning
  ///
  /// In en, this message translates to:
  /// **'Press and hold an empty spot on the home screen and select Widgets → PVPNASS.'**
  String get nativeWidgetManual;

  /// Server list network and usage filter. Network and data filters
  ///
  /// In en, this message translates to:
  /// **'Network and data filters'**
  String get networkFilterLabel;

  /// Server list network and usage filter. Show all servers
  ///
  /// In en, this message translates to:
  /// **'Show all servers'**
  String get networkFilterOff;

  /// Server list network and usage filter. Match the current network
  ///
  /// In en, this message translates to:
  /// **'Match the current network'**
  String get networkFilterNetwork;

  /// Server list network and usage filter. Servers marked only WiFi or only Mobile in a name or tag are shown on matching networks. If the network is unknown, both remain visible.
  ///
  /// In en, this message translates to:
  /// **'In a name or tag, only WiFi includes Wi-Fi and Ethernet, and only Mobile means mobile data. If the network type is unknown, both remain visible.'**
  String get networkFilterNetworkHint;

  /// Server list network and usage filter. Hide servers with no data left
  ///
  /// In en, this message translates to:
  /// **'Hide servers with no data left'**
  String get networkFilterQuota;

  /// Server list network and usage filter. Remaining data
  ///
  /// In en, this message translates to:
  /// **'Remaining data'**
  String get networkFilterQuotaShort;

  /// Server list network and usage filter. Uses the subscription’s data allowance at the last update. Unlimited plans and servers without usage data stay visible.
  ///
  /// In en, this message translates to:
  /// **'Uses the subscription’s data allowance at the last update. Unlimited plans and servers without usage data stay visible.'**
  String get networkFilterQuotaHint;

  /// Server list network and usage filter. Filters only affect the list. Your selection and connection stay the same.
  ///
  /// In en, this message translates to:
  /// **'Filters only affect the list. Your selection and connection stay the same.'**
  String get networkFilterSelection;

  /// Server list network and usage filter. Wi-Fi
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get networkFilterWifi;

  /// Server list network and usage filter. Mobile data
  ///
  /// In en, this message translates to:
  /// **'Mobile data'**
  String get networkFilterMobile;

  /// Server list network and usage filter. Ethernet
  ///
  /// In en, this message translates to:
  /// **'Ethernet'**
  String get networkFilterEthernet;

  /// Server list network and usage filter. Unknown network type
  ///
  /// In en, this message translates to:
  /// **'Unknown network type'**
  String get networkFilterUnknown;

  /// Server list network and usage filter. Metered
  ///
  /// In en, this message translates to:
  /// **'Metered'**
  String get networkFilterMetered;

  /// Server list network and usage filter. Unmetered in Android
  ///
  /// In en, this message translates to:
  /// **'Unmetered in Android'**
  String get networkFilterUnmetered;

  /// Server list network and usage filter. The selected server is marked only WiFi. It may not work on this network.
  ///
  /// In en, this message translates to:
  /// **'The selected server is marked only WiFi. It may not work on this network.'**
  String get networkFilterWifiWarning;

  /// Server list network and usage filter. The selected server is marked only Mobile. It may not work on this network.
  ///
  /// In en, this message translates to:
  /// **'The selected server is marked only Mobile. It may not work on this network.'**
  String get networkFilterMobileWarning;

  /// Server list network and usage filter. The provider reports no remaining data for the selected server’s subscription.
  ///
  /// In en, this message translates to:
  /// **'The provider reports no remaining data for the selected server’s subscription.'**
  String get networkFilterQuotaWarning;

  /// Server list network and usage filter. Filtering paused
  ///
  /// In en, this message translates to:
  /// **'Filtering paused'**
  String get networkFilterPaused;

  /// Server list network and usage filter. Hidden by filters · {count}
  ///
  /// In en, this message translates to:
  /// **'Hidden by filters · {count}'**
  String networkFilterHidden(int count);

  /// Server list network and usage filter. Selected server hidden by filters
  ///
  /// In en, this message translates to:
  /// **'Selected server hidden by filters'**
  String get networkFilterSelected;

  /// Server list network and usage filter. Resume filtering
  ///
  /// In en, this message translates to:
  /// **'Resume filtering'**
  String get networkFilterResume;

  /// Server list network and usage filter. Show all servers
  ///
  /// In en, this message translates to:
  /// **'Show all servers'**
  String get networkFilterShowAll;

  /// Android live outbound counters
  ///
  /// In en, this message translates to:
  /// **'Active outbounds'**
  String get nativeActiveOutbounds;

  /// What the active outbounds preference displays
  ///
  /// In en, this message translates to:
  /// **'Show each outbound’s position in the JSON and its open stream count. Several outbounds may be active at once.'**
  String get nativeActiveOutboundsHint;

  /// No open streams through a proxy
  ///
  /// In en, this message translates to:
  /// **'No active proxy streams'**
  String get nativeNoOutbounds;

  /// Outbound index and active stream count
  ///
  /// In en, this message translates to:
  /// **'Outbound {index} · streams {count}'**
  String nativeOutboundCount(int index, int count);

  /// Number of additional active outbounds
  ///
  /// In en, this message translates to:
  /// **'More outbounds · {count}'**
  String nativeOutboundMore(int count);

  /// Current button state is missing a custom sticker
  ///
  /// In en, this message translates to:
  /// **'No sticker selected'**
  String get nativeStickerEmpty;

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

  /// Inherit the recommended server sort when no user preference is set
  ///
  /// In en, this message translates to:
  /// **'Use the provider’s recommendation'**
  String get sortRecommended;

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

  /// The server on screen no longer matches the stored profile.
  ///
  /// In en, this message translates to:
  /// **'The server list changed. Select a server again.'**
  String get serverListChanged;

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
  /// **'Use subscription JSON routes first. Choose the DNS source separately. Without JSON or when turned off, server parameters and app rules apply.'**
  String get routingHint;

  /// Topics on the connection screen
  ///
  /// In en, this message translates to:
  /// **'Startup and server switching'**
  String get connectionSummary;

  /// Selected server has a full JSON profile
  ///
  /// In en, this message translates to:
  /// **'This server has a JSON profile. Xray will use its routes on the next connection. DNS can be set independently in DNS settings. Turn this off to use app routing.'**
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
  /// **'Each subscription has its own update interval, HWID, User-Agent, latency, DNS and home screen options.'**
  String get providerSettingsHint;

  /// Multiplex TCP streams
  ///
  /// In en, this message translates to:
  /// **'Multiplex streams (Mux)'**
  String get muxLabel;

  /// Compatibility limits for TCP multiplexing and how to disable it
  ///
  /// In en, this message translates to:
  /// **'Shares one connection between multiple streams. TCP only by default. Requires server support. Applies to regular VMess and VLESS TCP links without Vision, REALITY or masks. JSON profiles and probes are unchanged. If downloads slow down, disable Mux and reconnect.'**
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
  /// **'PVPNASS will verify SHA-256, the APK signature and compatibility. After downloading, you can install the update or defer it.'**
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

  /// Title for an unreadable encrypted subscription response.
  ///
  /// In en, this message translates to:
  /// **'Your provider sent an encrypted subscription'**
  String get failSubEncryptedTitle;

  /// A subscription request must stay in the same VPN session.
  ///
  /// In en, this message translates to:
  /// **'The subscription route changed or is unavailable'**
  String get failSubRouteTitle;

  /// A redirect copied subscription access data to another origin.
  ///
  /// In en, this message translates to:
  /// **'Unsafe subscription redirect'**
  String get failSubRedirectTitle;

  /// How to obtain a safe subscription URL.
  ///
  /// In en, this message translates to:
  /// **'The redirect would share your link or password with another site. Ask your provider for a direct link.'**
  String get failSubRedirectAction;

  /// A refresh would replace an active endpoint or its routing.
  ///
  /// In en, this message translates to:
  /// **'The update affects the active connection'**
  String get failSubActiveTitle;

  /// How to apply a replacement after stopping the VPN.
  ///
  /// In en, this message translates to:
  /// **'Your current profile is safe. Disconnect the VPN when ready and refresh the subscription again.'**
  String get failSubActiveAction;

  /// How to retry a subscription request after a route change.
  ///
  /// In en, this message translates to:
  /// **'Wait for the VPN to finish switching, then try again. An active profile requires a public HTTPS link.'**
  String get failSubRouteAction;

  /// How to obtain a readable subscription.
  ///
  /// In en, this message translates to:
  /// **'Ask your provider for a standard Xray link or an unencrypted JSON profile.'**
  String get failSubEncryptedAction;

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

  /// Known unsupported protocol names, drawn only from a fixed list.
  ///
  /// In en, this message translates to:
  /// **'This version of Xray does not support {names}. Ask your provider for a link using a supported protocol.'**
  String importUnsupportedSchemes(String names);

  /// Hysteria 1 links cannot be converted to Hysteria 2.
  ///
  /// In en, this message translates to:
  /// **'Hysteria 2 requires a separate link from your provider.'**
  String get importUnsupportedHysteria;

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

  /// Version of the Linux tunnel IPC protocol.
  ///
  /// In en, this message translates to:
  /// **'TUN helper protocol'**
  String get linuxHelperProtocol;

  /// Open-source licenses on Linux.
  ///
  /// In en, this message translates to:
  /// **'App and helper · GPL-3.0-or-later / Xray · MPL-2.0'**
  String get linuxLicensesSummary;

  /// How Linux obtains network privileges for a connection.
  ///
  /// In en, this message translates to:
  /// **'The system tunnel covers IPv4 and IPv6. Confirm the request from polkit to allow the helper to set up routes and DNS.'**
  String get linuxTunnelInfo;

  /// Hold Linux routes after the last automatic restart fails.
  ///
  /// In en, this message translates to:
  /// **'Block traffic if the core stops'**
  String get linuxProtectOnCrash;

  /// Scope of protection while the Linux helper is alive.
  ///
  /// In en, this message translates to:
  /// **'If Xray cannot restart, traffic stays blocked until you disconnect. Closing the app ends this protection.'**
  String get linuxProtectHint;

  /// Linux desktop autostart switch.
  ///
  /// In en, this message translates to:
  /// **'Open at sign-in'**
  String get linuxLaunch;

  /// The user may launch the desktop app without starting VPN.
  ///
  /// In en, this message translates to:
  /// **'PVPNASS opens when you sign in. Use the separate auto-connect switch to start a tunnel.'**
  String get linuxLaunchHint;

  /// Linux tray and exit behavior.
  ///
  /// In en, this message translates to:
  /// **'Hiding the window keeps the tunnel running. Reopen PVPNASS from the tray or app menu. Closing the window or choosing Quit disconnects.'**
  String get linuxTrayHint;

  /// Fallback where StatusNotifier is absent.
  ///
  /// In en, this message translates to:
  /// **'No system tray detected. Minimize to the taskbar and reopen from the app menu. Closing the window disconnects.'**
  String get linuxNoTray;

  /// Why process-based exclusions are unavailable in a restricted Linux core.
  ///
  /// In en, this message translates to:
  /// **'Rules by app need access to other processes. Use site and IP rules instead.'**
  String get linuxPerAppInfo;

  /// Linux DNS bootstrap constraints.
  ///
  /// In en, this message translates to:
  /// **'Set DNS using IP addresses, including in HTTPS URLs. This avoids sending lookups back into the tunnel.'**
  String get linuxDnsInfo;

  /// Required Linux helper or pkexec is missing.
  ///
  /// In en, this message translates to:
  /// **'TUN helper not found. Reinstall the PVPNASS package and polkit.'**
  String get linuxMissing;

  /// Polkit permission denied or dialog cancelled.
  ///
  /// In en, this message translates to:
  /// **'Network permission was not granted. Check the polkit prompt and retry.'**
  String get linuxDenied;

  /// Linux conflict, without changing another VPN.
  ///
  /// In en, this message translates to:
  /// **'A tunnel or network rule conflicts with this session. Check other VPNs before retrying.'**
  String get linuxBusy;

  /// Linux TUN missing or cannot be reserved.
  ///
  /// In en, this message translates to:
  /// **'TUN is unavailable. Check access to /dev/net/tun.'**
  String get linuxNoTun;

  /// Linux cannot take DNS ownership safely.
  ///
  /// In en, this message translates to:
  /// **'Cannot set up DNS. Check systemd-resolved and the profile DNS settings.'**
  String get linuxNoDns;

  /// No positive Linux cleanup acknowledgement.
  ///
  /// In en, this message translates to:
  /// **'The tunnel may still be active. Check routes and DNS before reconnecting.'**
  String get linuxCleanupFailed;

  /// Profile rejected on Linux.
  ///
  /// In en, this message translates to:
  /// **'Some profile rules cannot be applied. Check the DNS and per-app rules or choose a different server.'**
  String get linuxUnsupported;

  /// Underlying network route has disappeared while the Linux tunnel remains reserved.
  ///
  /// In en, this message translates to:
  /// **'No network. Waiting for the connection to return…'**
  String get linuxWaiting;

  /// Linux helper reports an in-place core restart.
  ///
  /// In en, this message translates to:
  /// **'Restarting the VPN core…'**
  String get linuxRecovering;

  /// Linux tunnel remains reserved after failed restart.
  ///
  /// In en, this message translates to:
  /// **'Traffic blocked after a failure. Disconnect to release the tunnel.'**
  String get linuxBlocked;

  /// FAQ heading for Linux connection and permissions.
  ///
  /// In en, this message translates to:
  /// **'How do I enable the system tunnel?'**
  String get linuxHelpTunnel;

  /// FAQ heading for Linux tray and exit.
  ///
  /// In en, this message translates to:
  /// **'What happens when I close the window?'**
  String get linuxHelpWindow;

  /// FAQ heading for Linux rules.
  ///
  /// In en, this message translates to:
  /// **'Which rules can I use?'**
  String get linuxHelpRouting;

  /// Explains the Linux live switch in the same TUN session.
  ///
  /// In en, this message translates to:
  /// **'The VPN tunnel stays open while servers switch. Connections may pause briefly.'**
  String get linuxSwitchHint;

  /// Help for confirmation of a server change in Linux.
  ///
  /// In en, this message translates to:
  /// **'Ask before switching servers. The VPN tunnel stays open while the new server starts.'**
  String get linuxConfirmSwitch;

  /// Help for restoring the previous Linux server without releasing the tunnel.
  ///
  /// In en, this message translates to:
  /// **'If the new server cannot start, try the previous one once. If neither server is running, traffic stays blocked until you disconnect.'**
  String get linuxRestoreSwitch;

  /// Shown while the active Linux server is uncertain after an IPC timeout.
  ///
  /// In en, this message translates to:
  /// **'The helper did not confirm the switch. Disconnect before trying again.'**
  String get linuxSwitchUnconfirmed;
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
