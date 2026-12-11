/// Previous surgical procedure record.
class SurgeryRecord {
  const SurgeryRecord({
    required this.id,
    required this.patientId,
    required this.procedureName,
    required this.performedDate,
    this.facilityName,
    this.notes,
  });

  final String id;
  final String patientId;
  final String procedureName;
  final DateTime performedDate;
  final String? facilityName;
  final String? notes;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'procedureName': procedureName,
      'performedDate': performedDate.toIso8601String(),
      'facilityName': facilityName,
      'notes': notes,
    };
  }

  factory SurgeryRecord.fromMap(Map<dynamic, dynamic> map) {
    return SurgeryRecord(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      procedureName: map['procedureName'] as String,
      performedDate: DateTime.parse(map['performedDate'] as String),
      facilityName: map['facilityName'] as String?,
      notes: map['notes'] as String?,
    );
  }
}
