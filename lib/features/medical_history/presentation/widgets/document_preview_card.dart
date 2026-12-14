import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';

/// Displays an attached prescription or diagnostic document with image preview
/// and graceful fallback for PDFs or unavailable local files.
class DocumentPreviewCard extends StatelessWidget {
  const DocumentPreviewCard({
    super.key,
    required this.localFilePath,
    this.attachmentName,
    this.attachmentType,
  });

  final String? localFilePath;
  final String? attachmentName;
  final String? attachmentType;

  bool _fileExists() {
    if (kIsWeb || localFilePath == null || localFilePath!.isEmpty) return false;
    try {
      return File(localFilePath!).existsSync();
    } catch (_) {
      return false;
    }
  }

  String _readableSize() {
    if (!_fileExists()) return '';
    try {
      final bytes = File(localFilePath!).lengthSync();
      if (bytes < 1024) return '$bytes B';
      if (bytes < 1024 * 1024) {
        return '${(bytes / 1024).toStringAsFixed(1)} KB';
      }
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } catch (_) {
      return '';
    }
  }

  void _openFullImage(BuildContext context) {
    if (!_fileExists()) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text(attachmentName ?? 'Attachment Preview'),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ],
            ),
            Flexible(
              child: InteractiveViewer(
                child: Image.file(
                  File(localFilePath!),
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: Text('Unable to render image file.'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    if (localFilePath == null || localFilePath!.isEmpty) {
      return SurfaceCard(
        backgroundColor: colors.surfaceSecondary,
        child: Row(
          children: [
            Icon(Icons.attach_file_rounded, color: colors.textSecondary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'No document attached to this record.',
                style: textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      );
    }

    final exists = _fileExists();
    final isImage = attachmentType == 'image';
    final displayName =
        attachmentName ?? localFilePath!.split(RegExp(r'[/\\]')).last;
    final sizeText = _readableSize();

    if (!exists) {
      return SurfaceCard(
        borderColor: colors.warning.withValues(alpha: 0.45),
        backgroundColor: colors.warningSoft.withValues(alpha: 0.55),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.broken_image_outlined, color: colors.warning),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Attached File Unavailable',
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.warning,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$displayName could not be found in local application storage. Edit this record to attach a new copy.',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (isImage) {
      return SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const StatusPill(
                  label: 'Image Attachment',
                  tone: StatusPillTone.teal,
                  icon: Icons.image_outlined,
                ),
                const Spacer(),
                if (sizeText.isNotEmpty)
                  Text(sizeText, style: textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(displayName, style: textTheme.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            InkWell(
              onTap: () => _openFullImage(context),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                child: SizedBox(
                  height: 220,
                  width: double.infinity,
                  child: Image.file(
                    File(localFilePath!),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: colors.surfaceSecondary,
                      alignment: Alignment.center,
                      child: const Text(
                        'Preview unavailable for this image format.',
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Tap image to zoom • Stored locally in app documents',
              style: textTheme.bodySmall,
            ),
          ],
        ),
      );
    }

    // PDF or other document fallback card
    return SurfaceCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(Icons.picture_as_pdf_outlined, color: colors.accent),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(displayName, style: textTheme.titleSmall),
                const SizedBox(height: 2),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    StatusPill(
                      label: (attachmentType ?? 'PDF').toUpperCase(),
                      tone: StatusPillTone.blue,
                    ),
                    if (sizeText.isNotEmpty)
                      StatusPill(label: sizeText, tone: StatusPillTone.neutral),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Stored persistently in application storage. Inline PDF page rendering is not bundled in this offline prototype.',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
