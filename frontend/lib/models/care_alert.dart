/// The kinds of events the escalation engine can raise to a caretaker.
enum AlertType { sos, missedDose, lowActivity }

enum AlertSeverity { critical, high, info }

/// An alert produced by the escalation engine and routed to a linked caretaker.
class CareAlert {
  final String id;
  final AlertType type;
  final AlertSeverity severity;
  final String patientName;
  final String message;
  final DateTime raisedAt;
  final bool acknowledged;

  const CareAlert({
    required this.id,
    required this.type,
    required this.severity,
    required this.patientName,
    required this.message,
    required this.raisedAt,
    this.acknowledged = false,
  });

  factory CareAlert.fromJson(Map<String, dynamic> json) => CareAlert(
        id: json['id'].toString(),
        type: AlertType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => AlertType.missedDose,
        ),
        severity: AlertSeverity.values.firstWhere(
          (s) => s.name == json['severity'],
          orElse: () => AlertSeverity.info,
        ),
        patientName: json['patientName'] as String? ?? '',
        message: json['message'] as String? ?? '',
        raisedAt: DateTime.parse(json['raisedAt'] as String),
        acknowledged: json['acknowledged'] as bool? ?? false,
      );
}
