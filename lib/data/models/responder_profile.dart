enum ResponderVerificationStatus {
  pending('Pending Verification'),
  approved('Approved'),
  rejected('Rejected');

  const ResponderVerificationStatus(this.label);
  final String label;

  static ResponderVerificationStatus fromName(String? value) {
    return ResponderVerificationStatus.values.firstWhere(
      (e) => e.name == (value ?? '').toLowerCase(),
      orElse: () => ResponderVerificationStatus.pending,
    );
  }
}

/// Demo responder profile used for simulated responder auth and audit logs.
class ResponderProfile {
  const ResponderProfile({
    required this.id,
    required this.fullName,
    required this.badgeCode,
    required this.organization,
    required this.roleTitle,
    this.verificationStatus = ResponderVerificationStatus.pending,
  });

  final String id;
  final String fullName;
  final String badgeCode;
  final String organization;
  final String roleTitle;
  final ResponderVerificationStatus verificationStatus;

  bool get isApproved =>
      verificationStatus == ResponderVerificationStatus.approved;

  ResponderProfile copyWith({
    String? id,
    String? fullName,
    String? badgeCode,
    String? organization,
    String? roleTitle,
    ResponderVerificationStatus? verificationStatus,
  }) {
    return ResponderProfile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      badgeCode: badgeCode ?? this.badgeCode,
      organization: organization ?? this.organization,
      roleTitle: roleTitle ?? this.roleTitle,
      verificationStatus: verificationStatus ?? this.verificationStatus,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fullName': fullName,
      'badgeCode': badgeCode,
      'organization': organization,
      'roleTitle': roleTitle,
      'verificationStatus': verificationStatus.name,
    };
  }

  factory ResponderProfile.fromMap(Map<dynamic, dynamic> map) {
    return ResponderProfile(
      id: map['id'] as String,
      fullName: map['fullName'] as String,
      badgeCode: map['badgeCode'] as String,
      organization: map['organization'] as String,
      roleTitle: map['roleTitle'] as String,
      verificationStatus: map['verificationStatus'] != null
          ? ResponderVerificationStatus.fromName(
              map['verificationStatus'] as String?,
            )
          : ResponderVerificationStatus.approved,
    );
  }
}
