import 'package:flutter/material.dart';
import '../../../core/theme/app_palette.dart';

/// A care-linked patient row with an adherence bar and next-dose summary.
class PatientLinkCard extends StatelessWidget {
  final String name;
  final String relation;
  final double adherence; // 0..1
  final String nextDose;
  final bool overdue;

  const PatientLinkCard({
    super.key,
    required this.name,
    required this.relation,
    required this.adherence,
    required this.nextDose,
    this.overdue = false,
  });

  Color get _adherenceColor {
    if (adherence >= 0.85) return AppPalette.success;
    if (adherence >= 0.6) return AppPalette.warning;
    return AppPalette.sos;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppPalette.brand.withValues(alpha: 0.12),
                  child: Text(name[0],
                      style: const TextStyle(
                          color: AppPalette.brandDark,
                          fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: Theme.of(context).textTheme.titleMedium),
                      Text(relation,
                          style: const TextStyle(
                              color: AppPalette.slate, fontSize: 13)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${(adherence * 100).round()}%',
                        style: TextStyle(
                            color: _adherenceColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 18)),
                    const Text('adherence',
                        style: TextStyle(color: AppPalette.slate, fontSize: 11)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: adherence,
                minHeight: 8,
                backgroundColor: AppPalette.line,
                valueColor: AlwaysStoppedAnimation(_adherenceColor),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  overdue ? Icons.warning_amber_rounded : Icons.schedule_rounded,
                  size: 18,
                  color: overdue ? AppPalette.sos : AppPalette.slate,
                ),
                const SizedBox(width: 8),
                Text('Next: ',
                    style: Theme.of(context).textTheme.bodyMedium),
                Text(nextDose,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: overdue ? AppPalette.sos : AppPalette.ink)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
