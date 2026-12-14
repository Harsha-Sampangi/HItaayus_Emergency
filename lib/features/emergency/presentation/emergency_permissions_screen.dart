import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/emergency_permission.dart';
import 'package:hitaayus/features/emergency/application/emergency_providers.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';

/// Configures patient-controlled field-level emergency sharing permissions.
class EmergencyPermissionsScreen extends ConsumerWidget {
  const EmergencyPermissionsScreen({super.key});

  Future<void> _updatePermission(
    WidgetRef ref,
    EmergencyPermission updated,
  ) async {
    await ref.read(emergencyActionsProvider).updatePermission(updated);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patientAsync = ref.watch(activePatientProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Emergency Permissions')),
      body: ResponsiveScaffoldBody(
        child: patientAsync.when(
          data: (patient) {
            if (patient == null) {
              return const AppEmptyState(
                title: 'No Active Patient',
                description: 'Select or register a patient profile to configure emergency permissions.',
              );
            }

            final permAsync = ref.watch(
              emergencyPermissionForPatientProvider(patient.id),
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PrototypeBanner(
                  message: 'Demo Permissions: Changes take effect immediately and persist locally in Hive CE. Responders only view categories enabled here.',
                ),
                const SizedBox(height: AppSpacing.lg),
                permAsync.when(
                  data: (perm) => Column(
                    children: [
                      SurfaceCard(
                        borderColor: perm.isQrAccessEnabled
                            ? context.appColors.accent
                            : context.appColors.warning,
                        child: SwitchListTile(
                          key: const Key('perm_master_switch'),
                          contentPadding: EdgeInsets.zero,
                          value: perm.isQrAccessEnabled,
                          onChanged: (val) => _updatePermission(
                            ref,
                            perm.copyWith(isQrAccessEnabled: val),
                          ),
                          title: const Text('Enable Emergency QR Access'),
                          subtitle: const Text(
                            'When disabled, all responder QR lookups for this patient are denied.',
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      SurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Permitted Information Categories',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                                StatusPill(
                                  label: perm.isQrAccessEnabled
                                      ? 'Active'
                                      : 'Paused',
                                  tone: perm.isQrAccessEnabled
                                      ? StatusPillTone.teal
                                      : StatusPillTone.warning,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            const Divider(),
                            SwitchListTile(
                              key: const Key('perm_blood_group'),
                              contentPadding: EdgeInsets.zero,
                              value: perm.shareBloodGroup,
                              onChanged: (v) => _updatePermission(
                                ref,
                                perm.copyWith(shareBloodGroup: v),
                              ),
                              title: const Text('Blood Group'),
                              subtitle: const Text('Share patient blood group'),
                            ),
                            SwitchListTile(
                              key: const Key('perm_allergies'),
                              contentPadding: EdgeInsets.zero,
                              value: perm.shareAllergies,
                              onChanged: (v) => _updatePermission(
                                ref,
                                perm.copyWith(shareAllergies: v),
                              ),
                              title: const Text('Allergies'),
                              subtitle: const Text(
                                'Share severe and non-severe allergies',
                              ),
                            ),
                            SwitchListTile(
                              key: const Key('perm_conditions'),
                              contentPadding: EdgeInsets.zero,
                              value: perm.shareConditions,
                              onChanged: (v) => _updatePermission(
                                ref,
                                perm.copyWith(shareConditions: v),
                              ),
                              title: const Text('Medical Conditions'),
                              subtitle: const Text(
                                'Share active and resolved diagnoses',
                              ),
                            ),
                            SwitchListTile(
                              key: const Key('perm_medications'),
                              contentPadding: EdgeInsets.zero,
                              value: perm.shareMedications,
                              onChanged: (v) => _updatePermission(
                                ref,
                                perm.copyWith(shareMedications: v),
                              ),
                              title: const Text('Current Medications'),
                              subtitle: const Text(
                                'Share active medications and dosages',
                              ),
                            ),
                            SwitchListTile(
                              key: const Key('perm_surgeries'),
                              contentPadding: EdgeInsets.zero,
                              value: perm.shareSurgeries,
                              onChanged: (v) => _updatePermission(
                                ref,
                                perm.copyWith(shareSurgeries: v),
                              ),
                              title: const Text('Previous Surgeries'),
                              subtitle: const Text(
                                'Share past surgical procedure records',
                              ),
                            ),
                            SwitchListTile(
                              key: const Key('perm_contacts'),
                              contentPadding: EdgeInsets.zero,
                              value: perm.shareEmergencyContacts,
                              onChanged: (v) => _updatePermission(
                                ref,
                                perm.copyWith(shareEmergencyContacts: v),
                              ),
                              title: const Text('Emergency Contacts'),
                              subtitle: const Text(
                                'Share designated emergency contact numbers',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  loading: () =>
                      const AppLoadingState(message: 'Loading permissions...'),
                  error: (e, _) => AppErrorState(
                    title: 'Could Not Load Permissions',
                    description: '$e',
                    onRetry: () => ref.invalidate(
                      emergencyPermissionForPatientProvider(patient.id),
                    ),
                  ),
                ),
              ],
            );
          },
          loading: () => const AppLoadingState(),
          error: (e, _) =>
              AppErrorState(title: 'Patient Unavailable', description: '$e'),
        ),
      ),
    );
  }
}
