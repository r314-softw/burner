import '../config/firebase_config.dart';
import 'bot_check.dart';
import 'captcha_solver_io.dart' if (dart.library.js_interop) 'captcha_solver_web.dart'
    as impl;

/// The platform's reCAPTCHA token source: the reCAPTCHA script on web, the
/// native SDK on Android (`burner/recaptcha`), the browser on the desktop.
CaptchaSolver? createCaptchaSolver(FirebaseConfig config) => impl.createCaptchaSolver(config);
