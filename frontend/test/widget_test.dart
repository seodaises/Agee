// Smoke test for Âgée: with no stored session, the app boots to role selection.

import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:agee/app.dart';
import 'package:agee/controllers/session_controller.dart';

void main() {
  setUp(() {
    // No stored token → restoreSession finishes without touching the network.
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('launches to the role selection screen', (WidgetTester tester) async {
    final session = SessionController();
    await session.restoreSession();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: const AgeeApp(),
      ),
    );
    await tester.pumpAndSettle();

    // The launch screen asks the user to choose a role.
    expect(find.text('Who is using Âgée?'), findsOneWidget);
    expect(find.text("I'm the Patient"), findsOneWidget);
    expect(find.text("I'm a Caretaker"), findsOneWidget);
  });
}
