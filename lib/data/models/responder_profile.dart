/// Demo responder profile used to attribute emergency access audit logs.
class ResponderProfile {
  const ResponderProfile({
    required this.id,
    required this.fullName,
    required this.badgeCode,
    required this.organization,
    required this.roleTitle,
  });

  final String id;
  final String fullName;
  final String badgeCode;
  final String organization;
  final String roleTitle;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fullName': fullName,
      'badgeCode': badgeCode,
      'organization': organization,
      'roleTitle': roleTitle,
    };
  }

  factory ResponderProfile.fromMap(Map<dynamic, dynamic> map) {
    return ResponderProfile(
      id: map['id'] as String,
      fullName: map['fullName'] as String,
      badgeCode: map['badgeCode'] as String,
      organization: map['organization'] as String,
      roleTitle: map['roleTitle'] as String,
    );
  }
}
