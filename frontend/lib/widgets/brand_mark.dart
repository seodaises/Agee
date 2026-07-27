import 'package:flutter/material.dart';
import '../core/theme/app_palette.dart';

/// The Âgée wordmark, with an optional "Raha voice inside" tagline.
///
/// Scales with [large] so the same mark works on the airy patient screens and
/// the tighter caretaker screens, and flips to white with [onDark] so it can sit
/// on the brand gradient without a second copy of this widget existing.
class BrandMark extends StatelessWidget {
  final bool large;
  final bool showTagline;
  final bool onDark;

  const BrandMark({
    super.key,
    this.large = false,
    this.showTagline = true,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final wordColor = onDark ? Colors.white : AppPalette.brandDark;
    final taglineColor =
        onDark ? Colors.white.withValues(alpha: 0.85) : AppPalette.slate;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: large ? 64 : 44,
              height: large ? 64 : 44,
              decoration: BoxDecoration(
                gradient: onDark
                    ? null
                    : const LinearGradient(
                        colors: [AppPalette.brand, AppPalette.brandDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                color: onDark ? Colors.white.withValues(alpha: 0.18) : null,
                border: onDark
                    ? Border.all(
                        color: Colors.white.withValues(alpha: 0.35), width: 1.5)
                    : null,
                borderRadius: BorderRadius.circular(large ? 20 : 14),
              ),
              child: Icon(
                Icons.favorite_rounded,
                color: Colors.white,
                size: large ? 34 : 24,
              ),
            ),
            SizedBox(width: large ? 16 : 12),
            Text(
              'Âgée',
              style: TextStyle(
                fontSize: large ? 44 : 30,
                fontWeight: FontWeight.w800,
                color: wordColor,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        if (showTagline) ...[
          SizedBox(height: large ? 12 : 8),
          Text(
            'Care, spoken simply — with Raha',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: large ? 18 : 14,
              color: taglineColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}
