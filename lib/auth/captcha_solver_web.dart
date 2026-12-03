import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../config/firebase_config.dart';
import 'bot_check.dart';

CaptchaSolver? createCaptchaSolver(FirebaseConfig config) => WebCaptchaSolver();

@JS('grecaptcha.enterprise')
external _Enterprise? get _enterprise;

extension type _Enterprise._(JSObject _) implements JSObject {
  external void ready(JSFunction callback);
  external JSPromise<JSString> execute(String siteKey, _Options options);
}

extension type _Options._(JSObject _) implements JSObject {
  external factory _Options({String action});
}

/// Loads Google's reCAPTCHA Enterprise script (score-based, no puzzle) once
/// and asks it for a token.
class WebCaptchaSolver implements CaptchaSolver {
  Future<void>? _loading;

  @override
  BotClient get client => BotClient.web;

  @override
  bool get interactive => false;

  @override
  Future<String> solve(String siteKey, BotAction action) async {
    await (_loading ??= _load(siteKey).catchError((Object e) {
      _loading = null;
      throw e;
    }));
    final enterprise = _enterprise!;
    final ready = Completer<void>();
    enterprise.ready((() => ready.complete()).toJS);
    await ready.future.timeout(const Duration(seconds: 20));
    final token = await enterprise
        .execute(siteKey, _Options(action: action.name))
        .toDart
        .timeout(const Duration(seconds: 20));
    return token.toDart;
  }

  Future<void> _load(String siteKey) {
    if (_enterprise != null) return Future.value();
    final done = Completer<void>();
    final script = web.HTMLScriptElement()
      ..src = 'https://www.google.com/recaptcha/enterprise.js?render=${Uri.encodeComponent(siteKey)}'
      ..async = true;
    script.onload = ((web.Event _) => done.complete()).toJS;
    script.onerror = ((web.Event _) => done.completeError(StateError('reCAPTCHA did not load'))).toJS;
    web.document.head!.append(script);
    return done.future.timeout(const Duration(seconds: 20));
  }
}
