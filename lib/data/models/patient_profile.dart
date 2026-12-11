/// Represents a patient profile persisted locally on device.
class PatientProfile {
  const PatientProfile({
    required this.id,
    required this.fullName,
    required this.dateOfBirth,
    required this.bloodGroup,
    required this.gender,
    required this.phoneNumber,
    required this.emergencyTokenId,
    required this.createdAt,
    required this.updatedAt,
    this.address,
    this.avatarPath,
  });

  final String id;
  final String fullName;
  final DateTime dateOfBirth;
  final String bloodGroup;
  final String gender;
  final String phoneNumber;

  /// Opaque token encoded in emergency QR codes (never contains sensitive PHI).
  final String emergencyTokenId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? address;
  final String? avatarPath;

  PatientProfile copyWith({
    String? id,
    String? fullName,
    DateTime? dateOfBirth,
    String? bloodGroup,
    String? gender,
    String? phoneNumber,
    String? emergencyTokenId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? address,
    String? avatarPath,
  }) {
    return PatientProfile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      gender: gender ?? this.gender,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      emergencyTokenId: emergencyTokenId ?? this.emergencyTokenId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      address: address ?? this.address,
      avatarPath: avatarPath ?? this.avatarPath,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fullName': fullName,
      'dateOfBirth': dateOfBirth.toIso8601String(),
      'bloodGroup': bloodGroup,
      'gender': gender,
      'phoneNumber': phoneNumber,
      'emergencyTokenId': emergencyTokenId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'address': address,
      'avatarPath': avatarPath,
    };
  }

  factory PatientProfile.fromMap(Map<dynamic, dynamic> map) {
    return PatientProfile(
      id: map['id'] as String,
      fullName: map['fullName'] as String,
      dateOfBirth: DateTime.parse(map['dateOfBirth'] as String),
      bloodGroup: map['bloodGroup'] as String,
      gender: map['gender'] as String,
      phoneNumber: map['phoneNumber'] as String,
      emergencyTokenId: map['emergencyTokenId'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
      address: map['address'] as String?,
      avatarPath: map['avatarPath'] as String?,
    );
  }
}
