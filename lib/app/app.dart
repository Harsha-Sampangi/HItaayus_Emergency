import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/router/app_router.dart';
import 'package:hitaayus/app/theme/app_theme.dart';
import 'package:hitaayus/core/constants/app_constants.dart';
import 'package:hitaayus/core/services/app_providers.dart';

/// Root Hitaayus Material application wired to Riverpod, GoRouter, and adaptive appearance.
class HitaayusApp extends ConsumerWidget {
  const HitaayusApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
