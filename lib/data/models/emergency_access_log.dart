/// Local audit log entry recording an emergency access event.
class EmergencyAccessLog {
  const EmergencyAccessLog({
    required this.id,
    required this.patientId,
    required this.responderId,
    required this.responderName,
    required this.accessMethod,
    required this.wasGranted,
    required this.accessedAt,
    this.notes,
  });

  final String id;
  final String patientId;
  final String responderId;
  final String responderName;
  final String accessMethod;
  final bool wasGranted;
  final DateTime accessedAt;
  final String? notes;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'responderId': responderId,
      'responderName': responderName,
      'accessMethod': accessMethod,
      'wasGranted': wasGranted,
      'accessedAt': accessedAt.toIso8601String(),
      'notes': notes,
    };
  }

  factory EmergencyAccessLog.fromMap(Map<dynamic, dynamic> map) {
    return EmergencyAccessLog(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      responderId: map['responderId'] as String,
      responderName: map['responderName'] as String,
      accessMethod: map['accessMethod'] as String,
      wasGranted: map['wasGranted'] as bool? ?? false,
      accessedAt: DateTime.parse(map['accessedAt'] as String),
      notes: map['notes'] as String?,
    );
  }
}
