/// Status of a single scheduled dose.
enum DoseStatus { upcoming, taken, missed, skipped }

/// A medication schedule entry plus the state of its next/most-relevant dose.
///
/// This is a view model for the dashboard. On the backend a medication and its
/// individual dose-logs are separate tables (see db/schema.sql).
class Medication {
  final String id;
  final String name;
  final String dosage; // e.g. "10 mg", "2 tablets"
  final DateTime scheduledAt;
  final DoseStatus status;

  const Medication({
    required this.id,
    required this.name,
    required this.dosage,
    required this.scheduledAt,
    required this.status,
  });

  factory Medication.fromJson(Map<String, dynamic> json) => Medication(
        id: json['id'].toString(),
        name: json['name'] as String,
        dosage: json['dosage'] as String? ?? '',
        scheduledAt: DateTime.parse(json['scheduledAt'] as String),
        status: DoseStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => DoseStatus.upcoming,
        ),
      );

  Medication copyWith({DoseStatus? status}) => Medication(
        id: id,
        name: name,
        dosage: dosage,
        scheduledAt: scheduledAt,
        status: status ?? this.status,
      );
}
