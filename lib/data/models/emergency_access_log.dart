/// Local audit log entry recording a granted or denied emergency access attempt.
///
/// Never stores the patient's full medical history.
class EmergencyAccessLog {
  const EmergencyAccessLog({
    required this.id,
    required this.patientId,
    required this.responderId,
    required this.responderName,
    required this.accessMethod,
    required this.wasGranted,
    required this.accessedAt,
    this.tokenReference = '',
    this.denialReason,
    this.categoriesRequested = const [],
    this.categoriesGranted = const [],
    this.notes,
  });

  final String id;
  final String patientId;
  final String responderId;
  final String responderName;
  final String tokenReference;
  final String accessMethod;
  final bool wasGranted;
  final String? denialReason;
  final List<String> categoriesRequested;
  final List<String> categoriesGranted;
  final DateTime accessedAt;
  final String? notes;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'responderId': responderId,
      'responderName': responderName,
      'tokenReference': tokenReference,
      'accessMethod': accessMethod,
      'wasGranted': wasGranted,
      'denialReason': denialReason,
      'categoriesRequested': categoriesRequested,
      'categoriesGranted': categoriesGranted,
      'accessedAt': accessedAt.toIso8601String(),
      'notes': notes,
    };
  }

  factory EmergencyAccessLog.fromMap(Map<dynamic, dynamic> map) {
    return EmergencyAccessLog(
      id: map['id'] as String,
      patientId: map['patientId'] as String? ?? '',
      responderId: map['responderId'] as String,
      responderName: map['responderName'] as String,
      tokenReference: map['tokenReference'] as String? ?? '',
      accessMethod: map['accessMethod'] as String,
      wasGranted: map['wasGranted'] as bool? ?? false,
      denialReason: map['denialReason'] as String?,
      categoriesRequested:
          (map['categoriesRequested'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      categoriesGranted:
          (map['categoriesGranted'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      accessedAt: DateTime.parse(map['accessedAt'] as String),
      notes: map['notes'] as String?,
    );
  }
}
