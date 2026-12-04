import 'package:burner/config/web_access.dart';
import 'package:burner/l10n/app_localizations.dart';
import 'package:burner/ui/beta.dart';
import 'package:burner/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  const key = 'k3y';
  Future<bool> allowed(String url, {bool isWeb = true, String k = key}) =>
      WebAccess.allowed(Uri.parse(url), isWeb: isWeb, key: k);

  test('the deployed site is closed without the key', () async {
    expect(await allowed('https://berner-314.web.app/'), isFalse);
    expect(await allowed('https://berner-314.web.app/?access=wrong'), isFalse);
  });

  test('the key opens it, and the browser remembers', () async {
    expect(await allowed('https://berner-314.web.app/?access=$key'), isTrue);
    expect(await allowed('https://berner-314.web.app/'), isTrue);
    expect(await allowed('https://berner-314.web.app/?checkout=order1234567'), isTrue);
  });

  test('a changed key closes it again', () async {
    expect(await allowed('https://berner-314.web.app/?access=$key'), isTrue);
    expect(await allowed('https://berner-314.web.app/', k: 'new-key'), isFalse);
  });

  test('public links still open', () async {
    expect(await allowed('https://berner-314.web.app/?p=AbCdEfGhIjKlMnOpQrStUvWx'), isTrue);
  });

  test('local builds, apps and an empty key are never gated', () async {
    expect(await allowed('http://localhost:8099/'), isTrue);
    expect(await allowed('http://127.0.0.1:5000/'), isTrue);
    expect(await allowed('http://app.localhost/'), isTrue);
    expect(await allowed('https://berner-314.web.app/', isWeb: false), isTrue);
    expect(await allowed('https://berner-314.web.app/', k: ''), isTrue);
  });

  testWidgets('the closed page and the beta strip', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: BurnerTheme.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('pt'),
      builder: (context, child) => BetaRibbon(child: child!),
      home: const ClosedBetaPage(languageMenu: false),
    ));
    await tester.pump();
    expect(find.text('A Peteca está em beta fechado'), findsOneWidget);
    expect(find.textContaining('BETA'), findsOneWidget);
  });
}
