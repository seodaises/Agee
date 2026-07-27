import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/session_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../models/user_role.dart';
import '../caretaker/caretaker_dashboard.dart';
import '../patient/patient_dashboard.dart';
import 'sign_up_screen.dart';
import 'widgets/auth_field.dart';
import 'widgets/auth_scaffold.dart';

/// VIEW — sign in.
///
/// Holds no auth logic: it collects input, hands it to [SessionController], and
/// renders whatever the controller reports back. The screen inherits the
/// role-driven theme, so it is automatically large-scale for a patient and
/// compact for a caretaker without a second implementation.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final session = context.read<SessionController>();
    if (session.isBusy) return;
    if (!_formKey.currentState!.validate()) return;

    final ok = await session.signIn(
      email: _email.text.trim(),
      password: _password.text,
    );
    if (!mounted) return;

    if (ok) {
      _goToDashboard(session.selectedRole!);
    } else {
      // Re-run validation so any per-field message from the server appears
      // under the field it belongs to.
      _formKey.currentState!.validate();
    }
  }

  void _goToDashboard(UserRole role) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => role == UserRole.patient
            ? const PatientDashboard()
            : const CaretakerDashboard(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final isPatient = session.selectedRole == UserRole.patient;
    final gap = isPatient ? 22.0 : 18.0;
    final generalError = session.fieldErrors.isEmpty ? session.lastError : null;

    return AuthScaffold(
      isPatient: isPatient,
      title: 'Welcome back',
      subtitle: isPatient
          ? 'Sign in to see your medicines and get help.'
          : 'Sign in to your caretaker dashboard.',
      footer: _SignUpPrompt(isPatient: isPatient),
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
                hint: 'Your password',
                icon: Icons.lock_outline_rounded,
                isPatient: isPatient,
                obscure: _obscure,
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
                autofillHint: AutofillHints.password,
                serverError: session.fieldErrors['password'],
                onChanged: (_) => session.clearFieldError('password'),
                validator: (value) => (value == null || value.isEmpty)
                    ? 'Please enter your password.'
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
                label: 'Sign in',
                icon: Icons.arrow_forward_rounded,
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

class _SignUpPrompt extends StatelessWidget {
  final bool isPatient;
  const _SignUpPrompt({required this.isPatient});

  @override
  Widget build(BuildContext context) {
    // Wrap, not Row: at the patient type scale this line does not fit on one
    // row on a small phone, and it should reflow rather than clip.
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'New to Âgée?',
          style: TextStyle(
            fontSize: isPatient ? 19 : 14,
            color: AppPalette.slate,
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SignUpScreen()),
          ),
          style: TextButton.styleFrom(
            padding: EdgeInsets.symmetric(horizontal: isPatient ? 12 : 8),
            minimumSize: Size(0, isPatient ? 52 : 40),
          ),
          child: Text(
            'Create an account',
            style: TextStyle(
              fontSize: isPatient ? 19 : 14,
              fontWeight: FontWeight.w700,
              color: AppPalette.brandDark,
            ),
          ),
        ),
      ],
    );
  }
}
