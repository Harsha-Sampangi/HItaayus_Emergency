import 'package:hitaayus/data/models/models.dart';

/// Fictional sample records seeded once on first launch for prototype testing.
class SampleSeedData {
  const SampleSeedData._();

  static final DateTime _now = DateTime(2026, 1, 15, 9, 30);

  static const String samplePatientId = 'pat-demo-001';
  static const String sampleResponderId = 'resp-demo-001';

  static final PatientProfile patient = PatientProfile(
    id: samplePatientId,
    fullName: 'Aarav Mehta',
    dateOfBirth: DateTime(1992, 6, 18),
    bloodGroup: 'O+',
    gender: 'Male',
    phoneNumber: '+91 98000 00101',
    address: '14 Palm Grove Avenue, Bengaluru (Demo)',
    emergencyTokenId: 'HTY-EMG-8492-DEMO',
    createdAt: _now,
    updatedAt: _now,
  );

  static final List<MedicalCondition> conditions = [
    MedicalCondition(
      id: 'cond-demo-001',
      patientId: samplePatientId,
      name: 'Mild Persistent Asthma',
      status: 'Managed',
      diagnosedDate: DateTime(2018, 4, 10),
      notes: 'Controlled with rescue inhaler as needed.',
    ),
  ];

  static final List<Allergy> allergies = [
    const Allergy(
      id: 'allg-demo-001',
      patientId: samplePatientId,
      allergen: 'Penicillin',
      reaction: 'Generalized urticaria',
      severity: AllergySeverity.severe,
      notes: 'Avoid beta-lactam antibiotics unless cleared.',
    ),
  ];

  static final List<Medication> medications = [
    const Medication(
      id: 'med-demo-001',
      patientId: samplePatientId,
      name: 'Salbutamol Inhaler',
      dosage: '100 mcg',
      frequency: 'As needed for shortness of breath',
      isActive: true,
      prescribedBy: 'Dr. R. Sen (Fictional)',
    ),
  ];

  static final List<SurgeryRecord> surgeries = [
    SurgeryRecord(
      id: 'surg-demo-001',
      patientId: samplePatientId,
      procedureName: 'Laparoscopic Appendectomy',
      performedDate: DateTime(2015, 11, 22),
      facilityName: 'City General Hospital (Demo)',
      notes: 'Uncomplicated recovery.',
    ),
  ];

  static final List<PrescriptionRecord> prescriptions = [
    PrescriptionRecord(
      id: 'rx-demo-001',
      patientId: samplePatientId,
      title: 'Annual Respiratory Review',
      prescriberName: 'Dr. R. Sen (Fictional)',
      issuedDate: DateTime(2025, 12, 5),
      notes: 'Continue rescue inhaler PRN.',
    ),
  ];

  static final List<DiagnosticReport> diagnosticReports = [
    DiagnosticReport(
      id: 'rep-demo-001',
      patientId: samplePatientId,
      title: 'Complete Blood Count (Demo)',
      category: 'Hematology',
      reportDate: DateTime(2025, 11, 18),
      facilityName: 'Metro Diagnostics (Demo)',
      summary: 'Within reference intervals.',
    ),
  ];

  static const List<EmergencyContact> emergencyContacts = [
    EmergencyContact(
      id: 'ec-demo-001',
      patientId: samplePatientId,
      name: 'Meera Mehta',
      relationship: 'Spouse',
      phoneNumber: '+91 98000 00102',
      isPrimary: true,
    ),
  ];

  static final EmergencyPermission emergencyPermission = EmergencyPermission(
    patientId: samplePatientId,
    isQrAccessEnabled: true,
    shareBloodGroup: true,
    shareAllergies: true,
    shareConditions: true,
    shareMedications: true,
    shareEmergencyContacts: true,
    updatedAt: _now,
  );

  static const ResponderProfile responder = ResponderProfile(
    id: sampleResponderId,
    fullName: 'Dr. Kavya Nair',
    badgeCode: 'EMT-402-DEMO',
    organization: 'RapidCare Emergency Services (Demo)',
    roleTitle: 'Emergency Medical Officer',
  );

  static final List<EmergencyAccessLog> auditLogs = [
    EmergencyAccessLog(
      id: 'log-demo-001',
      patientId: samplePatientId,
      responderId: sampleResponderId,
      responderName: 'Dr. Kavya Nair',
      accessMethod: 'QR Token Lookup (Simulated)',
      wasGranted: true,
      accessedAt: _now,
      notes: 'Initial prototype verification audit record.',
    ),
  ];
}
