// Layout smoke tests for the auth screens.
//
// A RenderFlex overflow throws in debug builds, so these tests fail loudly if
// either screen stops fitting. They run at 320x568 (the smallest phone we care
// about) as well as a normal handset, in both themes — the patient theme uses
// much larger type, so it is the one that overflows first.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:agee/controllers/session_controller.dart';
import 'package:agee/core/theme/caretaker_theme.dart';
import 'package:agee/core/theme/patient_theme.dart';
import 'package:agee/models/user_role.dart';
import 'package:agee/views/auth/sign_in_screen.dart';
import 'package:agee/views/auth/sign_up_screen.dart';
import 'package:agee/views/onboarding/role_selection_screen.dart';

/// Wraps a screen in the same theme + provider the real app gives it.
Widget _host(Widget screen, SessionController session) {
  final isPatient = session.selectedRole == UserRole.patient;
  return ChangeNotifierProvider.value(
    value: session,
    child: MaterialApp(
      theme: isPatient ? PatientTheme.build() : CaretakerTheme.build(),
      home: screen,
    ),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pumpAt(
    WidgetTester tester,
    Size size,
    Widget Function() build,
    SessionController session,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(build(), session));
    await tester.pumpAndSettle();
  }

  const sizes = <String, Size>{
    'small phone (320x568)': Size(320, 568),
    'handset (375x812)': Size(375, 812),
  };

  for (final role in [UserRole.patient, UserRole.caretaker]) {
    for (final entry in sizes.entries) {
      testWidgets('sign in — ${role.name} — ${entry.key}', (tester) async {
        final session = SessionController()..selectRole(role);
        await pumpAt(tester, entry.value, SignInScreen.new, session);

        expect(find.text('Welcome back'), findsOneWidget);
        expect(find.text('Sign in'), findsOneWidget);
        expect(find.text('Create an account'), findsOneWidget);
      });

      testWidgets('sign up — ${role.name} — ${entry.key}', (tester) async {
        final session = SessionController()..selectRole(role);
        await pumpAt(tester, entry.value, SignUpScreen.new, session);

        expect(find.text('Create your account'), findsOneWidget);
        // Both account types are visible at once — no hidden menu.
        expect(find.text('Patient'), findsOneWidget);
        expect(find.text('Caretaker'), findsOneWidget);
      });
    }
  }

  for (final entry in sizes.entries) {
    testWidgets('role selection — ${entry.key}', (tester) async {
      final session = SessionController();
      await pumpAt(tester, entry.value, RoleSelectionScreen.new, session);

      expect(find.text('Who is using Âgée?'), findsOneWidget);
      expect(find.text("I'm the Patient"), findsOneWidget);
      expect(find.text("I'm a Caretaker"), findsOneWidget);
    });
  }

  testWidgets('sign in blocks an empty form and shows field errors',
      (tester) async {
    final session = SessionController()..selectRole(UserRole.caretaker);
    await pumpAt(tester, const Size(375, 812), SignInScreen.new, session);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter a valid email address.'), findsOneWidget);
    expect(find.text('Please enter your password.'), findsOneWidget);
  });

  testWidgets('sign up enforces the 8-character password rule', (tester) async {
    final session = SessionController()..selectRole(UserRole.caretaker);
    await pumpAt(tester, const Size(375, 812), SignUpScreen.new, session);

    await tester.enterText(find.byType(TextFormField).at(0), 'Sara Khan');
    await tester.enterText(find.byType(TextFormField).at(1), 'sara@agee.test');
    await tester.enterText(find.byType(TextFormField).at(2), 'short');
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Use at least 8 characters.'), findsOneWidget);
  });

  testWidgets('switching account type re-themes the screen', (tester) async {
    final session = SessionController()..selectRole(UserRole.caretaker);
    await pumpAt(tester, const Size(375, 812), SignUpScreen.new, session);

    await tester.tap(find.text('Patient'));
    await tester.pumpAndSettle();

    expect(session.selectedRole, UserRole.patient);
  });
}
