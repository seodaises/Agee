import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/session_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../models/user_role.dart';
import '../caretaker/caretaker_dashboard.dart';
import '../patient/patient_dashboard.dart';
import 'widgets/auth_field.dart';
import 'widgets/auth_scaffold.dart';

/// VIEW — create an account.
///
/// The role chosen at launch is pre-selected but stays switchable here, because
/// this is the one place it materially changes what is created server-side.
/// Only patient and caretaker are offered: admin is provisioned server-side, so
/// it is deliberately unreachable from the client (see the RBAC model).
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  /// Mirrors the backend validator, so the same rule is never enforced twice
  /// with two different numbers.
  static const int minPasswordLength = 8;

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final session = context.read<SessionController>();
    if (session.isBusy) return;
    if (!_formKey.currentState!.validate()) return;

    final ok = await session.signUp(
      fullName: _name.text.trim(),
      email: _email.text.trim(),
      password: _password.text,
    );
    if (!mounted) return;

    if (ok) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => session.selectedRole == UserRole.patient
              ? const PatientDashboard()
              : const CaretakerDashboard(),
        ),
        (route) => false,
      );
    } else {
      _formKey.currentState!.validate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final role = session.selectedRole ?? UserRole.patient;
    final isPatient = role == UserRole.patient;
    final gap = isPatient ? 20.0 : 16.0;
    final generalError = session.fieldErrors.isEmpty ? session.lastError : null;

    return AuthScaffold(
      isPatient: isPatient,
      title: 'Create your account',
      subtitle: isPatient
          ? 'It takes a minute. Raha will be ready right after.'
          : 'Set up your dashboard and link a patient afterwards.',
      badge: _RoleSelector(
        selected: role,
        isPatient: isPatient,
        onChanged: session.isBusy ? null : session.selectRole,
      ),
      footer: _SignInPrompt(isPatient: isPatient),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (generalError != null) ...[
                AuthErrorBanner(message: generalError, isPatient: isPatient),
                SizedBox(height: gap),
              ],
              AuthField(
                controller: _name,
                label: 'Full name',
                hint: 'e.g. Amina Yusuf',
                icon: Icons.person_outline_rounded,
                isPatient: isPatient,
                autofillHint: AutofillHints.name,
                serverError: session.fieldErrors['fullName'],
                onChanged: (_) => session.clearFieldError('fullName'),
                validator: (value) => (value == null || value.trim().length < 2)
                    ? 'Please enter your full name.'
                    : null,
              ),
              SizedBox(height: gap),
              AuthField(
                controller: _email,
                label: 'Email',
                hint: 'you@example.com',
                icon: Icons.mail_outline_rounded,
                isPatient: isPatient,
                keyboardType: TextInputType.emailAddress,
                autofillHint: AutofillHints.email,
                serverError: session.fieldErrors['email'],
                onChanged: (_) => session.clearFieldError('email'),
                validator: (value) => (value == null || !value.contains('@'))
                    ? 'Please enter a valid email address.'
                    : null,
              ),
              SizedBox(height: gap),
              AuthField(
                controller: _password,
                label: 'Password',
                hint: 'At least $minPasswordLength characters',
                icon: Icons.lock_outline_rounded,
                isPatient: isPatient,
                obscure: _obscure,
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
                autofillHint: AutofillHints.newPassword,
                serverError: session.fieldErrors['password'],
                onChanged: (_) => session.clearFieldError('password'),
                validator: (value) => (value == null || value.length < minPasswordLength)
                    ? 'Use at least $minPasswordLength characters.'
                    : null,
                trailing: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  iconSize: isPatient ? 26 : 21,
                  color: AppPalette.slate,
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  icon: Icon(_obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                ),
              ),
              SizedBox(height: gap * 1.4),
              AuthSubmitButton(
                label: 'Create account',
                icon: Icons.check_rounded,
                isPatient: isPatient,
                busy: session.isBusy,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SignInPrompt extends StatelessWidget {
  final bool isPatient;
  const _SignInPrompt({required this.isPatient});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: () => Navigator.of(context).maybePop(),
        style: TextButton.styleFrom(
          minimumSize: Size(0, isPatient ? 56 : 44),
        ),
        child: Text(
          'I already have an account',
          style: TextStyle(
            fontSize: isPatient ? 19 : 14,
            fontWeight: FontWeight.w700,
            color: AppPalette.brandDark,
          ),
        ),
      ),
    );
  }
}

/// Two-option segmented control for the account type.
///
/// Shown as a pill on the gradient rather than a dropdown: with only two
/// choices, both should be visible at once — no menu to open, nothing hidden.
class _RoleSelector extends StatelessWidget {
  final UserRole selected;
  final bool isPatient;
  final ValueChanged<UserRole>? onChanged;

  const _RoleSelector({
    required this.selected,
    required this.isPatient,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(isPatient ? 20 : 16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          _Option(
            label: 'Patient',
            icon: Icons.elderly_rounded,
            active: selected == UserRole.patient,
            isPatient: isPatient,
            onTap: onChanged == null ? null : () => onChanged!(UserRole.patient),
          ),
          _Option(
            label: 'Caretaker',
            icon: Icons.medical_services_rounded,
            active: selected == UserRole.caretaker,
            isPatient: isPatient,
            onTap: onChanged == null ? null : () => onChanged!(UserRole.caretaker),
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final bool isPatient;
  final VoidCallback? onTap;

  const _Option({
    required this.label,
    required this.icon,
    required this.active,
    required this.isPatient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(isPatient ? 16 : 12);

    return Expanded(
      child: Semantics(
        selected: active,
        button: true,
        child: Material(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: isPatient ? 15 : 11),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: isPatient ? 24 : 18,
                    color: active ? AppPalette.brandDark : Colors.white,
                  ),
                  SizedBox(width: isPatient ? 10 : 7),
                  // Scale down rather than truncate: "Caretaker" at the patient
                  // type scale does not fit half a 320dp screen, and an
                  // ellipsised account type would be worse than a smaller one.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: isPatient ? 19 : 14,
                          fontWeight: FontWeight.w700,
                          color: active ? AppPalette.brandDark : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
