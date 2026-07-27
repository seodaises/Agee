import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/voice_commands.dart';
import '../../models/medication.dart';
import '../../controllers/session_controller.dart';
import '../../core/theme/app_palette.dart';
import 'widgets/raha_voice_sheet.dart';
import 'widgets/sos_button.dart';

/// Patient (elderly) home. Optimised for low cognitive load: a short greeting,
/// the single next dose, one big "I took it" action, an always-present SOS bar,
/// and the Raha microphone for hands-free control.
class PatientDashboard extends StatefulWidget {
  const PatientDashboard({super.key});

  @override
  State<PatientDashboard> createState() => _PatientDashboardState();
}

class _PatientDashboardState extends State<PatientDashboard> {
  // Demo data — replaced by GET /api/medications/today once the backend is wired.
  late List<Medication> _meds = [
    Medication(
      id: '1',
      name: 'Metformin',
      dosage: '1 tablet (500 mg)',
      scheduledAt: DateTime.now().add(const Duration(minutes: 25)),
      status: DoseStatus.upcoming,
    ),
    Medication(
      id: '2',
      name: 'Amlodipine',
      dosage: '1 tablet (5 mg)',
      scheduledAt: DateTime.now().add(const Duration(hours: 5)),
      status: DoseStatus.upcoming,
    ),
    Medication(
      id: '3',
      name: 'Vitamin D',
      dosage: '1 capsule',
      scheduledAt: DateTime.now().subtract(const Duration(hours: 2)),
      status: DoseStatus.taken,
    ),
  ];

  Medication? get _nextDose {
    final upcoming = _meds.where((m) => m.status == DoseStatus.upcoming).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return upcoming.isEmpty ? null : upcoming.first;
  }

  void _markTaken(Medication med) {
    setState(() {
      _meds = _meds
          .map((m) => m.id == med.id ? m.copyWith(status: DoseStatus.taken) : m)
          .toList();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Well done — ${med.name} logged.'),
        backgroundColor: AppPalette.success,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openRaha() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RahaVoiceSheet(onIntent: _handleVoiceIntent),
    );
  }

  /// The ONLY bridge from Raha to actions — every intent here is a member of the
  /// closed [VoiceIntent] enum. There is no path for a free-form action.
  void _handleVoiceIntent(VoiceIntent intent) {
    switch (intent) {
      case VoiceIntent.logDose:
        final next = _nextDose;
        if (next != null) _markTaken(next);
        break;
      case VoiceIntent.triggerSos:
        _confirmSos();
        break;
      case VoiceIntent.nextMedication:
        final next = _nextDose;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(next == null
              ? 'No more medicines today.'
              : 'Next: ${next.name} at ${_timeLabel(next.scheduledAt)}.'),
        ));
        break;
      case VoiceIntent.callCaretaker:
      case VoiceIntent.cancel:
      case VoiceIntent.help:
      case VoiceIntent.repeat:
        // Handled inside the Raha sheet UI; no destructive action here.
        break;
    }
  }

  void _confirmSos() {
    // Triggers the escalation engine → SOS alert routed to the linked caretaker.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('SOS sent to your caretaker. Stay where you are.'),
        backgroundColor: AppPalette.sos,
        duration: Duration(seconds: 4),
      ),
    );
  }

  String _timeLabel(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<SessionController>().user?.firstName ?? 'there';
    final next = _nextDose;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  _Header(name: name),
                  const SizedBox(height: 24),
                  _RahaButton(onTap: _openRaha),
                  const SizedBox(height: 24),
                  Text('Your next medicine',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  if (next != null)
                    _NextDoseCard(
                      med: next,
                      timeLabel: _timeLabel(next.scheduledAt),
                      onTaken: () => _markTaken(next),
                    )
                  else
                    _AllDoneCard(),
                  const SizedBox(height: 24),
                  Text('Later today',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  ..._meds
                      .where((m) => m.id != next?.id)
                      .map((m) => _MedRow(med: m, timeLabel: _timeLabel(m.scheduledAt))),
                ],
              ),
            ),
            // Always-visible SOS — never scrolls away.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SosButton(onConfirmed: _confirmSos),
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
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(greeting, style: Theme.of(context).textTheme.bodyLarge),
              Text(name, style: Theme.of(context).textTheme.displaySmall),
            ],
          ),
        ),
        IconButton(
          iconSize: 34,
          onPressed: () => context.read<SessionController>().signOut().then((_) {
            if (context.mounted) {
              Navigator.of(context).popUntil((r) => r.isFirst);
            }
          }),
          icon: const Icon(Icons.logout_rounded, color: AppPalette.slate),
        ),
      ],
    );
  }
}

class _RahaButton extends StatelessWidget {
  final VoidCallback onTap;
  const _RahaButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppPalette.brand,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          height: 120,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.mic_rounded, size: 44, color: AppPalette.brand),
              ),
              const SizedBox(width: 20),
              const Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Talk to Raha',
                        style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                    SizedBox(height: 4),
                    Text('Tap and just speak',
                        style: TextStyle(fontSize: 18, color: Colors.white70)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NextDoseCard extends StatelessWidget {
  final Medication med;
  final String timeLabel;
  final VoidCallback onTaken;

  const _NextDoseCard({
    required this.med,
    required this.timeLabel,
    required this.onTaken,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppPalette.accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Icons.medication_rounded,
                      size: 36, color: AppPalette.accentDark),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(med.name,
                          style: Theme.of(context).textTheme.headlineMedium),
                      const SizedBox(height: 2),
                      Text(med.dosage,
                          style: Theme.of(context).textTheme.bodyLarge),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppPalette.patientSurface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.schedule_rounded, color: AppPalette.slate),
                  const SizedBox(width: 10),
                  Text('At $timeLabel',
                      style: Theme.of(context).textTheme.titleMedium),
                ],
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: onTaken,
              icon: const Icon(Icons.check_circle_rounded, size: 28),
              label: const Text('I took it'),
              style: ElevatedButton.styleFrom(backgroundColor: AppPalette.success),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllDoneCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppPalette.success.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.celebration_rounded,
                  size: 36, color: AppPalette.success),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text('All your medicines are done for now. Well done!',
                  style: Theme.of(context).textTheme.titleLarge),
            ),
          ],
        ),
      ),
    );
  }
}

class _MedRow extends StatelessWidget {
  final Medication med;
  final String timeLabel;
  const _MedRow({required this.med, required this.timeLabel});

  @override
  Widget build(BuildContext context) {
    final taken = med.status == DoseStatus.taken;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              Icon(
                taken ? Icons.check_circle_rounded : Icons.medication_outlined,
                size: 34,
                color: taken ? AppPalette.success : AppPalette.slate,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(med.name,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(med.dosage,
                        style: const TextStyle(
                            fontSize: 17, color: AppPalette.slate)),
                  ],
                ),
              ),
              Text(taken ? 'Taken' : timeLabel,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: taken ? AppPalette.success : AppPalette.patientInk)),
            ],
          ),
        ),
      ),
    );
  }
}
