enum AllergySeverity {
  mild('Mild'),
  moderate('Moderate'),
  severe('Severe');

  const AllergySeverity(this.label);
  final String label;

  static AllergySeverity fromName(String value) {
    return AllergySeverity.values.firstWhere(
      (e) => e.name == value.toLowerCase(),
      orElse: () => AllergySeverity.moderate,
    );
  }
}

enum AllergyCategory {
  food('Food'),
  medication('Medication'),
  environmental('Environmental'),
  other('Other');

  const AllergyCategory(this.label);
  final String label;

  static AllergyCategory fromName(String? value) {
    return AllergyCategory.values.firstWhere(
      (e) => e.name == (value ?? '').toLowerCase(),
      orElse: () => AllergyCategory.other,
    );
  }
}

/// Patient allergy record with category, reaction, and severity metadata.
class Allergy {
  const Allergy({
    required this.id,
    required this.patientId,
    required this.allergen,
    required this.category,
    required this.reaction,
    required this.severity,
    required this.createdAt,
    required this.updatedAt,
    this.notes,
    this.isSample = false,
  });

  final String id;
  final String patientId;
  final String allergen;
  final AllergyCategory category;
  final String reaction;
  final AllergySeverity severity;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? notes;
  final bool isSample;

  Allergy copyWith({
    String? id,
    String? patientId,
    String? allergen,
    AllergyCategory? category,
    String? reaction,
    AllergySeverity? severity,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? notes,
    bool clearNotes = false,
    bool? isSample,
  }) {
    return Allergy(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      allergen: allergen ?? this.allergen,
      category: category ?? this.category,
      reaction: reaction ?? this.reaction,
      severity: severity ?? this.severity,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      notes: clearNotes ? null : (notes ?? this.notes),
      isSample: isSample ?? this.isSample,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'allergen': allergen,
      'category': category.name,
      'reaction': reaction,
      'severity': severity.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'notes': notes,
      'isSample': isSample,
    };
  }

  factory Allergy.fromMap(Map<dynamic, dynamic> map) {
    final fallbackDate = DateTime(2026, 1, 15);
    final createdAt = map['createdAt'] != null
        ? DateTime.parse(map['createdAt'] as String)
        : fallbackDate;
    final updatedAt = map['updatedAt'] != null
        ? DateTime.parse(map['updatedAt'] as String)
        : createdAt;

    return Allergy(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      allergen: map['allergen'] as String,
      category: AllergyCategory.fromName(map['category'] as String?),
      reaction: map['reaction'] as String,
      severity: AllergySeverity.fromName(map['severity'] as String? ?? ''),
      createdAt: createdAt,
      updatedAt: updatedAt,
      notes: map['notes'] as String?,
      isSample: map['isSample'] as bool? ?? false,
    );
  }
}
