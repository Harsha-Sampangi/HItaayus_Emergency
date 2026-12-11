import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/constants/app_constants.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';
import 'package:hitaayus/shared/widgets/hitaayus_logo.dart';

/// Delay before navigating away from splash; overridable in tests.
final splashNavigationDelayProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 700),
);

/// Minimal splash screen that initializes local Hive CE storage before routing.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _navigationTimer;
  bool _hasScheduledNavigation = false;

  @override
  void dispose() {
    _navigationTimer?.cancel();
    super.dispose();
  }

  void _scheduleNavigation() {
    if (_hasScheduledNavigation) return;
    _hasScheduledNavigation = true;
    final delay = ref.read(splashNavigationDelayProvider);
    _navigationTimer = Timer(delay, () {
      if (!mounted) return;
      context.go(AppRoutes.roleSelection);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bootstrap = ref.watch(appBootstrapProvider);
    final textTheme = Theme.of(context).textTheme;

    bootstrap.whenData((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scheduleNavigation();
      });
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const HitaayusLogo(size: 76),
                  const SizedBox(height: AppSpacing.lg),
                  Text(AppConstants.appName, style: textTheme.headlineLarge),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    AppConstants.appTagline,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  bootstrap.when(
                    data: (_) => Column(
                      children: [
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.primaryTeal,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Preparing local workspace...',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                    loading: () => Column(
                      children: [
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.primaryTeal,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Initializing Hive CE storage...',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                    error: (error, _) => AppErrorState(
                      title: 'Local Storage Initialization Failed',
                      description:
                          'Unable to open the local Hive CE database ($error).',
                      onRetry: () {
                        _hasScheduledNavigation = false;
                        ref.invalidate(appBootstrapProvider);
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Text(AppConstants.versionLabel, style: textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
