import 'package:burner/config/firebase_config.dart';
import 'package:burner/l10n/app_localizations.dart';
import 'package:burner/services/app_config_service.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/ui/maintenance_gate.dart';
import 'package:burner/ui/terms_gate.dart';
import 'package:burner/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_firebase.dart';

const config = FirebaseConfig(apiKey: 'k', projectId: 'p', storageBucket: 'b');

Widget host(Widget child) => MaterialApp(
  theme: BurnerTheme.dark(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: child,
);

void main() {
  testWidgets('the maintenance gate shows the pause screen and its message', (
    tester,
  ) async {
    final fake = FakeFirebase()
      ..docs['config/app'] = {
        'maintenance': {'booleanValue': true},
        'message': {'stringValue': 'Back at 3pm'},
      };
    final service = AppConfigService(
      FirestoreClient.anonymous(config, client: fake.clientFor('u', 'e@x.y')),
    );
    await tester.pumpWidget(
      host(MaintenanceGate(service: service, child: const Text('app'))),
    );
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Back at 3pm'), findsOneWidget);
    expect(find.text('app'), findsNothing);

    // Switching maintenance off and checking again brings the app back.
    fake.docs['config/app'] = {
      'maintenance': {'booleanValue': false},
    };
    await tester.tap(find.text('Check again'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('app'), findsOneWidget);
  });

  testWidgets(
    'the maintenance gate lets the app through when there is no switch',
    (tester) async {
      await tester.pumpWidget(
        host(const MaintenanceGate(service: null, child: Text('app'))),
      );
      expect(find.text('app'), findsOneWidget);
    },
  );

  testWidgets('the terms screen offers accept and decline', (tester) async {
    var accepted = false, declined = false;
    await tester.pumpWidget(
      host(
        TermsScreen(
          saving: false,
          onAccept: () => accepted = true,
          onDecline: () => declined = true,
        ),
      ),
    );
    expect(find.text('Terms of use'), findsOneWidget);
    await tester.tap(find.text('I accept'));
    await tester.tap(find.text('Decline and sign out'));
    expect(accepted && declined, isTrue);
  });
}
