import '../config/firebase_config.dart';
import 'google_sign_in_io.dart' if (dart.library.js_interop) 'google_sign_in_web.dart'
    as impl;

/// Google OAuth client ids, from `config/firebase.env.json`. Each platform
/// uses its own client (see OWNER_TODO / CLAUDE.md "Google sign-in").
class GoogleClients {
  const GoogleClients({
    this.web = '',
    this.desktop = '',
    this.desktopSecret = '',
  });

  static const fromEnvironment = GoogleClients(
    web: String.fromEnvironment('PETECA_GOOGLE_WEB_CLIENT_ID'),
    desktop: String.fromEnvironment('PETECA_GOOGLE_DESKTOP_CLIENT_ID'),
    desktopSecret: String.fromEnvironment('PETECA_GOOGLE_DESKTOP_CLIENT_SECRET'),
  );

  /// The "Web client" Firebase creates when Google sign-in is enabled. Used
  /// by the website, and on Android as the server client id (the Android
  /// client itself is matched by package name + signing key).
  final String web;

  /// A "Desktop app" client for Ubuntu and Windows. Google doesn't treat its
  /// secret as confidential for installed apps; it still has to be sent.
  final String desktop;
  final String desktopSecret;
}

/// Gets a Google ID token for [AuthService.signInWithGoogle]: the system
/// account picker on Android, a popup on the web, the browser on the
/// desktop. Null from [signIn] means the user closed it.
abstract class GoogleSignInSource {
  Future<String?> signIn();
}

/// The source for this platform, or null when it isn't configured here.
GoogleSignInSource? createGoogleSignIn(FirebaseConfig config, GoogleClients clients) =>
    impl.createGoogleSignIn(config, clients);
