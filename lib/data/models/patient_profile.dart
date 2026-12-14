/// Represents a patient profile persisted locally on device.
class PatientProfile {
  const PatientProfile({
    required this.id,
    required this.hitaayusId,
    required this.fullName,
    required this.dateOfBirth,
    required this.bloodGroup,
    required this.gender,
    required this.phoneNumber,
    required this.emergencyTokenId,
    required this.createdAt,
    required this.updatedAt,
    this.email,
    this.address,
    this.avatarPath,
  });

  /// Internal Hive record key.
  final String id;

  /// Unique, non-sequential Hitaayus patient display ID (not a credential).
  final String hitaayusId;
  final String fullName;
  final DateTime dateOfBirth;
  final String bloodGroup;
  final String gender;
  final String phoneNumber;
  final String? email;

  /// Opaque token encoded in emergency QR codes (never contains sensitive PHI).
  final String emergencyTokenId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? address;
  final String? avatarPath;

  PatientProfile copyWith({
    String? id,
    String? hitaayusId,
    String? fullName,
    DateTime? dateOfBirth,
    String? bloodGroup,
    String? gender,
    String? phoneNumber,
    String? email,
    bool clearEmail = false,
    String? emergencyTokenId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? address,
    bool clearAddress = false,
    String? avatarPath,
    bool clearAvatarPath = false,
  }) {
    return PatientProfile(
      id: id ?? this.id,
      hitaayusId: hitaayusId ?? this.hitaayusId,
      fullName: fullName ?? this.fullName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      gender: gender ?? this.gender,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: clearEmail ? null : (email ?? this.email),
      emergencyTokenId: emergencyTokenId ?? this.emergencyTokenId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      address: clearAddress ? null : (address ?? this.address),
      avatarPath: clearAvatarPath ? null : (avatarPath ?? this.avatarPath),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'hitaayusId': hitaayusId,
      'fullName': fullName,
      'dateOfBirth': dateOfBirth.toIso8601String(),
      'bloodGroup': bloodGroup,
      'gender': gender,
      'phoneNumber': phoneNumber,
      'email': email,
      'emergencyTokenId': emergencyTokenId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'address': address,
      'avatarPath': avatarPath,
    };
  }

  factory PatientProfile.fromMap(Map<dynamic, dynamic> map) {
    final id = map['id'] as String;
    return PatientProfile(
      id: id,
      hitaayusId: map['hitaayusId'] as String? ?? _fallbackHitaayusId(id),
      fullName: map['fullName'] as String,
      dateOfBirth: DateTime.parse(map['dateOfBirth'] as String),
      bloodGroup: map['bloodGroup'] as String,
      gender: map['gender'] as String,
      phoneNumber: map['phoneNumber'] as String,
      email: map['email'] as String?,
      emergencyTokenId: map['emergencyTokenId'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
      address: map['address'] as String?,
      avatarPath: map['avatarPath'] as String?,
    );
  }

  static String _fallbackHitaayusId(String id) {
    final cleaned = id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    final suffix = cleaned.length >= 8
        ? cleaned.substring(0, 8)
        : cleaned.padRight(8, 'X');
    return 'HTY-${suffix.substring(0, 4)}-${suffix.substring(4, 8)}';
  }
}
