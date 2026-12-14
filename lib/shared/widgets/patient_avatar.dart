import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/app/theme/app_colors.dart';

/// Displays a patient's locally stored photograph with adaptive fallback.
class PatientAvatar extends StatelessWidget {
  const PatientAvatar({
    super.key,
    required this.fullName,
    this.avatarPath,
    this.bloodGroup,
    this.radius = 28,
  });

  final String fullName;
  final String? avatarPath;
  final String? bloodGroup;
  final double radius;

  String _initials() {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'HT';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  bool _hasReadableFile() {
    if (kIsWeb || avatarPath == null || avatarPath!.isEmpty) return false;
    try {
      return File(avatarPath!).existsSync();
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;
    if (_hasReadableFile()) {
      return ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: Image.file(
            File(avatarPath!),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _FallbackAvatar(
              size: size,
              label: _initials(),
              fontSize: radius * 0.65,
            ),
          ),
        ),
      );
    }

    return _FallbackAvatar(
      size: size,
      label: bloodGroup?.isNotEmpty == true ? bloodGroup! : _initials(),
      fontSize: radius * 0.58,
    );
  }
}

class _FallbackAvatar extends StatelessWidget {
  const _FallbackAvatar({
    required this.size,
    required this.label,
    required this.fontSize,
  });

  final double size;
  final String label;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.accentSoft,
        shape: BoxShape.circle,
        border: Border.all(color: colors.accent.withValues(alpha: 0.25)),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: colors.accent,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
