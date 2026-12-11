/// Prescription document record stored with local file metadata.
class PrescriptionRecord {
  const PrescriptionRecord({
    required this.id,
    required this.patientId,
    required this.title,
    required this.prescriberName,
    required this.issuedDate,
    this.localFilePath,
    this.notes,
  });

  final String id;
  final String patientId;
  final String title;
  final String prescriberName;
  final DateTime issuedDate;
  final String? localFilePath;
  final String? notes;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'title': title,
      'prescriberName': prescriberName,
      'issuedDate': issuedDate.toIso8601String(),
      'localFilePath': localFilePath,
      'notes': notes,
    };
  }

  factory PrescriptionRecord.fromMap(Map<dynamic, dynamic> map) {
    return PrescriptionRecord(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      title: map['title'] as String,
      prescriberName: map['prescriberName'] as String,
      issuedDate: DateTime.parse(map['issuedDate'] as String),
      localFilePath: map['localFilePath'] as String?,
      notes: map['notes'] as String?,
    );
  }
}
