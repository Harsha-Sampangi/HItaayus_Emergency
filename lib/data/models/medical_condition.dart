/// Chronic or active medical condition recorded in a patient's history.
class MedicalCondition {
  const MedicalCondition({
    required this.id,
    required this.patientId,
    required this.name,
    required this.status,
    required this.diagnosedDate,
    this.notes,
  });

  final String id;
  final String patientId;
  final String name;
  final String status;
  final DateTime diagnosedDate;
  final String? notes;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'name': name,
      'status': status,
      'diagnosedDate': diagnosedDate.toIso8601String(),
      'notes': notes,
    };
  }

  factory MedicalCondition.fromMap(Map<dynamic, dynamic> map) {
    return MedicalCondition(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      name: map['name'] as String,
      status: map['status'] as String,
      diagnosedDate: DateTime.parse(map['diagnosedDate'] as String),
      notes: map['notes'] as String?,
    );
  }
}
