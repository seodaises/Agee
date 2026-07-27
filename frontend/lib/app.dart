import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/session_controller.dart';
import 'core/theme/app_palette.dart';
import 'core/theme/caretaker_theme.dart';
import 'core/theme/patient_theme.dart';
import 'models/user_role.dart';
import 'views/caretaker/caretaker_dashboard.dart';
import 'views/onboarding/role_selection_screen.dart';
import 'views/patient/patient_dashboard.dart';
import 'widgets/brand_mark.dart';

/// Root widget.
///
/// Two jobs, both driven by [SessionController]:
///
///  * **Theme** — the active [ThemeData] follows the selected role, so the same
///    screens render in the elderly-optimised patient theme or the modern
///    caretaker theme. Before a role exists we use the neutral caretaker theme
///    for the launch screen itself.
///  * **Entry point** — a restored session goes straight to its dashboard;
///    otherwise the user starts at role selection.
class AgeeApp extends StatelessWidget {
  const AgeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();

    final theme = switch (session.selectedRole) {
      UserRole.patient => PatientTheme.build(),
      _ => CaretakerTheme.build(),
    };

    return MaterialApp(
      title: 'Âgée',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: _Entry(session: session),
    );
  }
}

class _Entry extends StatelessWidget {
  final SessionController session;
  const _Entry({required this.session});

  @override
  Widget build(BuildContext context) {
    if (session.isRestoring) return const _SplashScreen();

    if (session.isAuthenticated) {
      return session.user!.role == UserRole.patient
          ? const PatientDashboard()
          : const CaretakerDashboard();
    }

    return const RoleSelectionScreen();
  }
}

/// Shown only while a stored token is being checked against the server.
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppPalette.mist,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandMark(large: true),
            SizedBox(height: 36),
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppPalette.brand,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
