import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/services/document_storage_service.dart';
import 'package:hitaayus/shared/components/surface_card.dart';

/// Reusable local document picker control for prescriptions and diagnostic reports.
class DocumentAttachmentPickerSection extends ConsumerStatefulWidget {
  const DocumentAttachmentPickerSection({
    super.key,
    required this.patientId,
    required this.categoryFolder,
    required this.localFilePath,
    required this.attachmentName,
    required this.attachmentType,
    required this.onAttachmentChanged,
  });

  final String patientId;
  final String categoryFolder;
  final String? localFilePath;
  final String? attachmentName;
  final String? attachmentType;
  final void Function(StoredDocumentResult? picked) onAttachmentChanged;

  @override
  ConsumerState<DocumentAttachmentPickerSection> createState() =>
      _DocumentAttachmentPickerSectionState();
}

class _DocumentAttachmentPickerSectionState
    extends ConsumerState<DocumentAttachmentPickerSection> {
  bool _isPicking = false;

  Future<void> _pickFile() async {
    if (_isPicking) return;
    setState(() => _isPicking = true);
    try {
      final result = await ref
          .read(documentStorageServiceProvider)
          .pickDocumentFile(
            patientId: widget.patientId,
            category: widget.categoryFolder,
          );
      if (result != null && mounted) {
        widget.onAttachmentChanged(result);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not attach file: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  Future<void> _pickImage() async {
    if (_isPicking) return;
    setState(() => _isPicking = true);
    try {
      final result = await ref
          .read(documentStorageServiceProvider)
          .pickImageFromGallery(
            patientId: widget.patientId,
            category: widget.categoryFolder,
          );
      if (result != null && mounted) {
        widget.onAttachmentChanged(result);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not select image: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final hasFile =
        widget.localFilePath != null && widget.localFilePath!.isNotEmpty;

    return SurfaceCard(
      backgroundColor: colors.surfaceSecondary,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Attached Document (PDF or Image)', style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Selected files are copied into persistent local app storage.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (hasFile)
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  Icon(
                    widget.attachmentType == 'image'
                        ? Icons.image_outlined
                        : Icons.picture_as_pdf_outlined,
                    color: colors.accent,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      widget.attachmentName ??
                          widget.localFilePath!.split(RegExp(r'[/\\]')).last,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove Attachment',
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: colors.critical,
                    ),
                    onPressed: () => widget.onAttachmentChanged(null),
                  ),
                ],
              ),
            ),
          if (hasFile) const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              OutlinedButton.icon(
                onPressed: _isPicking ? null : _pickFile,
                icon: const Icon(Icons.upload_file_outlined, size: 18),
                label: Text(hasFile ? 'Replace PDF/File' : 'Select PDF / File'),
              ),
              OutlinedButton.icon(
                onPressed: _isPicking ? null : _pickImage,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Select Image'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
