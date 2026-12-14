import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/constants/user_role.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/responsive.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/features/medical_history/presentation/medical_history_screen.dart';
import 'package:hitaayus/features/patient/presentation/patient_profile_screen.dart';
import 'package:hitaayus/features/patient/presentation/widgets/patient_home_tab.dart';
import 'package:hitaayus/shared/components/liquid_glass.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';
import 'package:hitaayus/shared/widgets/hitaayus_logo.dart';
import 'package:material_ui/material_ui.dart';

/// Responsive 3-tab Apple Health-inspired workspace shell for Patients.
///
/// Contains exactly three primary tabs: Home, Medical History, Profile.
class PatientDashboardScreen extends ConsumerStatefulWidget {
  const PatientDashboardScreen({super.key});

  @override
  ConsumerState<PatientDashboardScreen> createState() =>
      _PatientDashboardScreenState();
}

class _PatientDashboardScreenState
    extends ConsumerState<PatientDashboardScreen> {
  int _selectedTabIndex = 0;
  String? _lastPatientId;

  static const List<LiquidGlassNavItem> _navItems = [
    LiquidGlassNavItem(
      label: 'Home',
      icon: CupertinoIcons.heart,
      activeIcon: CupertinoIcons.heart_fill,
    ),
    LiquidGlassNavItem(
      label: 'Medical History',
      icon: CupertinoIcons.doc_text,
      activeIcon: CupertinoIcons.doc_text_fill,
    ),
    LiquidGlassNavItem(
      label: 'Profile',
      icon: CupertinoIcons.person_crop_circle,
      activeIcon: CupertinoIcons.person_crop_circle_fill,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final activePatientAsync = ref.watch(activePatientProvider);
    final patientsAsync = ref.watch(patientsProvider);
    final colors = context.appColors;
    final useRail = Responsive.isTabletOrLarger(context);
    final patientCount = patientsAsync.asData?.value.length ?? 0;

    final bodyContent = activePatientAsync.when(
      data: (patient) {
        if (patient == null) {
          _lastPatientId = null;
          return ResponsiveScaffoldBody(
            child: AppEmptyState(
              icon: CupertinoIcons.person_crop_circle_badge_plus,
              title: 'No Active Patient Profile',
              description: 'Create a new patient profile or choose an existing one to open your personal health overview.',
              actionLabel: 'Register New Patient',
              onAction: () => context.push(AppRoutes.patientRegistration),
            ),
          );
        }

        if (_lastPatientId != null && _lastPatientId != patient.id) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _selectedTabIndex != 0) {
              setState(() => _selectedTabIndex = 0);
            }
          });
        }
        _lastPatientId = patient.id;

        // When extendBody is true, ResponsiveScaffoldBody reads the Scaffold-injected
        // bottom MediaQuery inset inside its own build context below the Scaffold.
        final bottomExtraPadding = useRail ? AppSpacing.xl : AppSpacing.lg;

        switch (_selectedTabIndex) {
          case 0:
            return ResponsiveScaffoldBody(
              maxWidth: 920,
              includeBottomSafeArea: useRail,
              padding: EdgeInsets.fromLTRB(
                Responsive.horizontalPadding(context),
                AppSpacing.lg,
                Responsive.horizontalPadding(context),
                bottomExtraPadding,
              ),
              child: PatientHomeTab(
                patient: patient,
                totalProfilesCount: patientCount,
                onOpenMedicalHistoryTab: () =>
                    setState(() => _selectedTabIndex = 1),
              ),
            );
          case 1:
            return ResponsiveScaffoldBody(
              maxWidth: 920,
              includeBottomSafeArea: useRail,
              padding: EdgeInsets.fromLTRB(
                Responsive.horizontalPadding(context),
                AppSpacing.lg,
                Responsive.horizontalPadding(context),
                bottomExtraPadding,
              ),
              child: const MedicalHistoryBody(),
            );
          case 2:
          default:
            return ResponsiveScaffoldBody(
              maxWidth: 920,
              includeBottomSafeArea: useRail,
              padding: EdgeInsets.fromLTRB(
                Responsive.horizontalPadding(context),
                AppSpacing.lg,
                Responsive.horizontalPadding(context),
                bottomExtraPadding,
              ),
              child: const PatientProfileBody(),
            );
        }
      },
      loading: () => const ResponsiveScaffoldBody(
        child: AppLoadingState(message: 'Loading local patient profile...'),
      ),
      error: (error, _) => ResponsiveScaffoldBody(
        child: AppErrorState(
          title: 'Could Not Load Patient Workspace',
          description: '$error',
          onRetry: () => ref.invalidate(patientsProvider),
        ),
      ),
    );

    final screenWidth = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final isCompactHeader = screenWidth < 480;
    final useTwoRowHeader = screenWidth < 430 || textScale >= 1.2;

    Future<void> switchRole() async {
      await ref
          .read(selectedRoleProvider.notifier)
          .selectRole(UserRole.patient);
      if (context.mounted) {
        context.go(AppRoutes.roleSelection);
      }
    }

    final compactButtonStyle = TextButton.styleFrom(
      padding: EdgeInsets.symmetric(
        horizontal: isCompactHeader ? 8 : 12,
        vertical: 8,
      ),
      minimumSize: const Size(0, 44),
      tapTargetSize: MaterialTapTargetSize.padded,
      textStyle: Theme.of(context).textTheme.labelLarge
          ?.copyWith(fontSize: isCompactHeader ? 13 : 14),
    );

    final switchProfileBtn = TextButton.icon(
      style: compactButtonStyle,
      onPressed: () => context.push(AppRoutes.patientAuth),
      icon: Icon(CupertinoIcons.person_2, size: isCompactHeader ? 16 : 17),
      label: const Text('Switch'),
    );

    final switchRoleBtn = TextButton.icon(
      style: compactButtonStyle,
      onPressed: switchRole,
      icon: Icon(
        CupertinoIcons.arrow_right_arrow_left,
        size: isCompactHeader ? 16 : 17,
      ),
      label: const Text('Switch Role'),
    );

    return Scaffold(
      extendBody: !useRail,
      appBar: AppBar(
        titleSpacing: isCompactHeader ? 12 : 16,
        title: HitaayusBrandHeader(compact: isCompactHeader),
        actions: useTwoRowHeader
            ? null
            : [
                switchProfileBtn,
                switchRoleBtn,
                SizedBox(width: isCompactHeader ? 4 : AppSpacing.xs),
              ],
        bottom: useTwoRowHeader
            ? PreferredSize(
                preferredSize: const Size.fromHeight(44),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(child: switchProfileBtn),
                      const SizedBox(width: 4),
                      Flexible(child: switchRoleBtn),
                    ],
                  ),
                ),
              )
            : null,
      ),
      body: useRail
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(right: BorderSide(color: colors.divider)),
                  ),
                  child: NavigationRail(
                    selectedIndex: _selectedTabIndex,
                    onDestinationSelected: (idx) =>
                        setState(() => _selectedTabIndex = idx),
                    labelType: NavigationRailLabelType.all,
                    backgroundColor: Colors.transparent,
                    indicatorColor: colors.accentSoft,
                    selectedIconTheme: IconThemeData(color: colors.accent),
                    unselectedIconTheme: IconThemeData(
                      color: colors.textSecondary,
                    ),
                    selectedLabelTextStyle: TextStyle(
                      color: colors.accent,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    unselectedLabelTextStyle: TextStyle(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                    ),
                    destinations: [
                      for (final item in _navItems)
                        NavigationRailDestination(
                          icon: Icon(item.icon),
                          selectedIcon: Icon(item.activeIcon),
                          label: Text(item.label),
                        ),
                    ],
                  ),
                ),
                Expanded(child: bodyContent),
              ],
            )
          : bodyContent,
      bottomNavigationBar: useRail
          ? null
          : LiquidGlassBottomNavBar(
              items: _navItems,
              currentIndex: _selectedTabIndex,
              onTap: (index) => setState(() => _selectedTabIndex = index),
            ),
    );
  }
}
