enum AppointmentStatus {
  scheduled('Agendada'),
  completed('Realizada'),
  missed('Falta'),
  canceled('Cancelada');

  const AppointmentStatus(this.label);

  final String label;
}

class Appointment {
  const Appointment({
    required this.id,
    required this.patient,
    required this.start,
    required this.duration,
    required this.updatedAt,
    this.status = AppointmentStatus.scheduled,
    this.notes = '',
    this.deletedAt,
  });

  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(
    id: json['id'] as String,
    patient: json['patient'] as String,
    start: DateTime.parse(json['start'] as String).toLocal(),
    duration: Duration(minutes: json['duration_minutes'] as int),
    status: AppointmentStatus.values.firstWhere(
      (status) => status.name == json['status'],
      orElse: () => AppointmentStatus.scheduled,
    ),
    notes: json['notes'] as String? ?? '',
    updatedAt:
        _parseDate(json['updated_at']) ??
        DateTime.fromMillisecondsSinceEpoch(0),
    deletedAt: _parseDate(json['deleted_at']),
  );

  static const defaultDuration = Duration(minutes: 50);

  final String id;
  final String patient;
  final DateTime start;
  final Duration duration;
  final AppointmentStatus status;
  final String notes;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  DateTime get end => start.add(duration);

  bool get isCanceled => status == AppointmentStatus.canceled;

  bool isUpcoming(DateTime now) =>
      status == AppointmentStatus.scheduled && end.isAfter(now);

  bool isOn(DateTime day) =>
      start.year == day.year &&
      start.month == day.month &&
      start.day == day.day;

  bool overlaps(Appointment other) =>
      other.id != id &&
      !isCanceled &&
      !other.isCanceled &&
      start.isBefore(other.end) &&
      other.start.isBefore(end);

  Appointment copyWith({
    String? patient,
    DateTime? start,
    Duration? duration,
    AppointmentStatus? status,
    String? notes,
    DateTime? updatedAt,
  }) => Appointment(
    id: id,
    patient: patient ?? this.patient,
    start: start ?? this.start,
    duration: duration ?? this.duration,
    status: status ?? this.status,
    notes: notes ?? this.notes,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Appointment markDeleted(DateTime at) => Appointment(
    id: id,
    patient: patient,
    start: start,
    duration: duration,
    status: status,
    updatedAt: at,
    deletedAt: at,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'patient': patient,
    'start': start.toUtc().toIso8601String(),
    'duration_minutes': duration.inMinutes,
    'status': status.name,
    'notes': notes,
    'updated_at': updatedAt.toUtc().toIso8601String(),
    'deleted_at': deletedAt?.toUtc().toIso8601String(),
  };
}

DateTime? _parseDate(Object? value) =>
    value is String ? DateTime.parse(value).toLocal() : null;
