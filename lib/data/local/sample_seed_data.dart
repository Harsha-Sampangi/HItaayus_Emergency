import 'package:hitaayus/data/models/models.dart';

/// Fictional sample records seeded once on first launch for prototype testing.
///
/// Only the seeded demo patient (`Aarav Mehta`) receives initial sample records;
/// newly registered patients start with an empty medical history.
class SampleSeedData {
  const SampleSeedData._();

  static final DateTime _now = DateTime(2026, 1, 15, 9, 30);

  static const String samplePatientId = 'pat-demo-001';
  static const String sampleResponderId = 'resp-demo-001';

  static final PatientProfile patient = PatientProfile(
    id: samplePatientId,
    hitaayusId: 'HTY-4829-DEMO',
    fullName: 'Aarav Mehta',
    dateOfBirth: DateTime(1992, 6, 18),
    bloodGroup: 'O+',
    gender: 'Male',
    phoneNumber: '+91 98000 00101',
    email: 'aarav.mehta@demo.hitaayus.local',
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
      status: ConditionStatus.active,
      severity: ClinicalSeverity.mild,
      diagnosedDate: DateTime(2018, 4, 10),
      diagnosingDoctor: 'Dr. R. Sen (Fictional)',
      notes: 'Managed with rescue inhaler during seasonal triggers.',
      isSample: true,
      createdAt: _now,
      updatedAt: _now,
    ),
    MedicalCondition(
      id: 'cond-demo-002',
      patientId: samplePatientId,
      name: 'Vitamin D Deficiency',
      status: ConditionStatus.resolved,
      severity: ClinicalSeverity.mild,
      diagnosedDate: DateTime(2023, 8, 14),
      diagnosingDoctor: 'Dr. M. Iyer (Fictional)',
      notes: 'Normalized following dietary supplementation.',
      isSample: true,
      createdAt: _now,
      updatedAt: _now,
    ),
  ];

  static final List<Allergy> allergies = [
    Allergy(
      id: 'allg-demo-001',
      patientId: samplePatientId,
      allergen: 'Penicillin',
      category: AllergyCategory.medication,
      reaction: 'Generalized urticaria and facial swelling',
      severity: AllergySeverity.severe,
      notes: 'Avoid beta-lactam antibiotics unless cleared.',
      isSample: true,
      createdAt: _now,
      updatedAt: _now,
    ),
    Allergy(
      id: 'allg-demo-002',
      patientId: samplePatientId,
      allergen: 'Dust Mites',
      category: AllergyCategory.environmental,
      reaction: 'Allergic rhinitis',
      severity: AllergySeverity.mild,
      notes: 'Seasonal nasal congestion.',
      isSample: true,
      createdAt: _now,
      updatedAt: _now,
    ),
  ];

  static final List<Medication> medications = [
    Medication(
      id: 'med-demo-001',
      patientId: samplePatientId,
      name: 'Salbutamol Inhaler',
      strength: '100 mcg/puff',
      dosage: '1–2 puffs',
      frequency: 'As needed for shortness of breath',
      startDate: DateTime(2024, 3, 1),
      isActive: true,
      prescribedBy: 'Dr. R. Sen (Fictional)',
      notes: 'Keep rescue inhaler accessible.',
      isSample: true,
      createdAt: _now,
      updatedAt: _now,
    ),
    Medication(
      id: 'med-demo-002',
      patientId: samplePatientId,
      name: 'Cholecalciferol',
      strength: '60,000 IU',
      dosage: '1 capsule',
      frequency: 'Once weekly',
      startDate: DateTime(2023, 8, 15),
      endDate: DateTime(2023, 11, 15),
      isActive: false,
      prescribedBy: 'Dr. M. Iyer (Fictional)',
      notes: 'Completed 12-week course.',
      isSample: true,
      createdAt: _now,
      updatedAt: _now,
    ),
  ];

  static final List<SurgeryRecord> surgeries = [
    SurgeryRecord(
      id: 'surg-demo-001',
      patientId: samplePatientId,
      procedureName: 'Laparoscopic Appendectomy',
      performedDate: DateTime(2015, 11, 22),
      facilityName: 'City General Hospital (Demo)',
      surgeonName: 'Dr. A. Kapoor (Fictional)',
      notes: 'Uncomplicated recovery.',
      isSample: true,
      createdAt: _now,
      updatedAt: _now,
    ),
  ];

  static final List<PrescriptionRecord> prescriptions = [
    PrescriptionRecord(
      id: 'rx-demo-001',
      patientId: samplePatientId,
      title: 'Annual Respiratory Review',
      prescriberName: 'Dr. R. Sen (Fictional)',
      issuedDate: DateTime(2025, 12, 5),
      facilityName: 'Pulmonary Care Clinic (Demo)',
      notes: 'Continue rescue inhaler as needed.',
      isSample: true,
      createdAt: _now,
      updatedAt: _now,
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
      notes: 'Values recorded within reference intervals.',
      isSample: true,
      createdAt: _now,
      updatedAt: _now,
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
    shareSurgeries: true,
    shareEmergencyContacts: true,
    updatedAt: _now,
  );

  static final EmergencyTokenRecord emergencyToken = EmergencyTokenRecord(
    tokenId: 'HTY-EMG-8492-DEMO',
    patientId: samplePatientId,
    isActive: true,
    createdAt: _now,
  );

  static const ResponderProfile responder = ResponderProfile(
    id: sampleResponderId,
    fullName: 'Dr. Kavya Nair',
    badgeCode: 'EMT-402-DEMO',
    organization: 'RapidCare Emergency Services (Demo)',
    roleTitle: 'Emergency Medical Officer',
    verificationStatus: ResponderVerificationStatus.approved,
  );

  static const List<ResponderProfile> responders = [
    responder,
    ResponderProfile(
      id: 'resp-demo-002',
      fullName: 'Arjun Rao',
      badgeCode: 'PARA-118-DEMO',
      organization: 'Metro Trauma Response (Demo)',
      roleTitle: 'Paramedic Supervisor',
      verificationStatus: ResponderVerificationStatus.pending,
    ),
    ResponderProfile(
      id: 'resp-demo-003',
      fullName: 'Neha Verma',
      badgeCode: 'EMT-095-DEMO',
      organization: 'City Ambulance Network (Demo)',
      roleTitle: 'Ambulance Technician',
      verificationStatus: ResponderVerificationStatus.rejected,
    ),
  ];

  static final List<EmergencyAccessLog> auditLogs = [
    EmergencyAccessLog(
      id: 'log-demo-001',
      patientId: samplePatientId,
      responderId: sampleResponderId,
      responderName: 'Dr. Kavya Nair',
      tokenReference: 'HTY-EMG-8492-DEMO',
      accessMethod: 'QR Token Lookup (Simulated)',
      wasGranted: true,
      categoriesRequested: const [
        'bloodGroup',
        'allergies',
        'conditions',
        'medications',
        'surgeries',
        'emergencyContacts',
      ],
      categoriesGranted: const [
        'bloodGroup',
        'allergies',
        'conditions',
        'medications',
        'surgeries',
        'emergencyContacts',
      ],
      accessedAt: _now,
      notes: 'Initial prototype verification audit record.',
    ),
  ];
}
