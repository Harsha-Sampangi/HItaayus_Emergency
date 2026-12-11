import 'package:hitaayus/core/constants/user_role.dart';
import 'package:hitaayus/data/local/hive_boxes.dart';
import 'package:hitaayus/data/local/hive_database_service.dart';

/// Abstraction for local user session preferences (role, active patient).
abstract class PreferencesRepository {
  UserRole? getSelectedRole();
  Future<void> setSelectedRole(UserRole? role);
  String? getActivePatientId();
  Future<void> setActivePatientId(String? patientId);
  bool isOnboardingCompleted();
  Future<void> setOnboardingCompleted(bool completed);
}

class HivePreferencesRepository implements PreferencesRepository {
  HivePreferencesRepository(this._db);

  final HiveDatabaseService _db;

  @override
  UserRole? getSelectedRole() {
    final roleId =
        _db.preferencesBox.get(PreferenceKeys.selectedRoleId) as String?;
    return UserRole.fromId(roleId);
  }

  @override
  Future<void> setSelectedRole(UserRole? role) async {
    if (role == null) {
      await _db.preferencesBox.delete(PreferenceKeys.selectedRoleId);
    } else {
      await _db.preferencesBox.put(PreferenceKeys.selectedRoleId, role.id);
    }
  }

  @override
  String? getActivePatientId() {
    return _db.preferencesBox.get(PreferenceKeys.activePatientId) as String?;
  }

  @override
  Future<void> setActivePatientId(String? patientId) async {
    if (patientId == null) {
      await _db.preferencesBox.delete(PreferenceKeys.activePatientId);
    } else {
      await _db.preferencesBox.put(PreferenceKeys.activePatientId, patientId);
    }
  }

  @override
  bool isOnboardingCompleted() {
    return _db.preferencesBox.get(PreferenceKeys.onboardingCompleted)
            as bool? ??
        false;
  }

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    await _db.preferencesBox.put(PreferenceKeys.onboardingCompleted, completed);
  }
}
