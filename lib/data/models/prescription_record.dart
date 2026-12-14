/// Prescription document record stored with persistent local file metadata.
class PrescriptionRecord {
  const PrescriptionRecord({
    required this.id,
    required this.patientId,
    required this.title,
    required this.prescriberName,
    required this.issuedDate,
    required this.createdAt,
    required this.updatedAt,
    this.facilityName,
    this.localFilePath,
    this.attachmentName,
    this.attachmentType,
    this.notes,
    this.isSample = false,
  });

  final String id;
  final String patientId;
  final String title;
  final String prescriberName;
  final DateTime issuedDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? facilityName;
  final String? localFilePath;
  final String? attachmentName;
  final String? attachmentType;
  final String? notes;
  final bool isSample;

  PrescriptionRecord copyWith({
    String? id,
    String? patientId,
    String? title,
    String? prescriberName,
    DateTime? issuedDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? facilityName,
    bool clearFacility = false,
    String? localFilePath,
    String? attachmentName,
    String? attachmentType,
    bool clearAttachment = false,
    String? notes,
    bool clearNotes = false,
    bool? isSample,
  }) {
    return PrescriptionRecord(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      title: title ?? this.title,
      prescriberName: prescriberName ?? this.prescriberName,
      issuedDate: issuedDate ?? this.issuedDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      facilityName: clearFacility ? null : (facilityName ?? this.facilityName),
      localFilePath: clearAttachment
          ? null
          : (localFilePath ?? this.localFilePath),
      attachmentName: clearAttachment
          ? null
          : (attachmentName ?? this.attachmentName),
      attachmentType: clearAttachment
          ? null
          : (attachmentType ?? this.attachmentType),
      notes: clearNotes ? null : (notes ?? this.notes),
      isSample: isSample ?? this.isSample,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'title': title,
      'prescriberName': prescriberName,
      'issuedDate': issuedDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'facilityName': facilityName,
      'localFilePath': localFilePath,
      'attachmentName': attachmentName,
      'attachmentType': attachmentType,
      'notes': notes,
      'isSample': isSample,
    };
  }

  factory PrescriptionRecord.fromMap(Map<dynamic, dynamic> map) {
    final issuedDate = DateTime.parse(map['issuedDate'] as String);
    final createdAt = map['createdAt'] != null
        ? DateTime.parse(map['createdAt'] as String)
        : issuedDate;
    final updatedAt = map['updatedAt'] != null
        ? DateTime.parse(map['updatedAt'] as String)
        : createdAt;

    return PrescriptionRecord(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      title: map['title'] as String,
      prescriberName: map['prescriberName'] as String,
      issuedDate: issuedDate,
      createdAt: createdAt,
      updatedAt: updatedAt,
      facilityName: map['facilityName'] as String?,
      localFilePath: map['localFilePath'] as String?,
      attachmentName: map['attachmentName'] as String?,
      attachmentType: map['attachmentType'] as String?,
      notes: map['notes'] as String?,
      isSample: map['isSample'] as bool? ?? false,
    );
  }
}
