/// Medication entry in a patient's active or historical treatment list.
class Medication {
  const Medication({
    required this.id,
    required this.patientId,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.isActive,
    this.prescribedBy,
  });

  final String id;
  final String patientId;
  final String name;
  final String dosage;
  final String frequency;
  final bool isActive;
  final String? prescribedBy;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'name': name,
      'dosage': dosage,
      'frequency': frequency,
      'isActive': isActive,
      'prescribedBy': prescribedBy,
    };
  }

  factory Medication.fromMap(Map<dynamic, dynamic> map) {
    return Medication(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      name: map['name'] as String,
      dosage: map['dosage'] as String,
      frequency: map['frequency'] as String,
      isActive: map['isActive'] as bool? ?? true,
      prescribedBy: map['prescribedBy'] as String?,
    );
  }
}
