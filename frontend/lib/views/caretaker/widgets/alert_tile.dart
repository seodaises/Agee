import 'package:flutter/material.dart';
import '../../../models/care_alert.dart';
import '../../../core/theme/app_palette.dart';

/// A single escalation alert in the caretaker feed, with an acknowledge action.
class AlertTile extends StatelessWidget {
  final CareAlert alert;
  final VoidCallback onAcknowledge;

  const AlertTile({super.key, required this.alert, required this.onAcknowledge});

  ({Color color, IconData icon, String label}) get _kind => switch (alert.type) {
        AlertType.sos => (color: AppPalette.sos, icon: Icons.emergency_rounded, label: 'SOS'),
        AlertType.missedDose => (
            color: AppPalette.warning,
            icon: Icons.medication_outlined,
            label: 'Missed dose'
          ),
        AlertType.lowActivity => (
            color: AppPalette.slate,
            icon: Icons.trending_down_rounded,
            label: 'Low activity'
          ),
      };

  String get _ago {
    final d = DateTime.now().difference(alert.raisedAt);
    if (d.inMinutes < 1) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    return '${d.inHours} h ago';
  }

  @override
  Widget build(BuildContext context) {
    final k = _kind;
    final critical = alert.severity == AlertSeverity.critical;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: critical ? k.color : AppPalette.line, width: critical ? 1.5 : 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: k.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(k.icon, color: k.color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: k.color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(k.label,
                                style: TextStyle(
                                    color: k.color,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11)),
                          ),
                          const SizedBox(width: 8),
                          Text(_ago,
                              style: const TextStyle(
                                  color: AppPalette.slate, fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(alert.patientName,
                          style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(alert.message, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onAcknowledge,
                    child: const Text('Acknowledge'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: const Text('Call'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: critical ? k.color : AppPalette.brand,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
