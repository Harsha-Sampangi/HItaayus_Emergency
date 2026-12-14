/// Patient-configured consent flags governing emergency responder visibility.
///
/// QR codes encode only an opaque `emergencyTokenId` reference—never sensitive
/// medical details. Responders resolve permitted fields locally via this policy.
class EmergencyPermission {
  const EmergencyPermission({
    required this.patientId,
    required this.isQrAccessEnabled,
    required this.shareBloodGroup,
    required this.shareAllergies,
    required this.shareConditions,
    required this.shareMedications,
    required this.shareSurgeries,
    required this.shareEmergencyContacts,
    required this.updatedAt,
  });

  final String patientId;
  final bool isQrAccessEnabled;
  final bool shareBloodGroup;
  final bool shareAllergies;
  final bool shareConditions;
  final bool shareMedications;
  final bool shareSurgeries;
  final bool shareEmergencyContacts;
  final DateTime updatedAt;

  EmergencyPermission copyWith({
    String? patientId,
    bool? isQrAccessEnabled,
    bool? shareBloodGroup,
    bool? shareAllergies,
    bool? shareConditions,
    bool? shareMedications,
    bool? shareSurgeries,
    bool? shareEmergencyContacts,
    DateTime? updatedAt,
  }) {
    return EmergencyPermission(
      patientId: patientId ?? this.patientId,
      isQrAccessEnabled: isQrAccessEnabled ?? this.isQrAccessEnabled,
      shareBloodGroup: shareBloodGroup ?? this.shareBloodGroup,
      shareAllergies: shareAllergies ?? this.shareAllergies,
      shareConditions: shareConditions ?? this.shareConditions,
      shareMedications: shareMedications ?? this.shareMedications,
      shareSurgeries: shareSurgeries ?? this.shareSurgeries,
      shareEmergencyContacts:
          shareEmergencyContacts ?? this.shareEmergencyContacts,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'patientId': patientId,
      'isQrAccessEnabled': isQrAccessEnabled,
      'shareBloodGroup': shareBloodGroup,
      'shareAllergies': shareAllergies,
      'shareConditions': shareConditions,
      'shareMedications': shareMedications,
      'shareSurgeries': shareSurgeries,
      'shareEmergencyContacts': shareEmergencyContacts,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory EmergencyPermission.fromMap(Map<dynamic, dynamic> map) {
    return EmergencyPermission(
      patientId: map['patientId'] as String,
      isQrAccessEnabled: map['isQrAccessEnabled'] as bool? ?? true,
      shareBloodGroup: map['shareBloodGroup'] as bool? ?? true,
      shareAllergies: map['shareAllergies'] as bool? ?? true,
      shareConditions: map['shareConditions'] as bool? ?? true,
      shareMedications: map['shareMedications'] as bool? ?? true,
      shareSurgeries: map['shareSurgeries'] as bool? ?? true,
      shareEmergencyContacts: map['shareEmergencyContacts'] as bool? ?? true,
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }
}
