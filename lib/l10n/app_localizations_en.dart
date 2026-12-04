// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Peteca';

  @override
  String get betaRibbon =>
      'BETA · Peteca is still in development. Things may change or break.';

  @override
  String get betaShort => 'BETA · in development';

  @override
  String get closedBetaTitle => 'Peteca is in closed beta';

  @override
  String get closedBetaBody =>
      'We\'re testing it with a small group before opening it to everyone. Come back soon!';

  @override
  String get navSend => 'Send';

  @override
  String get navReceive => 'Receive';

  @override
  String get navDropmail => 'Dropmail';

  @override
  String get navMyDrops => 'My drops';

  @override
  String get account => 'Account';

  @override
  String get signedInAs => 'Signed in as';

  @override
  String get tierDev => 'Dev';

  @override
  String get tierFree => 'Free';

  @override
  String get tierPremium => 'Premium';

  @override
  String accountWithTier(String tier) {
    return 'Account · $tier';
  }

  @override
  String get signOut => 'Sign out';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get theme => 'Appearance';

  @override
  String get themeSystem => 'System default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get delete => 'Delete';

  @override
  String get retry => 'Retry';

  @override
  String get tryAgain => 'Try again';

  @override
  String get done => 'Done';

  @override
  String get save => 'Save';

  @override
  String get copy => 'Copy';

  @override
  String get refresh => 'Refresh';

  @override
  String get codeCopied => 'Code copied';

  @override
  String get linkCopied => 'Link copied';

  @override
  String get textCopied => 'Text copied';

  @override
  String get expired => 'Expired';

  @override
  String expiresIn(String time) {
    return 'Expires in $time';
  }

  @override
  String timeLeft(String time) {
    return '$time left';
  }

  @override
  String get ending => 'ending…';

  @override
  String durationMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String durationHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String durationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String fileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String get aTextNote => 'a text note';

  @override
  String joinAnd(String a, String b) {
    return '$a and $b';
  }

  @override
  String get contentText => 'text';

  @override
  String get setupTitle => 'Firebase is not configured';

  @override
  String get setupBody =>
      'Copy config/firebase.env.example.json to config/firebase.env.json, fill in your project values, and run:';

  @override
  String get authWelcomeBack => 'Welcome back';

  @override
  String get authCreateTitle => 'Create your account';

  @override
  String get authSignInSubtitle =>
      'Sign in to send and receive between your devices.';

  @override
  String get authSignUpSubtitle => 'One account for all your devices.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get invalidEmail => 'Enter a valid email';

  @override
  String get passwordTooShort => 'At least 6 characters';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get signIn => 'Sign in';

  @override
  String get createAccount => 'Create account';

  @override
  String get haveAccount => 'Already have an account? Sign in';

  @override
  String get tryWithoutAccount => 'Try without an account';

  @override
  String tryWithoutAccountHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count free sends, no sign-up',
      one: '1 free send, no sign-up',
    );
    return '$_temp0';
  }

  @override
  String trialBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trial: $count free sends left',
      one: 'Trial: 1 free send left',
      zero: 'Your free tries are used up',
    );
    return '$_temp0';
  }

  @override
  String get trialAccount => 'Trying Peteca, no account';

  @override
  String get trialLeave => 'Leave the trial';

  @override
  String get trialUsedUpTitle => 'Your free tries are used up';

  @override
  String get trialUsedUpBody =>
      'Create a free account to keep sending. What you sent stays with it, and Premium is one tap away.';

  @override
  String get notNow => 'Not now';

  @override
  String get errTrialNeedsAccount => 'Public links and Nearby need an account.';

  @override
  String get premiumNeedsAccount => 'Create an account to buy Premium.';

  @override
  String get newHere => 'New here? Create an account';

  @override
  String get resetEnterEmail =>
      'Enter your email first, then tap \"Forgot password?\".';

  @override
  String resetSent(String email) {
    return 'Password reset email sent to $email';
  }

  @override
  String get heroTitle => 'Move files between\nyour devices in seconds.';

  @override
  String get heroSubtitle =>
      'Drop a file, get a code. Open it anywhere. Then it burns.';

  @override
  String get featureCodeTitle => 'Code, link or QR';

  @override
  String get featureCodeBody => 'Pick it up on any device, no cables.';

  @override
  String get featureNearbyTitle => 'Nearby';

  @override
  String get featureNearbyBody =>
      'Find devices around you over Bluetooth, confirm with a code.';

  @override
  String get featureBurnTitle => 'Burns on its own';

  @override
  String get featureBurnBody =>
      'Drops expire, and can vanish after the first open.';

  @override
  String get sendTitle => 'Send';

  @override
  String get sendSubtitleMobile =>
      'Pick files or share them to Peteca from any app.';

  @override
  String get sendSubtitleDesktop =>
      'Drop files or text, then share a code, link or QR.';

  @override
  String get newDrop => 'New drop';

  @override
  String get dropZoneRelease => 'Release to add';

  @override
  String get dropZoneMobile => 'Choose files to send';

  @override
  String get dropZoneDesktop => 'Drag files here';

  @override
  String dropZoneHintMobile(int mb) {
    return 'Up to $mb MB per drop · or Share → Peteca from any app';
  }

  @override
  String dropZoneHintDesktop(int mb) {
    return 'or browse · up to $mb MB per drop';
  }

  @override
  String get browseFiles => 'Browse files';

  @override
  String filesSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0 · $size';
  }

  @override
  String get clearAll => 'Clear all';

  @override
  String removeFile(String name) {
    return 'Remove $name';
  }

  @override
  String get textLabel => 'Text (optional)';

  @override
  String get textHint => 'A note, link or snippet…';

  @override
  String get options => 'Options';

  @override
  String get expiresAfter => 'Expires after';

  @override
  String get publicLink => 'Public link';

  @override
  String get publicLinkHint =>
      'Anyone with the link can open it once, without signing in.';

  @override
  String get burnAfterOpen => 'Burn after first open';

  @override
  String get burnHintPublic => 'Public links always burn when opened.';

  @override
  String get burnHint => 'Only the first device to open the code gets it.';

  @override
  String get creatingDrop => 'Creating drop…';

  @override
  String uploadingPercent(int percent) {
    return 'Uploading… $percent%';
  }

  @override
  String get createPublicLink => 'Create public link';

  @override
  String createDrop(String duration) {
    return 'Create drop · $duration';
  }

  @override
  String get sendNearby => 'Send to a nearby device';

  @override
  String get nearbyPublicNote =>
      'Nearby sends privately to one device. Turn off Public link to use it.';

  @override
  String get deliveredBurns => 'Delivered. It burns after they open it.';

  @override
  String addedShared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count shared files. Choose how to send.',
      one: 'Added 1 shared file. Choose how to send.',
    );
    return '$_temp0';
  }

  @override
  String skippedFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Skipped $count items that aren\'t files (folders aren\'t supported yet).',
      one: 'Skipped 1 item that isn\'t a file (folders aren\'t supported yet).',
    );
    return '$_temp0';
  }

  @override
  String filePickerError(String error) {
    return 'Could not open the file picker: $error';
  }

  @override
  String get dropReady => 'Drop ready';

  @override
  String get publicLinkReady => 'Public link ready';

  @override
  String get burnsAfterFirstOpen => 'Burns after first open';

  @override
  String get publicLinkOnce =>
      'Anyone with the link can open it once, no sign-in needed.';

  @override
  String get setWebUrl => 'Set BURNER_WEB_URL to create public links.';

  @override
  String get copyCode => 'Copy code';

  @override
  String get copyLink => 'Copy link';

  @override
  String get qrLabel => 'QR code for this drop';

  @override
  String codeSemantics(String code) {
    return 'Code $code';
  }

  @override
  String get receiveTitle => 'Receive';

  @override
  String get receiveSubtitle =>
      'Enter a code, paste a link, or let a nearby device find you.';

  @override
  String get pasteAndOpen => 'Paste and open';

  @override
  String get openDrop => 'Open drop';

  @override
  String get codeInvalid =>
      'Enter a 6-character code like ABC-234, or paste a Peteca link.';

  @override
  String noDropFound(String code) {
    return 'No drop found for $code. It may have expired or already been burned.';
  }

  @override
  String burnFailed(String error) {
    return 'Could not burn this drop: $error';
  }

  @override
  String get sectionNearby => 'Nearby';

  @override
  String savedTo(String path) {
    return 'Saved to $path';
  }

  @override
  String savedFile(String name) {
    return 'Saved $name';
  }

  @override
  String downloadedFile(String name) {
    return 'Downloaded $name';
  }

  @override
  String get sharedWithYou => 'Shared with you';

  @override
  String get burnedTitle => 'This drop is now burned';

  @override
  String get burnedBody =>
      'Nobody else can open it. Save what you need before leaving this page.';

  @override
  String get textSection => 'Text';

  @override
  String get download => 'Download';

  @override
  String get copyText => 'Copy text';

  @override
  String get downloadAll => 'Download all';

  @override
  String downloadFile(String name) {
    return 'Download $name';
  }

  @override
  String get saved => 'Saved';

  @override
  String get historyTitle => 'My drops';

  @override
  String get historySubtitle => 'Everything you sent, and how it was used.';

  @override
  String get statSent => 'Sent';

  @override
  String get statUploaded => 'Uploaded';

  @override
  String get statReceived => 'Received';

  @override
  String get statDownloaded => 'Downloaded';

  @override
  String get noDropsTitle => 'No drops yet';

  @override
  String get noDropsBody =>
      'Files and notes you send show up here until they expire.';

  @override
  String activeSection(int count) {
    return 'Active · $count';
  }

  @override
  String pastSection(int count) {
    return 'Expired or burned · $count';
  }

  @override
  String get cleanUp => 'Clean up';

  @override
  String get nothingToClean => 'Nothing to clean up';

  @override
  String removedOld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Removed $count old drops',
      one: 'Removed 1 old drop',
    );
    return '$_temp0';
  }

  @override
  String get deletePublicTitle => 'Delete this public link?';

  @override
  String deleteDropTitle(String code) {
    return 'Delete $code?';
  }

  @override
  String get deleteBody =>
      'The code stops working and its files are deleted. This cannot be undone.';

  @override
  String get dropDeleted => 'Drop deleted';

  @override
  String get statusBurned => 'Burned';

  @override
  String openedTimes(int count) {
    return 'Opened $count×';
  }

  @override
  String get burnOnOpen => 'Burn on open';

  @override
  String get showLink => 'Show link';

  @override
  String get showCode => 'Show code';

  @override
  String get nothingHere => 'Nothing here';

  @override
  String get linkUsedOrExpired =>
      'This link has expired or was already opened.';

  @override
  String get linkJustOpened =>
      'This link was just opened by someone else, or it expired.';

  @override
  String get openBurner => 'Open Peteca';

  @override
  String get getBurner => 'Get Peteca';

  @override
  String get someoneSentYou => 'Someone sent you a peteca';

  @override
  String get opensOnce =>
      'It opens only once. After you open it the link stops working, so open it on the device where you want to keep it.';

  @override
  String get open => 'Open';

  @override
  String get publicBurned => 'The link no longer works.';

  @override
  String publicDownloadWithin(int minutes) {
    return 'Download the files within $minutes minutes.';
  }

  @override
  String get publicSaveBefore => 'Save what you need before leaving this page.';

  @override
  String get nearbyReceiveTitle => 'Receive from nearby';

  @override
  String get nearbyReceiveBody =>
      'Let Peteca devices around you find this one for 10 minutes.';

  @override
  String get beVisible => 'Be visible';

  @override
  String get visible => 'Visible';

  @override
  String visibleAs(String name) {
    return 'Visible as $name';
  }

  @override
  String get visibleBody =>
      'Nearby Peteca devices can ask to send you files. You always choose whether to accept.';

  @override
  String get visibleAccountOnly =>
      'Your other signed-in devices can find this one. Turn on Bluetooth so people nearby can too.';

  @override
  String get visibleWeb =>
      'Your other signed-in devices can find this one. To be found by people nearby, use the Peteca app on Ubuntu or Android.';

  @override
  String get stop => 'Stop';

  @override
  String receivingFrom(String name) {
    return 'Receiving from $name';
  }

  @override
  String get receivingBody =>
      'It opens here automatically when the upload finishes.';

  @override
  String get deviceName => 'Device name';

  @override
  String get deviceDefaultPhone => 'Android phone';

  @override
  String get deviceDefaultComputer => 'Ubuntu computer';

  @override
  String get deviceDefaultBrowser => 'Web browser';

  @override
  String get deviceNameLabel => 'Shown to nearby devices';

  @override
  String get deviceNameHelper => 'Your account email is shown next to it.';

  @override
  String wantsToSend(String name, String what) {
    return '$name wants to send you $what';
  }

  @override
  String filesWithSize(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0 ($size)';
  }

  @override
  String acceptOnlyIf(String name) {
    return 'Accept only if $name shows this same code.';
  }

  @override
  String get decline => 'Decline';

  @override
  String get accept => 'Accept';

  @override
  String checkCodeSemantics(String digits) {
    return 'Check code $digits';
  }

  @override
  String get nearbySendTitle => 'Send to a nearby device';

  @override
  String get nearbySendBody =>
      'Your signed-in devices and Peteca devices around you with \"Be visible\" on. Bluetooth only finds them; files go over the internet, encrypted in transit.';

  @override
  String get nearbyEmptyHint =>
      'On the other device, open Peteca → Receive → Be visible.';

  @override
  String get findWithBluetooth => 'Find with Bluetooth';

  @override
  String get findWithBluetoothHint =>
      'Chrome and Edge can find Peteca devices around you. Pick one in the browser\'s list.';

  @override
  String get sectionYourDevices => 'Your devices';

  @override
  String get sectionAround => 'Around you';

  @override
  String get proximityVeryClose => 'Very close';

  @override
  String get proximityClose => 'Close';

  @override
  String get proximityInRange => 'In range';

  @override
  String get proximityYourDevice => 'Your device';

  @override
  String waitingFor(String name) {
    return 'Waiting for $name';
  }

  @override
  String checkThat(String name) {
    return 'Check that $name shows this code, then tap Accept there.';
  }

  @override
  String get cancelRequest => 'Cancel request';

  @override
  String get acceptedSending => 'Accepted, sending…';

  @override
  String get preparing => 'Preparing';

  @override
  String percentUploaded(int percent) {
    return '$percent% uploaded';
  }

  @override
  String sentTo(String name) {
    return 'Sent to $name';
  }

  @override
  String get openingOnTheirScreen => 'It\'s opening on their screen now.';

  @override
  String declinedBy(String name) {
    return '$name declined';
  }

  @override
  String get nothingUploaded => 'Nothing was uploaded.';

  @override
  String get chooseAnother => 'Choose another device';

  @override
  String get couldntSend => 'Couldn\'t send';

  @override
  String get somethingWrong => 'Something went wrong.';

  @override
  String get theOtherDevice => 'the other device';

  @override
  String noAnswer(String name) {
    return 'No answer from $name. The request expired.';
  }

  @override
  String get senderCancelled => 'The sender cancelled.';

  @override
  String get btOffTitle => 'Bluetooth is off';

  @override
  String get btOffBody =>
      'Turn on Bluetooth so nearby devices can find each other. Files still travel over the internet.';

  @override
  String get btDeniedTitle => 'Bluetooth permission needed';

  @override
  String get btDeniedBody =>
      'Allow \"Nearby devices\" for Peteca in your system settings, then try again.';

  @override
  String get btUnsupportedTitle => 'Bluetooth isn\'t available here';

  @override
  String get btUnsupportedBody =>
      'You can still send to your own signed-in devices, or with a code or link.';

  @override
  String get turnOnBluetooth => 'Turn on Bluetooth';

  @override
  String get errWrongCredentials => 'Wrong email or password.';

  @override
  String get errEmailExists => 'An account with this email already exists.';

  @override
  String get errInvalidEmail => 'That email address is not valid.';

  @override
  String get filesConsentTitle => 'Before your first send';

  @override
  String get filesConsentIntro =>
      'To send, Peteca has to handle what you share. Here\'s how:';

  @override
  String get filesConsentStored =>
      'Your files and text are uploaded to Peteca\'s cloud storage (Google Cloud), encrypted in transit and at rest.';

  @override
  String get filesConsentDeleted =>
      'They\'re deleted when the drop expires, or once it\'s opened if you pick burn after first open. You can delete them sooner in My drops.';

  @override
  String get filesConsentAccess =>
      'Only someone with the code or link, or your own devices, can open them. Peteca doesn\'t use your content for anything else.';

  @override
  String get filesConsentRights =>
      'Send only what you have the right to share.';

  @override
  String get filesConsentAgree => 'I agree';

  @override
  String get cookieTitle => 'Cookies and storage';

  @override
  String get cookieBody =>
      'Peteca keeps what it needs on this browser to sign you in and stay secure. With your OK it also measures how the app is used (Google Analytics) and reports errors, to improve it. You can change this later in the account menu.';

  @override
  String get cookieAccept => 'Accept';

  @override
  String get cookieEssential => 'Essential only';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get errGoogleNoAccount =>
      'There\'s no Peteca account for this Google account yet.';

  @override
  String get errGoogleOtherAccount =>
      'Choose the Google account you signed in with.';

  @override
  String get errGoogleFailed =>
      'Signing in with Google didn\'t work. Try again.';

  @override
  String get deleteConfirmWithGoogle => 'Confirm with Google';

  @override
  String get deleteGoogleHint =>
      'To confirm it\'s you, sign in with Google again.';

  @override
  String get errSignInDisabled =>
      'Email/password sign-in is disabled in the Firebase console.';

  @override
  String get errTooManyAttempts => 'Too many attempts. Try again later.';

  @override
  String get errBotCheck =>
      'We couldn\'t confirm you\'re not a bot. Try again.';

  @override
  String get errUserDisabled => 'This account has been disabled.';

  @override
  String get errPermissionDenied =>
      'Permission denied. Check that the Firebase rules are deployed.';

  @override
  String get errNotFound =>
      'Not found. The code may be wrong, expired or already burned.';

  @override
  String get errNotSignedIn => 'You are not signed in.';

  @override
  String get errWeakPassword => 'Password must be at least 6 characters.';

  @override
  String get errNetwork =>
      'Network error. Check your connection and try again.';

  @override
  String get errEmptyDrop => 'Add some text or at least one file.';

  @override
  String errTextTooLong(int max) {
    return 'Text is too long (max $max characters).';
  }

  @override
  String errTooManyFiles(int max) {
    return 'Too many files (max $max per drop).';
  }

  @override
  String get errTtlTooLong => 'Expiry can be at most 7 days.';

  @override
  String errDropTooLarge(int mb) {
    return 'A drop can be at most $mb MB.';
  }

  @override
  String errTierDropTooLarge(int mb) {
    return 'This drop is over your plan\'s limit of $mb MB per drop.';
  }

  @override
  String get errDropmailPremium => 'Dropmail is part of Premium.';

  @override
  String errTierQuota(int mb) {
    return 'You have reached your sending limit ($mb MB per day). Try again later.';
  }

  @override
  String get maintenanceTitle => 'Peteca is taking a break';

  @override
  String get maintenanceBody =>
      'We are doing some maintenance. Please try again in a little while.';

  @override
  String get maintenanceCheckAgain => 'Check again';

  @override
  String get termsTitle => 'Terms of use';

  @override
  String get termsIntro =>
      'Before you start, please read and accept these terms.';

  @override
  String get termsContent =>
      '1. Share only what you have the right to share. No illegal, abusive or harmful content, and no malware.\n\n2. Drops are temporary. They expire or burn after being opened, and Peteca does not promise delivery or keep copies.\n\n3. Anyone who has a drop code or link can open it. Peteca does not encrypt files end to end, so do not share secrets you are not ready to expose.\n\n4. Peteca is provided as is, without warranty. Usage may be limited, paused or suspended, for example for abuse or maintenance.\n\n5. We record that you accepted these terms (version and date).';

  @override
  String get termsAccept => 'I accept';

  @override
  String get termsDecline => 'Decline and sign out';

  @override
  String get termsLoadError =>
      'Could not load your account. Check your connection.';

  @override
  String get trayOpen => 'Open Peteca';

  @override
  String get traySendFiles => 'Send files…';

  @override
  String get trayReceive => 'Receive a code';

  @override
  String get trayBeVisible => 'Be visible nearby';

  @override
  String get trayStartAtLogin => 'Start with Ubuntu';

  @override
  String get trayQuit => 'Quit Peteca';

  @override
  String get showInFolder => 'Show in folder';

  @override
  String get stayVisible => 'Stay visible';

  @override
  String get stayVisibleHint => 'Keep receiving even when Peteca is closed.';

  @override
  String get visibleToEveryone => 'Visible to people nearby';

  @override
  String get visibleToEveryoneHint =>
      'Anyone with Peteca nearby can send to you. Off: only your own devices.';

  @override
  String acceptAlways(String name) {
    return 'Always accept from $name';
  }

  @override
  String notifReceivedTitle(String name) {
    return 'Received from $name';
  }

  @override
  String notifReceivedFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files saved',
      one: '1 file saved',
    );
    return '$_temp0';
  }

  @override
  String get notifReceivedText => 'A text note';

  @override
  String notifReceivedFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files could not be saved',
      one: '1 file could not be saved',
    );
    return '$_temp0';
  }

  @override
  String get notifTapToReview => 'Tap to review';

  @override
  String notifCheckCode(String code) {
    return 'Code $code · tap to review';
  }

  @override
  String andMoreFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more files',
      one: 'and 1 more file',
    );
    return '$_temp0';
  }

  @override
  String get backgroundTitle => 'Peteca is visible nearby';

  @override
  String backgroundBody(String name) {
    return 'Ready to receive as $name';
  }

  @override
  String textFrom(String name) {
    return 'Text from $name';
  }

  @override
  String updateAvailable(String version) {
    return 'Peteca $version is available';
  }

  @override
  String updateReady(String version) {
    return 'Peteca $version is ready to install';
  }

  @override
  String updateDownloading(String version, int percent) {
    return 'Downloading Peteca $version… $percent%';
  }

  @override
  String get updateInstalling => 'Installing the update…';

  @override
  String updateFailed(String version) {
    return 'Could not update to $version';
  }

  @override
  String get updateNow => 'Update';

  @override
  String get updateRestart => 'Update and restart';

  @override
  String get updateLater => 'Later';

  @override
  String get automaticUpdates => 'Automatic updates';

  @override
  String get shareDiagnostics => 'Share usage and crash reports';

  @override
  String get checkForUpdates => 'Check for updates';

  @override
  String get plans => 'Plans';

  @override
  String get premiumTitle => 'Peteca Premium';

  @override
  String get premiumSubtitle =>
      'Bigger drops and your own Dropmail. Pay once, no subscription.';

  @override
  String get premiumFeatureDrops => 'Drops up to 80, 150 or 250 MB';

  @override
  String get premiumFeatureDropmail =>
      'Dropmail: send to your own devices, even when they\'re off';

  @override
  String get premiumFeatureDaily => 'Up to 2 GB per day';

  @override
  String get premiumFeatureOnce =>
      'Pay once with PIX or card. It doesn\'t renew by itself.';

  @override
  String get premiumFeatureOncePlay =>
      'Pay once with Google Play. It doesn\'t renew by itself.';

  @override
  String get premiumSizeLabel => 'Drop size';

  @override
  String get premiumDurationLabel => 'For how long';

  @override
  String premiumMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String get premiumYear => '1 year';

  @override
  String premiumPerMonth(String price) {
    return '$price/month';
  }

  @override
  String premiumSave(int percent) {
    return 'Save $percent%';
  }

  @override
  String premiumPay(String price) {
    return 'Pay $price';
  }

  @override
  String premiumActive(int mb, String date) {
    return 'Premium $mb MB until $date';
  }

  @override
  String get premiumExtend => 'Buying again adds the time to your plan.';

  @override
  String get premiumSandbox => 'Test mode: nothing is really charged.';

  @override
  String get premiumWaiting => 'Waiting for the payment to be confirmed…';

  @override
  String get premiumWaitingHint =>
      'Finish paying on the page that opened. This updates by itself.';

  @override
  String get premiumCheckAgain => 'I\'ve paid, check again';

  @override
  String get premiumActivated => 'Premium is on. Enjoy!';

  @override
  String get premiumUnavailable =>
      'Purchases aren\'t available on this device right now.';

  @override
  String get premiumTestersOnly => 'Test payments are only open to testers.';

  @override
  String get dropmailSubtitle =>
      'Files and notes you send to yourself. Every device signed in to your account gets them, even one that was off.';

  @override
  String get dropmailEmpty => 'Nothing here yet';

  @override
  String get dropmailEmptyHint =>
      'On Send, choose To my Dropmail. Your other devices pick it up the next time Peteca opens.';

  @override
  String get dropmailLockedTitle => 'Dropmail is part of Premium';

  @override
  String get dropmailLockedBody =>
      'Send files to your own devices like a mailbox. They wait up to 7 days, even if the device is off.';

  @override
  String get seePlans => 'See plans';

  @override
  String get sendToDropmail => 'To my Dropmail';

  @override
  String get sentToDropmail =>
      'In your Dropmail. Your other devices get it when Peteca opens.';

  @override
  String dropmailFrom(String name, String when) {
    return 'From $name · $when';
  }

  @override
  String get dropmailNew => 'New';

  @override
  String get dropmailRemove => 'Remove from Dropmail';

  @override
  String get dropmailRemoved => 'Removed from all your devices.';

  @override
  String notifDropmailTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new in Dropmail',
      one: 'New in Dropmail',
    );
    return '$_temp0';
  }

  @override
  String notifDropmailBody(String name) {
    return 'From $name';
  }

  @override
  String get checkoutOpened =>
      'Finish the payment in your browser. Your plan is activated once the payment is confirmed.';

  @override
  String get checkoutFailed => 'Could not open the payment page.';

  @override
  String get help => 'Help & support';

  @override
  String get faqTitle => 'Frequently asked questions';

  @override
  String get faqSendQ => 'How do I send files?';

  @override
  String get faqSendA =>
      'On Send, drag files in (or pick them) and create the drop. Share the code, the link or the QR code; the other device opens it on Receive. Nearby sends straight to a device close to you.';

  @override
  String get faqExpiryQ => 'How long do drops last?';

  @override
  String get faqExpiryA =>
      'You choose: 10 minutes to 7 days. Burn-after-read drops disappear after the first open, and public links always burn once opened.';

  @override
  String get faqNearbyQ => 'Why can\'t I see my other device nearby?';

  @override
  String get faqNearbyA =>
      'Both devices need to be signed in, and the receiving one must be visible (Receive → Be visible). Your own devices always find each other; people nearby need Bluetooth on. A browser only sees your own devices.';

  @override
  String get faqLimitsQ => 'What are the limits?';

  @override
  String faqLimitsA(int dropMb, int dayMb) {
    return 'On the free plan: up to $dropMb MB per drop and $dayMb MB per day, 20 files per drop. Premium raises a drop to 80, 150 or 250 MB and adds Dropmail.';
  }

  @override
  String get faqDownloadsQ => 'Where do downloads go?';

  @override
  String get faqDownloadsA =>
      'Ubuntu: your Downloads folder. Android: Download/Peteca. Web: your browser\'s downloads. Tap Show in folder after a download to open it.';

  @override
  String get faqPrivacyQ => 'Is it private?';

  @override
  String get faqPrivacyA =>
      'Only signed-in users can open drops, and only with the code or link. Files are not end-to-end encrypted, so don\'t send secrets you aren\'t ready to expose.';

  @override
  String get faqDataQ => 'What data does Peteca collect?';

  @override
  String get faqDataA =>
      'Anonymous usage events (like \"a drop was sent\", its size and how long it took) and crash reports, to fix bugs and improve the app. They use a random id for this device, never your email, codes, file names or text. Turn it off in the account menu: Share usage and crash reports.';

  @override
  String get supportStillNeed => 'Still need help?';

  @override
  String get supportStillNeedBody =>
      'Open a ticket and tell us what happened. We\'ll answer by email.';

  @override
  String get ticketOpen => 'Open a ticket';

  @override
  String get ticketCategory => 'Topic';

  @override
  String get ticketCategoryBug => 'Something is broken';

  @override
  String get ticketCategoryQuestion => 'Question';

  @override
  String get ticketCategoryBilling => 'Plans and payments';

  @override
  String get ticketCategoryOther => 'Other';

  @override
  String get ticketSubject => 'Subject';

  @override
  String get ticketMessage => 'What happened?';

  @override
  String get ticketSend => 'Send ticket';

  @override
  String ticketCreated(String ref) {
    return 'Ticket #$ref created';
  }

  @override
  String get ticketCreatedBody =>
      'We got it. To make sure we see it right away, send it to us too:';

  @override
  String get ticketCreatedNoContact =>
      'We got it and will get back to you by email.';

  @override
  String get ticketByEmail => 'Send by email';

  @override
  String get ticketByTelegram => 'Send on Telegram';

  @override
  String get ticketsMine => 'Your tickets';

  @override
  String get ticketStatusOpen => 'Open';

  @override
  String get ticketStatusAnswered => 'Answered';

  @override
  String get ticketStatusClosed => 'Closed';

  @override
  String get errTicketEmpty => 'Add a subject and a message.';

  @override
  String errTicketTooLong(int max) {
    return 'That\'s too long. Keep it under $max characters.';
  }

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'This permanently deletes your account, your drops and their files, and your support tickets. It can\'t be undone. Enter your password to confirm.';

  @override
  String get accountDeleted => 'Your account was deleted.';

  @override
  String get windowMinimize => 'Minimize';

  @override
  String get windowMaximize => 'Maximize';

  @override
  String get windowRestore => 'Restore';

  @override
  String get closeTitle => 'Keep Peteca in the top bar?';

  @override
  String get closeBody =>
      'Peteca can keep running in the top bar, so you can open it any time and stay visible to nearby devices.';

  @override
  String get closeKeep => 'Keep in top bar';

  @override
  String get closeQuit => 'Quit';
}
