/// Represents an issued opaque emergency QR token and its revocation state.
///
/// Tokens never contain personal or medical information and are never treated
/// as authentication credentials.
class EmergencyTokenRecord {
  const EmergencyTokenRecord({
    required this.tokenId,
    required this.patientId,
    required this.isActive,
    required this.createdAt,
    this.revokedAt,
  });

  final String tokenId;
  final String patientId;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? revokedAt;

  EmergencyTokenRecord copyWith({
    String? tokenId,
    String? patientId,
    bool? isActive,
    DateTime? createdAt,
    DateTime? revokedAt,
  }) {
    return EmergencyTokenRecord(
      tokenId: tokenId ?? this.tokenId,
      patientId: patientId ?? this.patientId,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      revokedAt: revokedAt ?? this.revokedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'tokenId': tokenId,
      'patientId': patientId,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'revokedAt': revokedAt?.toIso8601String(),
    };
  }

  factory EmergencyTokenRecord.fromMap(Map<dynamic, dynamic> map) {
    return EmergencyTokenRecord(
      tokenId: map['tokenId'] as String,
      patientId: map['patientId'] as String,
      isActive: map['isActive'] as bool? ?? true,
      createdAt: DateTime.parse(map['createdAt'] as String),
      revokedAt: map['revokedAt'] != null
          ? DateTime.parse(map['revokedAt'] as String)
          : null,
    );
  }
}
