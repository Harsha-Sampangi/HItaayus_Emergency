import 'dart:math';

/// Generates unique, non-sequential identifiers for Hitaayus entities.
class IdGenerator {
  const IdGenerator._();

  static const String _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static final Random _random = Random.secure();

  static String _randomBlock(int length) {
    final buffer = StringBuffer();
    for (var i = 0; i < length; i++) {
      buffer.write(_alphabet[_random.nextInt(_alphabet.length)]);
    }
    return buffer.toString();
  }

  /// Generates a unique, non-sequential Hitaayus patient display ID
  /// (e.g. `HTY-7K4M-9X2P`), ensuring no collision with [existingIds].
  static String generateHitaayusPatientId(Iterable<String> existingIds) {
    final existing = existingIds.toSet();
    while (true) {
      final candidate = 'HTY-${_randomBlock(4)}-${_randomBlock(4)}';
      if (!existing.contains(candidate)) {
        return candidate;
      }
    }
  }

  /// Generates an opaque emergency QR token ID without embedding PHI.
  /// Uses 12 cryptographically random characters (`~60` bits of entropy).
  static String generateEmergencyTokenId(Iterable<String> existingTokens) {
    final existing = existingTokens.toSet();
    while (true) {
      final candidate =
          'HTY-EMG-${_randomBlock(4)}-${_randomBlock(4)}-${_randomBlock(4)}';
      if (!existing.contains(candidate)) {
        return candidate;
      }
    }
  }

  /// Generates a unique internal record key for Hive boxes.
  static String generateRecordKey(String prefix) {
    final micros = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return '${prefix}_${micros}_${_randomBlock(4).toLowerCase()}';
  }
}
