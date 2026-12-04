/// Build-time feature flags, set with `--dart-define` or in
/// `config/firebase.env.json`.
class Features {
  const Features._();

  /// Shows "Create an account" on the sign-in screen. Off for now: accounts
  /// are created in the Firebase console. Turn on with
  /// `"BURNER_SIGNUP_ENABLED": "true"`.
  ///
  /// Hiding the button doesn't stop someone calling the sign-up API directly;
  /// also disable sign-ups in Firebase Authentication → Settings → User actions.
  static const signUpEnabled = bool.fromEnvironment('BURNER_SIGNUP_ENABLED');

  /// Shows Plans in the account menu and the Premium sheet when a free user
  /// hits a limit. Off by default (users just see the limit message). Turn
  /// on with `"BURNER_PAYWALL_ENABLED": "true"` (config/plans*.env.json).
  static const paywallEnabled = bool.fromEnvironment('BURNER_PAYWALL_ENABLED');

  /// Shows "Try without an account" on the sign-in screen: an anonymous
  /// trial with [TrialLimits.maxSends] sends, then a prompt to sign up.
  /// Needs the Anonymous provider on in Firebase Authentication and
  /// [signUpEnabled] (the trial ends by creating an account). Turn on with
  /// `"BURNER_TRIAL_ENABLED": "true"`.
  /// Shows "Continue with Google" on the sign-in screen, on the platforms
  /// whose Google client id is set (`PETECA_GOOGLE_*_CLIENT_ID`, see
  /// [GoogleClients]). Off until the Google provider and its OAuth clients
  /// are set up. New Google users get an account only when [signUpEnabled];
  /// otherwise only existing accounts (same email) can use it. Turn on with
  /// `"BURNER_GOOGLE_SIGNIN_ENABLED": "true"`.
  static const googleSignInEnabled = bool.fromEnvironment('BURNER_GOOGLE_SIGNIN_ENABLED');

  static const trialEnabled =
      bool.fromEnvironment('BURNER_TRIAL_ENABLED') && signUpEnabled;
}
