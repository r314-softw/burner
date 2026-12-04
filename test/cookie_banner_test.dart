import 'package:burner/l10n/app_localizations.dart';
import 'package:burner/telemetry/analytics_client.dart';
import 'package:burner/telemetry/telemetry.dart';
import 'package:burner/ui/cookie_banner.dart';
import 'package:burner/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<Telemetry> pump(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final t = Telemetry(
      analytics: AnalyticsClient(
        measurementId: 'G-X',
        apiSecret: 's',
        client: MockClient((_) async => http.Response('', 204)),
      ),
    );
    await tester.runAsync(() => t.load(askFirst: true));
    await tester.pumpWidget(MaterialApp(
      theme: BurnerTheme.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: CookieBanner(telemetry: t, child: const Scaffold(body: Text('app'))),
    ));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return t;
  }

  for (final (button, analytics) in [('Accept', true), ('Essential only', false)]) {
    testWidgets('"$button" closes the banner and sets analytics to $analytics', (tester) async {
      final t = await pump(tester);
      expect(find.text('Cookies and storage'), findsOneWidget);
      expect(find.text('app'), findsOneWidget);
      await tester.tap(find.text(button));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
      expect(find.text('Cookies and storage'), findsNothing);
      expect(t.enabled, analytics);
      t.analytics!.dispose(); // its batching timer
    });
  }
}
