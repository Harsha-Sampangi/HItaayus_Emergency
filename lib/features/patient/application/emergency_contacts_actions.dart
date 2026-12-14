import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/id_generator.dart';
import 'package:hitaayus/data/models/emergency_contact.dart';

/// Application service for managing a patient's emergency contacts.
class EmergencyContactsActions {
  EmergencyContactsActions(this._ref);

  final Ref _ref;

  Future<void> saveContact({
    required String patientId,
    String? existingContactId,
    required String name,
    required String relationship,
    required String phoneNumber,
    required bool isPrimary,
  }) async {
    final repo = _ref.read(emergencyRepositoryProvider);
    final existing = await repo.getContacts(patientId);

    if (isPrimary) {
      for (final other in existing) {
        if (other.id != existingContactId && other.isPrimary) {
          await repo.saveContact(other.copyWith(isPrimary: false));
        }
      }
    }

    final contact = EmergencyContact(
      id: existingContactId ?? IdGenerator.generateRecordKey('ec'),
      patientId: patientId,
      name: name.trim(),
      relationship: relationship.trim(),
      phoneNumber: phoneNumber.trim(),
      isPrimary: isPrimary || existing.isEmpty,
    );

    await repo.saveContact(contact);
    _ref.invalidate(patientContactsProvider(patientId));
  }

  Future<void> deleteContact({
    required String patientId,
    required String contactId,
  }) async {
    final repo = _ref.read(emergencyRepositoryProvider);
    await repo.deleteContact(contactId);

    final remaining = await repo.getContacts(patientId);
    if (remaining.isNotEmpty && !remaining.any((c) => c.isPrimary)) {
      await repo.saveContact(remaining.first.copyWith(isPrimary: true));
    }
    _ref.invalidate(patientContactsProvider(patientId));
  }
}

final emergencyContactsActionsProvider = Provider<EmergencyContactsActions>((
  ref,
) {
  return EmergencyContactsActions(ref);
});
