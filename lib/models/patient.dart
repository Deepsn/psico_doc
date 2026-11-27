String? normalizePatientName(String? name) {
  final trimmed = name?.trim().replaceAll(RegExp(r'\s+'), ' ');
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

class Patient {
  const Patient({
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.notes = '',
    this.deletedAt,
  });

  factory Patient.fromJson(Map<String, dynamic> json) {
    final createdAt = DateTime.parse(json['created_at'] as String).toLocal();
    return Patient(
      name: json['name'] as String,
      createdAt: createdAt,
      updatedAt: _parseDate(json['updated_at']) ?? createdAt,
      notes: json['notes'] as String? ?? '',
      deletedAt: _parseDate(json['deleted_at']),
    );
  }

  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String notes;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  Patient copyWith({required DateTime updatedAt, String? notes}) => Patient(
    name: name,
    createdAt: createdAt,
    updatedAt: updatedAt,
    notes: notes ?? this.notes,
  );

  Patient markDeleted(DateTime at) =>
      Patient(name: name, createdAt: createdAt, updatedAt: at, deletedAt: at);

  Map<String, dynamic> toJson() => {
    'name': name,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
    'notes': notes,
    'deleted_at': deletedAt?.toUtc().toIso8601String(),
  };
}

DateTime? _parseDate(Object? value) =>
    value is String ? DateTime.parse(value).toLocal() : null;
