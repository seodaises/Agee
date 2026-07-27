import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/care_alert.dart';
import '../../controllers/session_controller.dart';
import '../../core/theme/app_palette.dart';
import 'widgets/alert_tile.dart';
import 'widgets/patient_link_card.dart';
import 'widgets/stat_tile.dart';

/// Caretaker home. A modern, scannable overview: escalation alerts first
/// (the safety-critical output of the escalation engine), then adherence stats,
/// then the care-linked patients.
class CaretakerDashboard extends StatefulWidget {
  const CaretakerDashboard({super.key});

  @override
  State<CaretakerDashboard> createState() => _CaretakerDashboardState();
}

class _CaretakerDashboardState extends State<CaretakerDashboard> {
  // Demo data — replaced by the alerts + care-links endpoints once wired.
  late List<CareAlert> _alerts = [
    CareAlert(
      id: 'a1',
      type: AlertType.sos,
      severity: AlertSeverity.critical,
      patientName: 'Amina Yusuf',
      message: 'SOS triggered from the home screen.',
      raisedAt: DateTime.now().subtract(const Duration(minutes: 3)),
    ),
    CareAlert(
      id: 'a2',
      type: AlertType.missedDose,
      severity: AlertSeverity.high,
      patientName: 'Rehan Malik',
      message: 'Missed Metformin (500 mg), due 8:00 AM.',
      raisedAt: DateTime.now().subtract(const Duration(minutes: 40)),
    ),
  ];

  void _acknowledge(CareAlert alert) {
    setState(() => _alerts = _alerts.where((a) => a.id != alert.id).toList());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Acknowledged alert for ${alert.patientName}.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<SessionController>().user?.firstName ?? 'Caretaker';

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _Header(name: name)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const Row(
                    children: [
                      Expanded(
                          child: StatTile(
                              label: 'Linked patients',
                              value: '2',
                              icon: Icons.people_alt_rounded,
                              color: AppPalette.brand)),
                      SizedBox(width: 12),
                      Expanded(
                          child: StatTile(
                              label: 'Adherence (7d)',
                              value: '86%',
                              icon: Icons.insights_rounded,
                              color: AppPalette.success)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                          child: StatTile(
                              label: 'Open alerts',
                              value: '${_alerts.length}',
                              icon: Icons.notifications_active_rounded,
                              color: _alerts.isEmpty
                                  ? AppPalette.slate
                                  : AppPalette.sos)),
                      const SizedBox(width: 12),
                      const Expanded(
                          child: StatTile(
                              label: 'Doses today',
                              value: '5/7',
                              icon: Icons.medication_rounded,
                              color: AppPalette.warning)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _SectionHeader(
                    title: 'Alerts',
                    trailing: _alerts.isEmpty ? null : '${_alerts.length} need attention',
                  ),
                  const SizedBox(height: 8),
                  if (_alerts.isEmpty)
                    _EmptyAlerts()
                  else
                    ..._alerts.map((a) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AlertTile(
                            alert: a,
                            onAcknowledge: () => _acknowledge(a),
                          ),
                        )),
                  const SizedBox(height: 24),
                  const _SectionHeader(title: 'Care links'),
                  const SizedBox(height: 8),
                  const PatientLinkCard(
                    name: 'Amina Yusuf',
                    relation: 'Mother',
                    adherence: 0.92,
                    nextDose: 'Amlodipine · 6:00 PM',
                  ),
                  const SizedBox(height: 10),
                  const PatientLinkCard(
                    name: 'Rehan Malik',
                    relation: 'Father',
                    adherence: 0.71,
                    nextDose: 'Metformin · overdue',
                    overdue: true,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Care-link invite flow — coming next.')),
                    ),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text('Link a new patient'),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String name;
  const _Header({required this.name});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppPalette.brand.withValues(alpha: 0.15),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'C',
              style: const TextStyle(
                  color: AppPalette.brandDark,
                  fontWeight: FontWeight.w700,
                  fontSize: 20),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Welcome back',
                    style: TextStyle(color: AppPalette.slate, fontSize: 13)),
                Text(name, style: Theme.of(context).textTheme.headlineMedium),
              ],
            ),
          ),
          IconButton(
            onPressed: () => context.read<SessionController>().signOut().then((_) {
              if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
            }),
            icon: const Icon(Icons.logout_rounded, color: AppPalette.slate),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;
  const _SectionHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        if (trailing != null)
          Text(trailing!,
              style: const TextStyle(
                  color: AppPalette.sos, fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    );
  }
}

class _EmptyAlerts extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: AppPalette.success, size: 28),
            SizedBox(width: 12),
            Expanded(
                child: Text('All clear. No open alerts right now.',
                    style: TextStyle(fontSize: 15, color: AppPalette.slate))),
          ],
        ),
      ),
    );
  }
}
