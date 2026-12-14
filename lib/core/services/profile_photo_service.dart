import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Abstraction for picking and persisting patient profile photographs locally.
abstract class ProfilePhotoService {
  Future<String?> pickAndSaveAvatar(String patientId);
  Future<void> deleteManagedAvatar(String? filePath);
  bool avatarExists(String? filePath);
}

/// Device implementation backed by `image_picker` and `path_provider`.
class LocalProfilePhotoService implements ProfilePhotoService {
  LocalProfilePhotoService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  static const String _avatarFolderName = 'hitaayus_avatars';
  final ImagePicker _picker;

  @override
  Future<String?> pickAndSaveAvatar(String patientId) async {
    if (kIsWeb) return null;

    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (picked == null) return null;

    final docsDir = await getApplicationDocumentsDirectory();
    final sep = Platform.pathSeparator;
    final avatarDir = Directory('${docsDir.path}$sep$_avatarFolderName');
    if (!await avatarDir.exists()) {
      await avatarDir.create(recursive: true);
    }

    final ext = _extractExtension(picked.path);
    final fileName =
        '${patientId}_${DateTime.now().millisecondsSinceEpoch}$ext';
    final targetPath = '${avatarDir.path}$sep$fileName';

    final sourceFile = File(picked.path);
    if (await sourceFile.exists()) {
      await sourceFile.copy(targetPath);
    } else {
      await picked.saveTo(targetPath);
    }

    return targetPath;
  }

  String _extractExtension(String filePath) {
    final fileName = filePath.split(RegExp(r'[/\\]')).last;
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex <= 0 || dotIndex == fileName.length - 1) {
      return '.jpg';
    }
    return fileName.substring(dotIndex);
  }

  @override
  Future<void> deleteManagedAvatar(String? filePath) async {
    if (kIsWeb || filePath == null || filePath.isEmpty) return;
    try {
      final file = File(filePath);
      if (file.path.contains(_avatarFolderName) && await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors for missing or inaccessible files.
    }
  }

  @override
  bool avatarExists(String? filePath) {
    if (kIsWeb || filePath == null || filePath.isEmpty) return false;
    try {
      return File(filePath).existsSync();
    } catch (_) {
      return false;
    }
  }
}
