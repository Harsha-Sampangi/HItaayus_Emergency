import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/id_generator.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/features/emergency/application/emergency_access_service.dart';

final emergencyAccessServiceProvider = Provider<EmergencyAccessService>((ref) {
  return EmergencyAccessService(
    patientRepository: ref.watch(patientRepositoryProvider),
    emergencyRepository: ref.watch(emergencyRepositoryProvider),
    medicalHistoryRepository: ref.watch(medicalHistoryRepositoryProvider),
    responderRepository: ref.watch(responderRepositoryProvider),
    auditLogRepository: ref.watch(auditLogRepositoryProvider),
  );
});

/// Loads or initializes the [EmergencyPermission] for a given patient.
final emergencyPermissionForPatientProvider =
    FutureProvider.family<EmergencyPermission, String>((ref, patientId) async {
      await ref.watch(appBootstrapProvider.future);
      final repo = ref.read(emergencyRepositoryProvider);
      final existing = await repo.getPermission(patientId);
      if (existing != null) return existing;

      final fallback = EmergencyPermission(
        patientId: patientId,
        isQrAccessEnabled: true,
        shareBloodGroup: true,
        shareAllergies: true,
        shareConditions: true,
        shareMedications: true,
        shareSurgeries: true,
        shareEmergencyContacts: true,
        updatedAt: DateTime.now(),
      );
      await repo.savePermission(fallback);
      return fallback;
    });

/// Loads active/revoked QR token history for a patient.
final patientTokensProvider =
    FutureProvider.family<List<EmergencyTokenRecord>, String>((
      ref,
      patientId,
    ) async {
      await ref.watch(appBootstrapProvider.future);
      return ref
          .read(emergencyRepositoryProvider)
          .getTokensForPatient(patientId);
    });

/// Loads emergency access audit history scoped to a specific patient.
final patientAccessHistoryProvider =
    FutureProvider.family<List<EmergencyAccessLog>, String>((
      ref,
      patientId,
    ) async {
      await ref.watch(appBootstrapProvider.future);
      return ref
          .read(auditLogRepositoryProvider)
          .getAuditLogsForPatient(patientId);
    });

/// Manages the active simulated responder account selection.
class ActiveResponderIdNotifier extends Notifier<String?> {
  @override
  String? build() {
    final bootstrap = ref.watch(appBootstrapProvider);
    if (!bootstrap.hasValue) return null;
    return ref.read(preferencesRepositoryProvider).getActiveResponderId();
  }

  Future<void> setActiveResponderId(String? responderId) async {
    state = responderId;
    ref.read(latestEmergencyDecisionProvider.notifier).clear();
    await ref
        .read(preferencesRepositoryProvider)
        .setActiveResponderId(responderId);
  }
}

final activeResponderIdProvider =
    NotifierProvider<ActiveResponderIdNotifier, String?>(
      ActiveResponderIdNotifier.new,
    );

/// Loads all demo responder profiles for Responder Auth and Admin Registry.
final respondersListProvider = FutureProvider<List<ResponderProfile>>((
  ref,
) async {
  await ref.watch(appBootstrapProvider.future);
  return ref.read(responderRepositoryProvider).getResponders();
});

/// Derives the currently signed-in simulated responder profile.
final activeResponderProvider = Provider<AsyncValue<ResponderProfile?>>((ref) {
  final respondersAsync = ref.watch(respondersListProvider);
  final activeId = ref.watch(activeResponderIdProvider);

  return respondersAsync.whenData((responders) {
    if (responders.isEmpty) return null;
    if (activeId != null) {
      for (final r in responders) {
        if (r.id == activeId) return r;
      }
    }
    return responders.first;
  });
});

/// Holds the most recent [EmergencyAccessDecision] for `/responder/access-result`.
class LatestEmergencyDecisionNotifier
    extends Notifier<EmergencyAccessDecision?> {
  @override
  EmergencyAccessDecision? build() => null;

  void setDecision(EmergencyAccessDecision decision) {
    state = decision;
  }

  void clear() {
    state = null;
  }
}

final latestEmergencyDecisionProvider =
    NotifierProvider<LatestEmergencyDecisionNotifier, EmergencyAccessDecision?>(
      LatestEmergencyDecisionNotifier.new,
    );

/// Coordinates patient QR token lifecycle, permission updates, and responder verification.
class EmergencyActions {
  EmergencyActions(this._ref);

  final Ref _ref;

  Future<void> updatePermission(EmergencyPermission permission) async {
    final updated = permission.copyWith(updatedAt: DateTime.now());
    await _ref.read(emergencyRepositoryProvider).savePermission(updated);
    _ref.invalidate(
      emergencyPermissionForPatientProvider(permission.patientId),
    );
  }

  Future<void> revokeCurrentToken(PatientProfile patient) async {
    final emergencyRepo = _ref.read(emergencyRepositoryProvider);
    final patientRepo = _ref.read(patientRepositoryProvider);

    if (patient.emergencyTokenId.isNotEmpty) {
      await emergencyRepo.revokeToken(patient.emergencyTokenId);
    }
    await emergencyRepo.revokeAllTokensForPatient(patient.id);

    final updatedPatient = patient.copyWith(
      emergencyTokenId: '',
      updatedAt: DateTime.now(),
    );
    await patientRepo.savePatient(updatedPatient);

    final latestDecision = _ref.read(latestEmergencyDecisionProvider);
    if (latestDecision?.auditLog.patientId == patient.id) {
      _ref.read(latestEmergencyDecisionProvider.notifier).clear();
    }

    await _ref.read(patientsProvider.notifier).refresh();
    _ref.invalidate(patientTokensProvider(patient.id));
  }

  Future<String> regenerateToken(PatientProfile patient) async {
    final emergencyRepo = _ref.read(emergencyRepositoryProvider);
    final patientRepo = _ref.read(patientRepositoryProvider);

    await emergencyRepo.revokeAllTokensForPatient(patient.id);

    final existingTokens = {
      ...(await emergencyRepo.getAllTokenRecords()).map((t) => t.tokenId),
      ...(await patientRepo.getAllPatients()).map((p) => p.emergencyTokenId),
    };
    final newTokenId = IdGenerator.generateEmergencyTokenId(existingTokens);
    final now = DateTime.now();

    await emergencyRepo.saveTokenRecord(
      EmergencyTokenRecord(
        tokenId: newTokenId,
        patientId: patient.id,
        isActive: true,
        createdAt: now,
      ),
    );
    await patientRepo.savePatient(
      patient.copyWith(emergencyTokenId: newTokenId, updatedAt: now),
    );

    final latestDecision = _ref.read(latestEmergencyDecisionProvider);
    if (latestDecision?.auditLog.patientId == patient.id) {
      _ref.read(latestEmergencyDecisionProvider.notifier).clear();
    }

    await _ref.read(patientsProvider.notifier).refresh();
    _ref.invalidate(patientTokensProvider(patient.id));
    return newTokenId;
  }

  Future<EmergencyAccessDecision> submitAccessAttempt({
    required String rawPayload,
    required String responderId,
    required String accessMethod,
  }) async {
    final decision = await _ref
        .read(emergencyAccessServiceProvider)
        .evaluateAndLogAccess(
          EmergencyAccessRequest(
            rawPayload: rawPayload,
            responderId: responderId,
            accessMethod: accessMethod,
          ),
        );
    _ref.read(latestEmergencyDecisionProvider.notifier).setDecision(decision);
    _ref.invalidate(auditLogsSummaryProvider);
    if (decision.auditLog.patientId.isNotEmpty) {
      _ref.invalidate(
        patientAccessHistoryProvider(decision.auditLog.patientId),
      );
    }
    return decision;
  }

  Future<ResponderProfile> createSimulatedResponder({
    required String fullName,
    required String badgeCode,
    required String organization,
    required String roleTitle,
  }) async {
    final responder = ResponderProfile(
      id: IdGenerator.generateRecordKey('resp'),
      fullName: fullName.trim(),
      badgeCode: badgeCode.trim().toUpperCase(),
      organization: organization.trim(),
      roleTitle: roleTitle.trim(),
      verificationStatus: ResponderVerificationStatus.pending,
    );
    await _ref.read(responderRepositoryProvider).saveResponder(responder);
    await _ref
        .read(activeResponderIdProvider.notifier)
        .setActiveResponderId(responder.id);
    _ref.invalidate(respondersListProvider);
    return responder;
  }

  Future<void> setResponderVerification({
    required String responderId,
    required ResponderVerificationStatus status,
  }) async {
    await _ref
        .read(responderRepositoryProvider)
        .updateVerificationStatus(responderId, status);
    if (status != ResponderVerificationStatus.approved) {
      final latestDecision = _ref.read(latestEmergencyDecisionProvider);
      if (latestDecision?.responder?.id == responderId) {
        _ref.read(latestEmergencyDecisionProvider.notifier).clear();
      }
    }
    _ref.invalidate(respondersListProvider);
  }
}

final emergencyActionsProvider = Provider<EmergencyActions>((ref) {
  return EmergencyActions(ref);
});
