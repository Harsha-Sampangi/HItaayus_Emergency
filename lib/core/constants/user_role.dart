/// User roles supported in the Hitaayus local prototype.
enum UserRole {
  patient(
    id: 'patient',
    title: 'Patient',
    subtitle: 'Manage medical history, documents, and emergency QR permissions',
    badgeLabel: 'Patient Mode',
  ),
  emergencyResponder(
    id: 'emergency_responder',
    title: 'Emergency Responder',
    subtitle:
        'Scan emergency QR tokens and view authorized critical care details',
    badgeLabel: 'Responder Mode',
  ),
  administrator(
    id: 'administrator',
    title: 'Administrator',
    subtitle:
        'Review local audit trails, demo datasets, and role configurations',
    badgeLabel: 'Admin Mode',
  );

  const UserRole({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
  });

  final String id;
  final String title;
  final String subtitle;
  final String badgeLabel;

  static UserRole? fromId(String? id) {
    if (id == null) return null;
    for (final role in UserRole.values) {
      if (role.id == id) return role;
    }
    return null;
  }
}
