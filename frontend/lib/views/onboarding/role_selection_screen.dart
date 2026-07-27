import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_role.dart';
import '../../controllers/session_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../widgets/brand_mark.dart';
import '../auth/sign_in_screen.dart';

/// Launch screen: choose Patient or Caretaker.
///
/// This single choice drives the entire downstream experience — theme, default
/// sign-up role, and which dashboard the user lands on. Admin is deliberately
/// absent (provisioned server-side, per the RBAC model).
class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  void _choose(BuildContext context, UserRole role) {
    context.read<SessionController>().selectRole(role);
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SignInScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.mist,
      // Centred by the Spacers when there is room, scrollable when there is
      // not. Without this the content overflows on a short phone (or once the
      // OS font scale is raised — which this audience often does).
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    const Spacer(flex: 2),
                    const BrandMark(large: true),
                    const Spacer(flex: 1),
                    Text(
                      'Who is using Âgée?',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'You can change this later by signing out.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppPalette.slate, fontSize: 15),
                    ),
                    const SizedBox(height: 32),
                    _RoleCard(
                      title: "I'm the Patient",
                      subtitle:
                          'Big buttons, voice help from Raha, and one-tap SOS.',
                      icon: Icons.elderly_rounded,
                      color: AppPalette.brand,
                      onTap: () => _choose(context, UserRole.patient),
                    ),
                    const SizedBox(height: 16),
                    _RoleCard(
                      title: "I'm a Caretaker",
                      subtitle:
                          'Track medications, get alerts, and manage care links.',
                      icon: Icons.medical_services_rounded,
                      color: AppPalette.brandDark,
                      onTap: () => _choose(context, UserRole.caretaker),
                    ),
                    const Spacer(flex: 3),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppPalette.line),
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppPalette.ink)),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        style: const TextStyle(
                            fontSize: 14,
                            color: AppPalette.slate,
                            height: 1.3)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppPalette.slate),
            ],
          ),
        ),
      ),
    );
  }
}
