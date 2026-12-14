/// Standard clinical dropdown and selector options used across patient forms.
class ClinicalOptions {
  const ClinicalOptions._();

  static const List<String> genders = [
    'Female',
    'Male',
    'Non-binary / Other',
    'Prefer not to say',
  ];

  static const List<String> bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  static const List<String> relationships = [
    'Spouse',
    'Parent',
    'Sibling',
    'Child',
    'Guardian',
    'Friend',
    'Other',
  ];

  static const List<String> diagnosticCategories = [
    'Hematology',
    'Biochemistry',
    'Radiology / Imaging',
    'Cardiology',
    'Microbiology',
    'Pathology',
    'Other',
  ];
}
