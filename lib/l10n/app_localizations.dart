import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
    Locale('es'),
    Locale('pt'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Peteca'**
  String get appTitle;

  /// No description provided for @betaRibbon.
  ///
  /// In en, this message translates to:
  /// **'BETA · Peteca is still in development. Things may change or break.'**
  String get betaRibbon;

  /// No description provided for @betaShort.
  ///
  /// In en, this message translates to:
  /// **'BETA · in development'**
  String get betaShort;

  /// No description provided for @closedBetaTitle.
  ///
  /// In en, this message translates to:
  /// **'Peteca is in closed beta'**
  String get closedBetaTitle;

  /// No description provided for @closedBetaBody.
  ///
  /// In en, this message translates to:
  /// **'We\'re testing it with a small group before opening it to everyone. Come back soon!'**
  String get closedBetaBody;

  /// No description provided for @navSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get navSend;

  /// No description provided for @navReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive'**
  String get navReceive;

  /// No description provided for @navDropmail.
  ///
  /// In en, this message translates to:
  /// **'Dropmail'**
  String get navDropmail;

  /// No description provided for @navMyDrops.
  ///
  /// In en, this message translates to:
  /// **'My drops'**
  String get navMyDrops;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @signedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as'**
  String get signedInAs;

  /// No description provided for @tierDev.
  ///
  /// In en, this message translates to:
  /// **'Dev'**
  String get tierDev;

  /// No description provided for @tierFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get tierFree;

  /// No description provided for @tierPremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get tierPremium;

  /// No description provided for @accountWithTier.
  ///
  /// In en, this message translates to:
  /// **'Account · {tier}'**
  String accountWithTier(String tier);

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @codeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get codeCopied;

  /// No description provided for @linkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get linkCopied;

  /// No description provided for @textCopied.
  ///
  /// In en, this message translates to:
  /// **'Text copied'**
  String get textCopied;

  /// No description provided for @expired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get expired;

  /// No description provided for @expiresIn.
  ///
  /// In en, this message translates to:
  /// **'Expires in {time}'**
  String expiresIn(String time);

  /// No description provided for @timeLeft.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String timeLeft(String time);

  /// No description provided for @ending.
  ///
  /// In en, this message translates to:
  /// **'ending…'**
  String get ending;

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String durationMinutes(int count);

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{count} hours}}'**
  String durationHours(int count);

  /// No description provided for @durationDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String durationDays(int count);

  /// No description provided for @fileCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file} other{{count} files}}'**
  String fileCount(int count);

  /// No description provided for @aTextNote.
  ///
  /// In en, this message translates to:
  /// **'a text note'**
  String get aTextNote;

  /// No description provided for @joinAnd.
  ///
  /// In en, this message translates to:
  /// **'{a} and {b}'**
  String joinAnd(String a, String b);

  /// No description provided for @contentText.
  ///
  /// In en, this message translates to:
  /// **'text'**
  String get contentText;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Firebase is not configured'**
  String get setupTitle;

  /// No description provided for @setupBody.
  ///
  /// In en, this message translates to:
  /// **'Copy config/firebase.env.example.json to config/firebase.env.json, fill in your project values, and run:'**
  String get setupBody;

  /// No description provided for @authWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get authWelcomeBack;

  /// No description provided for @authCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get authCreateTitle;

  /// No description provided for @authSignInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to send and receive between your devices.'**
  String get authSignInSubtitle;

  /// No description provided for @authSignUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One account for all your devices.'**
  String get authSignUpSubtitle;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get invalidEmail;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get passwordTooShort;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get haveAccount;

  /// No description provided for @tryWithoutAccount.
  ///
  /// In en, this message translates to:
  /// **'Try without an account'**
  String get tryWithoutAccount;

  /// No description provided for @tryWithoutAccountHint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 free send, no sign-up} other{{count} free sends, no sign-up}}'**
  String tryWithoutAccountHint(int count);

  /// No description provided for @trialBanner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Your free tries are used up} =1{Trial: 1 free send left} other{Trial: {count} free sends left}}'**
  String trialBanner(int count);

  /// No description provided for @trialAccount.
  ///
  /// In en, this message translates to:
  /// **'Trying Peteca, no account'**
  String get trialAccount;

  /// No description provided for @trialLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave the trial'**
  String get trialLeave;

  /// No description provided for @trialUsedUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Your free tries are used up'**
  String get trialUsedUpTitle;

  /// No description provided for @trialUsedUpBody.
  ///
  /// In en, this message translates to:
  /// **'Create a free account to keep sending. What you sent stays with it, and Premium is one tap away.'**
  String get trialUsedUpBody;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @errTrialNeedsAccount.
  ///
  /// In en, this message translates to:
  /// **'Public links and Nearby need an account.'**
  String get errTrialNeedsAccount;

  /// No description provided for @premiumNeedsAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account to buy Premium.'**
  String get premiumNeedsAccount;

  /// No description provided for @newHere.
  ///
  /// In en, this message translates to:
  /// **'New here? Create an account'**
  String get newHere;

  /// No description provided for @resetEnterEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter your email first, then tap \"Forgot password?\".'**
  String get resetEnterEmail;

  /// No description provided for @resetSent.
  ///
  /// In en, this message translates to:
  /// **'Password reset email sent to {email}'**
  String resetSent(String email);

  /// No description provided for @heroTitle.
  ///
  /// In en, this message translates to:
  /// **'Move files between\nyour devices in seconds.'**
  String get heroTitle;

  /// No description provided for @heroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Drop a file, get a code. Open it anywhere. Then it burns.'**
  String get heroSubtitle;

  /// No description provided for @featureCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Code, link or QR'**
  String get featureCodeTitle;

  /// No description provided for @featureCodeBody.
  ///
  /// In en, this message translates to:
  /// **'Pick it up on any device, no cables.'**
  String get featureCodeBody;

  /// No description provided for @featureNearbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get featureNearbyTitle;

  /// No description provided for @featureNearbyBody.
  ///
  /// In en, this message translates to:
  /// **'Find devices around you over Bluetooth, confirm with a code.'**
  String get featureNearbyBody;

  /// No description provided for @featureBurnTitle.
  ///
  /// In en, this message translates to:
  /// **'Burns on its own'**
  String get featureBurnTitle;

  /// No description provided for @featureBurnBody.
  ///
  /// In en, this message translates to:
  /// **'Drops expire, and can vanish after the first open.'**
  String get featureBurnBody;

  /// No description provided for @sendTitle.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sendTitle;

  /// No description provided for @sendSubtitleMobile.
  ///
  /// In en, this message translates to:
  /// **'Pick files or share them to Peteca from any app.'**
  String get sendSubtitleMobile;

  /// No description provided for @sendSubtitleDesktop.
  ///
  /// In en, this message translates to:
  /// **'Drop files or text, then share a code, link or QR.'**
  String get sendSubtitleDesktop;

  /// No description provided for @newDrop.
  ///
  /// In en, this message translates to:
  /// **'New drop'**
  String get newDrop;

  /// No description provided for @dropZoneRelease.
  ///
  /// In en, this message translates to:
  /// **'Release to add'**
  String get dropZoneRelease;

  /// No description provided for @dropZoneMobile.
  ///
  /// In en, this message translates to:
  /// **'Choose files to send'**
  String get dropZoneMobile;

  /// No description provided for @dropZoneDesktop.
  ///
  /// In en, this message translates to:
  /// **'Drag files here'**
  String get dropZoneDesktop;

  /// No description provided for @dropZoneHintMobile.
  ///
  /// In en, this message translates to:
  /// **'Up to {mb} MB per drop · or Share → Peteca from any app'**
  String dropZoneHintMobile(int mb);

  /// No description provided for @dropZoneHintDesktop.
  ///
  /// In en, this message translates to:
  /// **'or browse · up to {mb} MB per drop'**
  String dropZoneHintDesktop(int mb);

  /// No description provided for @browseFiles.
  ///
  /// In en, this message translates to:
  /// **'Browse files'**
  String get browseFiles;

  /// No description provided for @filesSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file} other{{count} files}} · {size}'**
  String filesSummary(int count, String size);

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAll;

  /// No description provided for @removeFile.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String removeFile(String name);

  /// No description provided for @textLabel.
  ///
  /// In en, this message translates to:
  /// **'Text (optional)'**
  String get textLabel;

  /// No description provided for @textHint.
  ///
  /// In en, this message translates to:
  /// **'A note, link or snippet…'**
  String get textHint;

  /// No description provided for @options.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get options;

  /// No description provided for @expiresAfter.
  ///
  /// In en, this message translates to:
  /// **'Expires after'**
  String get expiresAfter;

  /// No description provided for @publicLink.
  ///
  /// In en, this message translates to:
  /// **'Public link'**
  String get publicLink;

  /// No description provided for @publicLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Anyone with the link can open it once, without signing in.'**
  String get publicLinkHint;

  /// No description provided for @burnAfterOpen.
  ///
  /// In en, this message translates to:
  /// **'Burn after first open'**
  String get burnAfterOpen;

  /// No description provided for @burnHintPublic.
  ///
  /// In en, this message translates to:
  /// **'Public links always burn when opened.'**
  String get burnHintPublic;

  /// No description provided for @burnHint.
  ///
  /// In en, this message translates to:
  /// **'Only the first device to open the code gets it.'**
  String get burnHint;

  /// No description provided for @creatingDrop.
  ///
  /// In en, this message translates to:
  /// **'Creating drop…'**
  String get creatingDrop;

  /// No description provided for @uploadingPercent.
  ///
  /// In en, this message translates to:
  /// **'Uploading… {percent}%'**
  String uploadingPercent(int percent);

  /// No description provided for @createPublicLink.
  ///
  /// In en, this message translates to:
  /// **'Create public link'**
  String get createPublicLink;

  /// No description provided for @createDrop.
  ///
  /// In en, this message translates to:
  /// **'Create drop · {duration}'**
  String createDrop(String duration);

  /// No description provided for @sendNearby.
  ///
  /// In en, this message translates to:
  /// **'Send to a nearby device'**
  String get sendNearby;

  /// No description provided for @nearbyPublicNote.
  ///
  /// In en, this message translates to:
  /// **'Nearby sends privately to one device. Turn off Public link to use it.'**
  String get nearbyPublicNote;

  /// No description provided for @deliveredBurns.
  ///
  /// In en, this message translates to:
  /// **'Delivered. It burns after they open it.'**
  String get deliveredBurns;

  /// No description provided for @addedShared.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Added 1 shared file. Choose how to send.} other{Added {count} shared files. Choose how to send.}}'**
  String addedShared(int count);

  /// No description provided for @skippedFolders.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Skipped 1 item that isn\'t a file (folders aren\'t supported yet).} other{Skipped {count} items that aren\'t files (folders aren\'t supported yet).}}'**
  String skippedFolders(int count);

  /// No description provided for @filePickerError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the file picker: {error}'**
  String filePickerError(String error);

  /// No description provided for @dropReady.
  ///
  /// In en, this message translates to:
  /// **'Drop ready'**
  String get dropReady;

  /// No description provided for @publicLinkReady.
  ///
  /// In en, this message translates to:
  /// **'Public link ready'**
  String get publicLinkReady;

  /// No description provided for @burnsAfterFirstOpen.
  ///
  /// In en, this message translates to:
  /// **'Burns after first open'**
  String get burnsAfterFirstOpen;

  /// No description provided for @publicLinkOnce.
  ///
  /// In en, this message translates to:
  /// **'Anyone with the link can open it once, no sign-in needed.'**
  String get publicLinkOnce;

  /// No description provided for @setWebUrl.
  ///
  /// In en, this message translates to:
  /// **'Set BURNER_WEB_URL to create public links.'**
  String get setWebUrl;

  /// No description provided for @copyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get copyCode;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// No description provided for @qrLabel.
  ///
  /// In en, this message translates to:
  /// **'QR code for this drop'**
  String get qrLabel;

  /// No description provided for @codeSemantics.
  ///
  /// In en, this message translates to:
  /// **'Code {code}'**
  String codeSemantics(String code);

  /// No description provided for @receiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Receive'**
  String get receiveTitle;

  /// No description provided for @receiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter a code, paste a link, or let a nearby device find you.'**
  String get receiveSubtitle;

  /// No description provided for @pasteAndOpen.
  ///
  /// In en, this message translates to:
  /// **'Paste and open'**
  String get pasteAndOpen;

  /// No description provided for @openDrop.
  ///
  /// In en, this message translates to:
  /// **'Open drop'**
  String get openDrop;

  /// No description provided for @codeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a 6-character code like ABC-234, or paste a Peteca link.'**
  String get codeInvalid;

  /// No description provided for @noDropFound.
  ///
  /// In en, this message translates to:
  /// **'No drop found for {code}. It may have expired or already been burned.'**
  String noDropFound(String code);

  /// No description provided for @burnFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not burn this drop: {error}'**
  String burnFailed(String error);

  /// No description provided for @sectionNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get sectionNearby;

  /// No description provided for @savedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String savedTo(String path);

  /// No description provided for @savedFile.
  ///
  /// In en, this message translates to:
  /// **'Saved {name}'**
  String savedFile(String name);

  /// No description provided for @downloadedFile.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {name}'**
  String downloadedFile(String name);

  /// No description provided for @sharedWithYou.
  ///
  /// In en, this message translates to:
  /// **'Shared with you'**
  String get sharedWithYou;

  /// No description provided for @burnedTitle.
  ///
  /// In en, this message translates to:
  /// **'This drop is now burned'**
  String get burnedTitle;

  /// No description provided for @burnedBody.
  ///
  /// In en, this message translates to:
  /// **'Nobody else can open it. Save what you need before leaving this page.'**
  String get burnedBody;

  /// No description provided for @textSection.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get textSection;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @copyText.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get copyText;

  /// No description provided for @downloadAll.
  ///
  /// In en, this message translates to:
  /// **'Download all'**
  String get downloadAll;

  /// No description provided for @downloadFile.
  ///
  /// In en, this message translates to:
  /// **'Download {name}'**
  String downloadFile(String name);

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'My drops'**
  String get historyTitle;

  /// No description provided for @historySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Everything you sent, and how it was used.'**
  String get historySubtitle;

  /// No description provided for @statSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get statSent;

  /// No description provided for @statUploaded.
  ///
  /// In en, this message translates to:
  /// **'Uploaded'**
  String get statUploaded;

  /// No description provided for @statReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get statReceived;

  /// No description provided for @statDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get statDownloaded;

  /// No description provided for @noDropsTitle.
  ///
  /// In en, this message translates to:
  /// **'No drops yet'**
  String get noDropsTitle;

  /// No description provided for @noDropsBody.
  ///
  /// In en, this message translates to:
  /// **'Files and notes you send show up here until they expire.'**
  String get noDropsBody;

  /// No description provided for @activeSection.
  ///
  /// In en, this message translates to:
  /// **'Active · {count}'**
  String activeSection(int count);

  /// No description provided for @pastSection.
  ///
  /// In en, this message translates to:
  /// **'Expired or burned · {count}'**
  String pastSection(int count);

  /// No description provided for @cleanUp.
  ///
  /// In en, this message translates to:
  /// **'Clean up'**
  String get cleanUp;

  /// No description provided for @nothingToClean.
  ///
  /// In en, this message translates to:
  /// **'Nothing to clean up'**
  String get nothingToClean;

  /// No description provided for @removedOld.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Removed 1 old drop} other{Removed {count} old drops}}'**
  String removedOld(int count);

  /// No description provided for @deletePublicTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this public link?'**
  String get deletePublicTitle;

  /// No description provided for @deleteDropTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {code}?'**
  String deleteDropTitle(String code);

  /// No description provided for @deleteBody.
  ///
  /// In en, this message translates to:
  /// **'The code stops working and its files are deleted. This cannot be undone.'**
  String get deleteBody;

  /// No description provided for @dropDeleted.
  ///
  /// In en, this message translates to:
  /// **'Drop deleted'**
  String get dropDeleted;

  /// No description provided for @statusBurned.
  ///
  /// In en, this message translates to:
  /// **'Burned'**
  String get statusBurned;

  /// No description provided for @openedTimes.
  ///
  /// In en, this message translates to:
  /// **'Opened {count}×'**
  String openedTimes(int count);

  /// No description provided for @burnOnOpen.
  ///
  /// In en, this message translates to:
  /// **'Burn on open'**
  String get burnOnOpen;

  /// No description provided for @showLink.
  ///
  /// In en, this message translates to:
  /// **'Show link'**
  String get showLink;

  /// No description provided for @showCode.
  ///
  /// In en, this message translates to:
  /// **'Show code'**
  String get showCode;

  /// No description provided for @nothingHere.
  ///
  /// In en, this message translates to:
  /// **'Nothing here'**
  String get nothingHere;

  /// No description provided for @linkUsedOrExpired.
  ///
  /// In en, this message translates to:
  /// **'This link has expired or was already opened.'**
  String get linkUsedOrExpired;

  /// No description provided for @linkJustOpened.
  ///
  /// In en, this message translates to:
  /// **'This link was just opened by someone else, or it expired.'**
  String get linkJustOpened;

  /// No description provided for @openBurner.
  ///
  /// In en, this message translates to:
  /// **'Open Peteca'**
  String get openBurner;

  /// No description provided for @getBurner.
  ///
  /// In en, this message translates to:
  /// **'Get Peteca'**
  String get getBurner;

  /// No description provided for @someoneSentYou.
  ///
  /// In en, this message translates to:
  /// **'Someone sent you a peteca'**
  String get someoneSentYou;

  /// No description provided for @opensOnce.
  ///
  /// In en, this message translates to:
  /// **'It opens only once. After you open it the link stops working, so open it on the device where you want to keep it.'**
  String get opensOnce;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @publicBurned.
  ///
  /// In en, this message translates to:
  /// **'The link no longer works.'**
  String get publicBurned;

  /// No description provided for @publicDownloadWithin.
  ///
  /// In en, this message translates to:
  /// **'Download the files within {minutes} minutes.'**
  String publicDownloadWithin(int minutes);

  /// No description provided for @publicSaveBefore.
  ///
  /// In en, this message translates to:
  /// **'Save what you need before leaving this page.'**
  String get publicSaveBefore;

  /// No description provided for @nearbyReceiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Receive from nearby'**
  String get nearbyReceiveTitle;

  /// No description provided for @nearbyReceiveBody.
  ///
  /// In en, this message translates to:
  /// **'Let Peteca devices around you find this one for 10 minutes.'**
  String get nearbyReceiveBody;

  /// No description provided for @beVisible.
  ///
  /// In en, this message translates to:
  /// **'Be visible'**
  String get beVisible;

  /// No description provided for @visible.
  ///
  /// In en, this message translates to:
  /// **'Visible'**
  String get visible;

  /// No description provided for @visibleAs.
  ///
  /// In en, this message translates to:
  /// **'Visible as {name}'**
  String visibleAs(String name);

  /// No description provided for @visibleBody.
  ///
  /// In en, this message translates to:
  /// **'Nearby Peteca devices can ask to send you files. You always choose whether to accept.'**
  String get visibleBody;

  /// No description provided for @visibleAccountOnly.
  ///
  /// In en, this message translates to:
  /// **'Your other signed-in devices can find this one. Turn on Bluetooth so people nearby can too.'**
  String get visibleAccountOnly;

  /// No description provided for @visibleWeb.
  ///
  /// In en, this message translates to:
  /// **'Your other signed-in devices can find this one. To be found by people nearby, use the Peteca app on Ubuntu or Android.'**
  String get visibleWeb;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @receivingFrom.
  ///
  /// In en, this message translates to:
  /// **'Receiving from {name}'**
  String receivingFrom(String name);

  /// No description provided for @receivingBody.
  ///
  /// In en, this message translates to:
  /// **'It opens here automatically when the upload finishes.'**
  String get receivingBody;

  /// No description provided for @deviceName.
  ///
  /// In en, this message translates to:
  /// **'Device name'**
  String get deviceName;

  /// No description provided for @deviceDefaultPhone.
  ///
  /// In en, this message translates to:
  /// **'Android phone'**
  String get deviceDefaultPhone;

  /// No description provided for @deviceDefaultComputer.
  ///
  /// In en, this message translates to:
  /// **'Ubuntu computer'**
  String get deviceDefaultComputer;

  /// No description provided for @deviceDefaultBrowser.
  ///
  /// In en, this message translates to:
  /// **'Web browser'**
  String get deviceDefaultBrowser;

  /// No description provided for @deviceNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Shown to nearby devices'**
  String get deviceNameLabel;

  /// No description provided for @deviceNameHelper.
  ///
  /// In en, this message translates to:
  /// **'Your account email is shown next to it.'**
  String get deviceNameHelper;

  /// No description provided for @wantsToSend.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to send you {what}'**
  String wantsToSend(String name, String what);

  /// No description provided for @filesWithSize.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file} other{{count} files}} ({size})'**
  String filesWithSize(int count, String size);

  /// No description provided for @acceptOnlyIf.
  ///
  /// In en, this message translates to:
  /// **'Accept only if {name} shows this same code.'**
  String acceptOnlyIf(String name);

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @checkCodeSemantics.
  ///
  /// In en, this message translates to:
  /// **'Check code {digits}'**
  String checkCodeSemantics(String digits);

  /// No description provided for @nearbySendTitle.
  ///
  /// In en, this message translates to:
  /// **'Send to a nearby device'**
  String get nearbySendTitle;

  /// No description provided for @nearbySendBody.
  ///
  /// In en, this message translates to:
  /// **'Your signed-in devices and Peteca devices around you with \"Be visible\" on. Bluetooth only finds them; files go over the internet, encrypted in transit.'**
  String get nearbySendBody;

  /// No description provided for @nearbyEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'On the other device, open Peteca → Receive → Be visible.'**
  String get nearbyEmptyHint;

  /// No description provided for @findWithBluetooth.
  ///
  /// In en, this message translates to:
  /// **'Find with Bluetooth'**
  String get findWithBluetooth;

  /// No description provided for @findWithBluetoothHint.
  ///
  /// In en, this message translates to:
  /// **'Chrome and Edge can find Peteca devices around you. Pick one in the browser\'s list.'**
  String get findWithBluetoothHint;

  /// No description provided for @sectionYourDevices.
  ///
  /// In en, this message translates to:
  /// **'Your devices'**
  String get sectionYourDevices;

  /// No description provided for @sectionAround.
  ///
  /// In en, this message translates to:
  /// **'Around you'**
  String get sectionAround;

  /// No description provided for @proximityVeryClose.
  ///
  /// In en, this message translates to:
  /// **'Very close'**
  String get proximityVeryClose;

  /// No description provided for @proximityClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get proximityClose;

  /// No description provided for @proximityInRange.
  ///
  /// In en, this message translates to:
  /// **'In range'**
  String get proximityInRange;

  /// No description provided for @proximityYourDevice.
  ///
  /// In en, this message translates to:
  /// **'Your device'**
  String get proximityYourDevice;

  /// No description provided for @waitingFor.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name}'**
  String waitingFor(String name);

  /// No description provided for @checkThat.
  ///
  /// In en, this message translates to:
  /// **'Check that {name} shows this code, then tap Accept there.'**
  String checkThat(String name);

  /// No description provided for @cancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get cancelRequest;

  /// No description provided for @acceptedSending.
  ///
  /// In en, this message translates to:
  /// **'Accepted, sending…'**
  String get acceptedSending;

  /// No description provided for @preparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get preparing;

  /// No description provided for @percentUploaded.
  ///
  /// In en, this message translates to:
  /// **'{percent}% uploaded'**
  String percentUploaded(int percent);

  /// No description provided for @sentTo.
  ///
  /// In en, this message translates to:
  /// **'Sent to {name}'**
  String sentTo(String name);

  /// No description provided for @openingOnTheirScreen.
  ///
  /// In en, this message translates to:
  /// **'It\'s opening on their screen now.'**
  String get openingOnTheirScreen;

  /// No description provided for @declinedBy.
  ///
  /// In en, this message translates to:
  /// **'{name} declined'**
  String declinedBy(String name);

  /// No description provided for @nothingUploaded.
  ///
  /// In en, this message translates to:
  /// **'Nothing was uploaded.'**
  String get nothingUploaded;

  /// No description provided for @chooseAnother.
  ///
  /// In en, this message translates to:
  /// **'Choose another device'**
  String get chooseAnother;

  /// No description provided for @couldntSend.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send'**
  String get couldntSend;

  /// No description provided for @somethingWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get somethingWrong;

  /// No description provided for @theOtherDevice.
  ///
  /// In en, this message translates to:
  /// **'the other device'**
  String get theOtherDevice;

  /// No description provided for @noAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer from {name}. The request expired.'**
  String noAnswer(String name);

  /// No description provided for @senderCancelled.
  ///
  /// In en, this message translates to:
  /// **'The sender cancelled.'**
  String get senderCancelled;

  /// No description provided for @btOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is off'**
  String get btOffTitle;

  /// No description provided for @btOffBody.
  ///
  /// In en, this message translates to:
  /// **'Turn on Bluetooth so nearby devices can find each other. Files still travel over the internet.'**
  String get btOffBody;

  /// No description provided for @btDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth permission needed'**
  String get btDeniedTitle;

  /// No description provided for @btDeniedBody.
  ///
  /// In en, this message translates to:
  /// **'Allow \"Nearby devices\" for Peteca in your system settings, then try again.'**
  String get btDeniedBody;

  /// No description provided for @btUnsupportedTitle.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth isn\'t available here'**
  String get btUnsupportedTitle;

  /// No description provided for @btUnsupportedBody.
  ///
  /// In en, this message translates to:
  /// **'You can still send to your own signed-in devices, or with a code or link.'**
  String get btUnsupportedBody;

  /// No description provided for @turnOnBluetooth.
  ///
  /// In en, this message translates to:
  /// **'Turn on Bluetooth'**
  String get turnOnBluetooth;

  /// No description provided for @errWrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password.'**
  String get errWrongCredentials;

  /// No description provided for @errEmailExists.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists.'**
  String get errEmailExists;

  /// No description provided for @errInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'That email address is not valid.'**
  String get errInvalidEmail;

  /// No description provided for @filesConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Before your first send'**
  String get filesConsentTitle;

  /// No description provided for @filesConsentIntro.
  ///
  /// In en, this message translates to:
  /// **'To send, Peteca has to handle what you share. Here\'s how:'**
  String get filesConsentIntro;

  /// No description provided for @filesConsentStored.
  ///
  /// In en, this message translates to:
  /// **'Your files and text are uploaded to Peteca\'s cloud storage (Google Cloud), encrypted in transit and at rest.'**
  String get filesConsentStored;

  /// No description provided for @filesConsentDeleted.
  ///
  /// In en, this message translates to:
  /// **'They\'re deleted when the drop expires, or once it\'s opened if you pick burn after first open. You can delete them sooner in My drops.'**
  String get filesConsentDeleted;

  /// No description provided for @filesConsentAccess.
  ///
  /// In en, this message translates to:
  /// **'Only someone with the code or link, or your own devices, can open them. Peteca doesn\'t use your content for anything else.'**
  String get filesConsentAccess;

  /// No description provided for @filesConsentRights.
  ///
  /// In en, this message translates to:
  /// **'Send only what you have the right to share.'**
  String get filesConsentRights;

  /// No description provided for @filesConsentAgree.
  ///
  /// In en, this message translates to:
  /// **'I agree'**
  String get filesConsentAgree;

  /// No description provided for @cookieTitle.
  ///
  /// In en, this message translates to:
  /// **'Cookies and storage'**
  String get cookieTitle;

  /// No description provided for @cookieBody.
  ///
  /// In en, this message translates to:
  /// **'Peteca keeps what it needs on this browser to sign you in and stay secure. With your OK it also measures how the app is used (Google Analytics) and reports errors, to improve it. You can change this later in the account menu.'**
  String get cookieBody;

  /// No description provided for @cookieAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get cookieAccept;

  /// No description provided for @cookieEssential.
  ///
  /// In en, this message translates to:
  /// **'Essential only'**
  String get cookieEssential;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @errGoogleNoAccount.
  ///
  /// In en, this message translates to:
  /// **'There\'s no Peteca account for this Google account yet.'**
  String get errGoogleNoAccount;

  /// No description provided for @errGoogleOtherAccount.
  ///
  /// In en, this message translates to:
  /// **'Choose the Google account you signed in with.'**
  String get errGoogleOtherAccount;

  /// No description provided for @errGoogleFailed.
  ///
  /// In en, this message translates to:
  /// **'Signing in with Google didn\'t work. Try again.'**
  String get errGoogleFailed;

  /// No description provided for @deleteConfirmWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Confirm with Google'**
  String get deleteConfirmWithGoogle;

  /// No description provided for @deleteGoogleHint.
  ///
  /// In en, this message translates to:
  /// **'To confirm it\'s you, sign in with Google again.'**
  String get deleteGoogleHint;

  /// No description provided for @errSignInDisabled.
  ///
  /// In en, this message translates to:
  /// **'Email/password sign-in is disabled in the Firebase console.'**
  String get errSignInDisabled;

  /// No description provided for @errTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get errTooManyAttempts;

  /// No description provided for @errBotCheck.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t confirm you\'re not a bot. Try again.'**
  String get errBotCheck;

  /// No description provided for @errUserDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled.'**
  String get errUserDisabled;

  /// No description provided for @errPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission denied. Check that the Firebase rules are deployed.'**
  String get errPermissionDenied;

  /// No description provided for @errNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not found. The code may be wrong, expired or already burned.'**
  String get errNotFound;

  /// No description provided for @errNotSignedIn.
  ///
  /// In en, this message translates to:
  /// **'You are not signed in.'**
  String get errNotSignedIn;

  /// No description provided for @errWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get errWeakPassword;

  /// No description provided for @errNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network error. Check your connection and try again.'**
  String get errNetwork;

  /// No description provided for @errEmptyDrop.
  ///
  /// In en, this message translates to:
  /// **'Add some text or at least one file.'**
  String get errEmptyDrop;

  /// No description provided for @errTextTooLong.
  ///
  /// In en, this message translates to:
  /// **'Text is too long (max {max} characters).'**
  String errTextTooLong(int max);

  /// No description provided for @errTooManyFiles.
  ///
  /// In en, this message translates to:
  /// **'Too many files (max {max} per drop).'**
  String errTooManyFiles(int max);

  /// No description provided for @errTtlTooLong.
  ///
  /// In en, this message translates to:
  /// **'Expiry can be at most 7 days.'**
  String get errTtlTooLong;

  /// No description provided for @errDropTooLarge.
  ///
  /// In en, this message translates to:
  /// **'A drop can be at most {mb} MB.'**
  String errDropTooLarge(int mb);

  /// No description provided for @errTierDropTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This drop is over your plan\'s limit of {mb} MB per drop.'**
  String errTierDropTooLarge(int mb);

  /// No description provided for @errDropmailPremium.
  ///
  /// In en, this message translates to:
  /// **'Dropmail is part of Premium.'**
  String get errDropmailPremium;

  /// No description provided for @errTierQuota.
  ///
  /// In en, this message translates to:
  /// **'You have reached your sending limit ({mb} MB per day). Try again later.'**
  String errTierQuota(int mb);

  /// No description provided for @maintenanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Peteca is taking a break'**
  String get maintenanceTitle;

  /// No description provided for @maintenanceBody.
  ///
  /// In en, this message translates to:
  /// **'We are doing some maintenance. Please try again in a little while.'**
  String get maintenanceBody;

  /// No description provided for @maintenanceCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get maintenanceCheckAgain;

  /// No description provided for @termsTitle.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get termsTitle;

  /// No description provided for @termsIntro.
  ///
  /// In en, this message translates to:
  /// **'Before you start, please read and accept these terms.'**
  String get termsIntro;

  /// No description provided for @termsContent.
  ///
  /// In en, this message translates to:
  /// **'1. Share only what you have the right to share. No illegal, abusive or harmful content, and no malware.\n\n2. Drops are temporary. They expire or burn after being opened, and Peteca does not promise delivery or keep copies.\n\n3. Anyone who has a drop code or link can open it. Peteca does not encrypt files end to end, so do not share secrets you are not ready to expose.\n\n4. Peteca is provided as is, without warranty. Usage may be limited, paused or suspended, for example for abuse or maintenance.\n\n5. We record that you accepted these terms (version and date).'**
  String get termsContent;

  /// No description provided for @termsAccept.
  ///
  /// In en, this message translates to:
  /// **'I accept'**
  String get termsAccept;

  /// No description provided for @termsDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline and sign out'**
  String get termsDecline;

  /// No description provided for @termsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your account. Check your connection.'**
  String get termsLoadError;

  /// No description provided for @trayOpen.
  ///
  /// In en, this message translates to:
  /// **'Open Peteca'**
  String get trayOpen;

  /// No description provided for @traySendFiles.
  ///
  /// In en, this message translates to:
  /// **'Send files…'**
  String get traySendFiles;

  /// No description provided for @trayReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive a code'**
  String get trayReceive;

  /// No description provided for @trayBeVisible.
  ///
  /// In en, this message translates to:
  /// **'Be visible nearby'**
  String get trayBeVisible;

  /// No description provided for @trayStartAtLogin.
  ///
  /// In en, this message translates to:
  /// **'Start with Ubuntu'**
  String get trayStartAtLogin;

  /// No description provided for @trayQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit Peteca'**
  String get trayQuit;

  /// No description provided for @showInFolder.
  ///
  /// In en, this message translates to:
  /// **'Show in folder'**
  String get showInFolder;

  /// No description provided for @stayVisible.
  ///
  /// In en, this message translates to:
  /// **'Stay visible'**
  String get stayVisible;

  /// No description provided for @stayVisibleHint.
  ///
  /// In en, this message translates to:
  /// **'Keep receiving even when Peteca is closed.'**
  String get stayVisibleHint;

  /// No description provided for @visibleToEveryone.
  ///
  /// In en, this message translates to:
  /// **'Visible to people nearby'**
  String get visibleToEveryone;

  /// No description provided for @visibleToEveryoneHint.
  ///
  /// In en, this message translates to:
  /// **'Anyone with Peteca nearby can send to you. Off: only your own devices.'**
  String get visibleToEveryoneHint;

  /// No description provided for @acceptAlways.
  ///
  /// In en, this message translates to:
  /// **'Always accept from {name}'**
  String acceptAlways(String name);

  /// No description provided for @notifReceivedTitle.
  ///
  /// In en, this message translates to:
  /// **'Received from {name}'**
  String notifReceivedTitle(String name);

  /// No description provided for @notifReceivedFiles.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file saved} other{{count} files saved}}'**
  String notifReceivedFiles(int count);

  /// No description provided for @notifReceivedText.
  ///
  /// In en, this message translates to:
  /// **'A text note'**
  String get notifReceivedText;

  /// No description provided for @notifReceivedFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file could not be saved} other{{count} files could not be saved}}'**
  String notifReceivedFailed(int count);

  /// No description provided for @notifTapToReview.
  ///
  /// In en, this message translates to:
  /// **'Tap to review'**
  String get notifTapToReview;

  /// No description provided for @notifCheckCode.
  ///
  /// In en, this message translates to:
  /// **'Code {code} · tap to review'**
  String notifCheckCode(String code);

  /// No description provided for @andMoreFiles.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{and 1 more file} other{and {count} more files}}'**
  String andMoreFiles(int count);

  /// No description provided for @backgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'Peteca is visible nearby'**
  String get backgroundTitle;

  /// No description provided for @backgroundBody.
  ///
  /// In en, this message translates to:
  /// **'Ready to receive as {name}'**
  String backgroundBody(String name);

  /// No description provided for @textFrom.
  ///
  /// In en, this message translates to:
  /// **'Text from {name}'**
  String textFrom(String name);

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Peteca {version} is available'**
  String updateAvailable(String version);

  /// No description provided for @updateReady.
  ///
  /// In en, this message translates to:
  /// **'Peteca {version} is ready to install'**
  String updateReady(String version);

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading Peteca {version}… {percent}%'**
  String updateDownloading(String version, int percent);

  /// No description provided for @updateInstalling.
  ///
  /// In en, this message translates to:
  /// **'Installing the update…'**
  String get updateInstalling;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update to {version}'**
  String updateFailed(String version);

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @updateRestart.
  ///
  /// In en, this message translates to:
  /// **'Update and restart'**
  String get updateRestart;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @automaticUpdates.
  ///
  /// In en, this message translates to:
  /// **'Automatic updates'**
  String get automaticUpdates;

  /// No description provided for @shareDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Share usage and crash reports'**
  String get shareDiagnostics;

  /// No description provided for @checkForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkForUpdates;

  /// No description provided for @plans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get plans;

  /// No description provided for @premiumTitle.
  ///
  /// In en, this message translates to:
  /// **'Peteca Premium'**
  String get premiumTitle;

  /// No description provided for @premiumSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bigger drops and your own Dropmail. Pay once, no subscription.'**
  String get premiumSubtitle;

  /// No description provided for @premiumFeatureDrops.
  ///
  /// In en, this message translates to:
  /// **'Drops up to 80, 150 or 250 MB'**
  String get premiumFeatureDrops;

  /// No description provided for @premiumFeatureDropmail.
  ///
  /// In en, this message translates to:
  /// **'Dropmail: send to your own devices, even when they\'re off'**
  String get premiumFeatureDropmail;

  /// No description provided for @premiumFeatureDaily.
  ///
  /// In en, this message translates to:
  /// **'Up to 2 GB per day'**
  String get premiumFeatureDaily;

  /// No description provided for @premiumFeatureOnce.
  ///
  /// In en, this message translates to:
  /// **'Pay once with PIX or card. It doesn\'t renew by itself.'**
  String get premiumFeatureOnce;

  /// No description provided for @premiumFeatureOncePlay.
  ///
  /// In en, this message translates to:
  /// **'Pay once with Google Play. It doesn\'t renew by itself.'**
  String get premiumFeatureOncePlay;

  /// No description provided for @premiumSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Drop size'**
  String get premiumSizeLabel;

  /// No description provided for @premiumDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'For how long'**
  String get premiumDurationLabel;

  /// No description provided for @premiumMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month} other{{count} months}}'**
  String premiumMonths(int count);

  /// No description provided for @premiumYear.
  ///
  /// In en, this message translates to:
  /// **'1 year'**
  String get premiumYear;

  /// No description provided for @premiumPerMonth.
  ///
  /// In en, this message translates to:
  /// **'{price}/month'**
  String premiumPerMonth(String price);

  /// No description provided for @premiumSave.
  ///
  /// In en, this message translates to:
  /// **'Save {percent}%'**
  String premiumSave(int percent);

  /// No description provided for @premiumPay.
  ///
  /// In en, this message translates to:
  /// **'Pay {price}'**
  String premiumPay(String price);

  /// No description provided for @premiumActive.
  ///
  /// In en, this message translates to:
  /// **'Premium {mb} MB until {date}'**
  String premiumActive(int mb, String date);

  /// No description provided for @premiumExtend.
  ///
  /// In en, this message translates to:
  /// **'Buying again adds the time to your plan.'**
  String get premiumExtend;

  /// No description provided for @premiumSandbox.
  ///
  /// In en, this message translates to:
  /// **'Test mode: nothing is really charged.'**
  String get premiumSandbox;

  /// No description provided for @premiumWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the payment to be confirmed…'**
  String get premiumWaiting;

  /// No description provided for @premiumWaitingHint.
  ///
  /// In en, this message translates to:
  /// **'Finish paying on the page that opened. This updates by itself.'**
  String get premiumWaitingHint;

  /// No description provided for @premiumCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'I\'ve paid, check again'**
  String get premiumCheckAgain;

  /// No description provided for @premiumActivated.
  ///
  /// In en, this message translates to:
  /// **'Premium is on. Enjoy!'**
  String get premiumActivated;

  /// No description provided for @premiumUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Purchases aren\'t available on this device right now.'**
  String get premiumUnavailable;

  /// No description provided for @premiumTestersOnly.
  ///
  /// In en, this message translates to:
  /// **'Test payments are only open to testers.'**
  String get premiumTestersOnly;

  /// No description provided for @dropmailSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Files and notes you send to yourself. Every device signed in to your account gets them, even one that was off.'**
  String get dropmailSubtitle;

  /// No description provided for @dropmailEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get dropmailEmpty;

  /// No description provided for @dropmailEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'On Send, choose To my Dropmail. Your other devices pick it up the next time Peteca opens.'**
  String get dropmailEmptyHint;

  /// No description provided for @dropmailLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Dropmail is part of Premium'**
  String get dropmailLockedTitle;

  /// No description provided for @dropmailLockedBody.
  ///
  /// In en, this message translates to:
  /// **'Send files to your own devices like a mailbox. They wait up to 7 days, even if the device is off.'**
  String get dropmailLockedBody;

  /// No description provided for @seePlans.
  ///
  /// In en, this message translates to:
  /// **'See plans'**
  String get seePlans;

  /// No description provided for @sendToDropmail.
  ///
  /// In en, this message translates to:
  /// **'To my Dropmail'**
  String get sendToDropmail;

  /// No description provided for @sentToDropmail.
  ///
  /// In en, this message translates to:
  /// **'In your Dropmail. Your other devices get it when Peteca opens.'**
  String get sentToDropmail;

  /// No description provided for @dropmailFrom.
  ///
  /// In en, this message translates to:
  /// **'From {name} · {when}'**
  String dropmailFrom(String name, String when);

  /// No description provided for @dropmailNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get dropmailNew;

  /// No description provided for @dropmailRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from Dropmail'**
  String get dropmailRemove;

  /// No description provided for @dropmailRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from all your devices.'**
  String get dropmailRemoved;

  /// No description provided for @notifDropmailTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{New in Dropmail} other{{count} new in Dropmail}}'**
  String notifDropmailTitle(int count);

  /// No description provided for @notifDropmailBody.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String notifDropmailBody(String name);

  /// No description provided for @checkoutOpened.
  ///
  /// In en, this message translates to:
  /// **'Finish the payment in your browser. Your plan is activated once the payment is confirmed.'**
  String get checkoutOpened;

  /// No description provided for @checkoutFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the payment page.'**
  String get checkoutFailed;

  /// No description provided for @help.
  ///
  /// In en, this message translates to:
  /// **'Help & support'**
  String get help;

  /// No description provided for @faqTitle.
  ///
  /// In en, this message translates to:
  /// **'Frequently asked questions'**
  String get faqTitle;

  /// No description provided for @faqSendQ.
  ///
  /// In en, this message translates to:
  /// **'How do I send files?'**
  String get faqSendQ;

  /// No description provided for @faqSendA.
  ///
  /// In en, this message translates to:
  /// **'On Send, drag files in (or pick them) and create the drop. Share the code, the link or the QR code; the other device opens it on Receive. Nearby sends straight to a device close to you.'**
  String get faqSendA;

  /// No description provided for @faqExpiryQ.
  ///
  /// In en, this message translates to:
  /// **'How long do drops last?'**
  String get faqExpiryQ;

  /// No description provided for @faqExpiryA.
  ///
  /// In en, this message translates to:
  /// **'You choose: 10 minutes to 7 days. Burn-after-read drops disappear after the first open, and public links always burn once opened.'**
  String get faqExpiryA;

  /// No description provided for @faqNearbyQ.
  ///
  /// In en, this message translates to:
  /// **'Why can\'t I see my other device nearby?'**
  String get faqNearbyQ;

  /// No description provided for @faqNearbyA.
  ///
  /// In en, this message translates to:
  /// **'Both devices need to be signed in, and the receiving one must be visible (Receive → Be visible). Your own devices always find each other; people nearby need Bluetooth on. A browser only sees your own devices.'**
  String get faqNearbyA;

  /// No description provided for @faqLimitsQ.
  ///
  /// In en, this message translates to:
  /// **'What are the limits?'**
  String get faqLimitsQ;

  /// No description provided for @faqLimitsA.
  ///
  /// In en, this message translates to:
  /// **'On the free plan: up to {dropMb} MB per drop and {dayMb} MB per day, 20 files per drop. Premium raises a drop to 80, 150 or 250 MB and adds Dropmail.'**
  String faqLimitsA(int dropMb, int dayMb);

  /// No description provided for @faqDownloadsQ.
  ///
  /// In en, this message translates to:
  /// **'Where do downloads go?'**
  String get faqDownloadsQ;

  /// No description provided for @faqDownloadsA.
  ///
  /// In en, this message translates to:
  /// **'Ubuntu: your Downloads folder. Android: Download/Peteca. Web: your browser\'s downloads. Tap Show in folder after a download to open it.'**
  String get faqDownloadsA;

  /// No description provided for @faqPrivacyQ.
  ///
  /// In en, this message translates to:
  /// **'Is it private?'**
  String get faqPrivacyQ;

  /// No description provided for @faqPrivacyA.
  ///
  /// In en, this message translates to:
  /// **'Only signed-in users can open drops, and only with the code or link. Files are not end-to-end encrypted, so don\'t send secrets you aren\'t ready to expose.'**
  String get faqPrivacyA;

  /// No description provided for @faqDataQ.
  ///
  /// In en, this message translates to:
  /// **'What data does Peteca collect?'**
  String get faqDataQ;

  /// No description provided for @faqDataA.
  ///
  /// In en, this message translates to:
  /// **'Anonymous usage events (like \"a drop was sent\", its size and how long it took) and crash reports, to fix bugs and improve the app. They use a random id for this device, never your email, codes, file names or text. Turn it off in the account menu: Share usage and crash reports.'**
  String get faqDataA;

  /// No description provided for @supportStillNeed.
  ///
  /// In en, this message translates to:
  /// **'Still need help?'**
  String get supportStillNeed;

  /// No description provided for @supportStillNeedBody.
  ///
  /// In en, this message translates to:
  /// **'Open a ticket and tell us what happened. We\'ll answer by email.'**
  String get supportStillNeedBody;

  /// No description provided for @ticketOpen.
  ///
  /// In en, this message translates to:
  /// **'Open a ticket'**
  String get ticketOpen;

  /// No description provided for @ticketCategory.
  ///
  /// In en, this message translates to:
  /// **'Topic'**
  String get ticketCategory;

  /// No description provided for @ticketCategoryBug.
  ///
  /// In en, this message translates to:
  /// **'Something is broken'**
  String get ticketCategoryBug;

  /// No description provided for @ticketCategoryQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get ticketCategoryQuestion;

  /// No description provided for @ticketCategoryBilling.
  ///
  /// In en, this message translates to:
  /// **'Plans and payments'**
  String get ticketCategoryBilling;

  /// No description provided for @ticketCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get ticketCategoryOther;

  /// No description provided for @ticketSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get ticketSubject;

  /// No description provided for @ticketMessage.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get ticketMessage;

  /// No description provided for @ticketSend.
  ///
  /// In en, this message translates to:
  /// **'Send ticket'**
  String get ticketSend;

  /// No description provided for @ticketCreated.
  ///
  /// In en, this message translates to:
  /// **'Ticket #{ref} created'**
  String ticketCreated(String ref);

  /// No description provided for @ticketCreatedBody.
  ///
  /// In en, this message translates to:
  /// **'We got it. To make sure we see it right away, send it to us too:'**
  String get ticketCreatedBody;

  /// No description provided for @ticketCreatedNoContact.
  ///
  /// In en, this message translates to:
  /// **'We got it and will get back to you by email.'**
  String get ticketCreatedNoContact;

  /// No description provided for @ticketByEmail.
  ///
  /// In en, this message translates to:
  /// **'Send by email'**
  String get ticketByEmail;

  /// No description provided for @ticketByTelegram.
  ///
  /// In en, this message translates to:
  /// **'Send on Telegram'**
  String get ticketByTelegram;

  /// No description provided for @ticketsMine.
  ///
  /// In en, this message translates to:
  /// **'Your tickets'**
  String get ticketsMine;

  /// No description provided for @ticketStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get ticketStatusOpen;

  /// No description provided for @ticketStatusAnswered.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get ticketStatusAnswered;

  /// No description provided for @ticketStatusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get ticketStatusClosed;

  /// No description provided for @errTicketEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add a subject and a message.'**
  String get errTicketEmpty;

  /// No description provided for @errTicketTooLong.
  ///
  /// In en, this message translates to:
  /// **'That\'s too long. Keep it under {max} characters.'**
  String errTicketTooLong(int max);

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account, your drops and their files, and your support tickets. It can\'t be undone. Enter your password to confirm.'**
  String get deleteAccountBody;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your account was deleted.'**
  String get accountDeleted;

  /// No description provided for @windowMinimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get windowMinimize;

  /// No description provided for @windowMaximize.
  ///
  /// In en, this message translates to:
  /// **'Maximize'**
  String get windowMaximize;

  /// No description provided for @windowRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get windowRestore;

  /// No description provided for @closeTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep Peteca in the top bar?'**
  String get closeTitle;

  /// No description provided for @closeBody.
  ///
  /// In en, this message translates to:
  /// **'Peteca can keep running in the top bar, so you can open it any time and stay visible to nearby devices.'**
  String get closeBody;

  /// No description provided for @closeKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep in top bar'**
  String get closeKeep;

  /// No description provided for @closeQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get closeQuit;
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
      <String>['en', 'es', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
