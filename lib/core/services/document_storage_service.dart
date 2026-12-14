import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Metadata for an attachment copied into app-managed persistent storage.
class StoredDocumentResult {
  const StoredDocumentResult({
    required this.localFilePath,
    required this.fileName,
    required this.fileType,
  });

  final String localFilePath;
  final String fileName;

  /// `'image'`, `'pdf'`, or `'other'`.
  final String fileType;
}

/// Abstraction for selecting, copying, inspecting, and deleting medical attachments.
abstract class DocumentStorageService {
  Future<StoredDocumentResult?> pickDocumentFile({
    required String patientId,
    required String category,
  });

  Future<StoredDocumentResult?> pickImageFromGallery({
    required String patientId,
    required String category,
  });

  Future<void> deleteManagedDocument(String? filePath);

  bool documentExists(String? filePath);

  int? documentSizeBytes(String? filePath);
}

/// Device implementation backed by `file_picker`, `image_picker`, and `path_provider`.
class LocalDocumentStorageService implements DocumentStorageService {
  LocalDocumentStorageService({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  static const String _rootFolderName = 'hitaayus_documents';
  static const Set<String> _imageExtensions = {
    '.png',
    '.jpg',
    '.jpeg',
    '.webp',
    '.heic',
  };

  final ImagePicker _imagePicker;

  Future<Directory> _patientCategoryDirectory(
    String patientId,
    String category,
  ) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final sep = Platform.pathSeparator;
    final safePatient = patientId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final dir = Directory(
      '${docsDir.path}$sep$_rootFolderName$sep$safePatient$sep$category',
    );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  String _classifyType(String extension) {
    final lower = extension.toLowerCase();
    if (lower == '.pdf') return 'pdf';
    if (_imageExtensions.contains(lower)) return 'image';
    return 'other';
  }

  String _extractExtension(String fileName) {
    final base = fileName.split(RegExp(r'[/\\]')).last;
    final dotIndex = base.lastIndexOf('.');
    if (dotIndex <= 0 || dotIndex == base.length - 1) return '';
    return base.substring(dotIndex).toLowerCase();
  }

  @override
  Future<StoredDocumentResult?> pickDocumentFile({
    required String patientId,
    required String category,
  }) async {
    if (kIsWeb) return null;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
    );
    if (result == null || result.files.isEmpty) return null;

    final picked = result.files.first;
    final ext = _extractExtension(picked.name);
    final dir = await _patientCategoryDirectory(patientId, category);
    final sep = Platform.pathSeparator;
    final targetName =
        '${category}_${DateTime.now().millisecondsSinceEpoch}${ext.isEmpty ? '.pdf' : ext}';
    final targetPath = '${dir.path}$sep$targetName';

    if (picked.path != null && await File(picked.path!).exists()) {
      await File(picked.path!).copy(targetPath);
    } else if (picked.bytes != null) {
      await File(targetPath).writeAsBytes(picked.bytes!, flush: true);
    } else {
      return null;
    }

    return StoredDocumentResult(
      localFilePath: targetPath,
      fileName: picked.name,
      fileType: _classifyType(ext),
    );
  }

  @override
  Future<StoredDocumentResult?> pickImageFromGallery({
    required String patientId,
    required String category,
  }) async {
    if (kIsWeb) return null;

    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 90,
    );
    if (picked == null) return null;

    final ext = _extractExtension(picked.path);
    final effectiveExt = ext.isEmpty ? '.jpg' : ext;
    final dir = await _patientCategoryDirectory(patientId, category);
    final sep = Platform.pathSeparator;
    final targetName =
        '${category}_${DateTime.now().millisecondsSinceEpoch}$effectiveExt';
    final targetPath = '${dir.path}$sep$targetName';

    final sourceFile = File(picked.path);
    if (await sourceFile.exists()) {
      await sourceFile.copy(targetPath);
    } else {
      await picked.saveTo(targetPath);
    }

    return StoredDocumentResult(
      localFilePath: targetPath,
      fileName: picked.name.isEmpty ? targetName : picked.name,
      fileType: 'image',
    );
  }

  @override
  Future<void> deleteManagedDocument(String? filePath) async {
    if (kIsWeb || filePath == null || filePath.isEmpty) return;
    try {
      final file = File(filePath);
      if (file.path.contains(_rootFolderName) && await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors for missing or inaccessible files.
    }
  }

  @override
  bool documentExists(String? filePath) {
    if (kIsWeb || filePath == null || filePath.isEmpty) return false;
    try {
      return File(filePath).existsSync();
    } catch (_) {
      return false;
    }
  }

  @override
  int? documentSizeBytes(String? filePath) {
    if (!documentExists(filePath)) return null;
    try {
      return File(filePath!).lengthSync();
    } catch (_) {
      return null;
    }
  }
}
