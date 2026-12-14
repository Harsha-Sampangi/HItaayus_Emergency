/// Diagnostic lab or imaging report linked to persistent local file storage.
class DiagnosticReport {
  const DiagnosticReport({
    required this.id,
    required this.patientId,
    required this.title,
    required this.category,
    required this.reportDate,
    required this.facilityName,
    required this.createdAt,
    required this.updatedAt,
    this.localFilePath,
    this.attachmentName,
    this.attachmentType,
    this.notes,
    this.isSample = false,
  });

  final String id;
  final String patientId;
  final String title;
  final String category;
  final DateTime reportDate;
  final String facilityName;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? localFilePath;
  final String? attachmentName;
  final String? attachmentType;
  final String? notes;
  final bool isSample;

  DiagnosticReport copyWith({
    String? id,
    String? patientId,
    String? title,
    String? category,
    DateTime? reportDate,
    String? facilityName,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? localFilePath,
    String? attachmentName,
    String? attachmentType,
    bool clearAttachment = false,
    String? notes,
    bool clearNotes = false,
    bool? isSample,
  }) {
    return DiagnosticReport(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      title: title ?? this.title,
      category: category ?? this.category,
      reportDate: reportDate ?? this.reportDate,
      facilityName: facilityName ?? this.facilityName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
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
      'category': category,
      'reportDate': reportDate.toIso8601String(),
      'facilityName': facilityName,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'localFilePath': localFilePath,
      'attachmentName': attachmentName,
      'attachmentType': attachmentType,
      'notes': notes,
      'isSample': isSample,
    };
  }

  factory DiagnosticReport.fromMap(Map<dynamic, dynamic> map) {
    final reportDate = DateTime.parse(map['reportDate'] as String);
    final createdAt = map['createdAt'] != null
        ? DateTime.parse(map['createdAt'] as String)
        : reportDate;
    final updatedAt = map['updatedAt'] != null
        ? DateTime.parse(map['updatedAt'] as String)
        : createdAt;

    return DiagnosticReport(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      title: map['title'] as String,
      category: map['category'] as String,
      reportDate: reportDate,
      facilityName: map['facilityName'] as String? ?? '',
      createdAt: createdAt,
      updatedAt: updatedAt,
      localFilePath: map['localFilePath'] as String?,
      attachmentName: map['attachmentName'] as String?,
      attachmentType: map['attachmentType'] as String?,
      notes: map['notes'] as String? ?? map['summary'] as String?,
      isSample: map['isSample'] as bool? ?? false,
    );
  }
}
