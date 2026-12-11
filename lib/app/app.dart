import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/router/app_router.dart';
import 'package:hitaayus/app/theme/app_theme.dart';
import 'package:hitaayus/core/constants/app_constants.dart';

/// Root Hitaayus Material application wired to Riverpod and GoRouter.
class HitaayusApp extends ConsumerWidget {
  const HitaayusApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      routerConfig: router,
    );
  }
}
