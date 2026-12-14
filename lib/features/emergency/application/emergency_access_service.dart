import 'package:hitaayus/core/utils/id_generator.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/data/repositories/emergency_repository.dart';
import 'package:hitaayus/data/repositories/medical_history_repository.dart';
import 'package:hitaayus/data/repositories/patient_repository.dart';
import 'package:hitaayus/data/repositories/responder_audit_repository.dart';

/// Emergency information categories governed by [EmergencyPermission].
enum EmergencyCategory {
  bloodGroup('bloodGroup', 'Blood Group'),
  allergies('allergies', 'Allergies'),
  conditions('conditions', 'Medical Conditions'),
  medications('medications', 'Current Medications'),
  surgeries('surgeries', 'Previous Surgeries'),
  emergencyContacts('emergencyContacts', 'Emergency Contacts');

  const EmergencyCategory(this.key, this.label);
  final String key;
  final String label;
}

enum EmergencyAccessOutcome { granted, denied }

enum EmergencyDenialReason {
  malformedPayload('Invalid or malformed QR token payload.'),
  unknownToken('Emergency token does not match any registered record.'),
  revokedToken('This emergency QR token has been revoked by the patient.'),
  patientNotFound('Associated patient profile is no longer available.'),
  responderNotFound('Responder profile could not be found.'),
  responderNotApproved(
    'Responder verification is not approved. Only administrator-approved responders may access emergency records.',
  ),
  qrAccessDisabled(
    'Emergency QR access is currently disabled in the patient\'s permissions.',
  ),
  noCategoriesPermitted(
    'Patient permissions do not allow sharing any of the requested categories.',
  );

  const EmergencyDenialReason(this.message);
  final String message;
}

/// Request submitted by an emergency responder after QR scan or manual entry.
class EmergencyAccessRequest {
  const EmergencyAccessRequest({
    required this.rawPayload,
    required this.responderId,
    required this.accessMethod,
    this.requestedCategories = const {
      EmergencyCategory.bloodGroup,
      EmergencyCategory.allergies,
      EmergencyCategory.conditions,
      EmergencyCategory.medications,
      EmergencyCategory.surgeries,
      EmergencyCategory.emergencyContacts,
    },
  });

  final String rawPayload;
  final String responderId;
  final String accessMethod;
  final Set<EmergencyCategory> requestedCategories;
}

/// Sanitized emergency snapshot containing ONLY patient-permitted fields.
class PermittedEmergencySnapshot {
  const PermittedEmergencySnapshot({
    required this.patientId,
    required this.hitaayusId,
    required this.patientName,
    required this.tokenId,
    required this.grantedCategories,
    this.bloodGroup,
    this.severeAllergies = const [],
    this.otherAllergies = const [],
    this.conditions = const [],
    this.medications = const [],
    this.surgeries = const [],
    this.emergencyContacts = const [],
  });

  final String patientId;
  final String hitaayusId;
  final String patientName;
  final String tokenId;
  final List<EmergencyCategory> grantedCategories;
  final String? bloodGroup;
  final List<Allergy> severeAllergies;
  final List<Allergy> otherAllergies;
  final List<MedicalCondition> conditions;
  final List<Medication> medications;
  final List<SurgeryRecord> surgeries;
  final List<EmergencyContact> emergencyContacts;

  bool isGranted(EmergencyCategory category) =>
      grantedCategories.contains(category);
}

/// Result returned by [EmergencyAccessService] with audit record attached.
class EmergencyAccessDecision {
  const EmergencyAccessDecision({
    required this.outcome,
    required this.auditLog,
    this.responder,
    this.denialReason,
    this.snapshot,
  });

  final EmergencyAccessOutcome outcome;
  final EmergencyAccessLog auditLog;
  final ResponderProfile? responder;
  final EmergencyDenialReason? denialReason;
  final PermittedEmergencySnapshot? snapshot;

  bool get isGranted => outcome == EmergencyAccessOutcome.granted;
}

/// Dedicated security & permission enforcement service for emergency access.
///
/// Enforces token validity, revocation checks, responder approval status,
/// field-level permissions, and mandatory audit logging outside UI widgets.
class EmergencyAccessService {
  EmergencyAccessService({
    required PatientRepository patientRepository,
    required EmergencyRepository emergencyRepository,
    required MedicalHistoryRepository medicalHistoryRepository,
    required ResponderRepository responderRepository,
    required AuditLogRepository auditLogRepository,
  }) : _patientRepo = patientRepository,
       _emergencyRepo = emergencyRepository,
       _medicalRepo = medicalHistoryRepository,
       _responderRepo = responderRepository,
       _auditRepo = auditLogRepository;

  static final RegExp validTokenFormat = RegExp(r'^HTY-EMG-[A-Z0-9-]{6,32}$');

  final PatientRepository _patientRepo;
  final EmergencyRepository _emergencyRepo;
  final MedicalHistoryRepository _medicalRepo;
  final ResponderRepository _responderRepo;
  final AuditLogRepository _auditRepo;

  /// Validates format of an opaque emergency reference token.
  static bool isValidTokenFormat(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    return validTokenFormat.hasMatch(trimmed);
  }

  /// Evaluates an emergency access request, enforces all security & consent
  /// checks, logs the attempt, and returns a strictly filtered decision.
  Future<EmergencyAccessDecision> evaluateAndLogAccess(
    EmergencyAccessRequest request, {
    DateTime? timestamp,
  }) async {
    final now = timestamp ?? DateTime.now();
    final token = request.rawPayload.trim();
    final requestedKeys = request.requestedCategories
        .map((c) => c.key)
        .toList();

    // 1 & 2. Verify responder exists and is administrator-approved.
    final responder = await _responderRepo.getResponderById(
      request.responderId,
    );
    if (responder == null) {
      return _recordDenial(
        now: now,
        patientId: 'unknown',
        responderId: request.responderId,
        responderName: 'Unknown Responder',
        tokenReference: token,
        accessMethod: request.accessMethod,
        requestedKeys: requestedKeys,
        reason: EmergencyDenialReason.responderNotFound,
      );
    }

    if (!responder.isApproved) {
      return _recordDenial(
        now: now,
        patientId: 'unverified',
        responderId: responder.id,
        responderName: responder.fullName,
        responder: responder,
        tokenReference: token,
        accessMethod: request.accessMethod,
        requestedKeys: requestedKeys,
        reason: EmergencyDenialReason.responderNotApproved,
      );
    }

    // 3. Validate opaque token format (reject malformed/non-token payloads).
    if (!isValidTokenFormat(token)) {
      return _recordDenial(
        now: now,
        patientId: 'unknown',
        responderId: responder.id,
        responderName: responder.fullName,
        responder: responder,
        tokenReference: token.length > 40
            ? '${token.substring(0, 40)}...'
            : token,
        accessMethod: request.accessMethod,
        requestedKeys: requestedKeys,
        reason: EmergencyDenialReason.malformedPayload,
      );
    }

    // 4. Verify token exists and is active (not revoked).
    final tokenRecord = await _emergencyRepo.getTokenRecord(token);
    String? resolvedPatientId;
    if (tokenRecord != null) {
      if (!tokenRecord.isActive) {
        return _recordDenial(
          now: now,
          patientId: tokenRecord.patientId,
          responderId: responder.id,
          responderName: responder.fullName,
          responder: responder,
          tokenReference: token,
          accessMethod: request.accessMethod,
          requestedKeys: requestedKeys,
          reason: EmergencyDenialReason.revokedToken,
        );
      }
      resolvedPatientId = tokenRecord.patientId;
    } else {
      // Backward-compatible lookup only if no token record exists yet.
      final legacyPatient = await _patientRepo.getPatientByEmergencyToken(
        token,
      );
      if (legacyPatient == null) {
        return _recordDenial(
          now: now,
          patientId: 'unknown',
          responderId: responder.id,
          responderName: responder.fullName,
          responder: responder,
          tokenReference: token,
          accessMethod: request.accessMethod,
          requestedKeys: requestedKeys,
          reason: EmergencyDenialReason.unknownToken,
        );
      }
      resolvedPatientId = legacyPatient.id;
    }

    // 5. Verify patient profile exists and still holds this active token.
    final patient = await _patientRepo.getPatientById(resolvedPatientId);
    if (patient == null || patient.emergencyTokenId != token) {
      return _recordDenial(
        now: now,
        patientId: resolvedPatientId,
        responderId: responder.id,
        responderName: responder.fullName,
        responder: responder,
        tokenReference: token,
        accessMethod: request.accessMethod,
        requestedKeys: requestedKeys,
        reason: patient == null
            ? EmergencyDenialReason.patientNotFound
            : EmergencyDenialReason.revokedToken,
      );
    }

    // 6. Verify patient's emergency permission configuration.
    final permission = await _emergencyRepo.getPermission(patient.id);
    if (permission == null || !permission.isQrAccessEnabled) {
      return _recordDenial(
        now: now,
        patientId: patient.id,
        responderId: responder.id,
        responderName: responder.fullName,
        responder: responder,
        tokenReference: token,
        accessMethod: request.accessMethod,
        requestedKeys: requestedKeys,
        reason: EmergencyDenialReason.qrAccessDisabled,
      );
    }

    final grantedCategories = <EmergencyCategory>[];
    for (final category in request.requestedCategories) {
      if (_isCategoryPermitted(permission, category)) {
        grantedCategories.add(category);
      }
    }

    if (grantedCategories.isEmpty) {
      return _recordDenial(
        now: now,
        patientId: patient.id,
        responderId: responder.id,
        responderName: responder.fullName,
        responder: responder,
        tokenReference: token,
        accessMethod: request.accessMethod,
        requestedKeys: requestedKeys,
        reason: EmergencyDenialReason.noCategoriesPermitted,
      );
    }

    // 7. Retrieve ONLY permitted medical categories.
    List<Allergy> severeAllergies = const [];
    List<Allergy> otherAllergies = const [];
    if (grantedCategories.contains(EmergencyCategory.allergies)) {
      final allergies = await _medicalRepo.getAllergiesForPatient(patient.id);
      severeAllergies = allergies
          .where((a) => a.severity == AllergySeverity.severe)
          .toList();
      otherAllergies = allergies
          .where((a) => a.severity != AllergySeverity.severe)
          .toList();
    }

    final conditions = grantedCategories.contains(EmergencyCategory.conditions)
        ? await _medicalRepo.getConditionsForPatient(patient.id)
        : const <MedicalCondition>[];

    final medications =
        grantedCategories.contains(EmergencyCategory.medications)
        ? (await _medicalRepo.getMedicationsForPatient(patient.id))
              .where((m) => m.isActive)
              .toList()
        : const <Medication>[];

    final surgeries = grantedCategories.contains(EmergencyCategory.surgeries)
        ? await _medicalRepo.getSurgeriesForPatient(patient.id)
        : const <SurgeryRecord>[];

    final contacts =
        grantedCategories.contains(EmergencyCategory.emergencyContacts)
        ? await _emergencyRepo.getContacts(patient.id)
        : const <EmergencyContact>[];

    final snapshot = PermittedEmergencySnapshot(
      patientId: patient.id,
      hitaayusId: patient.hitaayusId,
      patientName: patient.fullName,
      tokenId: token,
      grantedCategories: grantedCategories,
      bloodGroup: grantedCategories.contains(EmergencyCategory.bloodGroup)
          ? patient.bloodGroup
          : null,
      severeAllergies: severeAllergies,
      otherAllergies: otherAllergies,
      conditions: conditions,
      medications: medications,
      surgeries: surgeries,
      emergencyContacts: contacts,
    );

    final auditLog = EmergencyAccessLog(
      id: IdGenerator.generateRecordKey('log'),
      patientId: patient.id,
      responderId: responder.id,
      responderName: responder.fullName,
      tokenReference: token,
      accessMethod: request.accessMethod,
      wasGranted: true,
      categoriesRequested: requestedKeys,
      categoriesGranted: grantedCategories.map((c) => c.key).toList(),
      accessedAt: now,
      notes:
          'Simulated emergency access granted (${grantedCategories.length} categories).',
    );
    await _auditRepo.addAuditLog(auditLog);

    return EmergencyAccessDecision(
      outcome: EmergencyAccessOutcome.granted,
      auditLog: auditLog,
      responder: responder,
      snapshot: snapshot,
    );
  }

  bool _isCategoryPermitted(
    EmergencyPermission permission,
    EmergencyCategory category,
  ) {
    return switch (category) {
      EmergencyCategory.bloodGroup => permission.shareBloodGroup,
      EmergencyCategory.allergies => permission.shareAllergies,
      EmergencyCategory.conditions => permission.shareConditions,
      EmergencyCategory.medications => permission.shareMedications,
      EmergencyCategory.surgeries => permission.shareSurgeries,
      EmergencyCategory.emergencyContacts => permission.shareEmergencyContacts,
    };
  }

  Future<EmergencyAccessDecision> _recordDenial({
    required DateTime now,
    required String patientId,
    required String responderId,
    required String responderName,
    ResponderProfile? responder,
    required String tokenReference,
    required String accessMethod,
    required List<String> requestedKeys,
    required EmergencyDenialReason reason,
  }) async {
    final auditLog = EmergencyAccessLog(
      id: IdGenerator.generateRecordKey('log'),
      patientId: patientId,
      responderId: responderId,
      responderName: responderName,
      tokenReference: tokenReference,
      accessMethod: accessMethod,
      wasGranted: false,
      denialReason: reason.message,
      categoriesRequested: requestedKeys,
      categoriesGranted: const [],
      accessedAt: now,
      notes: 'Access denied: ${reason.name}',
    );
    await _auditRepo.addAuditLog(auditLog);

    return EmergencyAccessDecision(
      outcome: EmergencyAccessOutcome.denied,
      auditLog: auditLog,
      responder: responder,
      denialReason: reason,
    );
  }
}
