import 'package:flutter/material.dart';
import '../../../core/theme/app_palette.dart';

/// The always-visible emergency SOS control.
///
/// Design tension: it must be *instant* in a real emergency yet resistant to
/// accidental taps by someone with tremor. Compromise: a single tap opens a
/// large confirm sheet with a very big "Yes, send SOS" button and a clear
/// cancel — two easy taps, no fiddly long-press that the elderly may struggle
/// to hold steadily.
class SosButton extends StatelessWidget {
  final VoidCallback onConfirmed;
  const SosButton({super.key, required this.onConfirmed});

  Future<void> _confirm(BuildContext context) async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppPalette.sos.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.emergency_rounded,
                  color: AppPalette.sos, size: 40),
            ),
            const SizedBox(height: 16),
            Text('Send an emergency alert?',
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text('Your caretaker will be told you need help right now.',
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.bodyLarge),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(ctx).pop(true),
                icon: const Icon(Icons.send_rounded, size: 28),
                label: const Text('Yes, send SOS'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppPalette.sos,
                  minimumSize: const Size.fromHeight(76),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('No, cancel'),
              ),
            ),
          ],
        ),
      ),
    );
    if (sent == true) onConfirmed();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 88,
      child: ElevatedButton(
        onPressed: () => _confirm(context),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppPalette.sos,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.emergency_rounded, size: 40, color: Colors.white),
            SizedBox(width: 16),
            Text('SOS — Get help',
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ],
        ),
      ),
    );
  }
}
