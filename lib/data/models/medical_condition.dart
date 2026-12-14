enum ConditionStatus {
  active('Active'),
  resolved('Resolved');

  const ConditionStatus(this.label);
  final String label;

  static ConditionStatus fromName(String? value) {
    final normalized = (value ?? '').trim().toLowerCase();
    if (normalized == 'resolved') return ConditionStatus.resolved;
    return ConditionStatus.active;
  }
}

enum ClinicalSeverity {
  mild('Mild'),
  moderate('Moderate'),
  severe('Severe');

  const ClinicalSeverity(this.label);
  final String label;

  static ClinicalSeverity fromName(String? value) {
    return ClinicalSeverity.values.firstWhere(
      (e) => e.name == (value ?? '').toLowerCase(),
      orElse: () => ClinicalSeverity.moderate,
    );
  }
}

/// Chronic or active medical condition recorded in a patient's history.
class MedicalCondition {
  const MedicalCondition({
    required this.id,
    required this.patientId,
    required this.name,
    required this.status,
    required this.severity,
    required this.diagnosedDate,
    required this.createdAt,
    required this.updatedAt,
    this.diagnosingDoctor,
    this.notes,
    this.isSample = false,
  });

  final String id;
  final String patientId;
  final String name;
  final ConditionStatus status;
  final ClinicalSeverity severity;
  final DateTime diagnosedDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? diagnosingDoctor;
  final String? notes;
  final bool isSample;

  MedicalCondition copyWith({
    String? id,
    String? patientId,
    String? name,
    ConditionStatus? status,
    ClinicalSeverity? severity,
    DateTime? diagnosedDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? diagnosingDoctor,
    bool clearDoctor = false,
    String? notes,
    bool clearNotes = false,
    bool? isSample,
  }) {
    return MedicalCondition(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      name: name ?? this.name,
      status: status ?? this.status,
      severity: severity ?? this.severity,
      diagnosedDate: diagnosedDate ?? this.diagnosedDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      diagnosingDoctor: clearDoctor
          ? null
          : (diagnosingDoctor ?? this.diagnosingDoctor),
      notes: clearNotes ? null : (notes ?? this.notes),
      isSample: isSample ?? this.isSample,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'name': name,
      'status': status.name,
      'severity': severity.name,
      'diagnosedDate': diagnosedDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'diagnosingDoctor': diagnosingDoctor,
      'notes': notes,
      'isSample': isSample,
    };
  }

  factory MedicalCondition.fromMap(Map<dynamic, dynamic> map) {
    final diagnosedDate = DateTime.parse(map['diagnosedDate'] as String);
    final createdAt = map['createdAt'] != null
        ? DateTime.parse(map['createdAt'] as String)
        : diagnosedDate;
    final updatedAt = map['updatedAt'] != null
        ? DateTime.parse(map['updatedAt'] as String)
        : createdAt;

    return MedicalCondition(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      name: map['name'] as String,
      status: ConditionStatus.fromName(map['status'] as String?),
      severity: ClinicalSeverity.fromName(map['severity'] as String?),
      diagnosedDate: diagnosedDate,
      createdAt: createdAt,
      updatedAt: updatedAt,
      diagnosingDoctor: map['diagnosingDoctor'] as String?,
      notes: map['notes'] as String?,
      isSample: map['isSample'] as bool? ?? false,
    );
  }
}
