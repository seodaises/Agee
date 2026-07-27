import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';

/// A labelled text field for the auth forms.
///
/// Two accessibility decisions worth naming: the label sits *above* the input
/// rather than floating inside it, so it stays readable while typing; and the
/// error is persistent text under the field rather than a snackbar, so it does
/// not vanish before an older user has read it.
class AuthField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool isPatient;
  final bool obscure;
  final Widget? trailing;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final String? serverError;
  final ValueChanged<String>? onChanged;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;
  final String? autofillHint;

  const AuthField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.isPatient,
    this.obscure = false,
    this.trailing,
    this.keyboardType,
    this.validator,
    this.serverError,
    this.onChanged,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.autofillHint,
  });

  @override
  Widget build(BuildContext context) {
    final labelSize = isPatient ? 19.0 : 13.5;
    final textSize = isPatient ? 20.0 : 15.0;
    final radius = isPatient ? 18.0 : 14.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 8),
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: labelSize,
              fontWeight: FontWeight.w700,
              letterSpacing: isPatient ? 0.2 : 0.8,
              color: AppPalette.slate,
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
          onChanged: onChanged,
          autofillHints: autofillHint == null ? null : [autofillHint!],
          style: TextStyle(
            fontSize: textSize,
            fontWeight: FontWeight.w500,
            color: isPatient ? AppPalette.patientInk : AppPalette.ink,
          ),
          // The server's message wins: it reflects what actually happened,
          // whereas the local validator only knows the shape of the input.
          validator: (value) => serverError ?? validator?.call(value),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontSize: textSize,
              color: AppPalette.slate.withValues(alpha: 0.55),
              fontWeight: FontWeight.w400,
            ),
            filled: true,
            fillColor: AppPalette.mist.withValues(alpha: 0.75),
            prefixIcon: Padding(
              padding: EdgeInsets.only(left: isPatient ? 16 : 12, right: 10),
              child: Icon(
                icon,
                size: isPatient ? 26 : 20,
                color: AppPalette.brand,
              ),
            ),
            prefixIconConstraints: BoxConstraints(minWidth: isPatient ? 54 : 44),
            suffixIcon: trailing,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: isPatient ? 22 : 16,
            ),
            errorStyle: TextStyle(
              fontSize: isPatient ? 16 : 12.5,
              height: 1.35,
              color: AppPalette.sos,
              fontWeight: FontWeight.w600,
            ),
            enabledBorder: _border(radius, AppPalette.line),
            focusedBorder: _border(radius, AppPalette.brand, width: 2),
            errorBorder: _border(radius, AppPalette.sos, width: 1.5),
            focusedErrorBorder: _border(radius, AppPalette.sos, width: 2),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _border(double radius, Color color, {double width = 1.4}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

/// The primary call-to-action on both auth screens.
///
/// Uses a gradient fill and a coloured shadow so the one action a user must
/// find is unmistakably the most prominent thing on the card.
class AuthSubmitButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isPatient;
  final bool busy;
  final VoidCallback onPressed;

  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.icon,
    required this.isPatient,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    // 72dp for patients (tremor-tolerant), 52dp for the denser caretaker UI.
    final height = isPatient ? 72.0 : 52.0;
    final radius = isPatient ? 20.0 : 14.0;

    return Semantics(
      button: true,
      enabled: !busy,
      label: label,
      child: Opacity(
        opacity: busy ? 0.75 : 1,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppPalette.brand, AppPalette.brandDark],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(radius),
            boxShadow: [
              BoxShadow(
                color: AppPalette.brand.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(radius),
              onTap: busy ? null : onPressed,
              child: Center(
                child: busy
                    ? SizedBox(
                        height: isPatient ? 30 : 22,
                        width: isPatient ? 30 : 22,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2.6,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // The label must never be clipped — this is the one
                          // control the user has to find — so it scales down on
                          // a narrow screen instead.
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: isPatient ? 23 : 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: isPatient ? 12 : 8),
                          Icon(icon, color: Colors.white, size: isPatient ? 26 : 19),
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

/// A persistent banner for errors that belong to the form as a whole — a wrong
/// password, or an unreachable server — rather than to one field.
class AuthErrorBanner extends StatelessWidget {
  final String message;
  final bool isPatient;

  const AuthErrorBanner({
    super.key,
    required this.message,
    required this.isPatient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isPatient ? 18 : 14),
      decoration: BoxDecoration(
        color: AppPalette.sos.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(isPatient ? 16 : 12),
        border: Border.all(color: AppPalette.sos.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: AppPalette.sos,
            size: isPatient ? 28 : 21,
          ),
          SizedBox(width: isPatient ? 14 : 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: isPatient ? 18 : 13.5,
                height: 1.4,
                color: AppPalette.sosDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
