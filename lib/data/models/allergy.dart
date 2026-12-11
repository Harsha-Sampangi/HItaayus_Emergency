enum AllergySeverity {
  mild,
  moderate,
  severe;

  static AllergySeverity fromName(String value) {
    return AllergySeverity.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AllergySeverity.moderate,
    );
  }
}

/// Patient allergy record with reaction and severity metadata.
class Allergy {
  const Allergy({
    required this.id,
    required this.patientId,
    required this.allergen,
    required this.reaction,
    required this.severity,
    this.notes,
  });

  final String id;
  final String patientId;
  final String allergen;
  final String reaction;
  final AllergySeverity severity;
  final String? notes;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'allergen': allergen,
      'reaction': reaction,
      'severity': severity.name,
      'notes': notes,
    };
  }

  factory Allergy.fromMap(Map<dynamic, dynamic> map) {
    return Allergy(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      allergen: map['allergen'] as String,
      reaction: map['reaction'] as String,
      severity: AllergySeverity.fromName(map['severity'] as String? ?? ''),
      notes: map['notes'] as String?,
    );
  }
}
