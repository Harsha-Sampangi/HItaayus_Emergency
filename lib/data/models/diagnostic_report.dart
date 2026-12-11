/// Diagnostic lab or imaging report linked to local file storage.
class DiagnosticReport {
  const DiagnosticReport({
    required this.id,
    required this.patientId,
    required this.title,
    required this.category,
    required this.reportDate,
    this.facilityName,
    this.localFilePath,
    this.summary,
  });

  final String id;
  final String patientId;
  final String title;
  final String category;
  final DateTime reportDate;
  final String? facilityName;
  final String? localFilePath;
  final String? summary;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'title': title,
      'category': category,
      'reportDate': reportDate.toIso8601String(),
      'facilityName': facilityName,
      'localFilePath': localFilePath,
      'summary': summary,
    };
  }

  factory DiagnosticReport.fromMap(Map<dynamic, dynamic> map) {
    return DiagnosticReport(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      title: map['title'] as String,
      category: map['category'] as String,
      reportDate: DateTime.parse(map['reportDate'] as String),
      facilityName: map['facilityName'] as String?,
      localFilePath: map['localFilePath'] as String?,
      summary: map['summary'] as String?,
    );
  }
}
