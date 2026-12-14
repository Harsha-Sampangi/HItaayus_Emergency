/// Designated emergency contact for a patient.
class EmergencyContact {
  const EmergencyContact({
    required this.id,
    required this.patientId,
    required this.name,
    required this.relationship,
    required this.phoneNumber,
    this.isPrimary = false,
  });

  final String id;
  final String patientId;
  final String name;
  final String relationship;
  final String phoneNumber;
  final bool isPrimary;

  EmergencyContact copyWith({
    String? id,
    String? patientId,
    String? name,
    String? relationship,
    String? phoneNumber,
    bool? isPrimary,
  }) {
    return EmergencyContact(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      name: name ?? this.name,
      relationship: relationship ?? this.relationship,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'name': name,
      'relationship': relationship,
      'phoneNumber': phoneNumber,
      'isPrimary': isPrimary,
    };
  }

  factory EmergencyContact.fromMap(Map<dynamic, dynamic> map) {
    return EmergencyContact(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      name: map['name'] as String,
      relationship: map['relationship'] as String,
      phoneNumber: map['phoneNumber'] as String,
      isPrimary: map['isPrimary'] as bool? ?? false,
    );
  }
}
