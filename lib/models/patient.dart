String? normalizePatientName(String? name) {
  final trimmed = name?.trim().replaceAll(RegExp(r'\s+'), ' ');
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

enum PatientGender {
  female('Feminino'),
  male('Masculino'),
  nonBinary('Não binário'),
  other('Outro');

  const PatientGender(this.label);

  final String label;

  static PatientGender? fromName(Object? name) =>
      values.where((gender) => gender.name == name).firstOrNull;
}

class Patient {
  const Patient({
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.notes = '',
    this.birthDate,
    this.gender,
    this.deletedAt,
  });

  factory Patient.fromJson(Map<String, dynamic> json) {
    final createdAt = DateTime.parse(json['created_at'] as String).toLocal();
    return Patient(
      name: json['name'] as String,
      createdAt: createdAt,
      updatedAt: _parseDate(json['updated_at']) ?? createdAt,
      notes: json['notes'] as String? ?? '',
      birthDate: _parseDay(json['birth_date']),
      gender: PatientGender.fromName(json['gender']),
      deletedAt: _parseDate(json['deleted_at']),
    );
  }

  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String notes;
  final DateTime? birthDate;
  final PatientGender? gender;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  int? ageOn(DateTime day) {
    final birth = birthDate;
    if (birth == null || day.isBefore(birth)) return null;
    final hadBirthday =
        day.month > birth.month ||
        (day.month == birth.month && day.day >= birth.day);
    return day.year - birth.year - (hadBirthday ? 0 : 1);
  }

  Patient withDetails({
    required DateTime updatedAt,
    required String notes,
    required DateTime? birthDate,
    required PatientGender? gender,
  }) => Patient(
    name: name,
    createdAt: createdAt,
    updatedAt: updatedAt,
    notes: notes,
    birthDate: birthDate,
    gender: gender,
  );

  Patient markDeleted(DateTime at) =>
      Patient(name: name, createdAt: createdAt, updatedAt: at, deletedAt: at);

  Map<String, dynamic> toJson() => {
    'name': name,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
    'notes': notes,
    'birth_date': birthDate == null ? null : _formatDay(birthDate!),
    'gender': gender?.name,
    'deleted_at': deletedAt?.toUtc().toIso8601String(),
  };
}

DateTime? _parseDate(Object? value) =>
    value is String ? DateTime.parse(value).toLocal() : null;

DateTime? _parseDay(Object? value) {
  if (value is! String) return null;
  final date = DateTime.parse(value);
  return DateTime(date.year, date.month, date.day);
}

String _formatDay(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';
