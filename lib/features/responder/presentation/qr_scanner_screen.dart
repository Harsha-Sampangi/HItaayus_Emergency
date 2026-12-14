import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/utils/responsive.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/features/emergency/application/emergency_providers.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Overridable camera scanner widget builder so widget tests can substitute
/// a fake scanner without calling native camera channels.
final scannerCameraWidgetBuilderProvider =
    Provider<
      Widget Function(
        BuildContext context,
        void Function(String rawPayload) onDetected,
      )
    >((ref) {
      return (context, onDetected) =>
          _LiveMobileScannerBox(onDetected: onDetected);
    });

/// High-contrast clinical QR scanner using `mobile_scanner` with torch control
/// and manual token lookup fallback.
class QrScannerScreen extends ConsumerStatefulWidget {
  const QrScannerScreen({super.key});

  @override
  ConsumerState<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends ConsumerState<QrScannerScreen> {
  final _manualController = TextEditingController();
  bool _isProcessing = false;
  bool _isResultRouteOpen = false;
  String? _lastHandledToken;
  DateTime? _lastHandledAt;

  @override
  void dispose() {
    _manualController.dispose();
    super.dispose();
  }

  Future<void> _processPayload({
    required String rawPayload,
    required String responderId,
    required String accessMethod,
  }) async {
    final normalized = rawPayload.trim();
    final now = DateTime.now();

    // Prevent repeated processing while a lookup is running, while the result
    // screen is open on top, or within 2 seconds of the same scanned payload.
    if (_isProcessing || _isResultRouteOpen) return;
    if (_lastHandledToken == normalized &&
        _lastHandledAt != null &&
        now.difference(_lastHandledAt!) < const Duration(seconds: 2)) {
      return;
    }

    setState(() {
      _isProcessing = true;
      _isResultRouteOpen = true;
      _lastHandledToken = normalized;
      _lastHandledAt = now;
    });

    try {
      await ref
          .read(emergencyActionsProvider)
          .submitAccessAttempt(
            rawPayload: normalized,
            responderId: responderId,
            accessMethod: accessMethod,
          );
      if (!mounted) return;
      setState(() => _isProcessing = false);
      await context.push(AppRoutes.emergencyAccessResult);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _isResultRouteOpen = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final responderAsync = ref.watch(activeResponderProvider);
    final cameraBuilder = ref.watch(scannerCameraWidgetBuilderProvider);
    final textTheme = Theme.of(context).textTheme;
    final isWide = Responsive.isTabletOrLarger(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Emergency QR'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(CupertinoIcons.back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.responderDashboard);
            }
          },
        ),
      ),
      body: ResponsiveScaffoldBody(
        maxWidth: 980,
        child: responderAsync.when(
          data: (responder) {
            if (responder == null || !responder.isApproved) {
              return AppErrorState(
                title: 'Responder Verification Required',
                description: responder == null
                    ? 'Sign in with a demo responder account before scanning QR tokens.'
                    : '${responder.fullName} (${responder.verificationStatus.label}) is not approved for emergency access.',
                actionLabel: 'Back to Responder Dashboard',
                onRetry: () => context.go(AppRoutes.responderDashboard),
              );
            }

            final scannerCard = SurfaceCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Camera QR Scanner', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Center the patient\'s Emergency Medical ID QR code inside the target frame.',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    child: SizedBox(
                      height: 290,
                      width: double.infinity,
                      child: cameraBuilder(
                        context,
                        (payload) => _processPayload(
                          rawPayload: payload,
                          responderId: responder.id,
                          accessMethod: 'QR Scan',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );

            final manualCard = SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Manual Token Lookup Fallback',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'For desktop, browser, or emulator demonstrations without a camera. Permission and verification checks still apply.',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    key: const Key('manual_token_input'),
                    controller: _manualController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Opaque Emergency Token ID',
                      hintText: 'e.g., HTY-EMG-8492-DEMO',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      key: const Key('manual_token_submit'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: _isProcessing
                          ? null
                          : () => _processPayload(
                              rawPayload: _manualController.text,
                              responderId: responder.id,
                              accessMethod: 'Manual Token Lookup',
                            ),
                      icon: const Icon(CupertinoIcons.search, size: 18),
                      label: Text(
                        _isProcessing
                            ? 'Checking...'
                            : 'Lookup Emergency Token',
                      ),
                    ),
                  ),
                ],
              ),
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PrototypeBanner(
                  message: 'Scan a Hitaayus opaque emergency QR token or enter it manually below. All lookups enforce patient permissions and create audit entries.',
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    StatusPill(
                      label: responder.fullName,
                      tone: StatusPillTone.blue,
                      icon: CupertinoIcons.checkmark_shield,
                    ),
                    const StatusPill(
                      label: 'Approved',
                      tone: StatusPillTone.success,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 6, child: scannerCard),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(flex: 5, child: manualCard),
                    ],
                  )
                else ...[
                  scannerCard,
                  const SizedBox(height: AppSpacing.lg),
                  manualCard,
                ],
              ],
            );
          },
          loading: () => const AppLoadingState(),
          error: (e, _) => AppErrorState(title: 'Error', description: '$e'),
        ),
      ),
    );
  }
}

class _LiveMobileScannerBox extends StatefulWidget {
  const _LiveMobileScannerBox({required this.onDetected});

  final void Function(String rawPayload) onDetected;

  @override
  State<_LiveMobileScannerBox> createState() => _LiveMobileScannerBoxState();
}

class _LiveMobileScannerBoxState extends State<_LiveMobileScannerBox> {
  MobileScannerController _controller = MobileScannerController();
  bool _torchEnabled = false;
  int _restartSeed = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
      if (!mounted) return;
      setState(() => _torchEnabled = !_torchEnabled);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Flashlight control unavailable on this camera.'),
        ),
      );
    }
  }

  void _retryCamera() {
    _controller.dispose();
    setState(() {
      _torchEnabled = false;
      _restartSeed++;
      _controller = MobileScannerController();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          key: ValueKey(_restartSeed),
          controller: _controller,
          onDetect: (capture) {
            for (final barcode in capture.barcodes) {
              final raw = barcode.rawValue;
              if (raw != null && raw.trim().isNotEmpty) {
                widget.onDetected(raw);
                break;
              }
            }
          },
          errorBuilder: (context, error, child) {
            return Container(
              color: colors.surfaceSecondary,
              padding: const EdgeInsets.all(AppSpacing.md),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    CupertinoIcons.video_camera,
                    size: 36,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Camera preview unavailable (${error.errorCode.name}). Use manual token entry below.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: _retryCamera,
                    icon: const Icon(CupertinoIcons.refresh, size: 16),
                    label: const Text('Retry Camera'),
                  ),
                ],
              ),
            );
          },
        ),
        IgnorePointer(
          child: Center(
            child: Container(
              width: 196,
              height: 196,
              decoration: BoxDecoration(
                border: Border.all(color: colors.accent, width: 2.5),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
            ),
          ),
        ),
        Positioned(
          top: AppSpacing.sm,
          right: AppSpacing.sm,
          child: Material(
            color: const Color(0x990F172A),
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            child: IconButton(
              tooltip: _torchEnabled
                  ? 'Turn Off Flashlight'
                  : 'Turn On Flashlight',
              color: Colors.white,
              icon: Icon(
                _torchEnabled
                    ? CupertinoIcons.lightbulb_fill
                    : CupertinoIcons.lightbulb,
                size: 20,
              ),
              onPressed: _toggleTorch,
            ),
          ),
        ),
      ],
    );
  }
}
