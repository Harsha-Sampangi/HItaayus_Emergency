/// Medication entry in a patient's active or discontinued treatment list.
class Medication {
  const Medication({
    required this.id,
    required this.patientId,
    required this.name,
    required this.strength,
    required this.dosage,
    required this.frequency,
    required this.startDate,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.endDate,
    this.prescribedBy,
    this.notes,
    this.isSample = false,
  });

  final String id;
  final String patientId;
  final String name;
  final String strength;
  final String dosage;
  final String frequency;
  final DateTime startDate;
  final DateTime? endDate;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? prescribedBy;
  final String? notes;
  final bool isSample;

  Medication copyWith({
    String? id,
    String? patientId,
    String? name,
    String? strength,
    String? dosage,
    String? frequency,
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? prescribedBy,
    bool clearPrescribedBy = false,
    String? notes,
    bool clearNotes = false,
    bool? isSample,
  }) {
    return Medication(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      name: name ?? this.name,
      strength: strength ?? this.strength,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      prescribedBy: clearPrescribedBy
          ? null
          : (prescribedBy ?? this.prescribedBy),
      notes: clearNotes ? null : (notes ?? this.notes),
      isSample: isSample ?? this.isSample,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'name': name,
      'strength': strength,
      'dosage': dosage,
      'frequency': frequency,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'prescribedBy': prescribedBy,
      'notes': notes,
      'isSample': isSample,
    };
  }

  factory Medication.fromMap(Map<dynamic, dynamic> map) {
    final startDate = map['startDate'] != null
        ? DateTime.parse(map['startDate'] as String)
        : DateTime(2026, 1, 15);
    final createdAt = map['createdAt'] != null
        ? DateTime.parse(map['createdAt'] as String)
        : startDate;
    final updatedAt = map['updatedAt'] != null
        ? DateTime.parse(map['updatedAt'] as String)
        : createdAt;

    return Medication(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      name: map['name'] as String,
      strength: map['strength'] as String? ?? '',
      dosage: map['dosage'] as String,
      frequency: map['frequency'] as String,
      startDate: startDate,
      endDate: map['endDate'] != null
          ? DateTime.parse(map['endDate'] as String)
          : null,
      isActive: map['isActive'] as bool? ?? true,
      createdAt: createdAt,
      updatedAt: updatedAt,
      prescribedBy: map['prescribedBy'] as String?,
      notes: map['notes'] as String?,
      isSample: map['isSample'] as bool? ?? false,
    );
  }
}
