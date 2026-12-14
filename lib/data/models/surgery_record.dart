/// Previous surgical procedure record.
class SurgeryRecord {
  const SurgeryRecord({
    required this.id,
    required this.patientId,
    required this.procedureName,
    required this.performedDate,
    required this.facilityName,
    required this.createdAt,
    required this.updatedAt,
    this.surgeonName,
    this.notes,
    this.isSample = false,
  });

  final String id;
  final String patientId;
  final String procedureName;
  final DateTime performedDate;
  final String facilityName;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? surgeonName;
  final String? notes;
  final bool isSample;

  SurgeryRecord copyWith({
    String? id,
    String? patientId,
    String? procedureName,
    DateTime? performedDate,
    String? facilityName,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? surgeonName,
    bool clearSurgeon = false,
    String? notes,
    bool clearNotes = false,
    bool? isSample,
  }) {
    return SurgeryRecord(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      procedureName: procedureName ?? this.procedureName,
      performedDate: performedDate ?? this.performedDate,
      facilityName: facilityName ?? this.facilityName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      surgeonName: clearSurgeon ? null : (surgeonName ?? this.surgeonName),
      notes: clearNotes ? null : (notes ?? this.notes),
      isSample: isSample ?? this.isSample,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'procedureName': procedureName,
      'performedDate': performedDate.toIso8601String(),
      'facilityName': facilityName,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'surgeonName': surgeonName,
      'notes': notes,
      'isSample': isSample,
    };
  }

  factory SurgeryRecord.fromMap(Map<dynamic, dynamic> map) {
    final performedDate = DateTime.parse(map['performedDate'] as String);
    final createdAt = map['createdAt'] != null
        ? DateTime.parse(map['createdAt'] as String)
        : performedDate;
    final updatedAt = map['updatedAt'] != null
        ? DateTime.parse(map['updatedAt'] as String)
        : createdAt;

    return SurgeryRecord(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      procedureName: map['procedureName'] as String,
      performedDate: performedDate,
      facilityName: map['facilityName'] as String? ?? '',
      createdAt: createdAt,
      updatedAt: updatedAt,
      surgeonName: map['surgeonName'] as String?,
      notes: map['notes'] as String?,
      isSample: map['isSample'] as bool? ?? false,
    );
  }
}
