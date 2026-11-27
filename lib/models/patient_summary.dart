import 'analyzed_report.dart';
import 'appointment.dart';
import 'patient.dart';

class PatientSummary {
  const PatientSummary({
    required this.name,
    required this.record,
    required this.reports,
    required this.appointments,
  });

  factory PatientSummary.of(
    String name, {
    required Iterable<Patient> patients,
    required Iterable<AnalyzedReport> reports,
    required Iterable<Appointment> appointments,
  }) => PatientSummary(
    name: name,
    record: patients.where((patient) => patient.name == name).firstOrNull,
    reports: [
      for (final report in reports)
        if (report.patient == name) report,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    appointments: [
      for (final appointment in appointments)
        if (appointment.patient == name) appointment,
    ]..sort((a, b) => a.start.compareTo(b.start)),
  );

  static List<PatientSummary> all({
    required Iterable<Patient> patients,
    required Iterable<AnalyzedReport> reports,
    required Iterable<Appointment> appointments,
  }) {
    final names = {
      for (final patient in patients) patient.name,
      for (final report in reports) ?report.patient,
      for (final appointment in appointments) appointment.patient,
    }.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return [
      for (final name in names)
        PatientSummary.of(
          name,
          patients: patients,
          reports: reports,
          appointments: appointments,
        ),
    ];
  }

  final String name;
  final Patient? record;
  final List<AnalyzedReport> reports;
  final List<Appointment> appointments;

  bool get isRegistered => record != null;

  String get notes => record?.notes ?? '';

  String get initials {
    final words = name.split(' ').where((word) => word.isNotEmpty).toList();
    final letters = words.length == 1
        ? words.single.firstRunes(2)
        : '${words.first.firstRunes(1)}${words.last.firstRunes(1)}';
    return letters.toUpperCase();
  }

  List<Appointment> upcoming(DateTime now) => [
    for (final appointment in appointments)
      if (appointment.isUpcoming(now)) appointment,
  ];

  Appointment? nextAppointment(DateTime now) => upcoming(now).firstOrNull;

  List<Appointment> history(DateTime now) => [
    for (final appointment in appointments.reversed)
      if (!appointment.isUpcoming(now)) appointment,
  ];

  int countWith(AppointmentStatus status) =>
      appointments.where((appointment) => appointment.status == status).length;
}

extension on String {
  String firstRunes(int count) => String.fromCharCodes(runes.take(count));
}
