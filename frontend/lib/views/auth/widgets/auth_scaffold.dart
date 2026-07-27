import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../widgets/brand_mark.dart';

/// The shared shell behind both auth screens.
///
/// Layout: a brand gradient header carrying the wordmark, with a white card
/// lifted over its lower edge holding the form. One widget owns that
/// composition so sign-in and sign-up can never drift apart visually.
///
/// [isPatient] scales the whole thing rather than switching layouts: the
/// patient variant gets a taller header, larger type and more breathing room,
/// while the caretaker variant stays compact — the same two design languages
/// used across the rest of the app.
class AuthScaffold extends StatelessWidget {
  final bool isPatient;
  final String title;
  final String subtitle;

  /// Form fields and the primary action, rendered inside the white card.
  final List<Widget> children;

  /// Shown under the card — usually the "switch to the other screen" link.
  final Widget? footer;

  /// A small pill above the card, e.g. the role selector.
  final Widget? badge;

  /// Back arrow in the header. Hidden when there is nothing to go back to.
  final bool showBack;

  const AuthScaffold({
    super.key,
    required this.isPatient,
    required this.title,
    required this.subtitle,
    required this.children,
    this.footer,
    this.badge,
    this.showBack = true,
  });

  @override
  Widget build(BuildContext context) {
    final headerHeight = isPatient ? 260.0 : 230.0;
    final cardRadius = isPatient ? 32.0 : 24.0;
    final gap = isPatient ? 22.0 : 16.0;

    return Scaffold(
      backgroundColor: isPatient ? AppPalette.patientSurface : AppPalette.mist,
      body: Stack(
        children: [
          _GradientHeader(height: headerHeight),
          SafeArea(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.only(
                left: isPatient ? 20 : 24,
                right: isPatient ? 20 : 24,
                bottom: 32,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showBack)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                        color: Colors.white,
                        iconSize: isPatient ? 30 : 24,
                        tooltip: 'Back',
                      ),
                    )
                  else
                    SizedBox(height: isPatient ? 24 : 16),

                  SizedBox(height: isPatient ? 8 : 4),
                  Center(
                    child: BrandMark(
                      large: isPatient,
                      showTagline: false,
                      onDark: true,
                    ),
                  ),
                  SizedBox(height: gap * 1.5),

                  if (badge != null) ...[
                    badge!,
                    SizedBox(height: gap * 0.8),
                  ],

                  _FormCard(
                    radius: cardRadius,
                    padding: EdgeInsets.symmetric(
                      horizontal: isPatient ? 22 : 24,
                      vertical: isPatient ? 28 : 26,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: isPatient ? 30 : 24,
                            fontWeight: FontWeight.w800,
                            color: isPatient ? AppPalette.patientInk : AppPalette.ink,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: isPatient ? 19 : 14.5,
                            color: AppPalette.slate,
                            height: 1.45,
                          ),
                        ),
                        SizedBox(height: gap * 1.5),
                        ...children,
                      ],
                    ),
                  ),

                  if (footer != null) ...[
                    SizedBox(height: gap),
                    footer!,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The brand gradient plus two soft light blooms, which stop the header from
/// reading as a flat colour block.
class _GradientHeader extends StatelessWidget {
  final double height;
  const _GradientHeader({required this.height});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: height,
      child: const ClipRRect(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppPalette.brandDark,
                AppPalette.brand,
                AppPalette.brandLight,
              ],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _Bloom(top: -60, left: -40, size: 200, opacity: 0.14),
              _Bloom(top: 40, right: -50, size: 160, opacity: 0.10),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bloom extends StatelessWidget {
  final double? top;
  final double? left;
  final double? right;
  final double size;
  final double opacity;

  const _Bloom({
    required this.size,
    required this.opacity,
    this.top,
    this.left,
    this.right,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: opacity),
        ),
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  final double radius;
  final EdgeInsets padding;
  final Widget child;

  const _FormCard({
    required this.radius,
    required this.padding,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: AppPalette.ink.withValues(alpha: 0.10),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: AppPalette.ink.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}
